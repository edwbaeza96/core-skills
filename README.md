# core-skills

Monorepo y marketplace privado en formato nativo de [APM (Agent Package Manager)](https://microsoft.github.io/apm), con skills portables entre Claude Code, Codex, Antigravity (`agy`) y OpenCode.

Las skills viven agrupadas en tres paquetes APM (`packages/core`, `packages/go`, `packages/ops`), cada uno con su `apm.yml` y sus skills bajo `.apm/skills/<name>/SKILL.md`. El `apm.yml` raíz declara el bloque `marketplace:` para generar los catálogos con `apm pack`.

## Paquetes

### `packages/core`: transversal a cualquier repo

- `verify`: ejecuta el comando único de verificación del repo (`AGENTS.md` § "Comandos", o `make verify` / `pnpm verify` / `./mvnw -B verify`) y reporta la cola real del output.
- `tdd-fix`: corrige un bug con un test de regresión que falla primero, fix mínimo y verificación.
- `agents-md`: crea o audita el `AGENTS.md` de un repo contra el estándar v3.2 (`references/estandar.md`), incluidas las skills locales en `.agents/skills/` con symlink en `.claude/skills/`, el comando `make verify` y el `ci.yaml` (incluye `scripts/check-agents-md.sh` y plantillas en `references/ci/`).
- `deterministify` (solo a pedido): convierte las convenciones que un repo ya tiene (Invariantes de `AGENTS.md`, specs, patrones del código) en reglas de lint o tests que fallan en segundos, con baseline que solo se achica.
- `create-rule`: convierte una corrección o convención nueva en una regla determinista; si ninguna regla la cubre exacto, la deja en `AGENTS.md` con su porqué.
- `create-plan` (solo a pedido): plan de trabajo por fases verticales con las ocho secciones del estándar de planes; se guarda en `.agents/plans/` y nunca se versiona.
- `implement-plan-phase` (solo a pedido): implementa una fase del plan por invocación, marca el checklist, sugiere mensajes de commit y se detiene.
- `create-pull-request`: título `type(TICKET): …` en inglés y cuerpo en español con evidencia, verificación real, pasos de deploy y rollback; un solo PR con todo hacia la rama destino.
- `openspec-create-spec-from-code` (solo a pedido, repos con OpenSpec): specs base del comportamiento existente, con evidencia de tests y datos anonimizados; incluye el esquema `codely-spec-plan` adaptado.

`deterministify`, `create-rule`, `create-plan`, `implement-plan-phase`, `create-pull-request` y `openspec-create-spec-from-code` están adaptadas de [CodelyTV/agent-harness](https://github.com/CodelyTV/agent-harness) (© Codely, MIT según su frontmatter) para uso interno del equipo: en español, sin atribución al agente, sin commits automáticos y con las convenciones de este harness.

### `packages/go`: servicios Go

- `go-gen-tests`: genera tests table-driven con mocks de mockery y testify; modo hexagonal en `references/hexagonal.md`.

Estas skills solo aplican a repos con el layout hexagonal de template-ddh-go. En esos repos, `AGENTS.md` del repo manda sobre estas skills, y `PROJECT.md` describe el dominio actual:

- `new-entity`: slice vertical completo de una entidad nueva (7 archivos + wiring).
- `new-endpoint`: endpoint u operación nueva en una entidad existente.
- `new-client`: driven client HTTP para un servicio externo, sin interfaz.
- `new-cache`: cache adapter de Redis (cache-aside) para una entidad.
- `error-flow`: crear un `Kind` nuevo o decidir cómo manejar un error en cada capa.
- `app-tests`: tests unitarios de application services con mocks de ports.
- `auth0`: autenticación Auth0 (JWKS) y permisos en rutas HTTP.
- `hex-audit`: auditoría de la arquitectura (`check.sh` + checklist manual).

### `packages/ops`: operación con Jira y correo

- `jira-ticket-creator`: crea un batch validado de issues de Jira desde lenguaje natural; muestra un preview y crea solo tras tu confirmación.
- `follow-ups`: triage de solo lectura de correos pendientes y su estado real en Jira.
- `change-ticket`: asegura que cada cambio de código tenga su ticket de Jira antes de la rama, el commit o el PR; elige el proyecto según el repo con `routing.md`, muestra un preview y crea solo tras tu confirmación.

Requieren que el agente tenga conectados y autenticados los servidores MCP de Atlassian y, para `follow-ups`, de Gmail.

## Harness de IA: qué es global y qué vive en cada repo

| Pieza | Dónde vive | Quién la mantiene |
|---|---|---|
| Reglas globales del dueño (`~/.config/agents/AGENTS.md`, importadas por `CLAUDE.md`, Codex, Gemini y OpenCode) | Global, por máquina | dotfiles (chezmoi, template con `$rulesVersion`) |
| Skills compartidas (este repo) | Global, por máquina: `~/.claude/skills`, `~/.agents/skills`, `~/.gemini/config/skills` | APM con `~/.apm/apm.yml` (dotfiles `dot_apm/apm.yml`) |
| Estándar del harness y plantillas (`agents-md/references/estandar.md`, `references/ci/`) | Este repo | PR a `main` de core-skills |
| `AGENTS.md` (seis secciones), `CLAUDE.md` y `GEMINI.md` con `@AGENTS.md` | Cada repo | El repo, auditado con la skill `agents-md` |
| Negocio: `PROJECT.md`, o `openspec/specs/` en repos con SDD (sin PROJECT.md) | Cada repo | El repo |
| Skills locales del repo: `.agents/skills/<slug>/` + symlink en `.claude/skills/<slug>` | Cada repo | El repo |
| Gate: `make verify` (`pnpm verify` en TS) con el target `harness` y `scripts/check-agents-md.sh` (copia versionada) | Cada repo | Copia desde este repo; se sincroniza a mano |
| CI: `.github/workflows/ci.yaml` que solo corre `make verify` | Cada repo | Plantilla en `agents-md/references/ci/` |
| Planes de trabajo (`.agents/plans/`, `openspec/changes/**/plan.md`) | Local, nunca versionados | `.gitignore` del repo; el gate falla si hay uno trackeado |
| Reglas deterministas (lint/tests) con `Enforced by:` en Invariantes | Cada repo | `deterministify` / `create-rule` |

## Paso a paso

### Instalar o actualizar las skills en tu máquina

1. Aplica el manifiesto de dotfiles: `chezmoi apply ~/.apm/apm.yml` (solo ese archivo; revisa `chezmoi diff` antes de un `apply` completo).
2. `apm install -g` la primera vez; `apm update -g` para tomar lo último de `main`.
3. Verifica: `(cd ~/.apm && apm audit)` y que `~/.claude/skills`, `~/.agents/skills` y `~/.gemini/config/skills` tengan las skills nuevas.
4. Claude Code no debe tener además los plugins `core|go|ops@core-skills`: verías cada skill dos veces. Quítalos con `claude plugin uninstall <plugin>@core-skills`.

### Llevar un repo al estándar

1. Ticket con `change-ticket` y rama `feat/<KEY>/<slug>`.
2. Skill `agents-md` (crear o reestructurar): `AGENTS.md`, `CLAUDE.md`/`GEMINI.md`, `PROJECT.md` o specs, skills locales, `make verify` y `ci.yaml` desde `references/ci/`, copia de `scripts/check-agents-md.sh`, `.agents/plans/` en `.gitignore`, Sonar como `.bk`.
3. `make verify` en verde local y en CI.
4. PR con `create-pull-request`: uno por rama destino; a producción, rama propia desde la rama de producción con solo el cambio.

### Cambiar el estándar o el gate

1. Edita `agents-md/references/estandar.md`, `agents-md/SKILL.md` y, si el cambio es verificable, `agents-md/scripts/check-agents-md.sh` con su caso rojo y verde en `scripts/test-check-agents-md.sh`.
2. `bash scripts/validate.sh && bash scripts/test-check-agents-md.sh && apm pack --check-versions --check-clean`.
3. PR a `main`, merge y `apm update -g` en tu máquina.
4. Propaga la copia del script a cada repo: `cp <core-skills>/packages/core/.apm/skills/agents-md/scripts/check-agents-md.sh scripts/` y PR. La auditoría de `agents-md` reporta una copia desactualizada.

### Flujo diario con las skills

1. `change-ticket`: ticket y rama.
2. `create-plan` → `implement-plan-phase` (una fase por vez) en tareas grandes; en repos con SDD, `openspec-create-spec-from-code` antes de cambiar comportamiento sin spec.
3. `verify` antes de dar algo por terminado; `tdd-fix` para bugs.
4. `create-rule` cada vez que corriges al agente en algo que una regla puede revisar.
5. `create-pull-request`: un solo PR con todo hacia la rama destino.
6. `deterministify` una vez por repo (y cuando se acumulen convenciones escritas sin regla).

## Instalación con APM

Requiere [APM](https://microsoft.github.io/apm/getting-started/installation/) (`brew install apm`). El repo es privado: APM usa tus credenciales de git (HTTPS vía `gh auth` o SSH con `APM_GIT_PROTOCOL=ssh` / `apm config set prefer-ssh true`).

### Nivel de usuario (`~/.apm/apm.yml`)

Declara los harnesses y paquetes en `~/.apm/apm.yml`:

```yaml
name: user-skills
version: 1.0.0
targets:
  - claude
  - codex
  - opencode
  - antigravity
dependencies:
  apm:
    - git: edwbaeza96/core-skills
      path: packages/core
      ref: main # o "^1.0.0" cuando existan tags de release
    - git: edwbaeza96/core-skills
      path: packages/go
      ref: main
    - git: edwbaeza96/core-skills
      path: packages/ops
      ref: main
      skills:
        - change-ticket
        - follow-ups
```

Ejecuta `apm install -g`. APM genera `~/.apm/apm.lock.yaml` (commit SHA + SHA-256 por archivo) y despliega las skills en:

| Harness | Ruta desplegada (`-g`) |
|---|---|
| Claude Code | `~/.claude/skills/<skill>/` |
| Codex / OpenCode | `~/.agents/skills/<skill>/` |
| Antigravity (`agy`) | `~/.gemini/config/skills/<skill>/` |

Para actualizar a commits o versiones nuevas: `apm update -g`. Para verificar integridad y drift: `(cd ~/.apm && apm audit)`.

### Por proyecto o vía marketplace

En un proyecto, añade el paquete en su `apm.yml` o registra el marketplace:

```bash
apm marketplace add edwbaeza96/core-skills --name core-skills
apm install core@core-skills
```

Nota: las dependencias de marketplace (`{ name: ops, marketplace: core-skills }`) no admiten filtro `skills:`; usa la forma `git:` + `path:` + `skills:` cuando necesites un subconjunto.

## Escribir una skill portable

1. Elige el paquete (`core`, `go` u `ops`) y crea `packages/<paquete>/.apm/skills/<name>/SKILL.md`:

   ```markdown
   ---
   name: <name>
   description: <en español: qué hace y cuándo usarla>
   ---

   # Título

   Instrucciones en español.
   ```

2. Frontmatter: `---` en la línea 1 y solo `name` y `description`. `name` en inglés kebab-case e igual a la carpeta; `description` en español, de máximo 1024 caracteres. Nada de campos propios de un agente (`allowed-tools`, `argument-hint`, `context`, `model`).
3. Cuerpo en español, menos de 500 líneas y menos de 24.000 bytes (Antigravity trunca el cuerpo ahí). Identificadores, comandos y bloques de código en inglés; un solo idioma por archivo.
4. Sin sustituciones propias de un agente (`$ARGUMENTS` ni variables `${CLAUDE_…}`) y sin nombres de herramientas de un agente: describe la acción ("lee el archivo", "ejecuta el comando", "usa la herramienta de Jira del conector de Atlassian").
5. El material extra va en archivos junto al `SKILL.md` (`scripts/`, `references/`) y se cita con rutas relativas a la carpeta de la skill (por ejemplo `[referencia](references/tema.md)` o `bash <skill_dir>/scripts/check.sh`).
6. Las restricciones de herramientas o de escritura van como instrucciones en el cuerpo ("solo lectura: nunca envíes ni modifiques correos").
7. Valida antes de abrir el PR.

## Releases

El monorepo usa versionado `lockstep` (`apm.yml` raíz y cada `packages/*/apm.yml` comparten la misma versión semver):

1. Sube `version:` en `apm.yml` y `packages/{core,go,ops}/apm.yml`.
2. Regenera los catálogos con `apm pack`.
3. Verifica con `apm pack --check-versions --check-clean` y `bash scripts/validate.sh`.
4. Haz commit y etiqueta `git tag -a vX.Y.Z -m "vX.Y.Z" && git push --follow-tags`.

## Validación

```bash
bash scripts/validate.sh         # JSON, manifests APM, catálogos y reglas de portabilidad (bash + python3)
bash scripts/test-check-agents-md.sh  # casos rojo/verde del gate de agents-md (planes versionados incluidos)
bash scripts/check-agents.sh     # local: marketplace check, pack check, apm install -g aislado y apm audit
```

CI corre `scripts/validate.sh`, `scripts/test-check-agents-md.sh`, `apm marketplace check` y `apm pack --check-versions --check-clean` en cada pull request y push a `main` (`.github/workflows/validate.yaml`).
