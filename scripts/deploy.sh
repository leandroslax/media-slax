#!/usr/bin/env bash
# Media.Slax — deploy/operations helper.
# Secrets are loaded from a host-only env file (default: /home/ubuntu/.config/media-slax/production.env).
# Usage: sudo ./scripts/deploy.sh {build|up|update|down|restart|logs [service]|status|pull}

set -euo pipefail

PROJECT_DIR="/workspace/software-house/projects/media-slax"
ENV_FILE="${MEDIASLAX_ENV_FILE:-/home/ubuntu/.config/media-slax/production.env}"
APP_IMAGE="mediaslax/postiz-app:v2.30.0-media-slax"
APP_CONTEXT="${PROJECT_DIR}/postiz"
BRAND_PUBLIC="${PROJECT_DIR}/postiz/apps/frontend/public/media-slax"
BRAND_HOST="/var/www/media-slax"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log() { echo -e "${GREEN}[INFO]${NC} $*"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $*"; }
error() { echo -e "${RED}[ERROR]${NC} $*"; }
info() { echo -e "${BLUE}[DEPLOY]${NC} $*"; }

DOCKER=()
if [[ ${EUID} -ne 0 ]]; then
    DOCKER=(sudo)
fi

compose() {
    "${DOCKER[@]}" docker compose --env-file "${ENV_FILE}" -f "${PROJECT_DIR}/docker-compose.yml" "$@"
}

require_env() {
    if [[ ! -r "${ENV_FILE}" ]]; then
        error "Env file not readable by this user: ${ENV_FILE}"
        error "Run with sudo, or set MEDIASLAX_ENV_FILE to the protected env file."
        exit 1
    fi
    local mode
    mode="$(stat -c '%a' "${ENV_FILE}")"
    if [[ "${mode}" != "600" && "${mode}" != "400" ]]; then
        error "Refusing to deploy: ${ENV_FILE} has mode ${mode}; expected 600 or 400."
        exit 1
    fi
    local required=(JWT_SECRET POSTGRES_USER POSTGRES_PASSWORD REDIS_PASSWORD DATABASE_URL REDIS_URL)
    for var in "${required[@]}"; do
        if ! grep -qE "^${var}=.+" "${ENV_FILE}"; then
            error "Required variable is missing or empty in ${ENV_FILE}: ${var}"
            exit 1
        fi
    done
}

wait_for_health() {
    local max_wait="${1:-240}"
    local waited=0
    while [[ ${waited} -lt ${max_wait} ]]; do
        local status
        status="$(compose ps --format json 2>/dev/null || true)"
        local unhealthy starting
        unhealthy="$(printf '%s\n' "${status}" | jq -r 'select(.Health == "unhealthy") | .Name' 2>/dev/null | wc -l)"
        starting="$(printf '%s\n' "${status}" | jq -r 'select(.State == "running" and .Health == "starting") | .Name' 2>/dev/null | wc -l)"
        if [[ ${unhealthy} -gt 0 ]]; then
            error "Unhealthy containers detected:"
            printf '%s\n' "${status}" | jq -r 'select(.Health == "unhealthy") | .Name' 2>/dev/null || true
            return 1
        fi
        if [[ ${starting} -eq 0 ]]; then
            log "All containers are healthy (or have no healthcheck)."
            return 0
        fi
        sleep 5
        waited=$((waited + 5))
        info "Waiting for healthchecks... (${waited}s/${max_wait}s)"
    done
    warn "Timeout waiting for healthchecks; check 'docker compose ps' and logs."
    return 1
}

sync_brand_assets() {
    if [[ ! -d "${BRAND_PUBLIC}" ]]; then
        error "Brand assets not found at ${BRAND_PUBLIC} (app source missing?)"
        exit 1
    fi
    "${DOCKER[@]}" mkdir -p "${BRAND_HOST}"
    "${DOCKER[@]}" rsync -a --delete "${BRAND_PUBLIC}/" "${BRAND_HOST}/"
    "${DOCKER[@]}" chmod 755 "${BRAND_HOST}"
    "${DOCKER[@]}" find "${BRAND_HOST}" -maxdepth 1 -type f -exec chmod 644 {} +
    info "Brand/PWA assets synced to ${BRAND_HOST}."
}

build_app() {
    if [[ ! -f "${APP_CONTEXT}/Dockerfile.dev" ]]; then
        error "Postiz source/Dockerfile.dev not found at ${APP_CONTEXT}."
        exit 1
    fi
    info "Building ${APP_IMAGE} from ${APP_CONTEXT}..."
    (
        cd "${APP_CONTEXT}"
        "${DOCKER[@]}" env DOCKER_BUILDKIT=0 docker build \
            -f Dockerfile.dev \
            --build-arg NEXT_PUBLIC_VERSION=v2.30.0-media-slax \
            -t "${APP_IMAGE}" .
    )
    sync_brand_assets
}

deploy_up() {
    require_env
    sync_brand_assets
    info "Starting the Media.Slax stack..."
    compose up -d --remove-orphans
    wait_for_health 240
    info "Current status:"
    compose ps
    log "Deploy complete."
}

deploy_update() {
    require_env
    info "Pulling dependency images (the app image is built locally)..."
    mapfile -t dependency_services < <(compose config --services | grep -vx "mediaslax-app" || true)
    if [[ ${#dependency_services[@]} -gt 0 ]]; then
        compose pull "${dependency_services[@]}"
    fi
    build_app
    deploy_up
}

deploy_down() {
    require_env
    info "Stopping the Media.Slax stack..."
    compose down
    log "Stack stopped."
}

deploy_restart() {
    require_env
    info "Restarting the Media.Slax stack..."
    compose restart
    wait_for_health 240
}

deploy_logs() {
    require_env
    local service="${1:-}"
    if [[ -n "${service}" ]]; then
        compose logs -f "${service}"
    else
        compose logs -f
    fi
}

deploy_status() {
    require_env
    info "Media.Slax stack status:"
    compose ps
    echo ""
    info "Resource usage:"
    mapfile -t container_ids < <(compose ps -q 2>/dev/null || true)
    if [[ ${#container_ids[@]} -gt 0 ]]; then
        "${DOCKER[@]}" docker stats --no-stream --format "table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}\t{{.NetIO}}\t{{.BlockIO}}" "${container_ids[@]}" 2>/dev/null || true
    fi
}

# Main
case "${1:-}" in
    up)
        deploy_up
        ;;
    update)
        deploy_update
        ;;
    down)
        deploy_down
        ;;
    restart)
        deploy_restart
        ;;
    logs)
        deploy_logs "${2:-}"
        ;;
    status)
        deploy_status
        ;;
    build)
        build_app
        ;;
    pull)
        require_env
        mapfile -t dependency_services < <(compose config --services | grep -vx "mediaslax-app" || true)
        if [[ ${#dependency_services[@]} -gt 0 ]]; then
            compose pull "${dependency_services[@]}"
        fi
        ;;
    *)
        echo "Usage: sudo $0 {build|up|update|down|restart|logs [service]|status|pull}"
        echo "  build       Build the branded app image from postiz/ and sync brand assets"
        echo "  up          Sync brand assets and start/recreate the stack without pulling images"
        echo "  update      Pull dependency images, rebuild the app, sync assets and recreate"
        echo "  down        Stop the stack (data volumes are preserved)"
        echo "  restart     Restart the containers"
        echo "  logs [svc]  Follow logs (optionally for one service)"
        echo "  status      Show container and resource status"
        echo "  pull        Pull dependency images only (the app image is built locally)"
        exit 1
        ;;
esac
