# Plano: verbo `motion`

Status: planejado, não implementado (2026-12-15). Confirmadas pelo usuário em 2026-12-15: verbo `motion` mais modificador `refine motion`; v1 com processo, gates e web; relatório em Markdown. As demais decisões abaixo continuam recomendações.

Passo 1 da ordem de implementação feito em 2026-12-15: `references/motion.md` e `MOTION.md` escritos, APIs confirmadas (§ APIs por perfil). Passo 2 feito no mesmo dia: C14 a C16 e a nota em F7 em `references/gates.md` e nos três `gates.md`, `tests/run.sh` com 46 `ok`. Desvio do plano: os três são classe **J**, não J,V. Um gate V entraria na lista de todo `build` e `audit` (e quebraria o teste `v-gates core`) sem que uma captura parada possa mostrá-lo; o revisor do `motion` os julga pelas tiras (MOTION.md passo 7). Passo 3 feito: `## Motion` nos três `PROFILE.md` (e na tabela do contrato de `PROFILES.md`), `Motion` exigido em `tests/run.sh` com dois checks do verbo, linha do verbo em `SKILL.md` e nos três READMEs (48 `ok`). O modificador `refine <alvo> motion` não entrou: é o passo 5, e `MOTION.md` passo 8 o cita até lá. Passo 4 feito só no web, como o escopo da v1 pede: shots `film` e `film-reduced` em `web-shots.mjs` (`ACT=<módulo>` é a interação; grava `.webm`, um `.txt` com cada animação que rodou e os tempos dos quadros, e a tira), `scripts/filmstrip.sh`, `tests/film.sh` (7 `ok`, rodado aqui com Playwright e ffmpeg; entra no job `report-checker` do CI, que não rodou). Apple (`rocketsim video`) e Android (`adb`, não instalado aqui) ficam para a v2. Limites medidos: uma animação que começa e termina num único quadro não é registrada, e a duração de movimento por script quadro a quadro só se lê na tira. Passo 5 feito: modificador `refine <alvo> motion <pasta do run> [números]` no `SKILL.md`, linha `refine motion` na matriz do `verify.md`, `MOTION.md` § Applying (checagem de vereditos obsoletos antes de editar, só o que foi aprovado, o mesmo filme depois, um round) e os READMEs. O `motion` passou a guardar o `ACT` de cada momento em `<run>/act/`. Nunca executado num app. Passo 6 em andamento: o `motion` rodou em `panel-flow.github.io` (landing web; o `openswarm` que eu recomendara não tem tela e foi descartado), relatório com 9 vereditos (4 `animate` ou `fix`, 3 `remove`, 3 `leave`) em `<scratchpad>/motion-panel-flow/motion.md`, fora do repo; o revisor (passo 7, subagente sem transcrição) devolveu `fix` com 8 achados, todos aceitos: sinal da entrada do hero sem quadro que o mostre (marcado não verificado), o handler JS de scroll apaga-se em vez de ganhar um ramo `matchMedia`, o 150 ms de saída vira `calc(var(--duration-base)*.75)` para caber em C15, o botão do menu sem sinal de estado ganhou `aria-expanded` e a troca barras para X, M5 e M6 passam a citar R13 e levam também o `transition: all`, M9 sai e M7 cita o filtro 1. `refine motion` aplicado em 2026-12-15 na branch `motion-pass` de `panel-flow.github.io` (só `_src/landing.html`, páginas regeradas; `build-landing --check`, `check-site` e 80 testes passam), mesmo filme depois: hover 100 ms em propriedades nomeadas e sem lift sob reduced, menu 200 ms entra e 150 ms sai, scroll de âncora só por CSS e parado sob reduced (medido por `scrollY`), `fade-up` só no hero e sem `transform` sob reduced. A tira do menu achou um defeito do próprio apply (o layout do menu estava só em `.open`, então na saída os links saltavam para a barra por 150 ms), corrigido movendo o layout para a regra base. Achados da ferramenta: o relógio dos quadros adianta o log em 0,1 a 0,3 s (citar o primeiro e o último quadro alterado, não o início do log) e o `ACT` do menu precisa abrir e fechar para o filme mostrar a saída. Limites: só `index.html` filmado, só Chromium, a entrada do hero no carregamento não aparece em tira, e a branch local está 8 commits atrás de `origin/main`. Apple feito em 2026-12-15: shot `film`/`film-reduced` em `profiles/apple/scripts/ios-film.sh` (`rocketsim video record` a 60 fps, `ACT` e `SETUP` em shell, Reduce Motion ligado por `defaults write` e lido de volta pelo app Ajustes do simulador, restaurado ao sair), linha no `verify.md` do Apple, `tests/run.sh` com 50 `ok`. Rodado em `webnovel-connection` (iPhone 17, iOS 27.2): relatório com 8 momentos, 3 `animate` ou `fix`, sem edição do app, revisor não rodado. Achados da ferramenta: sem log de animações no Apple, então duração só pela tira (uma janela mais fina cortada do mp4 resolveu o M4 em um quadro de 33 ms); o início do `ACT` na gravação é uma janela de ~0,6 s; o push do sistema não muda sob Reduce Motion, então o par não distingue a configuração; o `rocketsim` só enxergou o simulador depois de reiniciar o RocketSim. Revisor do Apple: a primeira rodada leu só as tiras (estourou o limite de chamadas antes da tabela), a segunda recebeu regras, tabela e código colados e devolveu `fix` com 8 achados, todos aceitos; `refine motion` aplicado na branch `motion-pass` de `webnovel-connection` (`Motion.swift` com `base` 200 ms e `exit` 150 ms, troca do ícone com `.symbolEffect(.replace)`, aviso de chave com entrada e saída, a barra inferior animando junto; 884 testes passam), sem commit por haver mudanças do usuário no mesmo arquivo. Medido por diferença de quadros a 60 fps: o aviso foi de um quadro para uma rampa de cerca de 230 ms e, sob Reduce Motion, continua um corte; o ícone ficou em cerca de 350 ms (o do sistema). Achados da ferramenta: o revisor precisa da tabela colada no prompt, não em arquivo; uma janela fina cortada do mp4 resolve o que a tira de 16 quadros não mostra; a diferença de quadros por região separa o que a tira só sugere, mas não separa duas animações que se sobrepõem (o menu de contexto e o scroll). Limites: o glide da régua e a duração do scroll não foram resolvidos, a saída do aviso nunca foi filmada. Android feito em 2026-12-15: a máquina não tinha SDK; instalei JDK 17, command-line tools, platform-tools, emulador e imagem API 35 (Homebrew e sdkmanager, com autorização), criei o AVD `craft-motion` e o Gradle. Shot `film`/`film-reduced` em `profiles/android/scripts/android-film.sh` (`adb shell screenrecord`, animator, transition e window scale a 0 como "Remove animations", restaurados ao sair) e `android-tap.sh` (toque por texto via uiautomator), linha no `verify.md` do Android, `tests/run.sh` com 51 `ok`. Rodado num app de amostra escrito para a rodada (`motionsample`, Compose, uma tela com erros plantados), não num app real: 2 `animate`, 1 `fix`, 1 `remove`. Revisor do Android (uma rodada, com regras, tabela e código colados no prompt): `fix` com 8 achados, aplicados só ao relatório. O principal: o "Saved" entra no meio da coluna e empurra as linhas de baixo em ~24 px, então o `fadeIn` sozinho ainda salta (C14); o veredito passou a `expandVertically` + `fadeIn`. Os filmes sob escala 0 de M1, M2 e M4 não provam nada (o de M4 começa depois do toque, o de M2 não mostra o parágrafo): o caminho reduzido ficou **não verificado** e a medida de 433 ms foi retirada, porque a tira com quadros a ~0,39 s não a resolve. Também corrigidos: curva citada que não era a do § 5, 200 ms em modo Operate, sinal único de cor no M4, `saved` sem reset, linha do ripple do sistema. Medido por diferença de quadros no vídeo: o ponto que pulsa muda em 115 de 265 quadros e em 2 sob escala 0; o ponto que pulsa muda em 115 de 265 quadros e em 2 sob escala 0. `refine motion` aplicado no app de amostra em 2026-12-16, todos os veredictos (M1, M2, M4, M5): três durações (100, 150, 200 ms) e duas curvas (padrão `(0.2, 0, 0, 1)` e uma mola de efeitos com amortecimento 1), ponto pulsante apagado, `saved` com reset e saída, rótulo "Selected". Refilmado com a mesma interação: M1 167 ms (spec 100), M2 entra 233 ms (spec 200) e sai 100 ms (spec 150), M4 117 ms (spec 100); sob escala 0 são cortes de 1 a 3 quadros e os filmes agora são válidos. As durações fora da spec não foram separadas entre a cauda da mola e os quadros irregulares do emulador. O revisor da aplicação não rodou; o `tokens.sh` não vê constantes privadas de Kotlin (`private const val`), então a recontagem de C15 foi por leitura. Achados da ferramenta: o macOS tem bash 3.2 (sem `declare -A`, o script quebrou na primeira rodada); `screenrecord` só grava quadro quando a tela muda e o emulador sem GPU dá quadros irregulares, então a duração vale ±50 ms e o `FILM_TAIL` precisa ser maior para animações de cerca de 1 s; o layout muda se o app muda, então a região de medida se confere numa captura antes. Limites: app de amostra, só emulador, só API 35. A execução achou um defeito na própria ferramenta: tiras de 200 px ilegíveis em viewport largo, corrigido com `ROWS` no `filmstrip.sh` e 4 por 2 quadros de 360 px no `web-shots.mjs`; `MOTION.md` está ligado ao `SKILL.md` desde o passo 3 (linha do verbo, `argument-hint`); `tests/run.sh` (49 `ok`) e `tests/film.sh` (7 `ok`) passam em 2026-12-15.

