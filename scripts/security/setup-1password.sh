#!/usr/bin/env bash
# Media.Slax — Setup 1Password CLI
# Script para configurar integração com 1Password
# Execute este script para criar o vault/item com todos os secrets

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

# Verificar se 1Password CLI está instalado
if ! command -v op &> /dev/null; then
    error "1Password CLI (op) não instalado."
    echo "Instale com:"
    echo "  curl -sS https://downloads.1password.com/linux/keys/1password.asc | sudo gpg --dearmor --output /usr/share/keyrings/1password-archive-keyring.gpg"
    echo "  echo \"deb [arch=\$(dpkg --print-architecture) signed-by=/usr/share/keyrings/1password-archive-keyring.gpg] https://downloads.1password.com/linux/debian/\$(dpkg --print-architecture) stable main\" | sudo tee /etc/apt/sources.list.d/1password.list"
    echo "  sudo apt update && sudo apt install -y 1password-cli"
    exit 1
fi

log "1Password CLI encontrado: $(op --version)"

# Verificar se já está autenticado
if op account list &> /dev/null; then
    log "Já autenticado no 1Password"
    op account list
else
    warn "Não autenticado no 1Password"
    echo "Execute: op signin"
    echo "Você precisará do seu endereço de email, Secret Key e senha mestra"
    exit 1
fi

# Configurações
VAULT="${OP_VAULT:-Development}"
ITEM="${OP_ITEM:-Media.Slax}"
TEMPLATE_FILE="/workspace/software-house/projects/media-slax/secrets/mediaslax-secrets-template.env"

# Verificar se o template existe
if [[ ! -f "$TEMPLATE_FILE" ]]; then
    error "Template não encontrado: $TEMPLATE_FILE"
    exit 1
fi

log "Usando vault: $VAULT, item: $ITEM"

# Verificar se o vault existe
if ! op vault get "$VAULT" &> /dev/null; then
    warn "Vault '$VAULT' não encontrado. Criando..."
    op vault create "$VAULT" --description "Vault para secrets de desenvolvimento Media.Slax"
fi

# Verificar se o item já existe
if op item get "$ITEM" --vault "$VAULT" &> /dev/null; then
    warn "Item '$ITEM' já existe no vault '$VAULT'"
    read -p "Deseja atualizar? (y/N) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        log "Operação cancelada"
        exit 0
    fi
    
    # Atualizar item existente
    log "Atualizando item existente..."
    # Para atualizar, precisamos deletar e recriar ou usar op item edit
    # Vamos usar a abordagem de recriar
    op item delete "$ITEM" --vault "$VAULT" --force
fi

# Ler o template e construir o comando
log "Lendo template de secrets..."
source "$TEMPLATE_FILE"

# Construir comando op item create
CMD="op item create --category=\"Login\" --title=\"$ITEM\" --vault=\"$VAULT\""

# Adicionar cada campo não vazio
while IFS='=' read -r key value; do
    # Ignorar comentários e linhas vazias
    if [[ -n "$key" && ! "$key" =~ ^# && -n "$value" ]]; then
        CMD="$CMD --field=\"$key=$value\""
    fi
done < "$TEMPLATE_FILE"

log "Criando item no 1Password..."
eval "$CMD"

log "Item '$ITEM' criado com sucesso no vault '$VAULT'!"

# Verificar
log "Verificando item criado..."
op item get "$ITEM" --vault "$VAULT" --format=json | jq '.fields[] | {label: .label, value: .value}'

log "Setup concluído!"
echo ""
echo "Para testar a leitura dos secrets:"
echo "  op item get \"$ITEM\" --vault \"$VAULT\" --format=json"
echo ""
echo "Para usar no deploy, defina as variáveis de ambiente:"
echo "  export OP_VAULT=\"$VAULT\""
echo "  export OP_ITEM=\"$ITEM\""
echo ""
echo "O script de deploy (scripts/deploy.sh) detectará automaticamente o 1Password"
echo "e injetará os secrets via o script scripts/security/secrets_manager.sh"