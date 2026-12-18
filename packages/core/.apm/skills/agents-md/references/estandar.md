# Estándar de AGENTS.md (v3.2, 2026-12-18)

Referencia de la skill `agents-md`: secciones 1–8 del estándar de harness de IA (idioma, estructura de `AGENTS.md`, `CLAUDE.md`/`GEMINI.md`, conservación de contenido, `PROJECT.md`, skills locales portables, comando único de verificación y CI). El gate de CI (`scripts/check-agents-md.sh`, ruta relativa a la carpeta de la skill) valida solo lo que rompe la carga del harness sin dar error (§3, la prohibición de importar `PROJECT.md`, los planes versionados de §5 y el frontmatter y los symlinks de §6); el resto lo audita la skill.

## 1. Idioma

- Prosa en español. En inglés (sin traducir): identificadores, nombres de
  archivos y carpetas, comandos, bloques de código, nombres de campos, valores
  de enums, códigos de error, strings de log citados, slugs de skills, `name`
  del frontmatter, mensajes de commit.
- No traduzcas términos técnicos asentados: handler, port, adapter, use case,
  repository, middleware, wiring, DTO, envelope, tier, batch, event-driven.
- Un solo idioma por archivo. Un archivo existente en inglés se traduce
  completo, no por partes.

## 2. AGENTS.md

Máximo 500 líneas. Línea 1: `# <nombre-del-repo>`. Exactamente estos seis
encabezados de nivel 2, en este orden (la auditoría de la skill los compara literal; no es parte del gate de CI):

```
## Propósito
## Comandos
## Mapa
## Invariantes
## Trampas conocidas
## Lectura bajo demanda
```

Contenido de cada sección:

- **Propósito** (≤5 líneas): qué hace el servicio, qué contratos expone
  (HTTP/gRPC/eventos) y quién los consume.
- **Comandos**: el comando único de verificación (`make verify`, o
  `pnpm verify` en TypeScript) y qué ejecuta; cómo correr local; requisitos
  (servicios locales, variables). Solo comandos que existan en el repo.
- **Mapa** (≤15 líneas): carpeta → responsabilidad.
- **Invariantes**: solo reglas que, si se rompen, rompen producción o un
  contrato. Cada una con su evidencia (`archivo:línea`) o el check que la
  verifica. Nada de estilo general ni filosofía.
- **Trampas conocidas**: lo aprendido en incidentes y sorpresas del repo. Cada
  una verificable en código, o marcada `(observado en incidente AAAA-MM-DD)`.
  Si no hay ninguna verificada, escribe `Ninguna documentada.`. Las sorpresas
  de despliegue (tráfico fijado a una revisión, triggers sin versionar,
  variables que el trigger debe definir) van aquí.
- **Lectura bajo demanda**: tabla `Si vas a tocar… | Lee antes…` que enruta a
  `PROJECT.md §x`, specs o skills locales. Nunca
  "lee siempre PROJECT.md completo".

Prohibido en AGENTS.md: personajes/roles, "ideología", reglas duplicadas de
PROJECT.md, plantillas de código largas (van a skills), env vars y quick start
(van al README), ramas y mecánica de despliegue (las dicen los workflows y
`build/`), y listas de lo que un agente puede o no ejecutar (lo deciden los
permisos del harness).

## 3. CLAUDE.md y GEMINI.md

- Ambos trackeados, contenido exacto: una línea `@AGENTS.md`.
- Quita `CLAUDE.md` / `GEMINI.md` del `.gitignore` si están ignorados.
- Quita los targets `link-claude` / `link-gemini` del Makefile (obsoletos).
- Si `.gitignore` ignora `.claude/*` y el repo tiene skills locales, des-ignora
  cada symlink con `!.claude/skills/` y `!.claude/skills/<slug>` (sin barra
  final: un symlink es un archivo para git).

## 4. Conservación de contenido (lo más importante al recortar)

