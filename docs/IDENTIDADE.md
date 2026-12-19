# Identidade visual — Media.Slax

Atualizada em 19/12/2026. A identidade foi aplicada no fork em `postiz/` sem remover
funcionalidades do Postiz. O aviso de origem/licença foi mantido; o rodapé do login
também aponta para o código-fonte desta instância no GitHub.

![Media.Slax](../postiz/apps/frontend/public/media-slax/logo-light.png)

## Marca

- Nome visível: **Media.Slax**.
- Slogan: **“Da primeira ideia ao próximo grande conteúdo”**.
- O ícone usa a marca Slax já existente (cérebro/“AI”) sobre fundo transparente; ela é
  usada no login, na barra lateral e nos ícones PWA/favicon.
- Foram gerados assets em `postiz/apps/frontend/public/media-slax/`:
  `mark.png`, `logo.png` (para fundos escuros), `logo-light.png` (para fundos claros),
  `logo.svg`, `icon-180.png`, `icon-192.png`, `icon-512.png`,
  `icon-maskable-512.png`, `favicon-16/32/48.png`, `favicon.png` e um `favicon.ico`
  multi-tamanho na raiz pública.
- Manifest PWA na raiz pública com nome, short_name, start_url, display, cores e ícones.
- A página de login usa o ícone + o texto “Media.Slax” em HTML (não só uma imagem), o que
  preserva legibilidade e adaptação ao tema.

## Tela de login

- Layout escuro, com coluna de formulário à esquerda e painel de marca à direita.
- O slogan aparece em destaque no painel direito e, em larguras menores (onde o painel
  direito fica oculto), como subtítulo sob o logotipo.
- Os depoimentos e números de marketing do Postiz foram removidos para não apresentar
  dados não verificados como reais.
- A atribuição “Instância independente do Postiz (AGPL-3.0)” aparece com link para o
  projeto original, seguida do link `github.com/leandroslax/media-slax` para o código-fonte
  desta instância.
- Idioma padrão: `pt`. A interface usa o arquivo de tradução `pt` já existente no
  Postiz; o seletor de idioma continua disponível.
- O botão “Continuar com Google” só é renderizado quando as credenciais do cliente OAuth
  do YouTube/Google estiverem configuradas (`YOUTUBE_CLIENT_ID` e
  `YOUTUBE_CLIENT_SECRET`). Sem credenciais, o bloco de login social e o separador “OU”
  são omitidos, evitando um botão quebrado.

## Alterações no fork do Postiz

Principais arquivos alterados/adicionados em relação a `gitroomhq/postiz-app` v2.30.0:

- `apps/frontend/src/app/(app)/auth/layout.tsx` — novo layout de marca, slogan e atribuição.
- `apps/frontend/src/app/(app)/auth/login/page.tsx` e `auth/page.tsx` — títulos e
  descrições Media.Slax.
- `apps/frontend/src/components/auth/login.tsx` e `register.tsx` — login social
  condicional (Google só com credenciais), textos de entrada em pt.
- `apps/frontend/src/components/ui/logo-text.component.tsx` — wordmark Media.Slax.
- `apps/frontend/src/components/new-layout/logo.tsx` — ícone da barra lateral.
- `apps/frontend/src/app/(app)/layout.tsx` — manifest, apple touch icon, theme-color e
  `googleAuthEnabled`.
- `libraries/react-shared-libraries/src/helpers/variable.context.tsx` — flag de Google.
- `libraries/react-shared-libraries/src/translation/i18n.config.ts` — `fallbackLng: 'pt'`.
- Títulos/metadata de páginas principais — prefixo Media.Slax.
- `apps/frontend/public/media-slax/`, `favicon.ico`, `favicon.png`, `manifest.json` —
  assets de marca/PWA.
- `apps/frontend/src/components/launches/connect.link.tsx` e a página de preview — logo
  alterado para o ícone Media.Slax.

Alterações de IA e de timeout do Nginx interno estão em [IA.md](IA.md) e
[OPERACOES.md](OPERACOES.md).

## Responsividade e acessibilidade

- O layout responsivo é o do Postiz; o painel de marca é ocultado abaixo de `lg`, mas o
  slogan permanece visível sob o logotipo.
- O texto alternativo da marca é “Media.Slax” na barra lateral; o ícone decorativo ao lado
  do wordmark é marcado como decorativo.
- O login mantém foco, labels e o fluxo de teclado do Postiz.

## Reaplicação em atualizações do Postiz

1. Atualize o código upstream em `postiz/` a partir de uma versão/tag compatível.
2. Reaplique os arquivos listados acima; as mudanças estão no próprio fork versionado.
3. Reconstrua a imagem com `sudo ./scripts/deploy.sh build`.
4. O deploy sincroniza os assets públicos para `/var/www/media-slax` (Nginx).
5. Valide login, títulos, favicon, manifest, botão Google (se configurado) e o endpoint de
   IA.

## Licença e atribuições

O Postiz é AGPL-3.0. O código-fonte modificado está em `postiz/` e o aviso de licença
original foi preservado. Os nomes/logos das redes sociais pertencem aos seus respectivos
donos. Os ícones de marca Media.Slax/Slax são ativos do proprietário.
