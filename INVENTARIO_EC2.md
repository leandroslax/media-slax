# Inventário do host — Media.Slax

**Atualizado em 19/12/2026** (substitui o levantamento de planejamento anterior).

## Host

| Item | Valor |
|---|---|
| Provedor | AWS EC2 |
| Endereço público | `18.191.27.52` |
| SO | Ubuntu 26.04.1 LTS |
| Kernel | `7.0.0-1018-aws` |
| CPU | 16 vCPU |
| Memória | 61 GiB |
| Disco raiz | 484 GiB (em uso ~28% na coleta) |
| Timezone | `America/Sao_Paulo` |
| Docker | 29.1.3 |
| Docker Compose | 2.40.3 |
| Nginx | 1.28.3 |
| Certificado TLS | `media.slax.com.br`, Let's Encrypt, válido até 2027-03-18 |

O host também executa Social.Slax, Agent Office e outras aplicações; o Media.Slax é
isolado por projeto Compose, redes, volumes, portas e arquivos próprios. Nada nesses
outros projetos foi alterado por esta entrega.

## Projeto no host

- Diretório: `/workspace/software-house/projects/media-slax`
- Fonte Postiz versionada: `postiz/`
- Env real: `/home/ubuntu/.config/media-slax/production.env` (0600, owner `ubuntu`)
- Credencial inicial do proprietário: `/home/ubuntu/.config/media-slax/owner-login.txt` (0600)
- Chave NVIDIA: `/home/ubuntu/.config/opencode/nvidia.key`
- Nginx: `/etc/nginx/sites-available/media.slax.com.br` e
  `/etc/nginx/conf.d/rate-limiting.conf`
- Assets públicos de marca: `/var/www/media-slax/`
- Backups criptografados: `/var/backups/media-slax/`
- Timer: `mediaslax-backup-gpg.timer` (systemd), enabled/active

## Containers Media.Slax (todos healthy em 19/12/2026)

| Container | Imagem | Portas publicadas |
|---|---|---|
| `mediaslax-app` | `mediaslax/postiz-app:v2.30.0-media-slax` (build local) | `127.0.0.1:4007→5000` |
| `mediaslax-postgres` | `postgres:17-alpine` | nenhuma |
| `mediaslax-redis` | `redis:7-alpine` | nenhuma |
| `mediaslax-temporal` | `temporalio/auto-setup:1.28.1` | nenhuma |
| `mediaslax-temporal-postgresql` | `postgres:16-alpine` | nenhuma |
| `mediaslax-temporal-elasticsearch` | `elasticsearch:7.17.27` | nenhuma |
| `mediaslax-temporal-ui` | `temporalio/ui:2.34.0` | `127.0.0.1:8083→8080` |

O perfil `debug` do Compose contém um `mediaslax-spotlight` opcional em
`127.0.0.1:8969`; ele **não** está ativo por padrão.

## Volumes e redes

- Volumes: `mediaslax_postgres_volume`, `mediaslax_redis_data`, `mediaslax_config`,
  `mediaslax_uploads`, `mediaslax_temporal_postgres`, `mediaslax_temporal_es`.
- Redes: `mediaslax-network` (app, banco principal, Redis e Spotlight opcional) e
  `mediaslax-temporal-network` (app, Temporal, PostgreSQL e Elasticsearch do Temporal).
- A fonte em `postiz/`, o `dynamicconfig/` do Temporal, os dois arquivos de segurança do
  PostgreSQL e o vhost Nginx são bind mounts/arquivos do projeto.

## Integrações externas

- NVIDIA API (texto) — configurada e testada; ver [docs/IA.md](docs/IA.md).
- Redes sociais — nenhuma app/credencial configurada; ver
  [docs/OAUTH.md](docs/OAUTH.md).
- E-mail/Resend, Stripe, S3/R2 e monitoramento — não configurados.
- Let's Encrypt/certbot — certificado existente e renovação pelo timer padrão do certbot;
  conferir antes de alterar o vhost.

## Verificações úteis

```bash
sudo docker ps --format '{{.Names}} {{.Status}}'
sudo docker logs --tail 100 mediaslax-app
curl -sS -o /dev/null -w '%{http_code}\n' https://media.slax.com.br/auth/login
sudo certbot certificates | grep -A4 media.slax.com.br
```
