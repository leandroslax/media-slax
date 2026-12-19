# Riscos e dependências — Media.Slax

**Atualizado em 19/12/2026.** Substitui o registro preliminar (que citava OpenAI/Ollama).
O que está pendente é externo; o que foi entregue está descrito no
[GO_NO_GO_REPORT.md](GO_NO_GO_REPORT.md).

## Dependências

| Dependência | Estado | Impacto se faltar |
|---|---|---|
| Postiz v2.30.0 + stack local | ✅ operacional | — |
| Domínio/DNS/TLS `media.slax.com.br` | ✅ operacional (certificado válido) | indisponibilidade HTTPS |
| NVIDIA API (texto) | ✅ configurada; compartilhada com Agent Office | IA de texto para; limite de gasto |
| OAuth Meta (Facebook/Instagram/Threads) | ⏳ sem apps/aprovação | publicação nessas redes |
| OAuth Google/YouTube | ⏳ sem credenciais | YouTube e login Google |
| OAuth TikTok/Business | ⏳ sem credenciais/aprovação | TikTok |
| OAuth LinkedIn | ⏳ sem credenciais | LinkedIn |
| OAuth X | ⏳ sem credenciais/aprovação | X |
| OAuth Pinterest | ⏳ sem credenciais/aprovação | Pinterest |
| E-mail/Resend | ⏳ não configurado | ativação/recuperação de senha, convites |
| Stripe/cobrança | ⏳ não configurado | planos/pagamento; não é necessário para o uso interno |
| S3/Cloudflare R2 | ⏳ não configurado | off-site de mídia/backup |
| Monitoramento externo | ⏳ não configurado | detecção de incidentes |
| Provedor de imagem/vídeo por IA | ❌ não disponível na API atual | geração de imagens/vídeos |
| Áudio/Whisper/TTS | ❌ não configurado | transcrição/voz |
| Termos/privacidade próprios | ⏳ não fornecidos | conformidade/legal |

## Riscos principais

| Risco | Probabilidade | Impacto | Observação/mitigação |
|---|---|---|---|
| Cadastro público consumir a chave NVIDIA compartilhada | Alta se divulgado | Médio/Alto (custo/abuso) | Chave dedicada e/ou `DISABLE_REGISTRATION=true`; monitorar gasto |
| Aprovações OAuth demorarem ou serem negadas | Alta | Alto para publicação | Iniciar apps em paralelo; testar cada rede; manter escopo claro |
| Expectativa de imagens/vídeos por IA não atendida | Média | Médio | Comunicar limitação; contratar provedor compatível se necessário |
| Copilot/agente mais lento ou não testado ponta a ponta | Média | Baixo/Médio | Testar; usar endpoint de texto validado; timeout 300s |
| Perda do host levar dados + backup local | Baixa/Média | Alto | Backup off-site criptografado + restore testado |
| Comprometimento da chave GPG privada no host | Baixa/Média | Alto | Exportar para offline/cofre e remover do host |
| Containers root e role de banco ampla | Média | Médio | Endurecimento futuro; roles mínimas |
| Sem e-mail/ativação/recuperação | Média | Médio | Configurar Resend/SMTP antes de abrir cadastro |
| Termos/privacidade do Postiz em uso | Certa | Médio | Fornecer documentos próprios |
| Certificado expirar | Baixa | Alto | Monitorar renovação certbot |
| Dependência do modelo NVIDIA/contrato | Baixa/Média | Médio | `MEDIA_SLAX_TEXT_MODEL` configurável; testar troca; chave dedicada |
| Manutenção do fork/AGPL | Média | Médio | Fonte versionada em `postiz/`; preservar licença; acompanhar upstream |
| Dados pessoais/LGPD | Média | Médio | Definir base legal, política de privacidade e retenção com responsável |

## Observações

- **Não há OpenAI nem Ollama** nesta entrega. O cliente compatível com OpenAI aponta para a
  NVIDIA; a tela de “AI Providers”/Ollama não existe no Postiz v2.30.0.
- Nenhuma conta social foi conectada, portanto a publicação não foi validada de ponta a
  ponta.
- O registro de risco não substitui assessoria jurídica/contratual. A documentação técnica
  está em [docs/OPERACOES.md](docs/OPERACOES.md), [docs/IA.md](docs/IA.md),
  [docs/OAUTH.md](docs/OAUTH.md) e [docs/SEGURANCA.md](docs/SEGURANCA.md).
