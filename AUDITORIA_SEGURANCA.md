# Auditoria de segurança — Media.Slax

**Data:** 19/12/2026  
**Escopo:** host EC2, Compose/redes/volumes, Nginx, segredos, autenticação, backup e
configuração dos containers. Foi uma revisão de configuração e testes de acesso, não um
teste de penetração. O resumo atual e os riscos residuais estão em
[docs/SEGURANCA.md](docs/SEGURANCA.md).

## Achados corrigidos

1. **Segredos no Git:** `.env` e `secrets/mediaslax-secrets-template.env` estavam
   versionados e um ambiente divergente do container era usado. Arquivos/segredos antigos
   foram removidos; JWT, senha do PostgreSQL e senha do Redis foram rotacionados no host e
   a stack foi recriada com o env correto (`--env-file`).
2. **Ambiente incoerente:** o app usava variáveis diferentes do `.env` do projeto. Agora
   `/home/ubuntu/.config/media-slax/production.env` (0600) é a fonte explícita.
3. **Temporal UI quebrada:** executava como root com `cap_drop: ALL` e não conseguia
   escrever `config/docker.yaml`. Corrigido com `user: "5000:5000"` e healthcheck.
4. **Rate limit bloqueando assets:** o limite no nível do server derrubava chunks do
   Next.js. Removido; agora só `/api/` e `/api/auth` têm limite.
5. **IA estourando timeout:** Nginx interno do Postiz com 60s causava 504. Ajustado para
   300s e streaming sem buffering; no-thinking ativado no `OpenaiService`.
6. **Botão Google sem OAuth:** o login social aparecia sem credenciais. O fork só o
   renderiza quando `YOUTUBE_CLIENT_ID`/`YOUTUBE_CLIENT_SECRET` existem.
7. **Backup sem credencial correta:** unidade antiga usava senha placeholder. Reescrita
   para ler o env protegido; backup e restore testados.
8. **Credencial administrativa de teste:** convertida em conta própria
   `admin@slax.com.br`, com senha rotacionada e sessões invalidadas.

## Achados/riscos residuais

| Achado | Severidade | Observação |
|---|---|---|
| Cadastro público + chave NVIDIA compartilhada | Alta | Custo/abuso de IA; recomendada chave dedicada e/ou `DISABLE_REGISTRATION=true` |
| Imagens por IA não suportadas pelo endpoint atual | Média para o escopo original | rota `/images/generations` 404; sem provedor alternativo |
| Usuário de banco da aplicação com privilégios amplos | Média | role dedicada ideal |
| Maioria dos containers como root | Média | revisar imagens/usuários e user namespaces |
| Off-site ausente | Média | perda do host leva dados + backup local |
| Chave GPG privada no host | Média | exportar para cofre/offline e remover |
| Termos/privacidade ainda do Postiz | Média | fornecer documentos próprios |
| Sem e-mail/ativação | Baixa/Média | recuperação de senha/convites não funcionam |
| Sem monitoramento externo/alertas | Média | só healthchecks locais |
| OAuth social não configurado | Alta para publicação | bloqueia a função de postar |
| Certificado TLS | Baixa | renovação certbot; validar timer antes do vencimento |
| Docker user namespaces desativado | Baixa | mudança global; avaliar |
| `OPENAI_*` em variáveis | Informativo | nomes são contrato do Postiz; endpoint é NVIDIA |

## Evidências

- Login e APIs autenticadas: 200; sem cookie: 401.
- PostgreSQL/Redis autenticando com credenciais rotacionadas.
- `nginx -t` OK; HTTPS e HSTS ativos; `/media-slax/*` 200 sem login.
- Backup: execução, criptografia e restauração de dump em banco descartável.
- Containers: 7 healthy; UI Temporal local.
- `git` final: sem `.env`/segredos (verificação de segredos recomendada antes de cada
  push).

## Recomendações prioritárias

1. Fechar cadastro público ou usar chave NVIDIA dedicada e alertas de gasto.
2. Fazer backup off-site criptografado e testar restore.
3. Remover a chave GPG privada do host/guardá-la offline.
4. Reduzir privilégios do usuário de banco e revisar containers root.
5. Publicar termos/privacidade próprios.
6. Monitorar logs, healthchecks, certificado e consumo de IA.
7. Repetir os testes de login, backup, Nginx e OAuth após cada mudança relevante.