**v1** = passos 1 a 5 da ordem de implementação, com o shot `film` e a execução real só no perfil web. Apple e Android: processo, gates e `## Motion` escritos, captura de filme adiada para a v2.

## Objetivo

Dado um alvo (tela ou fluxo), listar cada momento em que algo muda na tela, decidir quais merecem animação (com função, duração, curva e API da plataforma) e quais ficam sem, ou perdem a que têm. Saída: um relatório com um veredito por momento e a especificação de motion do app. O verbo só avalia; aplicar passa por `refine <alvo> motion`, que já tem captura, revisão e gates.

Princípio: **o excesso é gateado, a falta é acabamento.** Hoje a skill pune motion demais (R13, F7) e o HIG manda evitá-lo em interações frequentes. Um modo de animação que sai adicionando motion contradiz isso. Por isso a ausência vira Finish (C14, nunca bloqueia) e todo veredito `animate` precisa de uma função e passar nos filtros abaixo.

## Regra de decisão

Um momento ganha animação só se cumprir **uma função** e passar nos **cinco filtros**.

| Função | Pergunta que responde | Fonte |
|---|---|---|
| Feedback | O sistema registrou minha ação? | NN/g (micro-interação), HIG (feedback breve e preciso) |
| Continuidade | De onde veio isto, para onde foi? | HIG (movimento coerente com o gesto), Material (shared element), WWDC24 (zoom) |
| Mudança de estado | O que mudou? | C1 (números), C8 (placeholder com a forma da tela) |
| Manipulação direta | O conteúdo segue meu dedo e pode ser redirecionado? | WWDC18 803 (interrompível, redirecionável, molas) |
| Progresso | Está trabalhando? | R12, R25 (operação acima de ~1 s sem progresso) |
| Assinatura | O único momento deste app | direction.md (uma por tela) |

