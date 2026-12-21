# IA — custos, cotas e disponibilidade

**Atualizado em 19/12/2026.** O detalhamento técnico e os testes estão em
[docs/IA.md](docs/IA.md).

## Resumo

| Item | Situação |
|---|---|
| Provedor | NVIDIA, mesma API/chave do Agent Office |
| Endpoint | `https://integrate.api.nvidia.com/v1` |
| Modelo de texto | `nvidia/nemotron-3.5-lightning-30b-a3b` em uso (fallback desde 20/12/2026); padrão do código: `nvidia/nemotron-3-ultra-550b-a55b` (configurável por `MEDIA_SLAX_TEXT_MODEL`) |
| OpenAI | não usado |
| Texto/threads/JSON | integrado e testado (endpoint de separação de posts) |
| Geração de imagens | **não disponível** no endpoint NVIDIA atual (404) |
| Áudio/Whisper/TTS | não configurado nesta versão |
| Quotas por usuário do Postiz | não há limite específico do Media.Slax |
| Chave dedicada | não; hoje compartilhada com o Agent Office |

## Custos e cotas

- O consumo de tokens, rate limit e cota são os **da conta NVIDIA** usada pelo Agent
  Office. O Media.Slax não separa faturamento nem quota por usuário/organização.
- Não há valores de preço embutidos neste documento; consulte o contrato/painel da NVIDIA
  para o preço do modelo em uso.
- O cadastro público está aberto. Qualquer conta criada pode consumir a chave
  compartilhada; para divulgar o site, prefira uma chave NVIDIA dedicada e/ou fechar o
  cadastro (`DISABLE_REGISTRATION=true`).
- Recomenda-se monitorar o painel NVIDIA e/ou configurar alertas de gasto. O postiz local
  não tem medição de custo de IA.

## Limites técnicos atuais

- **Imagens/vídeos por IA:** a rota de imagens do provedor OpenAI não existe na API NVIDIA
  configurada (testado; 404). O Postiz usa `gpt-image-*` para isso; não há FAL/RunPod ou
  outro provedor configurado. Não considerar a geração de imagens funcional.
- **Áudio:** não há transcrição/TTS nem conta configurada para Whisper/ElevenLabs/HeyGen.
  O código pode gerar prompt de voz para HeyGen, mas isso não é um provedor ativo.
- **Ollama/“AI Providers”:** o Postiz v2.30.0 não tem essa tela; o plano original de
  executar Ollama no painel não se aplica.
- **Latência:** o modelo 550B é grande. As chamadas de texto do `OpenaiService` usam
  no-thinking; fluxos de agente/CopilotKit usam o mesmo cliente e podem ser mais lentos.
  O timeout interno do Nginx foi ampliado para 300s.

## Testes de referência

- Direto na NVIDIA: `/models` 200; chat/completions 200; JSON schema 200; `/responses`
  200; `/images/generations` 404.
- Postiz: `POST /api/posts/separate-posts` com a conta proprietária retornou 201 e
  separou o texto. O primeiro teste (antes do ajuste de timeout) deu 504 aos 60s; após
  ampliar o timeout e aplicar no-thinking, o teste final da imagem entregue passou em
  **6,0s** (e em **1,9s** na revalidação final com o link de código-fonte). O gerador de
  posts também foi exercitado (201; eventos até `post-time` em 80,5s).
- Nenhum botão de imagem/áudio foi declarado operacional sem teste real.
- Fallback em 20/12/2026: o modelo lightning respondeu à API; `separate-posts` do Media.Slax
  retornou 201 em 0,7s. O Ultra estava `DEGRADED`.

## Recomendações

1. Chave NVIDIA dedicada ao Media.Slax e limite de cadastro/uso.
2. Para imagens/vídeos, contratar um provedor compatível com o Postiz e validar
   rota, chave, custo e limites.
3. Se quiser trocar o modelo, alterar `MEDIA_SLAX_TEXT_MODEL` e repetir os testes de
   thread, JSON e latência.
