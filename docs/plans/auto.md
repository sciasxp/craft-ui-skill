# Plano: comando único `/craft-ui`

Status: passos 1 (roteamento do pedido em palavras) e 3 (`AUTO.md`: diagnóstico e proposta, uma etapa por OK) feitos em 2026-12-22; passos 2, 4 e 5 planejados. No passo 3 a migração em aberto aparece como não automatizada até o passo 2, e o estado da cadeia não é gravado até o passo 4: cada chamada diagnostica de novo. Confirmado pelo usuário em 2026-12-22: sem pedido, a skill propõe e confirma uma vez; os verbos continuam como atalhos; as etapas são encadeadas, com paradas. O resto são recomendações.

## Objetivo

Uma só chamada para aprender: `/craft-ui [o que você quer]`. A skill escolhe o fluxo e, sem pedido, descobre o que o projeto precisa. Os cinco fluxos, os gates, as capturas e as revisões não mudam: muda quem escolhe o verbo.

| Chamada | O que acontece |
|---|---|
| `/craft-ui` | retoma o run pendente ou diagnostica o projeto, propõe o plano com o custo, espera um OK e executa |
| `/craft-ui <pedido em palavras>` | escolhe o verbo, diz qual em uma linha e executa, sem diagnóstico nem etapas extras |
| `/craft-ui <verbo> ...` | como hoje |

## Fluxo

```mermaid
flowchart TD
  C["/craft-ui"] --> Q{"Pedido?"}
  Q -->|verbo| V["Fluxo atual"]
  Q -->|palavras| R["Roteia"] --> V
  Q -->|vazio| P{"Run pendente?"}
  P -->|sim| T["Retoma"]
  P -->|não| D["Diagnostica"] --> K["Plano + 1 OK"]
  K --> I["Identidade"] --> G["Migração"] --> S["Telas"] --> M["Movimento"]
```

## 1. Roteamento do pedido em palavras

Substitui a linha "No verb: infer it from the request" do `SKILL.md`. Vale a primeira linha que servir.

| O pedido | Vira |
|---|---|
| responde a uma parada pendente ("B", "aprovo 1 e 3") | retomada desse run |
| pede só avaliação ("o que está ruim em...") | `audit` |
| pede trocar a identidade | `identity new`, só nas palavras do usuário, nunca por leitura da skill |
| pergunta pela identidade ou pede para defini-la | `identity` |
| fala de animação ou transição | `motion` |
| nomeia uma tela que não existe no código | `build` |
| nomeia uma tela que existe | `refine`, com o modificador que as palavras indicam ("mais calmo" → `quieter`, "textos" → `clarify`) ou nenhum |

`build` ou `refine` passa a ser decidido por busca no código. Só pergunta quando a busca acha mais de um alvo plausível. O pedido limita o escopo: se faltar identidade, a entrega cita isso em uma linha e não a cria.

"Vazio" é o usuário digitar `/craft-ui` sem nada. Se o agente carregou a skill por causa de uma mensagem, o pedido é essa mensagem, como hoje.

## 2. Diagnóstico (chamada vazia)

Só leitura: sem build, captura ou subagente. Usa o que já existe: a detecção de `PROFILES.md`, `DESIGN.md`, `tokens.sh` e o scanner do perfil.

| Sinal | Etapa proposta |
|---|---|
| nenhuma tela no código | pergunta qual é a primeira tela; `build` com mundo novo |
| `DESIGN.md` sem `## Identity` nem regras de design equivalentes | `identity` |
| `## Identity` com plano de migração em aberto | migração |
| telas com candidatos Floor, depois Reflex | `refine` das piores, no máximo 3 por plano |
| candidatos F7 ou R13, ou mais de 3 durações ou 2 curvas (C15) | `motion` nas telas afetadas |
| nada acima | diz que não achou nada por leitura e oferece `audit` da tela de entrada |

Hits do scanner são candidatos, não defeitos: o plano escreve "12 candidatos F1", nunca "12 erros". Perfil `generic` não tem scanner nem `tokens.sh`: o plano diz isso e propõe `audit` da tela de entrada.

A proposta é uma tabela (etapa, alvo, por quê com números, custo, edita código?) e uma pergunta: tudo, só a primeira etapa, ou ajustar. O custo de `identity` já foi medido (60k por tela e plataforma). Os de `refine` e `motion` não: aparecem como "não medido" até o passo 6.

## 3. Encadeamento e paradas