Nada del AGENTS.md / PROJECT.md actual se borra: se mueve. Cada párrafo del
original termina en exactamente uno de estos destinos:

| Tipo de contenido | Destino |
|---|---|
| Aplica a todo cambio y rompe algo si se ignora | `AGENTS.md` § Invariantes |
| Lógica de negocio y su porqué | `PROJECT.md` |
| Procedimiento paso a paso o plantilla de código | `.agents/skills/<slug>/SKILL.md` |
| Comportamiento verificable ya especificado | spec existente (`openspec/`, `specs/`) |
| Env vars, quick start, capas, cómo correr | `README.md` |
| Filosofía/estilo genérico ya cubierto por las reglas globales del dueño | se elimina, y se lista en el reporte |

Entrega en tu reporte una tabla `sección original → destino`. Si algo se
elimina (última fila), lista cada sección eliminada para revisión.

## 5. PROJECT.md

- Solo lógica de negocio, en español. Sin tope de tamaño: se lee bajo demanda
  (nunca con `@PROJECT.md` desde `AGENTS.md`), así que no cuesta contexto fijo.
- Antes de mover o renumerar secciones, busca referencias en TODO el repo
  (`grep -rn 'PROJECT.md' .` incluyendo comentarios de código, tests y docs) y
  actualízalas al nuevo destino. Una referencia rota es un defecto.
- Lo que no es negocio (env vars, quick start, capas) va al README.
- Si el repo no tiene PROJECT.md, no lo crees.
- Repos con SDD (OpenSpec, carpeta `openspec/`): el negocio vive en
  `openspec/specs/<capacidad>/spec.md` y no hay PROJECT.md. La tabla de
  `## Lectura bajo demanda` apunta a las specs. Si un repo adopta OpenSpec y
  tiene PROJECT.md, su contenido pasa a specs (skill
  `openspec-create-spec-from-code`) y PROJECT.md se retira.
- Los planes de trabajo (`.agents/plans/`, skill `create-plan`) nunca se
  versionan: `.agents/plans/` va en `.gitignore` y el gate falla si hay un plan
  trackeado.

## 6. Skills locales (portables entre agentes)

Fuente única: `.agents/skills/<slug>/SKILL.md`. Es el directorio que leen de
forma nativa Codex, Antigravity (`agy`) y OpenCode. Claude Code solo lee
`.claude/skills/`, así que cada skill lleva además un symlink relativo
trackeado: `.claude/skills/<slug> -> ../../.agents/skills/<slug>`. Nunca hay
contenido real bajo `.claude/skills/` en git.

Frontmatter en la línea 1:

```
---
name: <slug-en-ingles-kebab-case>   # igual al nombre de la carpeta
description: <en español: qué hace y cuándo usarla; máximo 1024 caracteres>
---
```

Reglas de portabilidad (el validador las comprueba):

- Cuerpo en español, menos de 500 líneas y menos de 24 KB.
- Solo `name` y `description` en el frontmatter (sin campos propios de un
  agente como `allowed-tools`, `argument-hint`, `context` o `model`).
- Sin sustituciones propias de un agente: nada de `$ARGUMENTS`,
  `${CLAUDE_PLUGIN_ROOT}`, `${CLAUDE_SKILL_DIR}` ni similares.
- Sin nombres de herramientas de un agente (`Read`, `Bash`, `mcp__…`):
  describe la acción ("lee el archivo", "ejecuta el comando").
- Los archivos extra (`scripts/`, `references/`) se citan con rutas relativas
  a la carpeta de la skill.

Solo se crean para procedimientos o plantillas extraídos del AGENTS.md o
lógica de negocio operativa del repo. Si no hay nada que extraer, el repo queda
sin skills locales. Lo obligatorio nunca vive solo en una skill: el modelo
decide si la invoca; las reglas que deben cumplirse siempre van en AGENTS.md.

## 7. Comando único de verificación

