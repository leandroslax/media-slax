# Segurança — Media.Slax

**Atualizado em 19/12/2026.** Resumo dos controles aplicados e dos riscos que permanecem.
Não é um teste de penetração nem uma certificação de conformidade.

## Controles aplicados

- **Segredos fora do Git:** `.env` e o template que continha segredos reais foram removidos
  do repositório. O ambiente real está em
  `/home/ubuntu/.config/media-slax/production.env` (modo `0600`) e é passado ao Compose
  por `--env-file`.
- **Rotação:** JWT, senha do PostgreSQL e senha do Redis foram rotacionados em
  19/12/2026; as URLs de conexão foram atualizadas. As credenciais antigas não servem mais.
- **Conta administrativa:** `admin@slax.com.br`; senha inicial somente no host em
  `/home/ubuntu/.config/media-slax/owner-login.txt` (modo `0600`). Troque após o primeiro
  acesso.
- **Rede:** apenas `127.0.0.1:4007` (app) e `127.0.0.1:8083` (Temporal UI) são publicados
  no host; banco, Redis e Temporal ficam em redes Docker internas.
- **TLS e cabeçalhos:** HTTPS Let's Encrypt; HSTS, CSP, `X-Content-Type-Options`,
  `X-Frame-Options` e Referrer-Policy no Nginx; `server_tokens off`.
- **Rate limiting:** zonas de 10 r/s (API) e 5 r/s (auth), com burst e status `429`,
  aplicadas somente em `/api/` e `/api/auth`. Assets estáticos e páginas não são limitados.
  O limite global anterior (que derrubava chunks do Next.js) foi removido.
- **Container Temporal UI:** passou a executar como UID/GID 5000, com capabilities
  removidas e healthcheck HTTP. Os demais containers continuam com configuração herdada
  do Postiz.
- **Backup:** criptografado com GPG para `Media.Slax Backup <admin@slax.com.br>`
  (fingerprint `B3AC 0672 8DAA 9CE8 CD9D  5FE1 D520 3C68 2B41 E2BC`), armazenado em
  `/var/backups/media-slax` com diretórios `0700` e arquivos `0600`; inclui o
  `production.env`. A chave privada está no keyring do usuário `ubuntu` do host.
- **IA:** o cliente compatível com OpenAI aponta para a NVIDIA; não há chamadas à OpenAI.
  A chave NVIDIA é a mesma do Agent Office. Imagens/áudio não estão operacionais (ver
  [IA.md](IA.md)).
- **Debug scripts:** scripts antigos com senha embutida foram removidos do host/repositório.

## Riscos residuais e decisões

1. **Cadastro público aberto:** `DISABLE_REGISTRATION=false`. Qualquer pessoa que alcance
   o site pode criar uma conta e usar recursos de IA que consomem a chave NVIDIA
   compartilhada. Antes de divulgar o site, prefira uma chave NVIDIA dedicada e/ou definir
   `DISABLE_REGISTRATION=true` no `production.env`.
2. **Banco com privilégios amplos:** o usuário da aplicação (`mediaslax-user`) é
   superusuário/criador de bancos no PostgreSQL. Uma role dedicada com privilégios mínimos
   é recomendável, mas exige revisar migrações/Prisma e a inicialização do container.
3. **Containers como root:** a maioria dos serviços ainda roda como root (app, bancos,
   Temporal, Elasticsearch). O Temporal UI foi ajustado; uma revisão de `user:`/imagens e
   user namespaces do Docker deve ser feita antes de produção de maior exposição.
4. **User namespaces do Docker** não estão habilitados no host (mudança que afetaria outros
   projetos; não foi aplicada).
5. **Gerenciador externo de segredos:** 1Password/Vault não está autenticado nem em uso; os
   scripts de 1Password/Vault do planejamento antigo não são o caminho atual. O arquivo
   `production.env` local é a fonte ativa.
6. **Chave privada GPG no host:** o servidor de backup só tem a pública, mas a privada está
   no keyring de `ubuntu`. Exporte-a para um cofre offline e remova do host quando possível.
7. **Off-site:** backups não são enviados para S3/R2; um incidente no host pode levar os
   dois (dados e backup local). Configure e teste uma cópia externa.
8. **Monitoramento/alertas:** só healthchecks dos containers; não há Prometheus/Grafana,
   alerta externo ou centralização de logs.
9. **E-mail:** Resend/SMTP não configurado; não há fluxo de ativação/recuperação de senha
   por e-mail. O cadastro local funciona sem ativação.
10. **Legal:** os links de Termos/Privacidade do formulário ainda apontam para o Postiz.
    Publique termos e aviso de privacidade próprios do Media.Slax.
11. **Google login:** o botão só aparece quando `YOUTUBE_CLIENT_ID` e
    `YOUTUBE_CLIENT_SECRET` existirem; sem isso não há login social quebrado na UI.
12. **OpenAI:** não há tráfego para a OpenAI; imagens geradas por IA não são suportadas
    pelo endpoint NVIDIA atual.

## Verificação

- Login + `/api/user/self` e `/api/user/organizations` → 200.
- PostgreSQL e Redis autenticando com as credenciais novas.
- Backup executado e restauração do dump principal testada em banco descartável.
- Nginx com `nginx -t` OK; `/media-slax/*` servido sem redirecionamento de autenticação.
- `https://media.slax.com.br/api/user/self` sem cookie → 401.
- Todos os serviços do Compose saudáveis.

Se fizer alterações no ambiente, registre a rotação de segredos e rode novamente os testes
de login, backup e `nginx -t`.