Filtros (qualquer "não" vira `leave`):

1. **Frequência**: o usuário passa por isto muitas vezes por dia? Então nenhum movimento, ou no máximo ~100 ms (HIG: "evite movimento em interações frequentes"; NN/g: quanto mais frequente, mais curta).
2. **O sistema já faz?** Controle padrão, push/pop, sheet, pull-to-refresh: não reinventar (R9, R10).
3. **Bloqueia?** Nunca esperar a animação acabar para agir (HIG: "deixe cancelar o movimento"). Gesto: segue o dedo e é interrompível.
4. **Tem caminho reduzido?** Crossfade ou corte (F7). Sem isso, não entra.
5. **O movimento é o único sinal?** Então falha: par com texto, símbolo ou háptico (HIG; F12 por analogia).

## Momentos avaliados

A lista que responde "quais ações poderiam ter animação". Durações e curvas na próxima seção.

| Momento | Função | Veredito padrão | Observação |
|---|---|---|---|
| Toque em controle próprio (botão, chip, linha) | Feedback | animate, 50 a 100 ms, estado pressionado | Controle do sistema já tem: `leave` (R10) |
| Toggle, checkbox, switch próprio | Feedback | animate, ~100 ms | NN/g: ~100 ms parece imediato |
| Troca de aba | Continuidade | leave ou crossfade | Frequente; empurrar conteúdo lateral só se a ordem das abas for espacial |
| Lista → detalhe com capa ou miniatura visível | Continuidade | animate, transição compartilhada 300 a 450 ms | Só quando há elemento de origem; interrompível; voltar também anima |
| Sheet, diálogo, popover | Continuidade | leave (sistema) | Se custom: entrada um pouco mais longa que a saída (NN/g: 300 ms entra, 200 a 250 sai) |
| Inserir, remover, reordenar linha | Mudança de estado | animate, 200 a 300 ms | O usuário rastreia o que moveu; remoção com desfazer (F17) |
| Expandir e recolher (disclosure, "ver mais") | Mudança de estado | animate, ~200 ms, altura | Evita o salto de layout |
| Número que muda (contagem, preço, timer) | Mudança de estado | animate como número, ≤300 ms | C1: dígitos tabulares; sem animar o que muda a cada segundo |
| Carregando → carregado | Mudança de estado | animate: placeholder com a forma da tela, crossfade para o conteúdo | C8, R12; abaixo de ~100 ms sem indicador; evidência de que skeleton "parece mais rápido" é mista (Viget), então não prometer ganho de velocidade |
| Imagem que chega | Mudança de estado | animate, crossfade 150 a 200 ms sobre cor de fundo da imagem | Sem pulo de layout |
| Ação concluída (salvar, copiar, enviar) | Feedback | animate: símbolo ou toast, 150 a 250 ms, mais háptico | R25 (resultado invisível); C3 |
| Erro de validação aparece | Feedback | animate altura e opacidade, ~150 ms | O texto e o símbolo carregam o aviso, o movimento só suaviza o salto (F12, F16) |
| Troca de ícone de estado (play↔pause, favoritar) | Mudança de estado | animate, 150 a 250 ms | Efeito de símbolo da plataforma |
| Arrastar para dispensar, gaveta, sheet redimensionável | Manipulação direta | animate com mola, velocidade do gesto preservada | R24: precisa de controle visível equivalente |
| Rolagem (título que encolhe, cabeçalho) | Continuidade | leave, ou o sistema | Movimento atrelado à rolagem só em modo Experience |
| Hover e foco no desktop | Feedback | animate, ≤100 ms | C7 |
| Onboarding, paywall (visto uma vez, modo Persuade) | Assinatura | animate, até ~500 ms, **um** momento | R13 proíbe a mesma entrada em todo elemento |
| Troca de aparência claro/escuro | Mudança de estado | crossfade do sistema | Não animar à mão |
| Ação por teclado repetida (desktop) | n/a | leave | Inferência a partir do filtro de frequência, não de fonte direta |
| Loop ocioso decorativo | n/a | **remove** | R13; só progresso ou vivo é isento |

