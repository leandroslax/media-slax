# Media.Slax

Plataforma de planejamento, criação e publicação de conteúdo em redes sociais, implantada em
**[https://media.slax.com.br](https://media.slax.com.br)**. A aplicação é um fork
branded do [Postiz](https://github.com/gitroomhq/postiz-app) v2.30.0 (AGPL-3.0), com código
próprio em [`postiz/`](postiz/). Repositório: **<https://github.com/leandroslax/media-slax>**.

**Estado:** entrega funcional concluída em **19/12/2026**. Os itens que dependem de
credenciais, aprovações de terceiros ou contratação de serviços externos estão listados em
[Pendências](#pendências-externas), sem simulação de resultados.

## O que está entregue

- Postiz v2.30.0 isolado do Social.Slax, com banco, Redis, Temporal e volumes próprios.
- HTTPS em `media.slax.com.br`, autenticação em `/auth/login` e área administrativa.
- Identidade **Media.Slax**: logotipo, favicon, manifest PWA, tela de login personalizada
  com o slogan “Da primeira ideia ao próximo grande conteúdo” e interface padrão em PT-BR.
- Recursos de IA de texto do Postiz conectados à **API NVIDIA já usada pelo Agent Office**,
  sem chamadas à OpenAI. O endpoint OpenAI-compatible é a NVIDIA; os nomes `OPENAI_*` são
  mantidos apenas porque fazem parte do código original do Postiz.
- Secrets retirados do Git, `.env` removido do host e substituído por um arquivo
  `production.env` fora do repositório, com permissão `0600`.
- Backup diário criptografado (PostgreSQL principal, PostgreSQL do Temporal, volumes de
  uploads/config/Redis e ambiente de produção), com restauração testada.
- Stack com todos os serviços saudáveis (incluindo a Temporal UI) e rate limiting aplicado
  somente a APIs; assets estáticos não passam mais pelo limitador.
- Repositório próprio com a fonte do Postiz modificada, scripts de operação, configuração de
  Nginx, timer de backup e documentação.
- Credenciais do proprietário e senha inicial: ver [Acesso](#acesso).

## Arquitetura

| Serviço | Imagem | Porta no host | Função |
|---|---|---|---|
| `mediaslax-app` | `mediaslax/postiz-app:v2.30.0-media-slax` | `127.0.0.1:4007` | Postiz (frontend + backend + workers) |
| `mediaslax-postgres` | `postgres:17-alpine` | rede interna | Banco principal |
| `mediaslax-redis` | `redis:7-alpine` | rede interna | Cache/filas; exige senha |
| `mediaslax-temporal` | `temporalio/auto-setup:1.28.1` | rede interna | Engine de workflows |
| `mediaslax-temporal-postgresql` | `postgres:16-alpine` | rede interna | Banco do Temporal |
| `mediaslax-temporal-elasticsearch` | `elasticsearch:7.17.27` | rede interna | Busca do Temporal |
| `mediaslax-temporal-ui` | `temporalio/ui:2.34.0` | `127.0.0.1:8083` | UI de administração do Temporal |

O Nginx do host termina TLS e encaminha `https://media.slax.com.br` para
`127.0.0.1:4007`. Apenas a aplicação e a UI do Temporal são publicadas no host; os demais
serviços ficam nas redes Docker dedicadas `mediaslax-network` e
`mediaslax-temporal-network`. O perfil `debug` do Compose inclui um Spotlight opcional,
que não é iniciado por padrão.

## Acesso

- **URL de login:** <https://media.slax.com.br/auth/login>
- **Conta do proprietário:** `admin@slax.com.br`
- **Senha inicial:** gerada no fechamento, armazenada apenas no host em
  `/home/ubuntu/.config/media-slax/owner-login.txt` (modo `600`, não está no repositório).
  Altere-a após o primeiro acesso.
- O cadastro público está **habilitado** (`DISABLE_REGISTRATION=false`). Como o Media.Slax
  usa a mesma chave NVIDIA do Agent Office, recomenda-se fechar o cadastro ou criar uma chave
  dedicada antes de divulgar o endereço. Para fechar:
  `DISABLE_REGISTRATION=true` no `production.env` e recriar o app.
- O `production.env` real fica em `/home/ubuntu/.config/media-slax/production.env` e nunca
  deve ser copiado para o repositório.

## Operação

O deploy é feito com `.env` explícito, sem depender de um arquivo `.env` dentro do repo:

```bash
cd /workspace/software-house/projects/media-slax
sudo ./scripts/deploy.sh status
sudo ./scripts/deploy.sh build    # reconstrói a imagem do app a partir de postiz/
sudo ./scripts/deploy.sh up       # sincroniza assets e sobe/recria a stack
sudo ./scripts/deploy.sh update   # puxa deps, reconstrói o app e recria a stack
sudo ./scripts/deploy.sh restart
sudo ./scripts/deploy.sh logs [serviço]
```

Procedimentos completos: **[docs/OPERACOES.md](docs/OPERACOES.md)**. A imagem do app é local (`mediaslax/postiz-app:v2.30.0-media-slax`); `update` não tenta puxá-la de um registry.

## Inteligência artificial

- Provedor: a mesma API NVIDIA usada pelo Agent Office.
- Endpoint OpenAI-compatible: `https://integrate.api.nvidia.com/v1`.
- Modelo de texto padrão do código: `nvidia/nemotron-3-ultra-550b-a55b`, configurável por
  `MEDIA_SLAX_TEXT_MODEL`.
- **Fallback em uso (20/12/2026):** o Nemotron 3 Ultra está `DEGRADED` na NVIDIA; Agent Office
  e Media.Slax estão temporariamente com `nvidia/nemotron-3.5-lightning-30b-a3b`.
- Não há chamadas à OpenAI.
- Limitações atuais e custos: **[docs/IA.md](docs/IA.md)**. O endpoint NVIDIA configurado
  oferece texto/chat e Responses API, mas não geração de imagens nem áudio; os botões de
  imagem do Postiz dependem de um provedor de imagem compatível e devem ser tratados como
  indisponíveis até essa configuração existir.

## Redes sociais (OAuth)

Nenhum app de rede social foi criado/conectado ainda. O projeto está pronto para receber as
credenciais; os callbacks corretos são
`https://media.slax.com.br/integrations/social/<provedor>` (e **não**
`/api/auth/callback/...`). Variáveis, status e passos: **[docs/OAUTH.md](docs/OAUTH.md)**.

## Backup e recuperação

- Backup diário criptografado pelo systemd (`mediaslax-backup-gpg.timer`).
- Saída em `/var/backups/media-slax/<timestamp>/`, somente arquivos `.gpg`.
- Inclui PostgreSQL principal, PostgreSQL do Temporal, uploads, config, Redis e o
  `production.env`.
- A chave privada GPG de decriptação está no keyring do usuário `ubuntu` do host; o serviço
  de backup roda como root e possui apenas a chave pública. Recomenda-se exportar a chave
  privada para um cofre/offline e remover do host.
- Restauração testada em 19/12/2026: dump principal decriptado e carregado em um banco
  descartável, com contagens conferidas; backup preservado.
- Passo a passo: **[docs/OPERACOES.md#backup-e-restauração](docs/OPERACOES.md#backup-e-restauração)**.
- Cópia off-site (S3/R2) ainda não configurada.

## Segurança

- Secrets fora do repositório; `.env` e o template que continha segredos foram removidos.
- JWT, senha do PostgreSQL e senha do Redis rotacionados em 19/12/2026.
- TLS, HSTS, CSP, X-Frame-Options, `server_tokens off`, rate limiting em API/auth.
- Rate limiting não se aplica a páginas/estáticos (corrigido em 19/12/2026).
- Riscos residuais e plano de endurecimento: **[docs/SEGURANCA.md](docs/SEGURANCA.md)**.

## Identidade visual

Tela de login, marca, favicon, PWA, tradução padrão e mudanças no frontend estão em
**[docs/IDENTIDADE.md](docs/IDENTIDADE.md)**.

## Pendências externas

- **OAuth social:** criar apps nos consoles e obter aprovações (Meta, TikTok, X, Pinterest)
  ou credenciais (YouTube, LinkedIn, demais). Sem isso, a vinculação de contas não funciona.
- **IA de imagem/vídeo:** o endpoint NVIDIA configurado é de texto; imagens/vídeos exigem
  provedor adicional ou chave NVIDIA com outra oferta. O Postiz v2.30.0 não oferece a tela
  “AI Providers”/Ollama descrita no planejamento original.
- **E-mail/Resend, Stripe, S3/R2 e monitoramento:** não configurados.
- **Segurança:** containers restantes como root, user namespaces do Docker, role de banco com
  privilégios amplos, 1Password/Vault e a chave privada GPG fora do host.
- **Legal:** os links de Termos/Privacidade do formulário de cadastro ainda apontam para os
  documentos do Postiz; publicar termos próprios do Media.Slax depende de conteúdo jurídico
  do proprietário.

## Repositório e licença

- Fonte do Postiz modificada em [`postiz/`](postiz/) — base `gitroomhq/postiz-app` v2.30.0,
  commit upstream `9b382b3`, licença **AGPL-3.0**.
- Os nomes e logos das redes sociais citados pertencem aos seus respectivos proprietários.
- A atribuição ao Postiz é mantida na tela de login e nos avisos do projeto.

## Documentação

- [docs/OPERACOES.md](docs/OPERACOES.md) — deploy, atualização, Nginx, backup e restauração.
- [docs/IA.md](docs/IA.md) — integração NVIDIA, testes e limitações.
- [docs/OAUTH.md](docs/OAUTH.md) — callbacks e pendências de redes sociais.
- [docs/SEGURANCA.md](docs/SEGURANCA.md) — controles e riscos residuais.
- [docs/IDENTIDADE.md](docs/IDENTIDADE.md) — marca, login, PWA e alterações no frontend.
- [docs/ATUALIZACAO_POSTIZ.md](docs/ATUALIZACAO_POSTIZ.md) — como atualizar o Postiz e reaplicar as mudanças.
- [CHANGELOG.md](CHANGELOG.md) — mudanças desta entrega.
- [NOTICE.md](NOTICE.md) — licenças, atribuições e marcas.
- Relatórios da raiz: [GO_NO_GO_REPORT.md](GO_NO_GO_REPORT.md), [AUDITORIA_SEGURANCA.md](AUDITORIA_SEGURANCA.md), [RISCOS_DEPENDENCIAS.md](RISCOS_DEPENDENCIAS.md), [ANALISE_POSTIZ.md](ANALISE_POSTIZ.md), [ARQUITETURA_MEDIA_SLAX.md](ARQUITETURA_MEDIA_SLAX.md), [INVENTARIO_EC2.md](INVENTARIO_EC2.md), [MAPEAMENTO_PORTAS_VOLUMES_REDES.md](MAPEAMENTO_PORTAS_VOLUMES_REDES.md), [NGINX_SSL_PLAN.md](NGINX_SSL_PLAN.md), [IA_CUSTOS_QUOTAS.md](IA_CUSTOS_QUOTAS.md), [OAUTH_PROVIDERS_STATUS.md](OAUTH_PROVIDERS_STATUS.md), [SECRETS_MANAGEMENT.md](SECRETS_MANAGEMENT.md).
- Os documentos de planejamento da raiz foram reescritos para o estado final; o
  planejamento antigo ficou preservado no backup criptografado do host. Em caso de
  dúvida, valem este README e os documentos em `docs/`.
