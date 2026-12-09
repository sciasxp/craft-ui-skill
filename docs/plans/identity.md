# Plano: verbo `identity`

Status: planejado, não implementado (2026-12-09). Decisões abaixo são as recomendações; confirme ou ajuste antes de implementar.

## Objetivo

Varrer o app, identificar a identidade visual e de UX que ele já tem e, quando não houver uma definida, propor uma. Saída: um HTML offline com a tela atual (captura) ao lado do mock proposto, os ganhos de cada mudança e a análise de UX.

Modelo: o modo `map` da architecture-review (fluxo próprio, relatório HTML verificado por script, nada editado no app).

## Fluxo

```mermaid
flowchart LR
  P["0 Pré-voo<br/>perfil"] --> I["1 Inventário<br/>tokens + telas"]
  I --> C["2 Captura<br/>telas atuais"]
  C --> L["3 Leitura<br/>identidade + UX"]
  L -->|definida| K["4a Consolidar<br/>corrigir desvios"]
  L -->|ausente ou à deriva| N["4b Propor<br/>2 direções"]
  K --> M["5 Mocks<br/>propostos"]
  N --> M
  M --> R["6 Relatório<br/>HTML verificado"]
```

| Passo | O que faz | Reaproveita / novo |
|---|---|---|
| 0 Pré-voo | Detecta o perfil; lê `DESIGN.md`, os tokens e o tema | PROFILES.md, SKILL.md passo 0 |
| 1 Inventário | Extrator por perfil: cores, fontes, tamanhos, pesos, raios, espaçamentos, ícones, animações, com contagem de uso e onde. Os literais que os scanners acham (F1, R17) contam como desvio. Lista de telas e navegação entre elas | novo: `profiles/*/scripts/tokens.sh`, mesma saída (TSV) nos três |
| 2 Captura | 5 telas representativas (entrada, tarefa principal, detalhe, vazio ou erro, ajustes): light, dark e glance, por plataforma que vai ao ar | `ios-shots.sh`, `android-shots.sh`, `web-shots.mjs` |
| 3 Leitura | 8 eixos: paleta e papéis, tipografia, forma (raios, densidade), iconografia, movimento, voz do texto, estrutura, assinatura. Status por eixo: **definida**, **implícita**, **à deriva** ou **ausente**, com a evidência em números. UX por tela: as seis linhas do Orient (inferidas), o primeiro clique do leitor cego, achados ligados aos gates. Comparação com o "app genérico" do `## Direction` do perfil | `references/blind.md`, `references/gates.md`; novo `references/identity.md` |
| 4a Consolidar | Identidade existe: não inventa outra; propõe como fechar os desvios (14 cinzas em 5 papéis, 9 raios em 3) | regra "Project truth wins" |
| 4b Propor | Ausente ou à deriva: 2 direções no formato de `direction.md` § 4 (ideia em uma frase, app de referência, paleta com contraste calculado, tipografia, forma, movimento, assinatura, o que recusa); uma recomendada | `references/direction.md` § 4 |
| 5 Mocks | Cada tela vira mock HTML/CSS com os tokens propostos, mesmo conteúdo real e mesma estrutura, numa moldura do aparelho, light e dark. Rotulado "mock, não render" | novo: `assets/identity.html` |
| 6 Relatório | HTML offline, verificado, aberto no navegador; o caminho vai ao usuário. Grava `DESIGN.md` § Identity só depois de aprovação | novo: `scripts/check-report.mjs` |

## Conteúdo do relatório

1. **Veredito**: status da identidade por eixo, com números ("3 tons de destaque, 14 cinzas, 9 raios").
2. **Cartão da identidade atual**: amostras de cor, espécime tipográfico, raios, ícones, exemplos de texto, cada um com contagem de uso.
3. **Tela por tela**: captura atual | mock proposto | ganhos. Cada ganho diz o que muda, que achado de UX ou gate resolve e o custo (tokens e componentes tocados).
4. **Análise de UX**: as linhas do Orient, o primeiro clique do leitor cego (acertou ou não), a hierarquia (C12, C4) lida no glance.
5. **Direções propostas**, com a recomendada marcada (só no caminho 4b).
6. **Plano de migração**: ordem de troca dos tokens e telas afetadas.
7. **O que não foi verificado.**

## Arquivos

- `skills/craft-ui/IDENTITY.md`: o fluxo, carregado só por este verbo (SKILL.md ganha a linha do verbo e aponta para ele).
- `skills/craft-ui/references/identity.md`: eixos, status, regras de evidência.
- `skills/craft-ui/assets/identity.html`: modelo da página (offline, sem requisições externas, light e dark).
- `skills/craft-ui/scripts/check-report.mjs`: verificador com Playwright: nenhuma requisição externa, imagens carregam, sem erros no console, light e dark, legível a 390 px, contraste das paletas propostas (4.5:1 texto, 3:1 componentes).
- `skills/craft-ui/profiles/{apple,android,web}/scripts/tokens.sh`, com fixtures e expected em `tests/<perfil>/`.
- Contrato dos perfis: nova seção `## Identity` no PROFILE.md (onde ficam os tokens, como extrair); `tests/run.sh` passa a exigir.
- CI: job com Playwright para o `check-report.mjs`, como o `page-checker` da architecture-review.

## Decisões (recomendações)

| Pergunta | Recomendação |
|---|---|
| A "view atual" é captura real ou recriação em HTML? | **Captura real**: é evidência, e recriar a tela pode deformá-la. Só a proposta vira mock HTML. |
| Quantas telas por padrão? | **5**, com opção de o usuário nomear outras. |
| Quantas direções quando não há identidade? | **2**, uma recomendada. |
| O modo grava `DESIGN.md`? | **Não**; oferece gravar depois que o usuário aprova uma direção. |

## Ordem de implementação

1. `references/identity.md` e `IDENTITY.md` (o processo, antes de qualquer script).
2. `tokens.sh` do perfil web, fixtures e expected; depois android e apple.
3. `assets/identity.html` e `check-report.mjs`, com um relatório de exemplo como teste.
4. Seção `## Identity` nos três PROFILE.md e o check no `tests/run.sh`.
5. Job do CI; READMEs (en, pt-BR, es) com o verbo novo.
6. Rodar `identity` num app real de cada stack. Pronto quando o relatório passa no verificador e cada eixo traz evidência ou "não verificado".

Estimativa: mais de 100k tokens; comece numa sessão nova a partir deste arquivo.