Veredito possível por momento: `animate` (função, token de duração, curva, API), `leave` (motivo: filtro que reprovou), `remove` (motion existente que falha R13 ou F7), `fix` (existe mas é longa demais, bloqueia ou não tem caminho reduzido).

## Valores

Fontes lidas direto: HIG Motion (página inteira), NN/g "Animation Duration" (trechos), docs de motion do Material (repositório oficial do Android). O resto vem de resumos e precisa de confirmação antes de virar regra (§ Não verificado).

- **Duração** (NN/g): a maioria entre 100 e 500 ms; ~100 ms para feedback simples; 200 a 300 ms para mudança grande de tela; buscar "o menor tempo que não incomoda", pois animação longa demais é bem mais comum que curta demais; entrar um pouco mais lento que sair. Material tem 16 degraus de 50 a 1000 ms e diz que a duração cresce com a área percorrida. R13 já limita feedback a ~0,5 s.
- **Curvas** (Material): standard `cubic-bezier(0.2, 0, 0, 1)`, desacelerada para entrar `(0, 0, 0, 1)`, acelerada para sair `(0.3, 0, 1, 1)`.
- **Molas** (Material, repositório oficial): spatial com amortecimento 0,9 e rigidez 1400 (pequeno), 700 (parcial) e 300 (tela cheia); efeitos (cor, opacidade) com amortecimento 1.
- **Conjunto padrão proposto** quando o projeto não define o seu (escolha minha, não de fonte): 3 durações, **100 / 200 / 300 ms**; 2 curvas, a standard e uma mola para tudo que o dedo conduz; entrada e saída diferem só na duração (saída ≈ 0,75× a entrada). Cumpre o eixo Motion de `references/identity.md` (no máximo 3 durações e 2 curvas). Se o app já tem tokens de motion, vencem (SKILL.md § Project truth wins).

