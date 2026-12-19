# OAuth das redes sociais — Media.Slax

**Atualizado em 19/12/2026.** Nenhum app de rede social foi criado ou conectado ainda.
As credenciais externas e as aprovações abaixo são dependências pendentes; nada foi
simulado.

## Callbacks corretos

O Postiz recebe o retorno dos provedores nas rotas de frontend
`https://media.slax.com.br/integrations/social/<provedor>`, **não** em
`/api/auth/callback/<provedor>` (endereço incorreto que aparecia no planejamento antigo).

| Provedor | Callback principal | Variáveis |
|---|---|---|
| Facebook | `https://media.slax.com.br/integrations/social/facebook` | `FACEBOOK_APP_ID`, `FACEBOOK_APP_SECRET` |
| Instagram | `https://media.slax.com.br/integrations/social/instagram` | `FACEBOOK_APP_ID`, `FACEBOOK_APP_SECRET` (ou fluxo standalone, se usado) |
| Threads | `https://media.slax.com.br/integrations/social/threads` | `THREADS_APP_ID`, `THREADS_APP_SECRET` |
| YouTube | `https://media.slax.com.br/integrations/social/youtube` | `YOUTUBE_CLIENT_ID`, `YOUTUBE_CLIENT_SECRET` |
| TikTok | `https://media.slax.com.br/integrations/social/tiktok` | `TIKTOK_CLIENT_ID`, `TIKTOK_CLIENT_SECRET` |
| LinkedIn | `https://media.slax.com.br/integrations/social/linkedin` | `LINKEDIN_CLIENT_ID`, `LINKEDIN_CLIENT_SECRET` |
| X / Twitter | `https://media.slax.com.br/integrations/social/x` | `X_API_KEY`, `X_API_SECRET`, `X_CLIENT_ID`, `X_CLIENT_SECRET`, `X_OAUTH_VERSION` |
| Pinterest | `https://media.slax.com.br/integrations/social/pinterest` | `PINTEREST_CLIENT_ID`, `PINTEREST_CLIENT_SECRET` |

Rotas adicionais suportadas pelo código: `tiktok-business`, `instagram-standalone`,
`linkedin-page` e, para os provedores extras já contemplados no Compose,
`reddit`, `discord`, `slack` e `mastodon`.

> O login “Continuar com Google” usa as mesmas credenciais de YouTube
> (`YOUTUBE_CLIENT_ID`/`YOUTUBE_CLIENT_SECRET`). Enquanto elas não existirem, o botão
> Google é omitido da tela de login/registro; ele volta a aparecer quando as duas
> variáveis forem configuradas.

## Status atual

| Provedor | Situação | Pendência |
|---|---|---|
| Meta (Facebook/Instagram/Threads) | Pendente | Criar app no Meta for Developers, revisão/verificação de negócio |
| YouTube | Pendente | Projeto no Google Cloud, OAuth consent screen e YouTube Data API v3 |
| TikTok | Pendente | App TikTok, Login Kit e Content Posting API; conta business para o fluxo business |
| LinkedIn | Pendente | App LinkedIn Developers, produtos Sign In/Share |
| X / Twitter | Pendente | App e acesso de escrita (OAuth 2.0 PKCE / nível compatível) |
| Pinterest | Pendente | App e aprovação de escopo de escrita |
| Extras (Reddit, Discord, Slack, Mastodon) | Pendentes/opcionais | Credenciais não fornecidas |

O banco foi verificado: não há integração social conectada (`Integration` vazio).

## Como ativar uma rede

1. Crie o app no console do provedor.
2. Cadastre **exatamente** a URL de callback da tabela acima.
3. Copie as credenciais para o `production.env` no host (nunca para o repositório).
4. Recrie o app: `sudo ./scripts/deploy.sh up`.
5. Entre no Postiz, abra a conexão da rede e conclua o OAuth.
6. Registre a evidência/teste real. Só declare a integração operacional depois disso.

O `production.env` já contém as chaves vazias para os 8 provedores principais e para os
extras (Reddit, GitHub, Discord, Slack, Mastodon). Não há credenciais preenchidas.

## Observações

- As aprovações de Meta, TikTok, X e Pinterest dependem de revisão das plataformas; o
  tempo fica fora do controle do projeto.
- A aplicação está com `DISABLE_REGISTRATION=false`. Se o cadastro público não for
  desejado, altere para `true` no `production.env` e recrie o app.
- Os links de Termos de Serviço/Privacidade do formulário de cadastro ainda apontam para
  os documentos do Postiz. Termos próprios do Media.Slax devem ser fornecidos pelo
  proprietário/jurídico.
