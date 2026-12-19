# Nginx e TLS — Media.Slax

**Atualizado em 19/12/2026.** Substitui o plano inicial (que usava `media.islax.com.br`).

## Estado final

- Domínio público: **https://media.slax.com.br**.
- Proxy reverso: Nginx do host (1.28.3), terminando TLS e encaminhando para
  `127.0.0.1:4007`.
- Certificado: Let's Encrypt **media.slax.com.br**, emitido/renovado pelo certbot; vence
  em 2027-03-18 (verificação de 19/12/2026). O vhost usa
  `/etc/letsencrypt/live/media.slax.com.br/fullchain.pem` e `privkey.pem`.
- Vhost versionado: `nginx-media.slax.com.br.conf` →
  `/etc/nginx/sites-available/media.slax.com.br` (link em `sites-enabled`).
- Zonas de rate limit versionadas: `nginx/rate-limiting.conf` →
  `/etc/nginx/conf.d/rate-limiting.conf`.

## Configuração aplicada

- HTTP → HTTPS 301 (exceto `/.well-known/acme-challenge/`).
- TLS 1.2/1.3, ciphers modernos, `ssl_prefer_server_ciphers off`, `server_tokens off`.
- Cabeçalhos: HSTS (1 ano), CSP, `X-Content-Type-Options: nosniff`,
  `X-Frame-Options: DENY`, `Referrer-Policy`.
- `client_max_body_size 512M`.
- Locations:
  - `/media-slax/` — assets de marca/PWA servidos de `/var/www/media-slax` sem passar pelo
    app; o login não autenticado precisa do logo e dos ícones. `expires 7d`.
  - `/api/auth` — limite de 5 r/s, burst 10, `429`; timeout 100s.
  - `/api/upload` — corpo 512M, sem rate limit e sem request buffering.
  - `/api/` — 10 r/s, burst 60, `429`; buffering desligado, timeout 300s. Cobre IA e
    streaming.
  - `/api/trpc` e `/socket.io` — suporte a WebSocket e timeout 300s.
  - `/` — páginas e estáticos do Postiz; **sem** rate limiting.
- O limite de taxa no nível do `server` foi removido: ele estava atingindo chunks
  `/_next/static/*` e causando falhas no browser. O limite agora é por API/auth.

## Nginx interno do Postiz

A imagem do app traz um Nginx interno na porta 5000. No fork, `var/docker/nginx.conf` foi
ajustado com `proxy_read_timeout 300s`, `proxy_send_timeout 300s`,
`proxy_connect_timeout 10s` e `proxy_buffering off` no `location /api/`. Isso é
necessário porque chamadas ao modelo NVIDIA podem ultrapassar 60s; o default causava 504
no fluxo de IA.

O host Nginx também precisa repassar streaming sem buffer; isso já está no vhost.

## Operação

```bash
sudo cp nginx-media.slax.com.br.conf /etc/nginx/sites-available/media.slax.com.br
sudo cp nginx/rate-limiting.conf /etc/nginx/conf.d/rate-limiting.conf
sudo nginx -t
sudo systemctl reload nginx
```

Verificações:

```bash
curl -I https://media.slax.com.br
curl -sS -o /dev/null -w '%{http_code}\n' https://media.slax.com.br/media-slax/mark.png
curl -sS -o /dev/null -w '%{http_code}\n' https://media.slax.com.br/manifest.json
sudo certbot certificates | grep -A4 media.slax.com.br
sudo systemctl status certbot.timer
```

- A renovação é feita pelo timer do certbot; confirme que o desafio `/.well-known/` está
  acessível e que o timer está ativo antes do vencimento.
- O vhost `media.islax.com.br` foi desabilitado; não há mais referência ativa a ele no
  Nginx. O certificado/registro antigo deve ser removido se não houver outro uso.
- O certificado Let's Encrypt de `media.slax.com.br` não é gerenciado pelo projeto; a
  recriação do vhost não o apaga.

## Não fazer

- Não voltar a aplicar `limit_req` em nível de `server`: assets estáticos do Next quebram.
- Não autenticar `/media-slax/` na aplicação: o navegador precisa desses arquivos antes do
  login.
- Não expor `127.0.0.1:4007` ou `127.0.0.1:8083` publicamente; use apenas o Nginx/TLS.