## Fluxo

```mermaid
flowchart LR
  P["0 Pré-voo<br/>perfil"] --> O["1 Orient<br/>modo, frequência"]
  O --> I["2 Inventário<br/>motion atual"]
  I --> M["3 Momentos<br/>onde algo muda"]
  M --> J["4 Veredito<br/>função + 5 filtros"]
  J --> S["5 Spec<br/>tokens, APIs"]
  S --> F["6 Filme<br/>antes e reduzido"]
  F --> R["7 Revisão<br/>olhos novos"]
  R --> H["8 Relatório"]
```

| Passo | O que faz | Reaproveita / novo |
|---|---|---|
| 0 Pré-voo | Detecta o perfil; lê `DESIGN.md`, tokens, `## Motion` do perfil | PROFILES.md, SKILL.md passo 0 |
| 1 Orient | As seis linhas. O **Mode** manda: Operate com uso repetido tende a quase nada; Persuade pode ter uma assinatura | SKILL.md passo 1 |
| 2 Inventário | Linhas `motion` de `tokens.sh`, hits F7 e R13 do scanner, shot `motion` (web), leitura de `withAnimation`, `AnimatedVisibility`, `transition` no código do alvo. Status do eixo Motion (definido, implícito, à deriva, ausente) | `profiles/*/scripts/tokens.sh`, scanners, `references/identity.md` |
| 3 Momentos | Todo ponto em que algo aparece, some, move, redimensiona ou troca de valor: os estados do passo 3 do SKILL.md (carregando, vazio, erro, populado), o caminho Success e o Risk do Orient, os gestos | Orient, estados já exigidos |
| 4 Veredito | Um por momento, pela regra de decisão, citando função, filtro e gate | novo `references/motion.md` |
| 5 Spec | Tokens de duração e curva, e por momento a API da plataforma e o caminho reduzido | `## Motion` do perfil |
| 6 Filme | Para cada momento `animate` e cada `fix` (teto de 5 por tela): gravação curta e tira de quadros, antes e com movimento reduzido | novo shot `film`, `scripts/filmstrip.sh` |
| 7 Revisão | Subagente sem transcrição, com as tiras e a spec: cada veredito tem função e filtro? Algum `animate` contradiz R13? | `references/review.md` |
| 8 Relatório | `<run>/motion.md`: tabela de vereditos, spec, o que não foi verificado | formato do hand-off |

