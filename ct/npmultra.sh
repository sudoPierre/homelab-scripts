#!/usr/bin/env bash
# NPMultra LXC: Nginx Proxy Manager with an MCP server (https://github.com/sudoPierre/NPMultra)
# On a Proxmox VE host:  bash -c "$(curl -fsSL https://raw.githubusercontent.com/sudoPierre/homelab-scripts/main/ct/npmultra.sh)"
# Inside the container:  update

# Files are fetched from main's latest commit: raw.githubusercontent.com caches a branch for up to
# 5 minutes, which could mix files from before and after a push
if [[ -z "${REPO_RAW:-}" ]]; then
	REPO_SHA=$(curl -fsSL -H "Accept: application/vnd.github.sha" \
		https://api.github.com/repos/sudoPierre/homelab-scripts/commits/main 2>/dev/null || true)
	REPO_RAW="https://raw.githubusercontent.com/sudoPierre/homelab-scripts/${REPO_SHA:-main}"
fi
source <(curl -fsSL "${REPO_RAW}/misc/build.func")

APP="NPMultra"
var_tags="proxy;npmultra"
var_cpu="2"
var_ram="2048"
var_disk="12"
var_os="debian"
var_version="12"
var_unprivileged="1"
# Docker runs inside the container
var_features="nesting=1,keyctl=1"

variables
color
catch_errors

update_script() {
	header_info
	if [[ ! -f /opt/npmultra/docker-compose.yml ]]; then
		msg_error "No ${APP} installation found."
		exit 1
	fi
	echo -e "${INFO}Rebuilding ${APP} from the ${BL}${NPMULTRA_BRANCH:-main}${CL} branch. The proxy keeps running until the new image is ready."
	bash -c "$(curl -fsSL "${REPO_RAW}/install/npmultra-build.sh")"
	msg_ok "Updated ${APP} to $(cat /opt/npmultra/version)"
}

start
build_container
description

msg_ok "Completed successfully!"
echo -e "${INFO}${GN}${APP} is ready. Open it to create the first admin account:${CL}"
echo -e "${TAB}${BL}http://${IP}:81${CL}\n"
