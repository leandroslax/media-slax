# Inteligência artificial — Media.Slax

**Atualizado em 20/12/2026.** Este documento descreve o que foi realmente integrado e
testado. Nada aqui deve ser lido como disponível sem a verificação indicada.

## Provedor

O Media.Slax usa a **mesma API NVIDIA do Agent Office**:

| Item | Valor |
|---|---|
| Endpoint | `https://integrate.api.nvidia.com/v1` |
| Modelo padrão do código | `nvidia/nemotron-3-ultra-550b-a55b` |
| Modelo em uso (20/12/2026) | `nvidia/nemotron-3.5-lightning-30b-a3b` — fallback temporário |
| Chave | a credencial NVIDIA do Agent Office, somente no host |
| Cliente no Postiz | cliente compatível com OpenAI (contrato original do Postiz) |
| OpenAI | **não é usado** |

Os nomes `OPENAI_API_KEY`, `OPENAI_BASE_URL` e `OPENAI_API_BASE` são mantidos porque o
código original do Postiz usa o SDK/contrato OpenAI. O endereço configurado é a NVIDIA,
não a OpenAI. O modelo de texto é ajustável por `MEDIA_SLAX_TEXT_MODEL`.

Variáveis no `production.env` (sem os valores neste documento):

```env
OPENAI_API_KEY=<chave NVIDIA>
OPENAI_BASE_URL=https://integrate.api.nvidia.com/v1
OPENAI_API_BASE=https://integrate.api.nvidia.com/v1
MEDIA_SLAX_TEXT_MODEL=nvidia/nemotron-3.5-lightning-30b-a3b
# fallback atual; o padrão do código é nvidia/nemotron-3-ultra-550b-a55b
```

### Fallback temporário (20/12/2026)

O modelo `nvidia/nemotron-3-ultra-550b-a55b` retornou `DEGRADED` na NVIDIA
(`HTTP 400 — DEGRADED function cannot be invoked`). O Agent Office e o Media.Slax foram
temporariamente configurados com `nvidia/nemotron-3.5-lightning-30b-a3b`, que respondeu à
API e aceitou tool calls. Reverter os dois para o Ultra quando a função voltar; no
Media.Slax o ponto de troca é `MEDIA_SLAX_TEXT_MODEL` no `production.env`.

## O que foi implementado no fork

- Modelos de texto hardcoded do Postiz (`gpt-6.2-sol`) substituídos por
  `MEDIA_SLAX_TEXT_MODEL`/NVIDIA nos fluxos de texto.
- Chamadas de texto do `OpenaiService` enviam
  `chat_template_kwargs: { enable_thinking: false }` à NVIDIA. Sem isso, o modelo de
  raciocínio gastava dezenas de segundos por chamada e o endpoint de thread estourava o
  timeout interno do Nginx do Postiz.
- Nginx interno do Postiz com `proxy_read_timeout 300s`, `proxy_send_timeout 300s` e
  `proxy_buffering off` para `/api/`, permitindo geração/streaming de IA mais longos.
- Nginx do host e timeout de API ajustados de forma equivalente.

## Testes realizados

Diretos na API NVIDIA, com a chave do host:

- `GET /models` → 200, incluindo `nvidia/nemotron-3-ultra-550b-a55b`.
- `POST /chat/completions` → 200; geração de legenda em português e resposta JSON
  estruturada (`json_schema`) funcionaram.
- `POST /responses` → 200.
- `chat_template_kwargs.enable_thinking=false` → resposta sem tokens de raciocínio e
  bem mais rápida.
- `POST /images/generations` → **404** (o endpoint OpenAI-compatible de imagens não
  existe nessa API NVIDIA).

No Postiz, ponta a ponta:

- `POST /api/posts/separate-posts` autenticado, usando o modelo NVIDIA, retornou 201 e
  dividiu o texto em posts. O primeiro teste falhou pelo timeout de 60s do Nginx interno;
  depois do aumento para 300s passou em 37,8s. Com o no-thinking aplicado nas chamadas do
  `OpenaiService`, o teste final da imagem entregue retornou **201 em 6,0s**; a revalidação
  posterior, já com o link de código-fonte no login, retornou **201 em 1,9s**.
- O fluxo de geração de posts (`POST /api/posts/generator`) foi executado em 19/12/2026:
  retornou 201 e emitiu os eventos de geração até `post-time` em **80,5s**, sem evento de
  erro. A renderização final dos cards no navegador não foi capturada nesta auditoria.
- Em 20/12/2026, com o fallback `nvidia/nemotron-3.5-lightning-30b-a3b`,
  `POST /api/posts/separate-posts` retornou 201 em 0,7s.
- Login, APIs autenticadas, biblioteca de mídia (upload e exclusão autenticados) e
  endpoints de usuário foram testados com a conta do proprietário.
- O endpoint de imagens e o fluxo de imagens **não são considerados operacionais**.

## Limitações reais

1. **Imagens:** o Postiz usa a rota de imagens do provedor OpenAI (`gpt-image-*`). O
   endpoint NVIDIA configurado não oferece essa rota. Não há DALL-E, geração de imagem
   por IA nem provedor alternativo (FAL/RunPod) configurado. Não trate os botões de
   imagem como funcionais até configurar um provedor de imagem compatível.
2. **Áudio/Whisper/TTS:** esta versão/configuração do Postiz não tem um provedor de
   transcrição ou TTS configurado. `generateVoiceFromText` no código gera apenas o texto
   de fala para o HeyGen; não é um TTS local nem uma transcrição. HeyGen/RunPod/Deepgram/
   ElevenLabs não estão configurados.
3. **Ollama / tela “AI Providers”:** o Postiz v2.30.0 não possui a tela de provedores de
   IA nem suporte a Ollama descrito no planejamento original dos agentes. Esse plano foi
   superado pela integração NVIDIA acima.
4. **Cota, custo e disponibilidade:** o Media.Slax compartilha a chave e a conta NVIDIA
   com o Agent Office. O Postiz não possui um limite de uso de IA específico por usuário
   nessa implantação. O consumo da API e a cota são os da conta NVIDIA; acompanhe o
   painel/contrato. Para um ambiente público, recomenda-se uma chave dedicada e/ou fechar
   o cadastro (`DISABLE_REGISTRATION=true`).
5. **Qualidade/latência:** o modelo configurado é o mesmo usado pelo Agent Office e é
   grande. Fluxos de agente/CopilotKit usam o mesmo cliente compatível com OpenAI apontado
   para a NVIDIA; eles podem ser mais lentos que o endpoint de separação de posts e não
   foram todos exercitados ponta a ponta.

## Como testar (sem expor a senha)

1. Faça login em `https://media.slax.com.br/auth/login` com a conta do proprietário.
2. Abra o editor de um post e use a ação de separar redação em thread; ou chame a API
   autenticada `POST /api/posts/separate-posts` com `{ "content": "...", "len": 100 }`.
3. O retorno esperado é JSON `{ "posts": [ ... ] }`.
4. Para verificar que não há chamadas à OpenAI, observe que o container recebe
   `OPENAI_BASE_URL=https://integrate.api.nvidia.com/v1` e a chave usada é a de
   `/home/ubuntu/.config/opencode/nvidia.key`.

Se quiser trocar o modelo de texto, altere `MEDIA_SLAX_TEXT_MODEL` no
`production.env`, rode `sudo ./scripts/deploy.sh up` e valide novamente antes de anunciar
a mudança.
