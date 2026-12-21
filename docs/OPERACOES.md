# Operação — Media.Slax

Host de referência: EC2 em `18.191.27.52`, projeto em
`/workspace/software-house/projects/media-slax`.

## Serviços

| Serviço | Porta no host | Observação |
|---|---|---|
| `mediaslax-app` | `127.0.0.1:4007` | imagem local `mediaslax/postiz-app:v2.30.0-media-slax` |
| `mediaslax-postgres` | interna | PostgreSQL 17; usuário `mediaslax-user`, banco `mediaslax-db` |
| `mediaslax-redis` | interna | Redis 7 com `requirepass` |
| `mediaslax-temporal` | interna | Temporal 1.28.1 |
| `mediaslax-temporal-postgresql` | interna | PostgreSQL 16 do Temporal |
| `mediaslax-temporal-elasticsearch` | interna | Elasticsearch 7.17 |
| `mediaslax-temporal-ui` | `127.0.0.1:8083` | UID/GID 5000; healthcheck HTTP |

Todos os containers estão com healthcheck ativo/healthy. A UI do Temporal é apenas de
administração local (`127.0.0.1`).

## Ambiente e credenciais

- Arquivo real: `/home/ubuntu/.config/media-slax/production.env` (modo `0600`).
- O script de deploy usa explicitamente `docker compose --env-file`; **não existe
  `.env` no repositório**.
- Credenciais iniciais do proprietário: `/home/ubuntu/.config/media-slax/owner-login.txt`
  (modo `0600`). Login em `https://media.slax.com.br/auth/login`.
- Chave NVIDIA: `/home/ubuntu/.config/opencode/nvidia.key`; ela está no `production.env`
  como `OPENAI_API_KEY` para o cliente compatível do Postiz, com
  `OPENAI_BASE_URL=https://integrate.api.nvidia.com/v1`.
- O repositório não contém senhas, chaves ou URLs de banco com senha.

O `production.env` atual contém as variáveis de OAuth vazias, as chaves do Stripe
vazias, a configuração de armazenamento local e a configuração de IA NVIDIA. O template
está em [`../.env.example`](../.env.example).

## Deploy, build e atualização

O script usa a imagem local do app construída a partir de `postiz/`. Ele **não tenta
puxar** essa imagem de registry; as imagens de dependências (Postgres, Redis, Temporal,
Elasticsearch) podem ser puxadas.

```bash
cd /workspace/software-house/projects/media-slax

sudo ./scripts/deploy.sh status
sudo ./scripts/deploy.sh up      # sincroniza assets e sobe/recria a stack
sudo ./scripts/deploy.sh build   # reconstrói a imagem do app a partir de postiz/
sudo ./scripts/deploy.sh update  # puxa deps, reconstrói o app e recria a stack
sudo ./scripts/deploy.sh restart
sudo ./scripts/deploy.sh logs [serviço]
```

- `build` usa o Dockerfile.dev oficial com `DOCKER_BUILDKIT=0`. O host de referência não
  tinha buildx instalado; o modo legado funcionou. Se o seu host tiver buildx, pode
  remover essa variável.
- O rebuild completo leva alguns minutos (instalação de dependências + build Next/Nest).
- O script sincroniza `postiz/apps/frontend/public/media-slax/` para
  `/var/www/media-slax`, usado pelo Nginx para servir logo/ícones sem autenticação.
- O deploy valida que o env file existe, tem modo `600`/`400` e contém as variáveis
  obrigatórias.

### Nginx

Arquivos versionados:

- `nginx-media.slax.com.br.conf` → `/etc/nginx/sites-available/media.slax.com.br`
  (link em `sites-enabled`).
- `nginx/rate-limiting.conf` → `/etc/nginx/conf.d/rate-limiting.conf`.
- O vhost Nginx usa `/var/www/media-slax/` para assets públicos e mantém o limite de
  taxa apenas em `/api/` e `/api/auth` (assets estáticos não são limitados).

Instalação/atualização manual:

```bash
sudo cp nginx-media.slax.com.br.conf /etc/nginx/sites-available/media.slax.com.br
sudo cp nginx/rate-limiting.conf /etc/nginx/conf.d/rate-limiting.conf
sudo nginx -t
sudo systemctl reload nginx
```

O vhost `media.islax.com.br` foi desabilitado (era o domínio digitado incorretamente no
início do projeto). O domínio ativo é `media.slax.com.br`.

### Correções operacionais importantes

- Rate limiting não pode ser aplicado no nível do server: isso bloqueava os chunks
  estáticos do Next.js. O vhost final limita apenas `/api/`.
- A UI do Temporal era executada como root sem `CAP_DAC_OVERRIDE`, não conseguindo
  escrever `config/docker.yaml`. O Compose agora usa `user: "5000:5000"`.
- O Nginx interno do Postiz tinha timeout padrão de 60s. As chamadas NVIDIA de texto
  podem passar desse tempo; o fork usa 300s + `proxy_buffering off` em `/api/`.
