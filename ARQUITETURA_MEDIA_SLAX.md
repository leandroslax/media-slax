# Arquitetura — Media.Slax

**Atualizado em 19/12/2026.** Substitui o desenho preliminar. Para operação e backup, ver
[docs/OPERACOES.md](docs/OPERACOES.md).

## Topologia

```
Internet (HTTPS)
      │
      ▼
Nginx do host (TLS, HSTS, CSP, rate limit em /api e /api/auth)
      │  proxy para 127.0.0.1:4007
      ▼
mediaslax-app (imagem local do Postiz v2.30.0 com marca Media.Slax)
  ├── Nginx interno :5000 → Next.js :4200 / NestJS :3000
  ├── PostgreSQL 17 (rede mediaslax-network)
  ├── Redis 7 com senha (rede mediaslax-network)
  └── Temporal 1.28.1 (rede mediaslax-temporal-network)
         ├── PostgreSQL 16 do Temporal
         └── Elasticsearch 7.17
Temporal UI: apenas 127.0.0.1:8083
```

O app está na `mediaslax-network` (banco/Redis) e na `mediaslax-temporal-network`. Os
serviços de infraestrutura não publicam portas no host. A UI do Temporal é local.

## Componentes

| Componente | Papel |
|---|---|
| Nginx host | TLS/HTTP→HTTPS, cabeçalhos, rate limit de API/auth, assets `/media-slax/` |
| `mediaslax-app` | Next.js + NestJS + workers; login, calendário, editor, mídia, IA, OAuth |
| `mediaslax-postgres` | Dados do Postiz (Prisma) |
| `mediaslax-redis` | Cache/filas; senha obrigatória |
| Temporal + PG + ES | Workflows/agendamento/execução |
| `mediaslax-temporal-ui` | Administração do Temporal, local |
| Backup systemd | Dumps criptografados para `/var/backups/media-slax` |
| Nginx interno | Serve frontend; proxy de `/api/` ao NestJS |

O Compose inclui ainda `mediaslax-spotlight` no perfil opcional `debug` (Sentry local), não
ativo por padrão.

## Identidade e aplicação

O app usa um fork do Postiz v2.30.0 com marca, login, favicon/PWA, PT-BR e títulos
Media.Slax. A fonte está em `postiz/`. A imagem final é
`mediaslax/postiz-app:v2.30.0-media-slax`, construída na EC2 com o `Dockerfile.dev`
oficial e um contexto controlado. Detalhes: [docs/IDENTIDADE.md](docs/IDENTIDADE.md).

## Autenticação e acesso

- Login local em `/auth/login`; conta do proprietário `admin@slax.com.br`.
- Cadastro público: `DISABLE_REGISTRATION=false` (aberto). Decisão registrada em
  [RISCOS_DEPENDENCIAS.md](RISCOS_DEPENDENCIAS.md).
- Google login: disponível somente quando `YOUTUBE_CLIENT_ID`/`YOUTUBE_CLIENT_SECRET`
  forem configurados.
- Sessões por cookie do Postiz; APIs protegidas exigem o cookie.
- E-mail/ativação/recuperação de senha não configurados.

## Dados e armazenamento

- PostgreSQL principal: volume `mediaslax_postgres_volume`.
- Redis: `mediaslax_redis_data`.
- Uploads e config do app: volumes `mediaslax_uploads` e `mediaslax_config`.
- Temporal: volumes `mediaslax_temporal_postgres` e `mediaslax_temporal_es`.
- O armazenamento é local (`STORAGE_PROVIDER=local`); S3/R2 não está configurado.
- Não há compartilhamento de volumes do Social.Slax.

## IA

O Postiz usa o cliente compatível com OpenAI, apontado para a NVIDIA em
`OPENAI_BASE_URL=https://integrate.api.nvidia.com/v1`, modelo
`MEDIA_SLAX_TEXT_MODEL` (padrão Nemotron 3 Ultra 550B). A opção de “thinking” é desligada
nas chamadas de texto do `OpenaiService`; o Nginx interno/host permite 300s e streaming
sem buffer. Limitações de imagem/áudio e custos estão em [docs/IA.md](docs/IA.md).

## OAuth e publicação

As integrações sociais são gerenciadas pelo Postiz; os callbacks corretos são
`https://media.slax.com.br/integrations/social/<provedor>`. Nenhum app foi conectado; as
credenciais/aprovações são pendências externas. Ver [docs/OAUTH.md](docs/OAUTH.md).

## Backup e recuperação

Backup diário systemd criptografado com GPG (dumps dos dois PostgreSQLs, volumes de
uploads/config/Redis e `production.env`), com retenção de 30 dias em
`/var/backups/media-slax`. Restauração do banco principal foi testada em banco
descartável. A chave privada está no keyring do `ubuntu`; off-site não configurado.
Procedimento em [docs/OPERACOES.md](docs/OPERACOES.md).

## Segurança e isolamento

- Redes, volumes, portas e prefixos `mediaslax` próprios; não modifica Social.Slax.
- Secrets somente no host (`production.env`, 0600); `.env` e template antigos removidos.
- JWT/PostgreSQL/Redis rotacionados em 19/12/2026.
- Rate limiting apenas em APIs; assets estáticos não são limitados.
- Containers com `cap_drop`/`no-new-privileges` no app, Temporal UI e Spotlight; ainda há
  serviços rodando como root e o usuário de banco da aplicação é amplo.
- Riscos e recomendações: [docs/SEGURANCA.md](docs/SEGURANCA.md).

## Build/versionamento

- Fonte do app no repositório em `postiz/`; build a partir de `Dockerfile.dev`.
- Imagem tagueada `mediaslax/postiz-app:v2.30.0-media-slax`; rollback anterior
  `v2.30.0-media-slax-r1` e imagem oficial `ghcr.io/gitroomhq/postiz-app:v2.30.0`.
- O deploy usa env-file explícito e **não** puxa a imagem local de registry.