## Evidência: uma captura parada não mostra movimento

O ponto frágil do plano. A skill inteira trabalha com PNG; movimento exige outra evidência.

- **Shot `film`** (novo, `references/verify.md`): grava uma interação do caminho Success ou de um estado, ~2 s. Derivado, como o `glance`: `scripts/filmstrip.sh` corta 6 a 8 quadros com `ffmpeg` (já instalado aqui em `/opt/homebrew/bin/ffmpeg`) e monta uma tira. Quem lê é o revisor, não a thread que constrói (regra do verify.md).
- **Apple**: `rocketsim video` grava o simulador para stdout; a interação, por `rocketsim interact`, como o `CLAUDE.md` do usuário exige.
- **Android**: `adb shell screenrecord`. `adb` não está instalado nesta máquina, então esse caminho não pôde ser testado aqui.
- **Web**: medida direta, sem vídeo: `document.getAnimations()` já é lido pelo `web-shots.mjs` (shot `motion`); estender para registrar `duration` e `easing` por momento disparado. Vídeo do Playwright como complemento.
- **Duração medida**: web, exata pelo tempo da animação; Apple e Android, pelo primeiro e último quadro com mudança, com erro de ±1 quadro (≈17 ms a 60 fps).
- **Movimento reduzido**: web, `reducedMotion: 'reduce'` do Playwright; Android, escala de animação 0 (`settings put global animator_duration_scale 0`); Apple, `ReduceMotionEnabled` pode ser definido, mas o `verify.md` do perfil já manda verificar F7 pelo código. Mantém-se assim e entra em "não verificado".
- **Continua fora do alcance do shell** (como já dizem os perfis): sensação de gesto, háptico, desempenho em aparelho real. O relatório os lista.

## Gates

Nenhum gate novo é Floor ou Reflex: a skill já pune o excesso. Entram três de acabamento e uma nota.

| ID | Gate | Classe |
|---|---|---|
| C14 | Continuidade: o que aparece, some, move ou redimensiona por mudança de estado (inserir ou remover linha, expandir, erro que empurra o layout) não salta: transição de até ~300 ms, saída mais curta que a entrada | J |
| C15 | Motion como sistema: no máximo 3 durações e 2 curvas, vindas de tokens; frequente = nenhuma ou ≤~150 ms | J |
| C16 | Movimento não bloqueia: a ação seguinte vale durante a animação; movimento de gesto segue o dedo e pode ser redirecionado | J |
| nota em F7 | O movimento nunca é o único portador de informação (HIG) | — |

Tocam: `references/gates.md`, `gates.md` dos três perfis (leitura por plataforma), `scripts/v-gates.sh` (lê a coluna Classe; rodar após editar), `tests/run.sh`.

## APIs por perfil

Para a seção `## Motion` de cada `PROFILE.md` (passo 3). Confirmadas em 2026-12-15 nas páginas oficiais, salvo onde indicado.

