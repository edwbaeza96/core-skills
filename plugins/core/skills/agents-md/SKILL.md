---
name: agents-md
description: Crea o audita el AGENTS.md de un repo contra el estándar del dueño (siete secciones fijas, ≤150 líneas, CLAUDE.md/GEMINI.md con @AGENTS.md, PROJECT.md ≤400 líneas, skills locales, comando único de verificación). Úsala al crear AGENTS.md, revisar si un repo cumple el estándar, recortar un AGENTS.md largo o mover contenido a PROJECT.md, README o skills.
---

# Crear o auditar AGENTS.md

El estándar completo está en [references/estandar.md](references/estandar.md). Léelo antes de crear o auditar; esta skill solo define el procedimiento.

## Cuándo usarla

- El repo no tiene `AGENTS.md`, o tiene uno que no sigue las siete secciones fijas.
- Piden revisar si un repo cumple el estándar, o recortar un `AGENTS.md` / `PROJECT.md` demasiado largo.
- Se agregó un invariante, una trampa o un comando nuevo y hay que ubicarlo en la sección correcta.

## Auditar

### 1. Script

Desde la raíz del repo auditado:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/skills/agents-md/scripts/check-agents-md.sh" <repo_dir>
```

Claude Code sustituye `${CLAUDE_PLUGIN_ROOT}` por la ruta del plugin instalado al cargar esta skill. El script imprime una línea `FAIL: …` por violación y sale con `1`, u `OK: …` y sale con `0`. Verifica: existencia de `AGENTS.md`, los siete encabezados de nivel 2 en orden y literal, ≤150 líneas, título de nivel 1 en la línea 1, `CLAUDE.md` y `GEMINI.md` como archivos (no symlinks) con exactamente `@AGENTS.md`, `PROJECT.md` ≤400 líneas y sin `@PROJECT.md` en `AGENTS.md`, y el frontmatter de `.claude/skills/*/SKILL.md` (línea 1 y `name` igual a la carpeta).

Reporta cada `FAIL` tal cual lo imprime el script.

### 2. Chequeos manuales (lo que el script no puede ver)

- **Evidencia de invariantes:** cada ítem de `## Invariantes` cita `archivo:línea` o el check que lo verifica. Abre cada referencia y confirma que la línea existe y dice lo que el invariante afirma. Referencia rota o que no respalda la regla = hallazgo.
- **Trampas verificables:** cada ítem de `## Trampas conocidas` es verificable en código o está marcado `(observado en incidente AAAA-MM-DD)`; si no hay ninguno, la sección dice `Ninguna documentada.`.
- **Sin duplicación con PROJECT.md:** ninguna regla de `AGENTS.md` repite lógica de negocio de `PROJECT.md` o `docs/domain/`. Si hay duplicado, el destino correcto lo define la tabla de conservación del estándar (§4).
- **Lectura bajo demanda enruta bien:** cada fila `Si vas a tocar… | Lee antes…` apunta a un archivo y sección que existen (`PROJECT.md §x`, `docs/domain/<tema>.md`, spec, skill local) y que de verdad tratan ese tema. Ninguna fila dice "lee PROJECT.md completo".
- **Comandos reales:** cada comando de `## Comandos` existe en el repo (target del `Makefile`, script de `package.json`, `./mvnw`). El comando de verificación corre lo mismo que el gate de CI sin recursos remotos.
- **Ramas y despliegue:** la rama base y el mecanismo de deploy coinciden con los workflows / cloudbuild reales del repo.
- **Contenido prohibido:** sin personajes/roles, "ideología", plantillas de código largas, env vars ni quick start.
- **Idioma:** prosa en español; identificadores, comandos y bloques de código en inglés; un idioma por archivo.
- **Referencias a PROJECT.md:** `grep -rn 'PROJECT.md' .` no devuelve referencias a secciones que ya no existen.

### 3. Reporte de auditoría

Primera línea: `cumple` / `no cumple`. Luego los `FAIL` del script y los hallazgos manuales, cada uno con `archivo:línea` y el destino o corrección propuesta. No modifiques archivos durante una auditoría salvo que lo pidan.

## Crear o reestructurar

1. **Inventario:** lee el `AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, `PROJECT.md` y `README.md` actuales (si existen), el `Makefile` / `package.json` / `pom.xml`, los workflows de CI (`.github/workflows/`, `cloudbuild*.yaml`) y `.gitignore`.
2. **Clasificación:** asigna cada párrafo existente a exactamente un destino de la tabla de conservación (estándar §4). Nada se borra salvo filosofía/estilo genérico ya cubierto por las reglas globales del dueño, y eso se lista.
3. **Evidencia:** para cada invariante y trampa candidata, busca la línea de código o el check que la respalda. Lo que no puedas respaldar no entra como invariante; repórtalo como `assumption: …` en tu respuesta, no en el archivo.
4. **Escritura de `AGENTS.md`:** línea 1 `# <nombre-del-repo>`, los siete encabezados en orden, ≤150 líneas, contenido por sección según el estándar §2.
5. **`CLAUDE.md` y `GEMINI.md`:** una línea `@AGENTS.md` cada uno, trackeados; ajusta `.gitignore` y quita `link-claude` / `link-gemini` del `Makefile` (estándar §3).
6. **`PROJECT.md`:** si supera 400 líneas, divide en `docs/domain/<tema>.md` y deja un índice; actualiza toda referencia a secciones movidas (estándar §5). Si no existe, no lo crees.
7. **Skills locales:** solo si hay procedimientos o plantillas que extraer (estándar §6).
8. **Comando de verificación:** si falta, créalo según el estándar §7 y ejecútalo (skill `core:verify`).
9. **Validación:** corre el script de la sección Auditar hasta obtener `OK`, y haz los chequeos manuales.
10. **Reporte:** archivos creados / modificados, tabla `sección original → destino` (y lo eliminado), salida real del script y del comando de verificación, y los `assumption:` pendientes.