`make verify` (`pnpm verify` en TypeScript) es el gate completo: el mismo
comando que corre CI, sin recursos remotos compartidos y con resultado
determinista (mismo commit y misma base → mismo resultado).

- Versiones de herramientas fijadas en el `Makefile`. En Go, con
  `go run <módulo>@<versión>`: no toca `go.mod` ni el grafo de dependencias
  del servicio.
- Nada que dependa de una base externa que cambia sola (govulncheck,
  cargo-audit, npm audit): va en el target `vuln`, fuera de `verify`, y se
  corre a mano. No hay workflow propio: las alertas de Dependabot del repo
  ya avisan de las dependencias vulnerables.
- Tests sin caché (`-count=1` en Go) y sin orden aleatorio.
- `BASE_REF` (default `origin/HEAD`) acota lo que depende del diff: el lint
  reporta solo issues nuevos desde `BASE_REF` y gitleaks revisa solo
  `BASE_REF..HEAD`. CI pasa la base del PR, o el head anterior en un push.
- Si un paso falla por código preexistente y el arreglo no es mecánico, se
  quita del gate con un comentario en el `Makefile` que diga por qué, y se
  reporta. Nunca se debilita un test.

Pasos por lenguaje (plantillas en `references/ci/`, rutas relativas a la
carpeta de la skill):

- **Go** (`references/ci/go.Makefile`): gofmt del toolchain de `go.mod`
  (`$(go env GOROOT)/bin/gofmt`, no el del PATH), `go mod tidy -diff`,
  `go build`, `go vet`, golangci-lint v2 con `--new-from-merge-base`,
  `go test -race -count=1`, y `harness`. Si el repo tiene un `.golangci.yml`
  de v1, se migra con `golangci-lint migrate`. Asegura `coverage.out` en
  `.gitignore`.
- **Rust**: `cargo fmt --check`, `cargo clippy --locked --all-targets -- -D
  warnings`, `cargo build --locked`, `cargo test --locked`, y `harness`.
- **Java**: `./mvnw -B verify` y `harness`.
- **Python**: ruff con versión fija y solo las reglas de error
  (`E9,F63,F7,F82`), los targets de test existentes, y `harness`.
- **TypeScript**: el script `verify` de `package.json` (typecheck, lint, test,
  build) con `pnpm install --frozen-lockfile`, y los chequeos de `harness`
  como scripts.

Target `harness` (todos los lenguajes):

- `bash scripts/check-agents-md.sh .`: copia de `scripts/check-agents-md.sh`
  de esta skill, versionada en el repo (CI no la descarga de otro repo). Solo
  falla por lo que rompe la carga del harness: imports de `CLAUDE.md` y
  `GEMINI.md`, `@PROJECT.md`, frontmatter y symlinks de skills.
- actionlint sobre `.github/workflows/`.
- gitleaks sobre `BASE_REF..HEAD`.

## 8. CI

- `.github/workflows/ci.yaml` (plantilla Go: `references/ci/go-ci.yaml`): un
  job `verify` que solo ejecuta el comando de verificación. Se dispara en todo
  `pull_request` y en `push` a las ramas base y de producción.
- `runs-on: ubuntu-24.04`, `permissions: contents: read`, `timeout-minutes`,
  `concurrency` por ref, actions fijadas por SHA con la versión en un
  comentario, `fetch-depth: 0` y `persist-credentials: false` en el checkout,
  toolchain desde el archivo del repo (`go-version-file: go.mod`,
  `rust-toolchain.toml`, lockfile).
- Sonar queda desactivado: su workflow se renombra a `<nombre>.yaml.bk` (si
  vive como job dentro de otro workflow, se quita el job). Los workflows
  temporales que solo corrían build y tests (`tests.yaml`, `pr-tests.yaml`) se
  borran: `ci.yaml` los reemplaza. También los que solo corren después del
  merge para validar una migración ya terminada.
- Los workflows de release y deploy no se tocan.
