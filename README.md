# core-skills

Marketplace privado de plugins de Claude Code con skills y agentes compartidos. Cada plugin se instala por separado; sus skills y agentes quedan con el prefijo del plugin (por ejemplo `core:verify` o `ops:follow-ups`).

El CLI bash anterior fue retirado.

## Plugins

### `core`: transversal a cualquier repo

- `verify`: ejecuta el comando único de verificación del repo (`AGENTS.md` § "Comandos", o `make verify` / `pnpm verify` / `./mvnw -B verify`) y reporta la cola real del output.
- `tdd-fix`: corrige un bug con un test de regresión que falla primero, fix mínimo y verificación.
- `agents-md`: crea o audita el `AGENTS.md` de un repo contra el estándar (incluye `scripts/check-agents-md.sh`).

### `go`: servicios Go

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

### `ops`: operación (agentes)

- `jira-ticket-creator`: crea un batch validado de issues de Jira desde lenguaje natural.
- `follow-ups`: triage de solo lectura de correos pendientes y su estado real en Jira.

Requieren los conectores de Atlassian y Gmail autenticados en Claude Code.

## Instalación

El repo es privado: Claude Code clona el marketplace con las credenciales de git de la máquina (SSH o el helper de credenciales de HTTPS), así que basta con tener acceso de lectura al repo.

```text
/plugin marketplace add edwbaeza96/core-skills
/plugin install core@core-skills
/plugin install go@core-skills
/plugin install ops@core-skills
```

Instala solo los plugins que necesites. Para traer cambios nuevos: `/plugin marketplace update core-skills`.

## Desarrollo local

Agrega el marketplace desde la ruta local de tu clon; los plugins se cargan en el lugar, sin copiar:

```text
/plugin marketplace add ./ruta/a/core-skills
/plugin install core@core-skills
```

Tras editar una skill o un agente, recarga sin reiniciar la sesión:

```text
/reload-plugins
```

Los plugins no fijan `version` en `plugin.json`: cada commit es una versión nueva.

## Agregar una skill

1. Elige el plugin (`core`, `go` u `ops`) y crea `plugins/<plugin>/skills/<name>/SKILL.md`:

   ```markdown
   ---
   name: <name>
   description: <en español: qué hace y cuándo usarla>
   ---

   # Título

   Instrucciones en español.
   ```

2. Reglas: `---` en la línea 1; `name` en inglés kebab-case e igual a la carpeta; cuerpo y `description` en español; identificadores, comandos y bloques de código en inglés; menos de 500 líneas. El material extra va en archivos junto al `SKILL.md`, enlazados con rutas relativas (por ejemplo `[referencia](references/tema.md)`). Para invocar scripts del plugin desde una skill usa `${CLAUDE_PLUGIN_ROOT}`.
3. Los agentes van en `plugins/<plugin>/agents/<name>.md`, con el mismo criterio de idioma.
4. Valida antes de abrir el PR.

## Validación

```bash
bash scripts/validate.sh            # JSON válidos, frontmatter de skills, manifests de plugins
claude plugin validate . --strict   # validador oficial de Claude Code
```

CI corre `scripts/validate.sh` en cada pull request y en cada push a `main` (`.github/workflows/validate.yaml`).
