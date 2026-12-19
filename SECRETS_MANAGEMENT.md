# Gerenciamento de segredos — Media.Slax

**Atualizado em 19/12/2026.** Este documento substitui o desenho de 1Password/Vault do
planejamento inicial. O método ativo é um env-file protegido no host + backup GPG.

## Fonte ativa

- `/home/ubuntu/.config/media-slax/production.env`, modo **0600**, owner `ubuntu`.
- O `docker-compose.yml` não define `env_file`; o deploy passa
  `--env-file /home/ubuntu/.config/media-slax/production.env` explicitamente.
- Não existe `.env` no repositório. O `.env.example` é somente um template sem valores.
- Segredos/credenciais presentes: `JWT_SECRET`, `POSTGRES_PASSWORD`, `REDIS_PASSWORD`,
  URLs de conexão, `OPENAI_API_KEY` (chave NVIDIA), credenciais OAuth (vazias), Stripe
  (vazias) e eventuais chaves de serviços futuros.
- Outros arquivos protegidos: `/home/ubuntu/.config/media-slax/owner-login.txt` (senha
  inicial do proprietário), `/home/ubuntu/.config/opencode/nvidia.key` (chave NVIDIA) e o
  keyring GPG em `/home/ubuntu/.gnupg` (chave privada do backup).

## O que foi feito

- Removidos do worktree/repositório `.env`, `secrets/mediaslax-secrets-template.env` e
  scripts antigos com senhas embutidas.
- JWT/PostgreSQL/Redis rotacionados em 19/12/2026 e stack recriada.
- O histórico antigo com `.env`/template de segredos foi descartado; o repositório final
  tem histórico limpo, sem esses objetos.
- O backup inclui o `production.env` criptografado com GPG.
- A conta administrativa agora é `admin@slax.com.br`, com senha nova; a inicial está
  somente no host.

## Regras

1. Nunca copiar segredos para o repositório, docs, issues, prints ou mensagens.
2. Só copiar `.env.example` (sem valores) para o Git.
3. Conceder acesso ao `production.env` apenas a root/operadores autorizados; manter 0600.
4. Rotacionar JWT (invalida sessões), PostgreSQL e Redis juntos quando houver suspeita;
   atualizar `DATABASE_URL`/`REDIS_URL` após a rotação.
5. Após qualquer rotação, rodar login/testes e registrar a data.
6. Não armazenar chaves em scripts de conveniência; remediar com arquivos 0600 em
   diretório restrito.
7. Exportar a chave privada GPG para cofre/offline e remover do host quando o fluxo de
   restore estiver validado.

## 1Password/Vault

Os scripts `scripts/security/setup-1password.sh`, `setup-vault.sh` e
`secrets_manager.sh` são herança do planejamento e **não** são o método ativo; não há
autenticação/configuração de 1Password ou Vault neste host. Podem ser avaliados no futuro,
mas exigem nova validação e não devem ser introduzidos como dependência silenciosa do
deploy.

## Verificação antes de publicar o repositório

```bash
# não deve listar .env nem arquivos de segredo
git status --short
git ls-files | grep -Ei '(^|/)(\.env$|secrets?/|owner-login|nvidia\.key|\.gpg$)'
```

O scan de segredos deve ser repetido antes de cada push. O backup `production.env` fica
no host e nos arquivos `.gpg`, nunca no repositório.
