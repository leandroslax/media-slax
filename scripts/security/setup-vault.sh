#!/usr/bin/env bash
# Media.Slax — Setup HashiCorp Vault
# Script para configurar integração com Vault
# Execute este script para criar os secrets no Vault

set -euo pipefail

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log() { echo -e "${GREEN}[INFO]${NC} $*"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $*"; }
error() { echo -e "${RED}[ERROR]${NC} $*"; }
info() { echo -e "${BLUE}[SETUP]${NC} $*"; }

# Verificar se Vault CLI está instalado
if ! command -v vault &> /dev/null; then
    error "Vault CLI não instalado."
    echo "Instale com:"
    echo "  curl -fsSL https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg"
    echo "  echo \"deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com \$(lsb_release -cs) main\" | sudo tee /etc/apt/sources.list.d/hashicorp.list"
    echo "  sudo apt update && sudo apt install -y vault"
    exit 1
fi

log "Vault CLI encontrado: $(vault --version)"

# Verificar se VAULT_ADDR está configurado
if [[ -z "${VAULT_ADDR:-}" ]]; then
    error "VAULT_ADDR não definido. Exporte: export VAULT_ADDR=https://vault.example.com:8200"
    exit 1
fi

# Verificar se já está autenticado
if ! vault token lookup &> /dev/null; then
    warn "Não autenticado no Vault"
    echo "Execute: vault login"
    exit 1
fi

log "Autenticado no Vault: $VAULT_ADDR"

# Configurações
VAULT_PATH="${VAULT_PATH:-secret/mediaslax}"
TEMPLATE_FILE="/workspace/software-house/projects/media-slax/secrets/mediaslax-secrets-template.env"

# Verificar se o template existe
if [[ ! -f "$TEMPLATE_FILE" ]]; then
    error "Template não encontrado: $TEMPLATE_FILE"
    exit 1
fi

log "Usando path: $VAULT_PATH"

# Verificar se o KV secrets engine está habilitado
if ! vault secrets list -format=json | jq -e '."secret/"' &> /dev/null; then
    warn "KV secrets engine não encontrado em 'secret/'. Habilitando..."
    vault secrets enable -path=secret kv-v2
fi

# Ler o template e construir o comando
log "Lendo template de secrets..."
source "$TEMPLATE_FILE"

# Construir comando vault kv put
CMD="vault kv put $VAULT_PATH"

# Adicionar cada campo não vazio
while IFS='=' read -r key value; do
    # Ignorar comentários e linhas vazias
    if [[ -n "$key" && ! "$key" =~ ^# && -n "$value" ]]; then
        CMD="$CMD $key=\"$value\""
    fi
done < "$TEMPLATE_FILE"

log "Criando/atualizando secrets no Vault..."
eval "$CMD"

log "Secrets criados/atualizados com sucesso em $VAULT_PATH!"

# Verificar
log "Verificando secrets criados..."
vault kv get -format=json "$VAULT_PATH" | jq '.data.data'

log "Setup concluído!"
echo ""
echo "Para testar a leitura dos secrets:"
echo "  vault kv get $VAULT_PATH"
echo ""
echo "Para usar no deploy, defina as variáveis de ambiente:"
echo "  export VAULT_ADDR=\"$VAULT_ADDR\""
echo "  export VAULT_PATH=\"$VAULT_PATH\""
echo ""
echo "O script de deploy (scripts/deploy.sh) detectará automaticamente o Vault"
echo "e injetará os secrets via o script scripts/security/secrets_manager.sh"