# core-skills

Monorepo y marketplace privado en formato nativo de [APM (Agent Package Manager)](https://microsoft.github.io/apm), con skills portables entre Claude Code, Codex, Antigravity (`agy`) y OpenCode.

Las skills viven agrupadas en tres paquetes APM (`packages/core`, `packages/go`, `packages/ops`), cada uno con su `apm.yml` y sus skills bajo `.apm/skills/<name>/SKILL.md`. El `apm.yml` raíz declara el bloque `marketplace:` para generar los catálogos con `apm pack`.

## Paquetes

### `packages/core`: transversal a cualquier repo

- `verify`: ejecuta el comando único de verificación del repo (`AGENTS.md` § "Comandos", o `make verify` / `pnpm verify` / `./mvnw -B verify`) y reporta la cola real del output.
- `tdd-fix`: corrige un bug con un test de regresión que falla primero, fix mínimo y verificación.
- `agents-md`: crea o audita el `AGENTS.md` de un repo contra el estándar v3.1, incluidas las skills locales en `.agents/skills/` con symlink en `.claude/skills/` (incluye `scripts/check-agents-md.sh`).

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
bash scripts/test-check-agents-md.sh  # casos que deben fallar y pasar del script del gate de agents-md
bash scripts/check-agents.sh     # local: marketplace check, pack check, apm install -g aislado y apm audit
```

CI corre `scripts/validate.sh`, `scripts/test-check-agents-md.sh`, `apm marketplace check` y `apm pack --check-versions --check-clean` en cada pull request y push a `main` (`.github/workflows/validate.yaml`).
