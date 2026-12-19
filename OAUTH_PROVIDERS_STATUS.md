# Status dos provedores OAuth — Media.Slax

**Atualizado em 19/12/2026.** Nenhum app de rede social foi criado e nenhuma conta está
conectada. O teste de integração social fica pendente das credenciais/aprovações externas.
A referência operacional é [docs/OAUTH.md](docs/OAUTH.md).

## Callbacks corretos

Use `https://media.slax.com.br/integrations/social/<provedor>`; o caminho antigo
`/api/auth/callback/<provedor>` está **errado** para esta versão do Postiz.

| Provedor | Callback | Status |
|---|---|---|
| Facebook | `/integrations/social/facebook` | Pendente |
| Instagram | `/integrations/social/instagram` | Pendente |
| Threads | `/integrations/social/threads` | Pendente |
| YouTube | `/integrations/social/youtube` | Pendente |
| TikTok | `/integrations/social/tiktok` | Pendente |
| TikTok Business | `/integrations/social/tiktok-business/` | Pendente (se usado) |
| LinkedIn | `/integrations/social/linkedin` | Pendente |
| LinkedIn Page | `/integrations/social/linkedin-page` | Pendente (se usado) |
| X / Twitter | `/integrations/social/x` | Pendente |
| Pinterest | `/integrations/social/pinterest` | Pendente |
| Reddit | `/integrations/social/reddit` | Pendente/opcional |
| Discord | `/integrations/social/discord` | Pendente/opcional |
| Slack | `/integrations/social/slack` | Pendente/opcional |
| Mastodon | `/integrations/social/mastodon` | Pendente/opcional |

## Estado das credenciais

As variáveis OAuth do `production.env` estão vazias. Nenhuma integração foi inserida no
banco (verificação de `Integration` vazia). O login “Continuar com Google” só é mostrado
quando `YOUTUBE_CLIENT_ID` e `YOUTUBE_CLIENT_SECRET` são configurados; é o mesmo cliente
OAuth do YouTube.

## Próximos passos

1. Criar cada app no console do provedor e cadastrar o callback correspondente.
2. Preencher as credenciais no `production.env` do host (nunca no repositório).
3. Recriar o app e conectar pela interface.
4. Testar a publicação real e registrar a evidência. Até isso, a publicação em redes não
   é declarada operacional.

Pendências de revisão: Meta (Facebook/Instagram/Threads), Google/YouTube, TikTok,
LinkedIn, X e Pinterest. Reddit/Discord/Slack/Mastodon são opcionais.
