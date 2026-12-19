# Atualizando o Postiz e reaplicando o Media.Slax

**Atualizado em 19/12/2026.** Procedimento para subir o Postiz upstream e preservar as
mudanças do Media.Slax. O código atual é a base **v2.30.0**, commit upstream `9b382b3`.

## Antes de começar

1. Leia o changelog do upstream e verifique requisitos de Node/pnpm, Prisma e migrations.
2. Faça um backup criptografado e valide o restore em ambiente descartável:
   `sudo ./scripts/backup-gpg.sh full`.
3. Se a atualização puder mexer no schema, pare a stack:
   `sudo ./scripts/deploy.sh down`.
4. Preserve o `production.env` do host; ele não faz parte do repositório.

## Atualizar o código

1. Clone/atualize o Postiz upstream em um diretório separado, na tag desejada.
2. Traga o código upstream para `postiz/` (merge/rebase/cópia controlada) e mantenha o
   diretório como contexto do `Dockerfile.dev`.
3. Reaplique os arquivos e ajustes do Media.Slax listados em
   [IDENTIDADE.md](IDENTIDADE.md) e [IA.md](IA.md):
   - layout de login, slogan, marca, títulos, favicon, manifest e ícones;
   - login social Google condicional às credenciais de YouTube;
   - textos do `OpenaiService` apontando para `MEDIA_SLAX_TEXT_MODEL` e wrapper que envia
     `chat_template_kwargs.enable_thinking=false` às chamadas de chat;
   - `var/docker/nginx.conf` com `proxy_read_timeout 300s`, `proxy_send_timeout 300s`,
     `proxy_connect_timeout 10s` e `proxy_buffering off` em `/api/`;
   - tradução padrão `pt` e o bloco de atribuição AGPL.
4. Preserve `postiz/LICENSE` e os avisos legais. O código modificado continua AGPL-3.0.
5. Verifique que nenhum `.env`/segredo entrou no diretório.
6. Revise o arquivo `var/docker/nginx.conf` para não perder o ajuste de timeout. A imagem
   usa o config copiado no build.

## Validar e publicar

```bash
cd /workspace/software-house/projects/media-slax
sudo ./scripts/deploy.sh build
sudo ./scripts/deploy.sh up
```

Em seguida:

- `docker ps` e logs do app;
- login em `/auth/login` e APIs protegidas;
- `/media-slax/*`, `/manifest.json` e favicon (Nginx);
- IA de texto (`/api/posts/separate-posts`) e, se aplicável, imagem/áudio com o provedor
  configurado;
- OAuth social, caso credenciais tenham sido adicionadas;
- backup/restore e Nginx (`nginx -t`).

Se a atualização falhar, use a imagem anterior
(`mediaslax/postiz-app:v2.30.0-media-slax-r1` ou a última tag preservada) e o backup do
banco. migrations de schema devem ser tratadas como incompatíveis para rollback direto.

## Versionamento e licença

- Commits/tags do repositório documentam a versão entregue; a imagem usa a tag
  `mediaslax/postiz-app:v2.30.0-media-slax`.
- Ao publicar uma nova versão, mantenha o código-fonte correspondente disponível e os
  avisos de licença/atribuição do Postiz.
