# Use micromamba CUDA base image
FROM mambaorg/micromamba:1-focal-cuda-11.7.1

# Copy gosu for user management
COPY --from=tianon/gosu /usr/local/bin/gosu /usr/local/bin/gosu

# Arguments for custom user
ARG NEW_MAMBA_USER=tkabir
ARG NEW_MAMBA_USER_ID=1088
ARG NEW_MAMBA_USER_GID=1092

# Create user and set home
USER root

RUN if grep -q '^ID=alpine$' /etc/os-release; then \
      # alpine does not have usermod/groupmod
      apk add --no-cache --virtual temp-packages shadow; \
    fi && \
    usermod "--login=${NEW_MAMBA_USER}" "--home=/home/${NEW_MAMBA_USER}"\
        --move-home "-u ${NEW_MAMBA_USER_ID}" "${MAMBA_USER}" && \
    groupmod "--new-name=${NEW_MAMBA_USER}" \
        "-g ${NEW_MAMBA_USER_GID}" "${MAMBA_USER}" && \
    if grep -q '^ID=alpine$' /etc/os-release; then \
      # remove the packages that were only needed for usermod/groupmod
      apk del temp-packages; \
    fi && \
      # Update the expected value of MAMBA_USER for the
      #_entrypoint.sh consistency check.
      echo "${NEW_MAMBA_USER}" > "/etc/arg_mamba_user" && \
      :

ENV MAMBA_USER=$NEW_MAMBA_USER

RUN --mount=type=cache,target=/var/cache/apt apt-get update
RUN --mount=type=cache,target=/var/cache/apt apt-get install -y git
ARG DEBIAN_FRONTEND=noninteractive
ENV TZ=Etc/UTC
USER $MAMBA_USER
COPY --chown=$MAMBA_USER:$MAMBA_USER env.yaml /tmp/env.yaml
ENV MAMBA_NO_LOW_SPEED_LIMIT=1
RUN --mount=type=cache,mode=0777,uid=1088,gid=1092,target=/opt/conda/pkgs \
  CONDA_VERBOSITY=-2 micromamba install -n base -y -f /tmp/env.yaml

WORKDIR /home/${NEW_MAMBA_USER}/dev-container

# Default command
CMD ["bash"]


