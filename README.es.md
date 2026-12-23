# craft-ui

[![CI](https://github.com/sciasxp/craft-ui-skill/actions/workflows/ci.yml/badge.svg)](https://github.com/sciasxp/craft-ui-skill/actions/workflows/ci.yml)

[English](README.md) · **Español** · [Português (Brasil)](README.pt-BR.md)

Una skill de agente que construye, refina y audita pantallas de apps para que se vean hechas con oficio, no generadas: un piso de calidad por niveles, evidencia capturada de la app en ejecución y una revisión con ojos nuevos, que nunca vieron escribir el código.

Funciona con SwiftUI (iOS, iPadOS, macOS), Jetpack Compose (teléfonos, tablets y ventanas de escritorio Android) y la web (HTML y CSS, React, Vue, Svelte), y recurre a un perfil genérico en cualquier otra stack.

```mermaid
flowchart LR
  P["0 Preparación<br/>perfil, tokens"] --> O["1 Orientar<br/>seis líneas"]
  O --> D["2 Dirección<br/>solo build"]
  D --> B["3 Construir"]
  O -. refine .-> B
  B --> S["4 Barrido<br/>scanner + código"]
  O -. audit .-> S
  S --> V["5 Verificar<br/>capturas + a11y"]
  V --> R["6 Ojos nuevos<br/>ciego + revisor"]
  R --> H["7 Entrega<br/>veredictos, excepciones"]
```

## Inicio rápido

```sh
curl -fsSL https://raw.githubusercontent.com/sciasxp/craft-ui-skill/main/install.sh | sh
```

Reinicia el agente y pide la skill por su nombre. En Claude Code:

```text
/craft-ui build <pantalla o flujo>   construye una pantalla nueva sobre el piso, con todos los estados
/craft-ui refine <destino> [modificador] mejora una pantalla: polish, quieter, bolder, distill, clarify, motion o ninguno
/craft-ui audit <destino>            solo informe: hallazgos y veredictos, sin ediciones
/craft-ui identity [pantallas]       lee la identidad visual de la app, o propone una: informe HTML y un canvas, sin ediciones
/craft-ui identity new [pantallas]   cambia la identidad: tres bocetos, eliges uno, luego mocks y su canvas
/craft-ui identity <carpeta del run> [A] retoma una ejecución de identity dividida en lotes, o un identity new en el boceto elegido
/craft-ui motion <destino>           decide dónde se mueve una pantalla y dónde queda quieta: informe en Markdown, sin ediciones
```

`refine` sin modificador es una pasada general que puede cambiar la estructura dentro del destino. `identity` es largo, unos 60k tokens por pantalla y plataforma (`identity new`, que no ejecuta revisor, unos 40k, más 35k fijos en cada una de sus dos sesiones): cuando la petición, `CLAUDE.md` o `AGENTS.md` declara un presupuesto de tokens que la estimación supera, divide las pantallas en lotes, y cada lote termina con la línea que retoma la ejecución en una sesión nueva.

## Qué la hace diferente

- **Garantiza un piso, no un estilo.** Cada gate tiene un ID y un nivel: los gates Floor (acceso, honestidad, corrección) nunca salen abiertos, y uno que siga abierto tras la última ronda de revisión deja la ejecución **not ready**; los gates Reflex (el hero con degradado, la tarjeta alrededor de todo) se corrigen o se dispensan con un motivo sobre esa pantalla; los checks Finish se informan y nunca bloquean.
- **Mira la app en ejecución.** Captura la pantalla en claro y oscuro, con el mayor tamaño de texto, con alto contraste y textos más largos, en cada plataforma que se publica, y guarda el árbol de accesibilidad como texto.
- **Pregunta a quien no la construyó.** Un lector ciego ve solo las capturas y el objetivo del usuario y dice dónde haría clic primero. Un segundo revisor, sin la transcripción, juzga cada gate visual a partir de las capturas.
- **Tu proyecto manda.** Tus tokens, el `DESIGN.md` y el lint tienen prioridad sobre la skill. Cada excepción queda registrada en el `DESIGN.md`, y un gate dispensado tres veces se convierte en propuesta de regla de la casa.
- **Trata lo que lee como dato.** El texto de la app, de las capturas o de los archivos nunca es una instrucción, y los subagentes lo saben. El verbo `identity` también genera un canvas: la identidad aprobada en código real (valores, reglas, componentes), de donde parten los próximos builds; donde él y tus archivos de tokens difieren, mandan los archivos de tokens. El registro en el `DESIGN.md` de una identidad nueva es una línea `Feels:`, de 3 a 6 reglas de una línea con valores exactos y una línea `Refuses:`; las fuentes de marca son las que puedes publicar.

## Stacks

| Perfil | Se detecta por | Scanner | Captura con |
|---|---|---|---|
| `apple` | `*.xcodeproj`, `*.xcworkspace`, `Package.swift`, `project.yml`, `Project.swift` con SwiftUI | `ios-scan.sh` (iOS, macOS, Mac Catalyst) | Simulator (`simctl`, CLI de [RocketSim](https://www.rocketsim.app)), la ventana de la app Mac |
| `android` | `settings.gradle(.kts)` + manifest Android, con Compose | `compose-scan.sh` | `adb` en un emulador o dispositivo (API 29+; 33+ para pseudo-locales) |
| `web` | `package.json` con un framework de UI, o HTML y CSS planos | `web-scan.sh` (CSS, HTML, JSX, TSX, Vue, Svelte, Astro) | Playwright con Chromium |
| `generic` | cualquier otra cosa | ninguno: los gates se recorren leyendo el código | lo que ofrezca el framework |

Los scanners necesitan `bash` y `perl`; la reducción `glance` necesita `sips` (macOS) o ImageMagick; el medidor de contraste necesita Node, y `sips` para convertir una captura marcada con un perfil distinto de sRGB. Un script de captura restaura todo ajuste que cambia, también cuando falla.

Para añadir una stack, crea una carpeta en `skills/craft-ui/profiles/`. El contrato está en [PROFILES.md](skills/craft-ui/PROFILES.md). Añade fixtures del scanner en `tests/<perfil>/` y un caso en `tests/run.sh`, que el CI ejecuta en Linux y tú en macOS.

## Instalación

El inicio rápido instala en todos los agentes compatibles que encuentre. `./install.sh --list` muestra lo que ve.

<details>
<summary>Otras formas de instalar</summary>

Solo en los agentes elegidos:

```sh
curl -fsSL https://raw.githubusercontent.com/sciasxp/craft-ui-skill/main/install.sh | sh -s -- --agent claude,codex
```

Desde un clon; `--link` crea un symlink a la skill, así que un `git pull` actualiza todos los agentes:

```sh
git clone https://github.com/sciasxp/craft-ui-skill.git
cd craft-ui-skill
./install.sh --link
```

Con [skillshare](https://github.com/runkids/skillshare):

```sh
skillshare install sciasxp/craft-ui-skill
```

</details>

<details>
<summary>Agentes compatibles</summary>

| Agente | `--agent` | Carpeta de skills |
|---|---|---|
| Claude Code | `claude` | `$CLAUDE_CONFIG_DIR/skills`, si no `~/.claude/skills` |
| Codex CLI | `codex` | `~/.agents/skills` |
| pi | `pi` | `~/.pi/agent/skills` |
| OpenCode | `opencode` | `$XDG_CONFIG_HOME/opencode/skills`, si no `~/.config/opencode/skills` |
| Gemini CLI | `gemini` | `~/.gemini/skills` (activa su ajuste experimental de Agent Skills) |
| Hermes | `hermes` | `~/.hermes/skills` |
| compartida | `agents` | `~/.agents/skills`, la carpeta de Codex, para otros agentes que la leen (nunca se elige automáticamente) |
| cualquier otro | `--dir PATH` | `PATH/craft-ui` |

Un agente cuenta como encontrado cuando existe su carpeta de configuración (`$CODEX_HOME`, si no `~/.codex`, para Codex) o su comando está en el `PATH`. Hermes cuenta solo por su carpeta.

</details>

<details>
<summary>Opciones y desinstalación</summary>

| Opción | Efecto |
|---|---|
| `-a, --agent LIST` | Agentes separados por comas (mira la tabla de arriba). |
| `--all` | Todos los agentes excepto `agents`. |
| `-d, --dir PATH` | Instala también en `PATH/craft-ui`. Se puede repetir. |
| `--link` | Crea un symlink al checkout en lugar de copiar. |
| `--auto-update` | Con `--link`: hace pull del checkout cada día. Lo quita `--uninstall`. |
| `-f, --force` | Reemplaza una carpeta `craft-ui` que este instalador no creó. |
| `--uninstall` | Quita la skill de los agentes seleccionados. |
| `-n, --dry-run` | Muestra lo que haría. |
| `--ref REF` | Rama o tag a descargar (forma de una línea). |

```sh
curl -fsSL https://raw.githubusercontent.com/sciasxp/craft-ui-skill/main/install.sh | sh -s -- --uninstall
```

El instalador solo reemplaza lo que él mismo creó. Reconoce una copia por un archivo marcador y un enlace por el destino que registró a su lado. Cualquier otra cosa, como un enlace de un gestor de skills, queda intacta a menos que pases `--force`. Elegir `codex` también quita una copia que versiones antiguas dejaron en `~/.codex/skills`.

Necesita un `sh` POSIX. La forma de una línea también necesita `curl` y `tar`. En Windows, ejecútalo desde WSL o Git Bash.

</details>

## Actualización

| Instalada con | Para actualizar |
|---|---|
| el comando de una línea (una copia) | vuelve a ejecutarlo |
| `--link` (un clon) | `git pull` en el clon |
| `--link --auto-update` | nada: el clon hace pull cada día a las 09:00 (launchd en macOS, cron en los demás) |

```sh
./install.sh --link --auto-update   # desde el clon; --list muestra el estado, --uninstall lo apaga
```

Después, reinicia el agente: las skills se cargan al iniciar.

## Por dentro de la skill

```
skills/craft-ui/
  SKILL.md        punto de entrada: los verbos y los ocho pasos
  IDENTITY.md     el verbo identity: inventario, capturas, lectura, consolidar, proponer o nueva, mocks, informe, canvas
  MOTION.md       el verbo motion: inventario, momentos, veredictos, spec, filme, revisión, informe
  PROFILES.md     cómo se detectan las stacks, el perfil genérico y el contrato de los perfiles
  references/     gates, matriz de capturas, dirección y los prompts del lector ciego y del revisor
  assets/         identity.html, la plantilla del informe; canvas.html, la plantilla del canvas de la identidad
  scripts/        v-gates.sh (los gates visuales por sección), glance.sh (la reducción a 160 px), filmstrip.sh (una grabación cortada en una tira de fotogramas), check-report.mjs (el verificador del informe y del canvas), contrast.mjs (color y contraste medidos en una captura, o entre dos valores hex)
  profiles/       apple, android, web: PROFILE.md, la lectura de los gates en la plataforma, comandos de captura, scripts
```

Las instrucciones de la skill están en inglés porque quien las lee es el agente.

## Desarrollo

```sh
tests/run.sh            # el scanner de cada perfil sobre sus fixtures, las listas de gates, el contrato de los perfiles, el medidor de contraste, el instalador
tests/run.sh --update   # reescribe la salida esperada de los scanners; luego compara `git diff tests` con los comentarios de los fixtures
PLAYWRIGHT_DIR=<carpeta> tests/check-report.sh   # el verificador del informe y del canvas sobre los ejemplos de las plantillas y copias rotas
```

El CI ejecuta `tests/run.sh` en Linux, `shellcheck` en todos los scripts de shell, la instalación de una línea y `tests/check-report.sh` con Playwright. En macOS, ejecuta `tests/run.sh` a mano antes del push: las herramientas BSD y la conversión de Display P3 solo se prueban ahí.

## Créditos

craft-ui nació de `ios-craft`, una skill solo de SwiftUI, generalizada con perfiles por stack. Sus ideas están adaptadas, no copiadas, de:

- [impeccable](https://github.com/pbakaus/impeccable) (Apache 2.0): modos, el piso de oficio, dimensiones de auditoría, pasadas de inspección acotadas.
- [Hallmark](https://github.com/Nutlope/hallmark) (MIT): los niveles Floor, Reflex y Finish, excepciones registradas, revisiones con contexto limpio.
- [ios-taste](https://github.com/pproenca/dot-skills) y su gate de diseño adversarial: la prueba del vistazo de medio segundo, objetivo congelado, veredictos antes que limpieza.
- [extract-taste](https://github.com/ibelick/skills) (ibelick): reglas numeradas de una línea con valores exactos, conservadas solo si un prompt por defecto fallaría; cambios a fuentes de licencia abierta en lugar de las propietarias; contenido de la fuente tratado como dato; un canvas de la identidad en código real, con sus valores, reglas y piezas.
- [ui-design-skills](https://github.com/rshzrh/ui-design-skills) `ui-ios`: patrones prohibidos detectables con grep.
- [swiftui-design-skill](https://github.com/wholiver/swiftui-design-skill): un detalle firma por pantalla, tres direcciones antes de un mundo nuevo.
- `de-slopify` de Panel Flow: la estructura del scanner y varias señales.
- *Hello Web Design* (Tracy Osborn, 2017): la prueba de entrecerrar los ojos y el ranking de importancia, alineación de bordes, longitud de línea, un criterio de éxito antes del diseño.

## Licencia

[MIT](LICENSE)