- **SwiftUI** (páginas de developer.apple.com): `withAnimation(_:_:)`; `.transition(_:)` (iOS 17); `.contentTransition(_:)` e `ContentTransition.numericText(countsDown:)` (iOS 16); `.matchedTransitionSource(id:in:)` com `.navigationTransition(.zoom(sourceID:in:))` (iOS 18, macOS 15, visionOS 2); `.symbolEffect(_:options:isActive:)` (iOS 17); `.sensoryFeedback(_:trigger:)` (iOS 17, macOS 14); `.scrollTransition(_:axis:transition:)` (iOS 17); `PhaseAnimator` (iOS 17); `Animation.snappy`; `@Environment(\.accessibilityReduceMotion)` ("a UI deve evitar animações grandes, sobretudo as que simulam a terceira dimensão"). A página de `snappy` lista iOS 13, o que parece herdado do tipo `Animation`: confirmar o mínimo no Xcode antes de usar. Os relatos de regressão do zoom no iOS 26 vêm só de fórum, não de Apple.
- **Compose** (developer.android.com): `AnimatedVisibility`, `AnimatedContent`, `Crossfade`, `Modifier.animateContentSize()`, `Modifier.animateItem()` em listas (a página pede uma chave por item), `SharedTransitionLayout` com `Modifier.sharedElement()` e `Modifier.sharedBounds()`, `MaterialTheme.motionScheme` com `MotionScheme.standard()` e `expressive()` (`defaultSpatialSpec`, `fastSpatialSpec`, `defaultEffectsSpec`, `fastEffectsSpec`, `slowEffectsSpec`); `expressive` exige `ExperimentalMaterial3ExpressiveApi`. Predictive back: ligado por padrão a partir do Android 15 para apps migrados. Não confirmado: se `SharedTransitionLayout` ainda é experimental (a página buscada não diz).
- **Web** (MDN, web.dev, Chrome): `transition`, `@starting-style` (Baseline 2024), `prefers-reduced-motion` (Baseline, amplamente disponível), `animation-timeline` para animação atrelada à rolagem (MDN: Baseline 2026, disponível desde outubro de 2026), `document.startViewTransition()` no mesmo documento (Chrome 111; a página da MDN buscada não traz o selo Baseline), `interpolate-size` (**disponibilidade limitada**, não Baseline: não usar sem fallback para animar de e para `auto`), WAAPI. Animar `transform` e `opacity` é recomendação da web.dev (compositor), confirmada.

## Arquivos

- `skills/craft-ui/MOTION.md`: o fluxo, carregado só por este verbo.
- `skills/craft-ui/references/motion.md`: funções, filtros, tabela de momentos, valores com fonte, o que recusar.
- `skills/craft-ui/SKILL.md`: linha do verbo na tabela, `argument-hint`, modificador `motion` em `refine` ("só motion: adiciona, corrige ou remove, nada estrutural").
- `references/gates.md` (C14 a C16, nota em F7), `references/verify.md` (shot `film`, linhas dos verbos).
- `profiles/{apple,android,web}/PROFILE.md`: seção `## Motion` (onde ficam os tokens, APIs, como reduzir movimento); `gates.md` e `verify.md` de cada um.
- `scripts/filmstrip.sh`; extensão do `web-shots.mjs` para registrar duração e curva.
- `tests/run.sh`: exigir `## Motion` nos perfis, o verbo em `SKILL.md`, `README` nos três idiomas; fixtures em `tests/<perfil>/fixtures` com momentos sem animação e momentos com loop decorativo.

## Decisões (recomendações)

| Pergunta | Recomendação |
|---|---|
| Verbo novo ou modificador de `refine`? | **Os dois, com papéis distintos**: `motion` avalia (sem editar), `refine <alvo> motion` aplica o que o relatório aprovou. Só avaliar não entrega a animação; só modificar esconde a avaliação |
| Relatório em HTML com demos ao vivo ou Markdown? | **Markdown primeiro.** Demo ao vivo exige estender o `check-report.mjs` e é o item mais caro; decidir depois de uma execução real |
| Scanner de "movimento que falta"? | **Não na v1.** Heurística de `if` sem animação gera ruído; a leitura dos estados do alvo cobre o início. Medir quanto escapa na primeira execução e só então decidir |
| Quantos momentos `animate` por tela? | **Teto de 5**, e **uma** assinatura (direction.md) |
| Conjunto padrão de durações | **100 / 200 / 300 ms**, 2 curvas; o do projeto vence |

## Ordem de implementação

