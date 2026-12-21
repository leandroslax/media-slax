# Changelog — Media.Slax

## 2026-12-20 — Fallback temporário do modelo NVIDIA

- O modelo `nvidia/nemotron-3-ultra-550b-a55b` retornou `DEGRADED` na API NVIDIA
  (`HTTP 400 — DEGRADED function cannot be invoked`).
- Agent Office e Media.Slax foram temporariamente configurados com
  `nvidia/nemotron-3.5-lightning-30b-a3b`; o Media.Slax foi recriado e a IA de texto
  respondeu `201` em `0,7s` no teste de separação de posts.
- O Agent Office voltou a responder e criou novamente o projeto da missão Strix.
- As configurações originais foram preservadas em backup no host para reversão quando o
  modelo Ultra voltar.

## 2026-12-19 — Entrega final

### Identidade e experiência
- Marca **Media.Slax** aplicada ao frontend do Postiz: logotipo, wordmark, favicon e ícones PWA.
- Tela de login personalizada com o slogan “Da primeira ideia ao próximo grande conteúdo” e link para o código-fonte da instância no rodapé (AGPL).
- Interface padrão em português (`fallbackLng: pt`) e títulos de páginas principais ajustados.
- Manifest PWA, `apple-touch-icon`, `theme-color` e atribuição ao Postiz (AGPL-3.0).

### Segurança e credenciais
- Removidos do Git/worktree: `.env`, `secrets/mediaslax-secrets-template.env`, scripts de
  teste/startup com senhas embutidas e a cópia antiga de `.env` fora do diretório protegido.
- `production.env` movido para `/home/ubuntu/.config/media-slax/production.env` (0600).
- Login Google condicionado às credenciais de YouTube (`YOUTUBE_CLIENT_ID`/`SECRET`); o bloco social só aparece quando há provedor configurado.
- Assets de marca públicos servidos pelo Nginx em `/media-slax/`, evitando que o logo/PWA fossem redirecionados para `/auth`.
- JWT, senha do PostgreSQL e senha do Redis rotacionados; URLs de conexão ajustadas.
- Conta de proprietário criada/convertida para `admin@slax.com.br`, com senha própria.
- Stack recriado sem `.env` no repositório e com as novas credenciais.

### IA
- Recursos de texto do Postiz apontados para a **API NVIDIA** usada pelo Agent Office, via
  interface OpenAI-compatible; modelos OpenAI substituídos por configuração NVIDIA.
- Nenhuma chamada à OpenAI. Limitações de imagem/áudio documentadas em `docs/IA.md`.
- “Thinking” desligado nas chamadas de texto do `OpenaiService` e timeout do Nginx interno
  do Postiz ampliado para 300s, com streaming sem buffer; o endpoint de separação de
  posts foi testado ponta a ponta.

### Infraestrutura
- Temporal UI corrigida: processo executado com UID/GID 5000 e healthcheck HTTP.
- Nginx: rate limiting restrito a `/api/` e `/api/auth`; assets estáticos não são mais
  limitados. Vhost antigo `media.islax.com.br` desabilitado. Assets de marca passaram a ser
  servidos diretamente em `/media-slax/`.
- Rate limit com status `429`; respostas de IA com proxy sem buffering e timeout ampliado.
- Correção de CSP para `blob:` em imagens/mídia.
- Backup e restauração criptografados com systemd timer e teste de restauração em banco
  descartável.

### Documentação
- README atualizado, novos documentos de operação, IA, OAuth, segurança e identidade.
- Documentos antigos de planejamento marcados como históricos quando ainda estão no repo.
- Removido `OLLAMA_POSTIZ_CONFIG.md` e removidas recomendações de OpenAI/Ollama do material
  operacional.

### Validação final (imagem entregue)

- `GET /auth/login`: 200, título Media.Slax, slogan presente e bloco de login social ausente.
- `/media-slax/mark.png`, `/manifest.json` e `/favicon.ico`: 200.
- Login do proprietário, `/api/user/self` e `/api/media/upload-simple`: 200/201; upload de
  imagem de QA e exclusão autenticada testados.
- `POST /api/posts/separate-posts`: 201 em 6,0s e, na revalidação final da imagem
  entregue, 201 em 1,9s, usando a API NVIDIA.
- `POST /api/posts/generator`: 201, fluxo de geração concluído (eventos até `post-time`) em
  80,5s; a renderização final dos cards no navegador não foi capturada.
- Containers: 7 serviços Media.Slax healthy; Nginx interno do Postiz com timeout 300s.
