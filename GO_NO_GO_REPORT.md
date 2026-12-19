# Relatório de entrega / Go-No-Go — Media.Slax

**Data:** 19/12/2026  
**Decisão:** **GO para o escopo funcional entregue**, com pendências externas
explicitamente abertas. A publicação em redes sociais e a IA de imagem/áudio **não** estão
operacionais e não são declaradas como prontas.

## Critérios e estado

| Critério | Estado | Evidência/observação |
|---|---|---|
| Site HTTPS `media.slax.com.br` | ✅ | Nginx/TLS; login e assets testados |
| Postiz v2.30.0 isolado do Social.Slax | ✅ | Compose, redes, volumes e portas próprios |
| Marca Media.Slax (logo, login, favicon, PWA, PT-BR) | ✅ | imagem customizada; HTML de login e assets 200 |
| Autenticação e conta do proprietário | ✅ | login 200; `/api/user/self` e organizações 200 |
| API de mídia/biblioteca | ✅ | upload autenticado testado (ver CHANGELOG) |
| Agendamento/Temporal | ✅ engine | containers healthy; publicação externa não testável sem OAuth |
| OAuth social | ⏳ pendente | nenhum app/credencial; callbacks corretos em docs/OAUTH.md |
| IA de texto NVIDIA | ✅ testada | separação de posts: 201 em 6,0s (revalidação: 1,9s); gerador: 201, eventos em 80,5s |
| IA de imagem/vídeo | ❌ | rota de imagens NVIDIA 404; sem provedor alternativo |
| IA de áudio/TTS | ❌ | sem provedor configurado |
| Backup e restore | ✅ (DB) | backup GPG e restauração do dump principal testados |
| Segurança de segredos | ✅ com ressalvas | `.env`/template removidos, segredos rotacionados |
| Documentação/reprodutibilidade | ✅ | README, docs e fonte do app no repositório |
| Termos/privacidade próprios | ⏳ | links do Postiz ainda no formulário |
| Off-site/monitoramento | ⏳ | não configurados |

## Pendências externas

1. Criar apps OAuth e obter aprovações/credenciais de Meta (Facebook/Instagram/Threads),
   Google/YouTube, TikTok, LinkedIn, X e Pinterest (e extras desejados).
2. Decidir sobre cadastro público; hoje `DISABLE_REGISTRATION=false` e a chave NVIDIA é
   compartilhada com o Agent Office. Para divulgação, usar chave dedicada e/ou fechar o
   cadastro.
3. Se geração de imagem/vídeo/áudio entrar no escopo: contratar provedor compatível e
   testar; a API NVIDIA configurada cobre texto.
4. Configurar e-mail/Resend, Stripe, S3/R2 off-site e monitoramento se forem necessários.
5. Endurecimento: roles de banco mínimos, containers não-root, user namespaces, cofre de
   segredos, remover a chave GPG privada do host, alertas.
6. Publicar termos de serviço/aviso de privacidade próprios do Media.Slax.
7. Validar em produção cada integração social e o fluxo de agendamento após as credenciais;
   não foram declarados operacionais antes disso.

## Verificações executadas

- `docker ps`: 7 containers Media.Slax healthy; Temporal UI em 127.0.0.1:8083.
- Login local, `/api/user/self`, organizações: HTTP 200.
- Backup GPG executado; dump principal decriptado e restaurado em banco descartável;
  contagens conferidas; banco de teste removido.
- Nginx: `nginx -t` OK; `/media-slax/` e `/manifest.json` servidos publicamente.
- IA: API NVIDIA testada (chat, JSON, Responses; imagens 404) e endpoint de texto do
  Postiz testado; ver docs/IA.md.
- Teste de rate limit: página/chunks não são limitados; API/auth usam `429` quando excedem
  as zonas.
- Teste de upload e exclusão de mídia autenticados (ver CHANGELOG).
- Teste do endpoint de geração de posts NVIDIA (201; fluxo de eventos concluiu sem erro).
- Limpeza de segredos: `.env`, `secrets/` e scripts com senha removidos do worktree;
  JWT/PostgreSQL/Redis rotacionados.

## Itens explicitamente fora do escopo entregue

- Publicar automaticamente em redes sociais sem credenciais/aprovações (não haveria como
  validar).
- Cobrança/Stripe, e-mails transacionais, storage externo e monitoramento.
- Garantia de SLA, pen-test formal ou conformidade LGPD/contratual (os documentos legais
  precisam ser fornecidos pelo proprietário).

## Conclusão

O Media.Slax está funcional para acesso, edição/planejamento, biblioteca de mídia e uso
de IA de texto. Para a operação completa de publicação, faltam credenciais de terceiros.
Esta entrega deixa essas dependências, limitações e procedimentos de operação/recuperação
documentados e não mascara as partes não testadas.