- O `OpenaiService` do fork desativa o “thinking” do modelo NVIDIA para tarefas de texto
  curtas. Os demais fluxos (agente/Copilot) usam o mesmo endpoint e podem ser mais lentos.
- Em 20/12/2026 o modelo `nvidia/nemotron-3-ultra-550b-a55b` retornou `DEGRADED` na NVIDIA.
  Media.Slax e Agent Office foram configurados com o fallback
  `nvidia/nemotron-3.5-lightning-30b-a3b`; reverter para o Ultra quando o modelo voltar.

## Backup e restauração

### O que é salvo

Backup diário pelo systemd (`mediaslax-backup-gpg.timer`, 02:00 com delay aleatório),
executado como root:

- PostgreSQL principal (`mediaslax-db`, dump `pg_dump --clean --if-exists`);
- PostgreSQL do Temporal (`temporal`);
- volumes de uploads, config e Redis;
- `production.env` criptografado;
- manifesto com timestamp, host e tamanhos.

Destino: `/var/backups/media-slax/<AAAA-MM-DDTHHMMSSZ>/` (diretório `0700`, arquivos
`0600`). Só há arquivos `.gpg`. Retenção padrão: 30 dias.

A chave pública GPG é `Media.Slax Backup <admin@slax.com.br>` (fingerprint
`B3AC 0672 8DAA 9CE8 CD9D  5FE1 D520 3C68 2B41 E2BC`). O serviço de backup roda como
root e possui apenas a chave pública; a chave privada está no keyring do usuário
`ubuntu` do host. Exporte-a para um cofre/offline e remova do host quando possível.

### Teste realizado

Em 19/12/2026 o backup foi executado manualmente, o dump principal foi decriptado com a
chave do keyring `ubuntu`, restaurado em um banco descartável
(`mediaslax_restore_test`) e as contagens de `User`/`Post` foram conferidas; o banco de
teste foi removido. O backup permanece em `/var/backups/media-slax/`.

### Restaurar

Para restaurar **apenas os bancos**, pare o app e mantenha PostgreSQL/Temporal de pé:

```bash
cd /workspace/software-house/projects/media-slax
sudo docker compose --env-file /home/ubuntu/.config/media-slax/production.env \
  -f docker-compose.yml stop mediaslax-app
```

Para restaurar **volumes/config**, pare a stack inteira (`sudo ./scripts/deploy.sh down`)
e inicie os bancos necessários antes de aplicar os dumps. Depois, suba tudo com
`sudo ./scripts/deploy.sh up`.

Decriptar e restaurar o banco principal com o container Postgres ativo (o dump tem
`--clean --if-exists`). Execute como root, carregue o env protegido e use a chave privada
do keyring do usuário `ubuntu`:

```bash
sudo -i
set -a; . /home/ubuntu/.config/media-slax/production.env; set +a
D=/var/backups/media-slax/<timestamp>
cat "$D/<timestamp>_postgres_main.sql.gpg" | \
  sudo -u ubuntu env GNUPGHOME=/home/ubuntu/.gnupg gpg --batch --decrypt | \
  PGPASSWORD="$POSTGRES_PASSWORD" docker exec -i -e PGPASSWORD mediaslax-postgres \
    psql -U mediaslax-user -d mediaslax-db
```

O `cat` acima é executado pelo root, que consegue ler o backup `0600`; o GPG roda como
`ubuntu` para usar a chave privada. A senha do banco vem do env e vai apenas para o
ambiente do container, não para a linha de comando. Para o dump do Temporal, use as
credenciais do serviço `mediaslax-temporal-postgresql` definidas no Compose
(usuário/banco `temporal`) e faça o mesmo pipe para `psql`.

Para inspecionar um arquivo antes de restaurar:

```bash
cat "$D/<arquivo>.gpg" | \
  sudo -u ubuntu env GNUPGHOME=/home/ubuntu/.gnupg gpg --batch --decrypt > /tmp/arquivo
```

Volumes: decriptar os arquivos `.tar.gz.gpg` e extrair o conteúdo nos diretórios
`/var/lib/docker/volumes/mediaslax_uploads/_data`,
`/var/lib/docker/volumes/mediaslax_config/_data` e
`/var/lib/docker/volumes/mediaslax_redis_data/_data`, com o app parado. Recupere o
`production.env` do backup criptografado para
`/home/ubuntu/.config/media-slax/production.env` (modo 600) e então:

```bash
sudo ./scripts/deploy.sh up
```

Valide login, dashboard, uploads e os containers. Para rollback de imagem, use a tag
anterior `mediaslax/postiz-app:v2.30.0-media-slax-r2` (ou r1; mantidas no host como fallback)
ou a imagem oficial `ghcr.io/gitroomhq/postiz-app:v2.30.0`; mudanças de schema devem ser
tratadas com o backup do banco.

### Off-site

S3/R2 não está configurado. O backup é local e criptografado. Configure um bucket
externo privado (preferencialmente com versionamento/imutabilidade) e teste um restore
a partir dele antes de depender do off-site.
