FROM ubuntu:latest

ARG USERNAME=dev
ARG USER_UID=1000
ARG USER_GID=1000
ARG USER_HOME=/home/dev

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates curl git gnupg jq less openssh-client procps sudo unzip zip \
    && rm -rf /var/lib/apt/lists/*

# uv manages Python itself (UV_PYTHON in devcontainer.json pins 3.14 to match CI).
COPY --from=ghcr.io/astral-sh/uv:latest /uv /uvx /usr/local/bin/

# The container user mirrors the host user (name, uid, home path) so that
# ~/.claude (sessions, memory, plugin cache with absolute paths) works unchanged.
RUN if id -u ubuntu >/dev/null 2>&1; then userdel -r ubuntu; fi \
    && groupadd --gid "$USER_GID" "$USERNAME" \
    && mkdir -p "$(dirname "$USER_HOME")" \
    && useradd --uid "$USER_UID" --gid "$USER_GID" --create-home --home-dir "$USER_HOME" --shell /bin/bash "$USERNAME" \
    && echo "$USERNAME ALL=(root) NOPASSWD:ALL" > "/etc/sudoers.d/$USERNAME" \
    && chmod 0440 "/etc/sudoers.d/$USERNAME"
