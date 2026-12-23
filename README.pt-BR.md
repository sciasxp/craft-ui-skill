# craft-ui

[![CI](https://github.com/sciasxp/craft-ui-skill/actions/workflows/ci.yml/badge.svg)](https://github.com/sciasxp/craft-ui-skill/actions/workflows/ci.yml)

[English](README.md) · [Español](README.es.md) · **Português (Brasil)**

Uma skill de agente que constrói, refina e audita telas de app para que pareçam feitas com cuidado, não geradas: um piso de qualidade em níveis, evidência capturada do app rodando e uma revisão por olhos novos, que nunca viram o código ser escrito.

Funciona com SwiftUI (iOS, iPadOS, macOS), Jetpack Compose (celulares, tablets e janelas desktop Android) e a web (HTML e CSS, React, Vue, Svelte), e cai num perfil genérico em qualquer outra stack.

```mermaid
flowchart LR
  P["0 Pré-voo<br/>perfil, tokens"] --> O["1 Orientar<br/>seis linhas"]
  O --> D["2 Direção<br/>só build"]
  D --> B["3 Construir"]
  O -. refine .-> B
  B --> S["4 Varredura<br/>scanner + código"]
  O -. audit .-> S
  S --> V["5 Verificar<br/>capturas + a11y"]
  V --> R["6 Olhos novos<br/>cego + revisor"]
  R --> H["7 Entrega<br/>vereditos, exceções"]
```

## Início rápido

```sh
curl -fsSL https://raw.githubusercontent.com/sciasxp/craft-ui-skill/main/install.sh | sh
```

Reinicie o agente e chame a skill pelo nome. No Claude Code:

```text
/craft-ui build <tela ou fluxo>      constrói uma tela nova no piso, com todos os estados
/craft-ui refine <alvo> [modificador] melhora uma tela: polish, quieter, bolder, distill, clarify, motion ou nenhum
/craft-ui audit <alvo>               só relatório: achados e vereditos, sem edições
/craft-ui identity [telas]           lê a identidade visual do app, ou propõe uma: relatório HTML e um canvas, sem edições
/craft-ui identity new [telas]       troca a identidade: três esboços, você escolhe um, depois mocks e o canvas dele
/craft-ui identity <pasta do run> [A] retoma um run de identity dividido em lotes, ou um identity new no esboço escolhido
/craft-ui motion <alvo>              decide onde a tela se move e onde fica parada: relatório em Markdown, sem edições
```

O `refine` sem modificador é uma passada geral que pode mudar a estrutura dentro do alvo. O `identity` é longo, cerca de 60k tokens por tela e plataforma (o `identity new`, que não roda revisor, uns 40k, mais 35k fixos em cada uma das suas duas sessões): quando o pedido, o `CLAUDE.md` ou o `AGENTS.md` declara um orçamento de tokens que a estimativa ultrapassa, ele divide as telas em lotes, e cada lote termina com a linha que retoma o run numa sessão nova.

## O que a torna diferente

- **Ela garante um piso, não um estilo.** Todo gate tem um ID e um nível: gates Floor (acesso, honestidade, correção) nunca saem abertos, e um que continue aberto depois da última rodada de revisão deixa o run **not ready**; gates Reflex (o hero com degradê, o card em volta de tudo) são corrigidos ou dispensados com um motivo sobre aquela tela; os checks Finish são relatados e nunca bloqueiam.
- **Ela olha o app rodando.** Captura a tela em claro e escuro, no maior tamanho de texto, com alto contraste e textos mais longos, em cada plataforma que vai ao ar, e salva a árvore de acessibilidade como texto.
- **Ela pergunta a quem não construiu.** Um leitor cego vê só as capturas e o objetivo do usuário e diz onde clicaria primeiro. Um segundo revisor, sem a transcrição, julga cada gate visual pelas capturas.
- **Seu projeto manda.** Seus tokens, o `DESIGN.md` e o lint têm precedência sobre a skill. Cada exceção é registrada no `DESIGN.md`, e um gate dispensado três vezes vira proposta de regra da casa.
- **Ela trata o que lê como dado.** Texto do app, das capturas ou dos arquivos nunca é instrução, e os subagentes são avisados disso. O verbo `identity` também gera um canvas: a identidade aprovada em código real (valores, regras, componentes), de onde os próximos builds partem; onde ele e seus arquivos de tokens divergem, os arquivos de tokens valem mais. O registro no `DESIGN.md` de uma identidade nova é uma linha `Feels:`, de 3 a 6 regras de uma linha com valores exatos e uma linha `Refuses:`; fontes de marca são as que você pode publicar.

## Stacks

| Perfil | Detectado por | Scanner | Captura com |
|---|---|---|---|
| `apple` | `*.xcodeproj`, `*.xcworkspace`, `Package.swift`, `project.yml`, `Project.swift` com SwiftUI | `ios-scan.sh` (iOS, macOS, Mac Catalyst) | Simulator (`simctl`, CLI do [RocketSim](https://www.rocketsim.app)), a janela do app Mac |
| `android` | `settings.gradle(.kts)` + manifest Android, com Compose | `compose-scan.sh` | `adb` num emulador ou aparelho (API 29+; 33+ para pseudo-locales) |
| `web` | `package.json` com um framework de UI, ou HTML e CSS puros | `web-scan.sh` (CSS, HTML, JSX, TSX, Vue, Svelte, Astro) | Playwright com Chromium |
| `generic` | qualquer outra coisa | nenhum: os gates são percorridos lendo o código | o que o framework oferecer |

Os scanners precisam de `bash` e `perl`; a redução `glance` precisa de `sips` (macOS) ou ImageMagick; o medidor de contraste precisa de Node, e de `sips` para converter uma captura marcada com outro perfil que não o sRGB. Um script de captura restaura todo ajuste que muda, inclusive quando falha.

Para adicionar uma stack, crie uma pasta em `skills/craft-ui/profiles/`. O contrato está em [PROFILES.md](skills/craft-ui/PROFILES.md). Adicione fixtures do scanner em `tests/<perfil>/` e um caso em `tests/run.sh`, que o CI roda em Linux e você roda no macOS.

## Instalação

O início rápido instala em todos os agentes suportados que encontrar. `./install.sh --list` mostra o que ele vê.

<details>
<summary>Outras formas de instalar</summary>

Só nos agentes escolhidos:

```sh
curl -fsSL https://raw.githubusercontent.com/sciasxp/craft-ui-skill/main/install.sh | sh -s -- --agent claude,codex
```

A partir de um clone; `--link` cria um symlink para a skill, então um `git pull` atualiza todos os agentes:

```sh
git clone https://github.com/sciasxp/craft-ui-skill.git
cd craft-ui-skill
./install.sh --link
```

Com o [skillshare](https://github.com/runkids/skillshare):

```sh
skillshare install sciasxp/craft-ui-skill
```

</details>

<details>
<summary>Agentes suportados</summary>

| Agente | `--agent` | Pasta de skills |
|---|---|---|
| Claude Code | `claude` | `$CLAUDE_CONFIG_DIR/skills`, senão `~/.claude/skills` |
| Codex CLI | `codex` | `~/.agents/skills` |
| pi | `pi` | `~/.pi/agent/skills` |
| OpenCode | `opencode` | `$XDG_CONFIG_HOME/opencode/skills`, senão `~/.config/opencode/skills` |
| Gemini CLI | `gemini` | `~/.gemini/skills` (ative a configuração experimental de Agent Skills) |
| Hermes | `hermes` | `~/.hermes/skills` |
| compartilhada | `agents` | `~/.agents/skills`, a pasta do Codex, para outros agentes que a leem (nunca escolhida automaticamente) |
| qualquer outro | `--dir PATH` | `PATH/craft-ui` |

Um agente conta como encontrado quando a pasta de configuração dele existe (`$CODEX_HOME`, senão `~/.codex`, para o Codex) ou o comando dele está no `PATH`. O Hermes conta só pela pasta.

</details>

<details>
<summary>Opções e desinstalação</summary>

| Opção | Efeito |
|---|---|
| `-a, --agent LIST` | Agentes separados por vírgula (veja a tabela acima). |
| `--all` | Todos os agentes, exceto `agents`. |
| `-d, --dir PATH` | Instala também em `PATH/craft-ui`. Pode repetir. |
| `--link` | Cria um symlink para o checkout em vez de copiar. |
| `--auto-update` | Com `--link`: faz pull do checkout todo dia. Removido pelo `--uninstall`. |
| `-f, --force` | Substitui uma pasta `craft-ui` que este instalador não criou. |
| `--uninstall` | Remove a skill dos agentes selecionados. |
| `-n, --dry-run` | Mostra o que faria. |
| `--ref REF` | Branch ou tag a baixar (forma de uma linha). |

```sh
curl -fsSL https://raw.githubusercontent.com/sciasxp/craft-ui-skill/main/install.sh | sh -s -- --uninstall
```

O instalador só substitui o que ele mesmo criou. Ele reconhece uma cópia por um arquivo marcador e um link pelo alvo que registrou ao lado. Qualquer outra coisa, como um link de um gerenciador de skills, fica intocada, a menos que você passe `--force`. Selecionar `codex` também remove uma cópia que versões antigas deixaram em `~/.codex/skills`.

Ele precisa de um `sh` POSIX. A forma de uma linha também precisa de `curl` e `tar`. No Windows, rode pelo WSL ou pelo Git Bash.

</details>

## Atualização

| Instalada com | Para atualizar |
|---|---|
| o comando de uma linha (uma cópia) | rode o comando de novo |
| `--link` (um clone) | `git pull` no clone |
| `--link --auto-update` | nada: o clone faz pull todo dia às 09:00 (launchd no macOS, cron nos outros) |

```sh
./install.sh --link --auto-update   # a partir do clone; --list mostra o estado, --uninstall desliga
```

Depois, reinicie o agente: as skills são carregadas na inicialização.

## Por dentro da skill

```
skills/craft-ui/
  SKILL.md        ponto de entrada: os verbos e os oito passos
  IDENTITY.md     o verbo identity: inventário, capturas, leitura, consolidar, propor ou nova, mocks, relatório, canvas
  MOTION.md       o verbo motion: inventário, momentos, vereditos, spec, filme, revisão, relatório
  PROFILES.md     como as stacks são detectadas, o fallback genérico e o contrato dos perfis
  references/     gates, matriz de capturas, direção e os prompts do leitor cego e do revisor
  assets/         identity.html, o modelo do relatório; canvas.html, o modelo do canvas da identidade
  scripts/        v-gates.sh (os gates visuais por seção), glance.sh (a redução para 160 px), filmstrip.sh (uma gravação cortada numa tira de quadros), check-report.mjs (o verificador do relatório e do canvas), contrast.mjs (cor e contraste medidos numa captura, ou entre dois valores hex)
  profiles/       apple, android, web: PROFILE.md, a leitura dos gates na plataforma, comandos de captura, scripts
```

As instruções da skill estão em inglês porque quem as lê é o agente.

## Desenvolvimento

```sh
tests/run.sh            # o scanner de cada perfil nos fixtures, as listas de gates, o contrato dos perfis, o medidor de contraste, o instalador
tests/run.sh --update   # regrava a saída esperada dos scanners; depois confira `git diff tests` com os comentários dos fixtures
PLAYWRIGHT_DIR=<pasta> tests/check-report.sh   # o verificador do relatório e do canvas nos exemplos dos modelos e em cópias quebradas
```

O CI roda `tests/run.sh` em Linux, `shellcheck` em todos os scripts shell, a instalação de uma linha e `tests/check-report.sh` com Playwright. No macOS, rode `tests/run.sh` à mão antes do push: as ferramentas BSD e a conversão de Display P3 só são testadas ali.

## Créditos

A craft-ui nasceu da `ios-craft`, uma skill só de SwiftUI, generalizada com perfis por stack. Suas ideias são adaptadas, não copiadas, de:

- [impeccable](https://github.com/pbakaus/impeccable) (Apache 2.0): modos, o piso de craft, dimensões de auditoria, passadas de inspeção limitadas.
- [Hallmark](https://github.com/Nutlope/hallmark) (MIT): os níveis Floor, Reflex e Finish, exceções registradas, revisões com contexto limpo.
- [ios-taste](https://github.com/pproenca/dot-skills) e seu gate de design adversarial: o teste do olhar de meio segundo, alvo congelado, vereditos antes de limpeza.
- [extract-taste](https://github.com/ibelick/skills) (ibelick): regras numeradas de uma linha com valores exatos, mantidas só quando um prompt padrão erraria; trocas por fontes de licença aberta no lugar das proprietárias; conteúdo da fonte tratado como dado; um canvas da identidade em código real, com seus valores, regras e peças.
- [ui-design-skills](https://github.com/rshzrh/ui-design-skills) `ui-ios`: padrões proibidos detectáveis por grep.
- [swiftui-design-skill](https://github.com/wholiver/swiftui-design-skill): um detalhe assinatura por tela, três direções antes de um mundo novo.
- `de-slopify` do Panel Flow: a estrutura do scanner e vários sinais.
- *Hello Web Design* (Tracy Osborn, 2017): o teste de apertar os olhos e o ranking de importância, alinhamento de bordas, comprimento de linha, um critério de sucesso antes do design.

## Licença

[MIT](LICENSE)
