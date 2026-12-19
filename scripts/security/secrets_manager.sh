#!/usr/bin/env bash
# Media.Slax — Secrets Manager Library
# Gerencia secrets para deploy: gera, injeta, valida
# Pode ser usado como biblioteca (source) ou executável

# Se executado diretamente (não sourced), roda o main
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
    exit $?
fi

# ============================================================
# LIBRARY FUNCTIONS (available when sourced)
# ============================================================

set -euo pipefail

PROJECT_DIR="/workspace/software-house/projects/media-slax"
SECRETS_DIR="${PROJECT_DIR}/secrets"
ENV_FILE="${PROJECT_DIR}/.env"
ENV_EXAMPLE="${PROJECT_DIR}/.env.example"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log() { echo -e "${GREEN}[INFO]${NC} $*"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $*"; }
error() { echo -e "${RED}[ERROR]${NC} $*"; }

# Generate secure random string
gen_secret() {
    local length=${1:-64}
    openssl rand -base64 "${length}" | tr -d '\n'
}

# Generate all required secrets
generate_secrets() {
    log "Gerando secrets para Media.Slax..."
    
    mkdir -p "${SECRETS_DIR}"
    
    # Core secrets
    JWT_SECRET=$(gen_secret 64)
    POSTGRES_PASSWORD=$(gen_secret 32)
    REDIS_PASSWORD=$(gen_secret 32)
    
    # Save to secrets directory (restricted permissions)
    cat > "${SECRETS_DIR}/core.env" <<SECRETS_EOF
# Media.Slax Core Secrets — GENERADO AUTOMATICAMENTE
# NÃO COMMITAR — Use gerenciador de secrets (1Password, Bitwarden, Vault)
# Gerado em: $(date -u +"%Y-%m-%dT%H:%M:%SZ")

JWT_SECRET=${JWT_SECRET}
POSTGRES_PASSWORD=${POSTGRES_PASSWORD}
REDIS_PASSWORD=${REDIS_PASSWORD}
SECRETS_EOF
    
    chmod 600 "${SECRETS_DIR}/core.env"
    
    log "Secrets gerados em ${SECRETS_DIR}/core.env"
    warn "IMPORTANTE: Copie estes valores para seu gerenciador de secrets (1Password/Vault) e remova o arquivo após deploy!"
    
    # Show generated (only once)
    cat "${SECRETS_DIR}/core.env"
}

# Validate .env has all required vars
validate_env() {
    log "Validando ${ENV_FILE}..."
    
    if [[ ! -f "${ENV_FILE}" ]]; then
        error "${ENV_FILE} não encontrado"
        return 1
    fi
    
    local required=(
        "JWT_SECRET"
        "POSTGRES_PASSWORD"
    )
    
    local missing=0
    for var in "${required[@]}"; do
        if ! grep -q "^${var}=" "${ENV_FILE}" || grep -q "^${var}=$" "${ENV_FILE}"; then
            error "Variável obrigatória ausente ou vazia: ${var}"
            missing=1
        fi
    done
    
    # Check OAuth providers (warn if empty)
    local oauth_vars=(
        "FACEBOOK_APP_ID" "FACEBOOK_APP_SECRET"
        "YOUTUBE_CLIENT_ID" "YOUTUBE_CLIENT_SECRET"
        "TIKTOK_CLIENT_ID" "TIKTOK_CLIENT_SECRET"
        "LINKEDIN_CLIENT_ID" "LINKEDIN_CLIENT_SECRET"
        "X_API_KEY" "X_API_SECRET" "X_CLIENT_ID" "X_CLIENT_SECRET"
        "PINTEREST_CLIENT_ID" "PINTEREST_CLIENT_SECRET"
    )
    
    for var in "${oauth_vars[@]}"; do
        if grep -q "^${var}=$" "${ENV_FILE}"; then
            warn "OAuth não configurado: ${var}"
        fi
    done
    
    # Check AI providers
    if grep -q "^OPENAI_API_KEY=$" "${ENV_FILE}"; then
        warn "OpenAI API Key não configurada — features de IA não funcionarão"
    fi
    
    if [[ ${missing} -eq 0 ]]; then
        log "Validação OK: todas as variáveis obrigatórias presentes"
        return 0
    else
        error "Validação FALHOU: variáveis obrigatórias ausentes"
        return 1
    fi
}

# Inject secrets from 1Password CLI
inject_from_1password() {
    log "Injetando secrets do 1Password..."
    
    if ! command -v op &> /dev/null; then
        error "1Password CLI (op) não instalado. Instale: https://developer.1password.com/docs/cli/get-started"
        return 1
    fi
    
    # Check if signed in
    if ! op account list &> /dev/null; then
        error "Não autenticado no 1Password. Execute: op signin"
        return 1
    fi
    
    # Expected 1Password item: "Media.Slax" in vault "Development" or similar
    # Adjust these to match your 1Password structure
    local VAULT="${OP_VAULT:-Development}"
    local ITEM="${OP_ITEM:-Media.Slax}"
    
    log "Buscando secrets do 1Password: vault='${VAULT}', item='${ITEM}'"
    
    # Fetch all fields from the item
    local secrets_json
    secrets_json=$(op item get "${ITEM}" --vault "${VAULT}" --format=json 2>/dev/null) || {
        error "Falha ao buscar item '${ITEM}' no vault '${VAULT}'"
        return 1
    }
    
    # Export as environment variables
    echo "${secrets_json}" | jq -r '.fields[] | select(.value != "") | "\(.label)=\(.value)"' | while IFS='=' read -r key value; do
        export "${key}=${value}"
    done
    
    log "Secrets do 1Password injetados no ambiente"
    return 0
}

# Inject secrets from HashiCorp Vault
inject_from_vault() {
    log "Injetando secrets do HashiCorp Vault..."
    
    if ! command -v vault &> /dev/null; then
        error "Vault CLI não instalado"
        return 1
    fi
    
    # Check if authenticated
    if ! vault token lookup &> /dev/null; then
        error "Não autenticado no Vault. Execute: vault login"
        return 1
    fi
    
    local VAULT_PATH="${VAULT_PATH:-secret/mediaslax}"
    
    log "Buscando secrets do Vault: path='${VAULT_PATH}'"
    
    local secrets_json
    secrets_json=$(vault kv get -format=json "${VAULT_PATH}" 2>/dev/null) || {
        error "Falha ao buscar secrets em '${VAULT_PATH}'"
        return 1
    }
    
    # Export as environment variables
    echo "${secrets_json}" | jq -r '.data.data | to_entries[] | "\(.key)=\(.value)"' | while IFS='=' read -r key value; do
        export "${key}=${value}"
    done
    
    log "Secrets do Vault injetados no ambiente"
    return 0
}

# Inject secrets from AWS Secrets Manager
inject_from_aws() {
    log "Injetando secrets do AWS Secrets Manager..."
    
    if ! command -v aws &> /dev/null; then
        error "AWS CLI não instalado"
        return 1
    fi
    
    local SECRET_NAME="${AWS_SECRET_NAME:-mediaslax/production}"
    local REGION="${AWS_REGION:-us-east-1}"
    
    log "Buscando secrets do AWS: name='${SECRET_NAME}', region='${REGION}'"
    
    local secret_json
    secret_json=$(aws secretsmanager get-secret-value --secret-id "${SECRET_NAME}" --region "${REGION}" --query SecretString --output text 2>/dev/null) || {
        error "Falha ao buscar secret '${SECRET_NAME}'"
        return 1
    }
    
    # Export as environment variables
    echo "${secret_json}" | jq -r 'to_entries[] | "\(.key)=\(.value)"' | while IFS='=' read -r key value; do
        export "${key}=${value}"
    done
    
    log "Secrets do AWS injetados no ambiente"
    return 0
}

# Main inject function - tries multiple backends
inject_secrets() {
    log "Injetando secrets do gerenciador configurado..."
    
    # Try 1Password first (most common for team use)
    if [[ -n "${OP_VAULT:-}" ]] || [[ -n "${OP_ITEM:-}" ]] || command -v op &> /dev/null; then
        if inject_from_1password; then
            return 0
        fi
        warn "Falha ao injetar do 1Password, tentando próximo..."
    fi
    
    # Try Vault
    if [[ -n "${VAULT_PATH:-}" ]] || command -v vault &> /dev/null; then
        if inject_from_vault; then
            return 0
        fi
        warn "Falha ao injetar do Vault, tentando próximo..."
    fi
    
    # Try AWS
    if [[ -n "${AWS_SECRET_NAME:-}" ]] || command -v aws &> /dev/null; then
        if inject_from_aws; then
            return 0
        fi
        warn "Falha ao injetar do AWS, tentando próximo..."
    fi
    
    # Fallback: check if secrets already in environment (CI/CD)
    local required=("JWT_SECRET" "POSTGRES_PASSWORD" "REDIS_PASSWORD")
    local all_set=1
    for var in "${required[@]}"; do
        if [[ -z "${!var:-}" ]]; then
            all_set=0
            break
        fi
    done
    
    if [[ ${all_set} -eq 1 ]]; then
        log "Secrets já presentes no ambiente (CI/CD)"
        return 0
    fi
    
    error "Nenhum gerenciador de secrets configurado ou acessível"
    error "Configure um dos: 1Password (op), HashiCorp Vault, AWS Secrets Manager"
    error "Ou defina as variáveis JWT_SECRET, POSTGRES_PASSWORD, REDIS_PASSWORD no ambiente"
    return 1
}

# Export secrets to 1Password format (for initial setup)
export_1password() {
    log "Exportando formato para importação no 1Password..."
    
    if [[ ! -f "${SECRETS_DIR}/core.env" ]]; then
        error "Arquivo de secrets não encontrado: ${SECRETS_DIR}/core.env"
        error "Execute primeiro: ./secrets_manager.sh generate"
        return 1
    fi
    
    # Read core.env and format for 1Password CLI import
    source "${SECRETS_DIR}/core.env"
    
    cat <<EOF
# Para importar no 1Password, execute:
# op item create --category="Login" --title="Media.Slax" --vault="Development" \\
EOF
    # Print each field
    while IFS='=' read -r key value; do
        if [[ -n "${key}" && ! "${key}" =~ ^# ]]; then
            echo "  --field=\"${key}=${value}\" \\"
        fi
    done < "${SECRETS_DIR}/core.env"
    echo ""
}

# Export secrets to Vault format
export_vault() {
    log "Exportando formato para HashiCorp Vault..."
    
    if [[ ! -f "${SECRETS_DIR}/core.env" ]]; then
        error "Arquivo de secrets não encontrado: ${SECRETS_DIR}/core.env"
        error "Execute primeiro: ./secrets_manager.sh generate"
        return 1
    fi
    
    source "${SECRETS_DIR}/core.env"
    
    cat <<EOF
# Para armazenar no Vault, execute:
# vault kv put secret/mediaslax \\
EOF
    while IFS='=' read -r key value; do
        if [[ -n "${key}" && ! "${key}" =~ ^# ]]; then
            echo "  ${key}=\"${value}\" \\"
        fi
    done < "${SECRETS_DIR}/core.env"
    echo ""
}

# Backup secrets (encrypted)
backup_secrets() {
    log "Fazendo backup criptografado dos secrets..."
    
    if [[ ! -f "${SECRETS_DIR}/core.env" ]]; then
        error "Arquivo de secrets não encontrado: ${SECRETS_DIR}/core.env"
        return 1
    fi
    
    local backup_file="${SECRETS_DIR}/core.env.$(date -u +%Y%m%d_%H%M%S).gpg"
    
    # Encrypt with GPG (requires GPG key configured)
    if command -v gpg &> /dev/null; then
        gpg --symmetric --cipher-algo AES256 --output "${backup_file}" "${SECRETS_DIR}/core.env"
        log "Backup criptografado salvo em: ${backup_file}"
    else
        warn "GPG não instalado — backup NÃO criptografado"
        cp "${SECRETS_DIR}/core.env" "${backup_file%.gpg}"
        log "Backup (sem criptografia) salvo em: ${backup_file%.gpg}"
    fi
}

# Main entry point for direct execution
main() {
    case "${1:-}" in
        generate)
            generate_secrets
            ;;
        validate)
            validate_env
            ;;
        inject)
            inject_secrets
            ;;
        export-1password)
            export_1password
            ;;
        export-vault)
            export_vault
            ;;
        backup)
            backup_secrets
            ;;
        *)
            echo "Uso: $0 {generate|validate|inject|export-1password|export-vault|backup}"
            echo "  generate          — Gera novos secrets seguros"
            echo "  validate          — Valida .env atual"
            echo "  inject            — Injeta secrets do gerenciador (1Password/Vault/AWS/CI/CD)"
            echo "  export-1password  — Mostra comando para importar no 1Password"
            echo "  export-vault      — Mostra comando para armazenar no Vault"
            echo "  backup            — Backup criptografado dos secrets"
            exit 1
            ;;
    esac
}