# Estándar de AGENTS.md (v1, 2026-12-02)

Referencia de la skill `agents-md`. Es la parte genérica del estándar de harness de IA: idioma, estructura de `AGENTS.md`, `CLAUDE.md`/`GEMINI.md`, conservación de contenido, `PROJECT.md`, skills locales y comando único de verificación. La parte automatizable la valida `scripts/check-agents-md.sh`.

## 1. Idioma

- Prosa en español. En inglés (sin traducir): identificadores, nombres de archivos y carpetas, comandos, bloques de código, nombres de campos, valores de enums, códigos de error, strings de log citados, slugs de skills, `name` del frontmatter, mensajes de commit.
- No se traducen términos técnicos asentados: handler, port, adapter, use case, repository, middleware, wiring, DTO, envelope, tier, batch, event-driven.
- Un solo idioma por archivo. Un archivo existente en inglés se traduce completo, no por partes.

## 2. AGENTS.md

Máximo 150 líneas. Línea 1: `# <nombre-del-repo>`. Exactamente estos siete encabezados de nivel 2, en este orden (el validador los compara literal):

```
## Propósito
## Comandos
## Mapa
## Invariantes
## Trampas conocidas
## Ramas y despliegue
## Lectura bajo demanda
```

Contenido de cada sección:

- **Propósito** (≤5 líneas): qué hace el servicio, qué contratos expone (HTTP/gRPC/eventos) y quién los consume.
- **Comandos**: el comando único de verificación (`make verify`, o `pnpm verify` en TypeScript) y qué ejecuta; cómo correr local; requisitos (servicios locales, variables). Solo comandos que existan en el repo.
- **Mapa** (≤15 líneas): carpeta → responsabilidad.
- **Invariantes**: solo reglas que, si se rompen, rompen producción o un contrato. Cada una con su evidencia (`archivo:línea`) o el check que la verifica. Nada de estilo general ni filosofía.
- **Trampas conocidas**: lo aprendido en incidentes y sorpresas del repo. Cada una verificable en código, o marcada `(observado en incidente AAAA-MM-DD)`. Si no hay ninguna verificada: `Ninguna documentada.`.
- **Ramas y despliegue**: rama base de PR, ramas protegidas, cómo se despliega (workflow/cloudbuild real), y qué comandos NO debe ejecutar un agente (deploys, cambios de tráfico, migraciones).
- **Lectura bajo demanda**: tabla `Si vas a tocar… | Lee antes…` que enruta a `PROJECT.md §x`, `docs/domain/<tema>.md`, specs o skills locales. Nunca "lee siempre PROJECT.md completo".

Prohibido en `AGENTS.md`: personajes/roles, "ideología", reglas duplicadas de `PROJECT.md`, plantillas de código largas (van a skills), env vars y quick start (van al README).

## 3. CLAUDE.md y GEMINI.md

- Ambos trackeados, con contenido exacto: una línea `@AGENTS.md`. No pueden ser symlinks.
- Si `.gitignore` ignora `CLAUDE.md` / `GEMINI.md`, se quitan de ahí.
- Se quitan los targets `link-claude` / `link-gemini` del `Makefile` (obsoletos).
- Si `.gitignore` ignora `.claude/*` y el repo va a tener skills locales, se agrega `!.claude/skills/` (y `!.claude/skills/**`) después de esa línea.

## 4. Conservación de contenido (lo más importante al recortar)

Nada del `AGENTS.md` / `PROJECT.md` actual se borra: se mueve. Cada párrafo del original termina en exactamente uno de estos destinos:

| Tipo de contenido | Destino |
|---|---|
| Aplica a todo cambio y rompe algo si se ignora | `AGENTS.md` § Invariantes |
| Lógica de negocio y su porqué | `PROJECT.md` (o `docs/domain/<tema>.md`) |
| Procedimiento paso a paso o plantilla de código | `.claude/skills/<slug>/SKILL.md` |
| Comportamiento verificable ya especificado | spec existente (`openspec/`, `specs/`) |
| Env vars, quick start, capas, cómo correr | `README.md` |
| Filosofía/estilo genérico ya cubierto por las reglas globales del dueño | se elimina, y se lista para revisión |

Al reestructurar se entrega una tabla `sección original → destino`. Si algo se elimina (última fila), se lista cada sección eliminada para revisión.

## 5. PROJECT.md

- Solo lógica de negocio, en español. Máximo 400 líneas.
- Si supera 400 líneas: se divide en `docs/domain/<tema>.md` (un tema por archivo, kebab-case) y `PROJECT.md` queda como índice (tema → archivo → una línea de qué responde).
- Antes de mover o renumerar secciones, se buscan referencias en TODO el repo (`grep -rn 'PROJECT.md' .`, incluyendo comentarios de código, tests y docs) y se actualizan al nuevo destino. Una referencia rota es un defecto.
- Lo que no es negocio (env vars, quick start, capas) va al README.
- Si el repo no tiene `PROJECT.md`, no se crea.
- `AGENTS.md` nunca hace `@PROJECT.md` (import completo); enruta por sección desde "Lectura bajo demanda".

## 6. Skills locales

`.claude/skills/<slug>/SKILL.md`. Frontmatter en la línea 1:

```
---
name: <slug-en-ingles-kebab-case>   # igual al nombre de la carpeta
description: <en español: qué hace y cuándo usarla>
---
```

Cuerpo en español, <500 líneas. Solo se crean para procedimientos o plantillas extraídos del `AGENTS.md` actual o lógica de negocio operativa del repo. Si no hay nada que extraer, el repo queda sin skills locales.

## 7. Comando único de verificación

Debe correr lo mismo que el gate de CI, sin recursos remotos.

- **Go**: target `verify` en `Makefile` (se crea si no hay `Makefile`):
  ```make
  .PHONY: verify
  verify: ## Build, vet y tests: el mismo gate que corre CI
  	go build ./...
  	go vet ./...
  	go test ./... -coverprofile=coverage.out
  ```
  Se ejecuta. Si `go vet` falla por código preexistente, se quita esa línea y se reporta (no se arregla el código). `coverage.out` va en `.gitignore`.
- **Java**: `verify: ` → `./mvnw -B verify`.
- **Python**: `verify` reutiliza los targets de test existentes; no se inventan linters que el repo no tenga configurados.
- **TypeScript**: se usa el script `verify` de `package.json` (sin agregar `Makefile`); si no existe, se crea encadenando los scripts existentes de typecheck, lint, test y build.
