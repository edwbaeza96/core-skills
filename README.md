# core-skills

Marketplace privado de skills compartidas, portables entre Claude Code, Codex, Antigravity (`agy`) y OpenCode. Las skills están agrupadas en tres plugins; Claude Code y Codex instalan cada plugin por separado (las skills quedan con el prefijo del plugin, por ejemplo `core:verify`), y Antigravity y OpenCode instalan las skills sueltas con `npx skills`.

El CLI bash anterior fue retirado.

## Plugins

### `core`: transversal a cualquier repo

- `verify`: ejecuta el comando único de verificación del repo (`AGENTS.md` § "Comandos", o `make verify` / `pnpm verify` / `./mvnw -B verify`) y reporta la cola real del output.
- `tdd-fix`: corrige un bug con un test de regresión que falla primero, fix mínimo y verificación.
- `agents-md`: crea o audita el `AGENTS.md` de un repo contra el estándar v2, incluidas las skills locales en `.agents/skills/` con symlink en `.claude/skills/` (incluye `scripts/check-agents-md.sh`).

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

### `ops`: operación con Jira y correo

- `jira-ticket-creator`: crea un batch validado de issues de Jira desde lenguaje natural; muestra un preview y crea solo tras tu confirmación.
- `follow-ups`: triage de solo lectura de correos pendientes y su estado real en Jira.
- `change-ticket`: asegura que cada cambio de código tenga su ticket de Jira antes de la rama, el commit o el PR; elige el proyecto según el repo con `routing.md`, muestra un preview y crea solo tras tu confirmación.

Requieren que el agente tenga conectados y autenticados los conectores (servidores MCP) de Atlassian y, para `follow-ups`, de Gmail.

## Instalación por agente

El repo es privado: cada herramienta lo clona con las credenciales de git de la máquina (SSH o el helper de credenciales de HTTPS). `<owner>/<repo>` es el repo de GitHub de este marketplace.

| Agente | Instalar | Dónde quedan |
|---|---|---|
| Claude Code | `/plugin marketplace add <owner>/<repo>` y luego `/plugin install core@core-skills` (también `go@core-skills`, `ops@core-skills`). Desde la terminal: `claude plugin marketplace add <owner>/<repo>` y `claude plugin install core@core-skills`. | Caché de plugins de Claude Code; skills como `core:verify`. |
| Codex | `codex plugin marketplace add <owner>/<repo>` y luego `codex plugin add core@core-skills` (también `go@core-skills`, `ops@core-skills`). | Caché de plugins de `CODEX_HOME` (por defecto `~/.codex`); skills como `core:verify`. |
| Antigravity | `npx skills add <owner>/<repo> -a antigravity` (agrega `-g` para nivel de usuario y `-s <skill>` para elegir skills). | Proyecto: `.agents/skills/`. Usuario (`-g`): `~/.gemini/config/skills/`. |
| OpenCode | `npx skills add <owner>/<repo> -a opencode` (mismas opciones). | Proyecto: `.agents/skills/`. Usuario (`-g`): `~/.config/opencode/skills/`. |

Instala solo los plugins o skills que necesites. `npx skills` envía telemetría anónima de instalación; para un repo privado, antepón `DISABLE_TELEMETRY=1` al comando.

Para traer cambios nuevos: `/plugin marketplace update core-skills` (Claude Code), `codex plugin marketplace upgrade core-skills` (Codex) o `npx skills update` (Antigravity y OpenCode).

Solo las skills son portables. Los subagentes tienen un formato distinto en cada agente, por eso este repo no trae ninguno, y Antigravity no acepta plugins en formato de Claude Code (`agy plugin validate` los rechaza).

## Desarrollo local

Agrega el marketplace desde la ruta local de tu clon; Claude Code carga los plugins en el lugar, sin copiar:

```text
/plugin marketplace add ./ruta/a/core-skills
/plugin install core@core-skills
```

Tras editar una skill, recarga sin reiniciar la sesión con `/reload-plugins`. En Codex, `codex plugin marketplace add ./ruta/a/core-skills` funciona igual, pero copia cada plugin a su caché al instalarlo.

Los plugins no fijan `version` en `plugin.json`: cada commit es una versión nueva (por eso `claude plugin validate` emite un warning por plugin).

## Escribir una skill portable

1. Elige el plugin (`core`, `go` u `ops`) y crea `plugins/<plugin>/skills/<name>/SKILL.md`:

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

## Validación

```bash
bash scripts/validate.sh         # JSON, manifests y reglas de portabilidad de cada SKILL.md (bash + python3)
bash scripts/check-agents.sh     # local: las skills cargan en los agentes instalados
```

`scripts/check-agents.sh` omite cada agente que no esté instalado y sale con `1` si alguno falla:

- Claude Code: `claude plugin validate .` y `claude plugin validate plugins/<plugin>`, que debe listar cada skill.
- Codex: instala los tres plugins en un `CODEX_HOME` temporal (no toca tu configuración) y comprueba que `codex debug prompt-input` incluya cada skill como `<plugin>:<skill>`.
- Antigravity y OpenCode: `npx skills add <ruta> --list` debe listar cada skill (sin instalar nada y con la telemetría desactivada).

CI corre solo `scripts/validate.sh`, en cada pull request y en cada push a `main` (`.github/workflows/validate.yaml`).
