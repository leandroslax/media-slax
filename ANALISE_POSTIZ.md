# Análise técnica — Postiz v2.30.0 no Media.Slax

**Atualizado em 19/12/2026.** Este é o documento final; o planejamento preliminar foi
substituído. O código-base está em [`postiz/`](postiz/), licenciado pelo Postiz sob
AGPL-3.0.

## Base e componentes

- Projeto upstream: `gitroomhq/postiz-app`, tag **v2.30.0** (commit `9b382b3`).
- Aplicação modular: frontend Next.js, backend NestJS, workers/orquestrador Temporal,
  Prisma/PostgreSQL, Redis e Elasticsearch para o Temporal.
- Licença **AGPL-3.0**. O código-fonte do fork e o aviso original estão no repositório.
- Os nomes, marcas e APIs das redes sociais pertencem a seus respectivos donos; o
  Media.Slax não é afiliado ao Postiz.

## Funcionalidades relevantes verificadas no código

- Autenticação local e administração de organização/usuário; sucesso de login e APIs
  protegidas foram testados.
- Calendário/editor de posts, biblioteca de mídia com upload local, filas/agendamento via
  Temporal e integrações sociais no modelo OAuth do Postiz.
- Provedores principais: Facebook, Instagram, Threads, YouTube, TikTok/Business, LinkedIn
  (perfil/página), X, Pinterest; extras no código/Compose: Reddit, Discord, Slack,
  Mastodon. Todos dependem de credenciais/apps externos.
- A interface permite login com Google usando as mesmas credenciais de YouTube
  (`YOUTUBE_CLIENT_ID`/`YOUTUBE_CLIENT_SECRET`). No fork, esse botão é omitido enquanto as
  credenciais não existem.

## O que foi descoberto sobre IA

- O Postiz v2.30.0 **não** possui a tela “AI Providers”/Ollama descrita no planejamento
  inicial. Ele fala com um provedor compatível com a API OpenAI e possui modelos
  hardcoded.
- O fork aponta esse cliente para a **API NVIDIA** (`/v1`) e troca os modelos de texto por
  `MEDIA_SLAX_TEXT_MODEL` (padrão `nvidia/nemotron-3-ultra-550b-a55b`). Nenhuma chamada é
  feita à OpenAI.
- As chamadas de texto curtas do `OpenaiService` desativam o “thinking” do modelo NVIDIA;
  o Nginx interno foi ajustado para 300s. O teste ponta a ponta do endpoint de separação
  de posts está descrito em [docs/IA.md](docs/IA.md).
- Geração de imagem depende da rota de imagens OpenAI (`gpt-image-*`). O endpoint NVIDIA
  configurado devolve 404 nessa rota; portanto imagens/vídeos por IA não estão
  operacionais. Áudio/transcrição/TTS também não tem provedor configurado nesta versão.
- Um endpoint de imagem e botões correlatos podem existir no código, mas só devem ser
  considerados ativos com um provedor de imagem compatível e teste real.

## Redes sociais e OAuth

- O Postiz recebe callbacks em
  `https://media.slax.com.br/integrations/social/<provedor>`.
- Nenhuma integração foi conectada; os OAuth apps e aprovações de Meta, Google/YouTube,
  TikTok, LinkedIn, X e Pinterest são a pendência externa principal para publicação.
- A documentação operacional e os callbacks corretos estão em [docs/OAUTH.md](docs/OAUTH.md).

## Alterações do Media.Slax no fork

- Identidade visual, login, favicon/PWA, PT-BR, títulos e remoção de depoimentos não
  verificados (ver [docs/IDENTIDADE.md](docs/IDENTIDADE.md)).
- Integração NVIDIA, no-thinking dos textos e timeout de IA.
- Login social Google condicional às credenciais de YouTube.
- Correções de infraestrutura no Nginx interno e no deploy/backup (fora do código do
  Postiz) — ver [docs/OPERACOES.md](docs/OPERACOES.md).
- O restante do fonte upstream foi mantido; o pacote de licença foi preservado.

## Conclusão técnica

O Postiz v2.30.0 é adequado como base funcional para o Media.Slax, desde que fique claro
que: (a) a publicação em redes sociais depende de apps/aprovações externas; (b) a IA
disponível nesta entrega é de texto, não de imagem/áudio; (c) a operação exige backup e
endurecimento contínuos; e (d) a licença AGPL-3.0 deve ser respeitada na distribuição do
código modificado.