1. `references/motion.md` e `MOTION.md`, antes de qualquer script. Confirmar as APIs na documentação oficial e trocar "a confirmar" por citação.
2. Gates C14 a C16 nos quatro `gates.md`; rodar `scripts/v-gates.sh`.
3. `## Motion` nos três `PROFILE.md`, o contrato em `tests/run.sh`, `SKILL.md` e READMEs (en, pt-BR, es).
4. Shot `film` e `filmstrip.sh`; web primeiro (medida direta), depois Apple (`rocketsim video`), por último Android (precisa de `adb`).
5. Modificador `refine <alvo> motion`.
6. Rodar num app real de cada stack. Pronto quando: `tests/run.sh` passa; cada momento do relatório tem veredito com função e filtro ou gate; a duração medida de cada `animate` implementado fica a ±1 quadro do token; o filme com movimento reduzido não mostra deslocamento.

Custo: não medido. O `identity` mediu ~60k tokens por tela e plataforma, quase tudo no revisor; este verbo tem um revisor só, sobre tiras. Estimativa de 25k a 40k por tela e plataforma é palpite, a medir na primeira execução. Comece numa sessão nova a partir deste arquivo.

## Não verificado

- Os valores de Material (curvas, molas, degraus de duração) vêm do `Motion.md` do repositório do Material Components for Android, não de m3.material.io, que a busca não devolveu. Os valores do `MotionScheme` do Compose (`standard`, `expressive`) não foram lidos: a referência só nomeia as funções. As molas "expressive" que apareceram em pacotes de terceiros (rigidez 380, amortecimento 0,8) divergem dos valores acima e **não** foram usadas.
- WWDC18 803 (interrompível, redirecionável, molas): só por resumos; a página da sessão não foi lida.
- WCAG 2.3.3 (AAA, movimento de interação) e 2.2.2 (nível A, movimento que a página inicia): conferidos em páginas "Understanding" via busca; checar o texto atual do W3C antes de citar formalmente.
- Skeleton e velocidade percebida: estudos conflitantes (Viget 2017 contra ECCE 2018). O plano não promete ganho.
- Emil Kowalski ("você não precisa de animações"): confirmado só o princípio. O teto de 300 ms dele não foi usado; "só `transform` e `opacity`" ficou, mas pela web.dev.
- Android: nenhum comando foi testado nesta máquina (sem `adb`).
- Nada foi executado: este plano não passou por `tests/run.sh` nem por um app real.

## Fontes

- [Apple HIG, Motion](https://developer.apple.com/design/human-interface-guidelines/motion) (página inteira)
- [NN/g, Animation Duration and Motion Characteristics](https://www.nngroup.com/articles/animation-duration/) (trechos sobre duração, curva e frequência); [NN/g, Animation Purpose in UX](https://www.nngroup.com/articles/animation-purpose-ux/) (só resumo de busca)
- [Material Components Android, Motion.md](https://raw.githubusercontent.com/material-components/material-components-android/master/docs/theming/Motion.md)
- [WWDC18 803, Designing Fluid Interfaces](https://developer.apple.com/wwdc18/803); [WWDC24 10145, zoom transition](https://developer.apple.com/videos/play/wwdc2024/10145/) (só resumos)
- [Compose, shared element transitions](https://developer.android.com/jetpack/compose/animation/shared-elements); [predictive back](https://developer.android.com/guide/navigation/custom-back/support-animations) (só trechos de busca)
- [MDN, View Transition API](https://developer.mozilla.org/en-US/docs/Web/API/View_Transition_API/Using); [Chrome, same-document view transitions](https://developer.chrome.com/docs/web-platform/view-transitions/same-document) (só trechos de busca)
- [W3C, Understanding 2.3.3 Animation from Interactions](https://www.w3.org/WAI/WCAG21/Understanding/animation-from-interactions); [web.dev, Animation and motion](https://web.dev/learn/accessibility/motion)
- [Viget, A Bone to Pick with Skeleton Screens](https://viget.com/articles/a-bone-to-pick-with-skeleton-screens)
- [Emil Kowalski, You Don't Need Animations](https://emilkowal.ski/ui/you-dont-need-animations)