Ordem fixa: identidade, migração, telas, movimento. As telas partem da identidade aprovada, e o movimento vem depois que a estrutura parou de mudar.

O OK do plano autoriza rodar as etapas e editar o código das telas listadas. Não substitui três aprovações:

1. a direção de identidade e a escrita em `DESIGN.md`;
2. os vereditos do `motion`, antes de `refine motion`;
3. gastar além do orçamento de tokens declarado.

A cadeia também para se uma etapa terminar **not ready** ou se o build do projeto falhar. Nunca pula para a próxima em silêncio.

**Lacuna atual:** `identity` escreve um plano de migração (tokens novos, troca de usos, remoção dos antigos), mas nenhum verbo o aplica no app inteiro. Sem isso a cadeia quebra entre identidade e telas. Proposta: `refine identity`, que segue a ordem de `references/identity.md` § Migration plan, troca só tokens e captura as telas do relatório antes e depois. É a única função nova do plano.

## 4. Estado

`${XDG_STATE_HOME:-$HOME/.local/state}/craft-ui/<app>-<hash do caminho do repo>/plan.md` guarda o caminho do repo, o commit, as etapas com seu estado (pendente, em curso, aguardando você, feita, pulada), a pasta de cada run e o próximo passo. O hash separa dois clones com o mesmo nome.

- Os runs da cadeia ficam nessa pasta. O `motion` hoje usa o scratchpad e se perderia entre sessões.
- Retomar relê o commit: se o código mudou, refaz o diagnóstico das etapas pendentes e mostra o que mudou.
- `/craft-ui` também acha runs antigos em `craft-ui/identity-<app>/state.md`.
- No limite de tokens, a sessão grava o estado e termina com uma linha: "abra uma sessão nova e digite `/craft-ui`".

## Arquivos

| Arquivo | Mudança |
|---|---|
| `skills/craft-ui/AUTO.md` | novo: diagnóstico, plano, cadeia e estado; carregado só na chamada vazia ou na retomada |
| `skills/craft-ui/SKILL.md` | `argument-hint` curto (`[what you want \| nothing: see what the project needs]`), § Routing antes de § Verbs, modificador `identity` do `refine` |
| `IDENTITY.md`, `MOTION.md` | pasta do run dentro de uma cadeia; as linhas de retomada passam a ser `/craft-ui`, e a forma longa continua aceita; § Applying na identidade |
| `references/verify.md` | linha `refine identity` na matriz |
| `tests/run.sh` | dois checks exigem `identity [new]` e `motion <` no `argument-hint`: passam a olhar § Verbs; novos checks de § Routing, `AUTO.md` e `refine identity` |
| `README.md`, `.pt-BR`, `.es` | Quick start só com `/craft-ui` e dois exemplos; verbos em "Atalhos", recolhidos |

Sem script novo: a contagem por tela sai da saída do scanner (`arquivo:linha [GATE]`) agrupada por arquivo.

## Ordem de implementação

1. § Routing, `argument-hint` e testes. Já entrega a chamada em palavras.
2. `refine identity` (fecha a lacuna).
3. `AUTO.md`: diagnóstico e proposta, parando no OK.
4. Estado, encadeamento e retomada.
5. READMEs nas três línguas.
6. Rodar em apps reais e medir o custo de cada etapa.

Os passos 1, 3 e 5 já formam uma versão utilizável, em que o OK executa uma etapa por vez.

## Pronto quando

- `tests/run.sh` passa, com as chamadas de hoje aceitas sem mudança.
- 14 pedidos em palavras (dois por linha do roteamento, em pt e en), cada um numa sessão limpa, escolhem o verbo esperado.
- `/craft-ui` num app sem identidade, num com identidade e telas fracas e num repo sem tela propõe o plano certo e não edita nada antes do OK.
- Uma cadeia interrompida depois da identidade retoma em outra sessão só com `/craft-ui`.

## Riscos

| Risco | Contenção |
|---|---|
| verbo errado escolhido | a linha que diz o verbo sai antes de qualquer edição; o atalho força o caminho |
| diagnóstico raso tratado como verdade | só candidatos com contagem; quem decide é o fluxo de cada etapa |
| custo surpresa | estimativa no plano, orçamento de `CLAUDE.md` respeitado, no máximo 3 telas |
| `SKILL.md` maior em toda chamada | § Routing substitui texto existente; o resto fica em `AUTO.md` |
