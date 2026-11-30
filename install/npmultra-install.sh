#!/usr/bin/env bash
# Runs inside the new container, started by ct/npmultra.sh.

source /dev/stdin <<<"$FUNCTIONS"
color
catch_errors
setting_up_container
network_check
update_os

msg_info "Installing dependencies"
eval "DEBIAN_FRONTEND=noninteractive apt-get install -y curl ca-certificates git $STD"
msg_ok "Installed dependencies"

msg_info "Installing Docker"
eval "curl -fsSL https://get.docker.com | sh $STD"
systemctl enable -q --now docker
msg_ok "Installed Docker $(docker --version | awk '{print $3}' | tr -d ,)"

mkdir -p /opt/npmultra/data /opt/npmultra/letsencrypt
cat >/opt/npmultra/docker-compose.yml <<'COMPOSE'
services:
  npmultra:
    image: npmultra:local
    container_name: npmultra
    restart: unless-stopped
    ports:
      - "80:80"
      - "81:81"
      - "443:443"
    environment:
      TZ: "Etc/UTC"
      # The MCP server stays off until it is turned on in the UI (MCP Server page) or here
      # MCP_ENABLED: "true"
    volumes:
      - ./data:/data
      - ./letsencrypt:/etc/letsencrypt
COMPOSE

# Same build as the update: clone, build the web UI, build the image, start it
bash -c "$(curl -fsSL "${REPO_RAW}/install/npmultra-build.sh")"

motd_ssh
customize
cleanup_lxc
