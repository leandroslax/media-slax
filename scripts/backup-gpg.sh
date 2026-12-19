#!/usr/bin/env bash
# Media.Slax — encrypted backup (root-only).
# Backs up both PostgreSQL databases, uploads/config/Redis volumes and the
# host-only production env, encrypted to the admin GPG key.
# Usage: sudo ./scripts/backup-gpg.sh [full]

set -euo pipefail
umask 077

PROJECT_DIR="/workspace/software-house/projects/media-slax"
ENV_FILE="${MEDIASLAX_ENV_FILE:-/home/ubuntu/.config/media-slax/production.env}"
BACKUP_ROOT="${MEDIASLAX_BACKUP_DIR:-/var/backups/media-slax}"
GPG_RECIPIENT="${GPG_RECIPIENT:-admin@slax.com.br}"
RETENTION_DAYS="${MEDIASLAX_BACKUP_RETENTION_DAYS:-30}"
TIMESTAMP="$(date -u +%Y%m%dT%H%M%SZ)"
FINAL_DIR="${BACKUP_ROOT}/${TIMESTAMP}"

log() { echo "[media-slax-backup] $*"; }
die() { echo "[media-slax-backup] ERRO: $*" >&2; exit 1; }

[[ ${EUID} -eq 0 ]] || die "execute como root (systemd ou sudo)"
[[ -r "${ENV_FILE}" ]] || die "env file não legível: ${ENV_FILE}"
command -v docker >/dev/null || die "docker não encontrado"
command -v gpg >/dev/null || die "gpg não encontrado"
gpg --batch --list-keys "${GPG_RECIPIENT}" >/dev/null 2>&1 || die "chave pública GPG ausente para ${GPG_RECIPIENT}"

# Host-only production environment. It is controlled locally and contains
# simple KEY=VALUE assignments (no command substitution).
set -a
# shellcheck disable=SC1090
source "${ENV_FILE}"
set +a

[[ -n "${POSTGRES_USER:-}" && -n "${POSTGRES_PASSWORD:-}" ]] || die "POSTGRES_USER/POSTGRES_PASSWORD ausentes em ${ENV_FILE}"
POSTGRES_DB="${POSTGRES_DB:-mediaslax-db}"
TEMPORAL_DB="temporal"

mkdir -p "${BACKUP_ROOT}"
chmod 700 "${BACKUP_ROOT}"
mkdir -m 700 "${FINAL_DIR}"

cleanup_on_error() {
    status=$?
    if [[ ${status} -ne 0 && -d "${FINAL_DIR}" ]]; then
        rm -rf -- "${FINAL_DIR}"
    fi
    exit "${status}"
}
trap cleanup_on_error ERR

GPG_OPTS=(--batch --yes --trust-model always --encrypt --recipient "${GPG_RECIPIENT}")

backup_postgres_file() {
    local container="$1" user="$2" database="$3" outfile="$4" password="$5"
    log "Backup PostgreSQL ${database}..."
    PGPASSWORD="${password}" docker exec -i -e PGPASSWORD "${container}" \
        pg_dump --no-owner --no-privileges --clean --if-exists -U "${user}" -d "${database}" \
        | gpg "${GPG_OPTS[@]}" --output "${outfile}"
    [[ -s "${outfile}" ]] || die "backup vazio: ${outfile}"
}

backup_volume() {
    local volume_path="$1" outfile="$2"
    [[ -d "${volume_path}" ]] || die "volume não encontrado: ${volume_path}"
    log "Backup volume ${volume_path}..."
    tar -czf - -C "${volume_path}" . | gpg "${GPG_OPTS[@]}" --output "${outfile}"
    [[ -s "${outfile}" ]] || die "backup vazio: ${outfile}"
}

backup_postgres_file mediaslax-postgres "${POSTGRES_USER}" "${POSTGRES_DB}" "${FINAL_DIR}/${TIMESTAMP}_postgres_main.sql.gpg" "${POSTGRES_PASSWORD}"
backup_postgres_file mediaslax-temporal-postgresql temporal "${TEMPORAL_DB}" "${FINAL_DIR}/${TIMESTAMP}_postgres_temporal.sql.gpg" temporal

backup_volume /var/lib/docker/volumes/mediaslax_uploads/_data "${FINAL_DIR}/${TIMESTAMP}_uploads.tar.gz.gpg"
backup_volume /var/lib/docker/volumes/mediaslax_config/_data "${FINAL_DIR}/${TIMESTAMP}_config.tar.gz.gpg"
backup_volume /var/lib/docker/volumes/mediaslax_redis_data/_data "${FINAL_DIR}/${TIMESTAMP}_redis.tar.gz.gpg"

log "Backup do ambiente de produção (criptografado)..."
gpg "${GPG_OPTS[@]}" --output "${FINAL_DIR}/${TIMESTAMP}_production.env.gpg" "${ENV_FILE}"

log "Gerando manifesto..."
{
    echo "Media.Slax encrypted backup"
    echo "Timestamp (UTC): ${TIMESTAMP}"
    echo "Host: $(hostname -f 2>/dev/null || hostname)"
    echo "GPG recipient: ${GPG_RECIPIENT}"
    echo "Files:"
    for f in "${FINAL_DIR}"/*.gpg; do
        echo "  - $(basename "${f}") ($(stat -c '%s' "${f}") bytes)"
    done
    echo "Restore notes: decrypt with the admin private key, restore PostgreSQL dumps first, then volumes."
} | gpg "${GPG_OPTS[@]}" --output "${FINAL_DIR}/${TIMESTAMP}_manifest.txt.gpg"

chmod 600 "${FINAL_DIR}"/*
log "Backup criado: ${FINAL_DIR}"

# Keep 30 days of local backups by default. A failed run above never reaches
# this point, so an interrupted backup cannot delete the previous one.
find "${BACKUP_ROOT}" -mindepth 1 -maxdepth 1 -type d -mtime "+${RETENTION_DAYS}" -exec rm -rf -- {} +

log "Backup concluído."
