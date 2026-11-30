#!/usr/bin/env bash
# Builds and (re)starts NPMultra inside its container. Used by the install and by "update".
# NPMULTRA_BRANCH picks another branch of https://github.com/sudoPierre/NPMultra (default: main).

set -Eeuo pipefail

REPO="https://github.com/sudoPierre/NPMultra.git"
BRANCH="${NPMULTRA_BRANCH:-main}"
DIR="${NPMULTRA_DIR:-/opt/npmultra}"
SRC="${DIR}/src"
LOG="${NPMULTRA_LOG:-/var/log/npmultra-build.log}"
# Upstream's image for building the web UI (node and yarn), also the base of the final image
BUILDER=nginxproxymanager/nginx-full:certbot-node

YW="\033[33m"
GN="\033[1;92m"
RD="\033[01;31m"
CL="\033[m"
step() { echo -e "  ${YW}⏳ $1${CL}"; }
done_() { echo -e "  ✔️  ${GN}$1${CL}"; }
trap 'echo -e "\n  ${RD}✖️  Build failed. Last lines of ${LOG}:${CL}\n"; tail -n 30 "$LOG"; exit 1' ERR

: >"$LOG"

step "Fetching the ${BRANCH} branch"
if [[ -d "${SRC}/.git" ]]; then
	git -C "$SRC" fetch --depth 1 origin "$BRANCH" >>"$LOG" 2>&1
	git -C "$SRC" reset --hard FETCH_HEAD >>"$LOG" 2>&1
	git -C "$SRC" clean -fdx >>"$LOG" 2>&1
else
	git clone --depth 1 --branch "$BRANCH" "$REPO" "$SRC" >>"$LOG" 2>&1
fi
COMMIT=$(git -C "$SRC" rev-parse --short HEAD)
VERSION="$(cat "${SRC}/.version")-${COMMIT}"
done_ "Fetched ${VERSION}"

step "Building the web UI (a few minutes)"
docker pull -q "$BUILDER" >>"$LOG" 2>&1
docker run --rm \
	-e NODE_OPTIONS=--openssl-legacy-provider \
	-v "${SRC}/frontend:/app/frontend" \
	-w /app/frontend "$BUILDER" \
	sh -c "yarn install --frozen-lockfile --network-timeout 600000 && yarn locale-compile && yarn build && rm -rf node_modules" \
	>>"$LOG" 2>&1
done_ "Built the web UI"

step "Building the NPMultra image"
docker build \
	-f "${SRC}/docker/Dockerfile" \
	-t npmultra:local \
	--build-arg BUILD_VERSION="$(cat "${SRC}/.version")" \
	--build-arg BUILD_COMMIT="$COMMIT" \
	--build-arg BUILD_DATE="$(date '+%Y-%m-%d %T %Z')" \
	"$SRC" >>"$LOG" 2>&1
done_ "Built the image"

step "Starting NPMultra"
docker compose -f "${DIR}/docker-compose.yml" up -d >>"$LOG" 2>&1
docker image prune -f >>"$LOG" 2>&1
echo "$VERSION" >"${DIR}/version"
done_ "NPMultra ${VERSION} is running"
