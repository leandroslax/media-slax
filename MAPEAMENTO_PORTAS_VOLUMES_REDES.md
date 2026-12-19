# Mapeamento de portas, volumes, redes e ambiente — Media.Slax

**Atualizado em 19/12/2026.** Fonte: `docker-compose.yml` desta entrega.

## Serviços e portas

| Serviço Compose | Container | Imagem | Portas | Depende de |
|---|---|---|---|---|
| `mediaslax-app` | `mediaslax-app` | `mediaslax/postiz-app:v2.30.0-media-slax` | `127.0.0.1:4007:5000` | Postgres, Redis, Temporal |
| `mediaslax-postgres` | `mediaslax-postgres` | `postgres:17-alpine` | interna 5432 | — |
| `mediaslax-redis` | `mediaslax-redis` | `redis:7-alpine` | interna 6379 | — |
| `mediaslax-temporal-postgresql` | `mediaslax-temporal-postgresql` | `postgres:16-alpine` | interna 5432 | — |
| `mediaslax-temporal-elasticsearch` | `mediaslax-temporal-elasticsearch` | `elasticsearch:7.17.27` | interna 9200/9300 | — |
| `mediaslax-temporal` | `mediaslax-temporal` | `temporalio/auto-setup:1.28.1` | interna 7233/6933-6935/7234/7235/6939/7239 | Temporal PG/ES |
| `mediaslax-temporal-ui` | `mediaslax-temporal-ui` | `temporalio/ui:2.34.0` | `127.0.0.1:8083:8080` | Temporal |
| `mediaslax-spotlight` (perfil `debug`) | `mediaslax-spotlight` | `ghcr.io/getsentry/spotlight:latest` | `127.0.0.1:8969:8969` | — |

Apenas app e UI do Temporal são publicados, e somente em `127.0.0.1`. O acesso público é
feito pelo Nginx do host na 443.

## Volumes

| Nome real | Uso |
|---|---|
| `mediaslax_postgres_volume` | dados do PostgreSQL principal |
| `mediaslax_redis_data` | persistência do Redis |
| `mediaslax_config` | `/config` do app |
| `mediaslax_uploads` | `/uploads` do app (biblioteca de mídia) |
| `mediaslax_temporal_postgres` | banco do Temporal |
| `mediaslax_temporal_es` | Elasticsearch do Temporal |

Volumes do Social.Slax (por exemplo `slax-social-ohio_media_data`) não são usados.

## Bind mounts e arquivos montados

- Temporal: `./dynamicconfig` → `/etc/temporal/config/dynamicconfig`.
- PostgreSQL: `./scripts/security/postgres-init.sql` (initdb) e
  `./scripts/security/pg_hba.conf` (autenticação restrita a redes Docker/locais).
- Nginx do host: `/etc/nginx/sites-available/media.slax.com.br` (link em
  `sites-enabled`) e `/etc/nginx/conf.d/rate-limiting.conf`.
- Assets públicos de marca: `/var/www/media-slax` (sincronizados pelo deploy a partir de
  `postiz/apps/frontend/public/media-slax`).
- Source/build do app: diretório `postiz/` do projeto (contexto do `Dockerfile.dev`).

## Redes Docker

- `mediaslax-network`: troca principal; app, PostgreSQL, Redis, Spotlight.
- `mediaslax-temporal-network`: app, Temporal, PostgreSQL do Temporal, Elasticsearch e UI
  do Temporal.
- As duas redes têm ICC habilitado e são criadas pelo Compose; não são compartilhadas com
  Social.Slax.
- O app participa das duas redes. Os serviços de banco/Redis não são publicados no host.

## Ambiente

- O `docker-compose.yml` **não** tem `env_file` embutido. O `scripts/deploy.sh` passa
  `--env-file /home/ubuntu/.config/media-slax/production.env`.
- Não existe `.env` no repositório. O `.env.example` documenta as chaves esperadas.
- Preenchidas no host: PostgreSQL/Redis/JWT, URLs do app, NVIDIA (`OPENAI_API_KEY`,
  `OPENAI_BASE_URL`, `OPENAI_API_BASE`, `MEDIA_SLAX_TEXT_MODEL`) e endpoints/credenciais
  de OAuth vazias.
- Toggles: `DISABLE_REGISTRATION` (padrão `false`); `STORAGE_PROVIDER=local`;
  `IS_GENERAL=true`.
- O Compose expõe `OPENAI_OAUTH_CLIENT_ID` vazio e os demais provedores vazios; nenhuma
  credencial social foi configurada.

## Nginx e TLS

- `media.slax.com.br` na 80 redireciona para HTTPS; na 443 faz proxy para
  `127.0.0.1:4007`.
- TLS: certificado `media.slax.com.br` (Let's Encrypt; caminho em
  `/etc/letsencrypt/live/media.slax.com.br/`).
- O app tem seu próprio Nginx interno na porta 5000, que faz proxy do Next para o Nest e
  o `/api`; o timeout desse Nginx interno foi ampliado para 300s em `/api/`.
- O vhost antigo `media.islax.com.br` não está habilitado.
