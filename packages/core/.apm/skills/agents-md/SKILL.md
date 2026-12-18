---
name: agents-md
description: Crea o audita el AGENTS.md de un repo contra el estándar del dueño (seis secciones fijas, ≤500 líneas, CLAUDE.md/GEMINI.md con @AGENTS.md, PROJECT.md sin tope y nunca importado, skills locales portables en .agents/skills con symlink en .claude/skills, make verify determinista y CI en GitHub Actions que lo ejecuta). Úsala al crear AGENTS.md, revisar si un repo cumple el estándar, recortar un AGENTS.md largo o mover contenido a PROJECT.md, README o skills.
---

# Crear o auditar AGENTS.md

El estándar completo está en [references/estandar.md](references/estandar.md) (ruta relativa a la carpeta de esta skill). Léelo antes de crear o auditar; esta skill solo define el procedimiento.

## Cuándo usarla

- El repo no tiene `AGENTS.md`, o tiene uno que no sigue las seis secciones fijas.
- Piden revisar si un repo cumple el estándar, o recortar un `AGENTS.md` / `PROJECT.md` demasiado largo.
- Se agregó un invariante, una trampa o un comando nuevo y hay que ubicarlo en la sección correcta.

## Auditar

### 1. Script

Desde la raíz del repo auditado:

```bash
bash <skill_dir>/scripts/check-agents-md.sh <repo_dir>
```

`<skill_dir>` es la ruta absoluta de la carpeta de esta skill (la que contiene este `SKILL.md`); el script está en `scripts/check-agents-md.sh`, relativa a esa carpeta. El script imprime una línea `FAIL: …` por violación y sale con `1`, u `OK: …` y sale con `0`. Es el mismo script que corre el gate de CI de cada repo, así que solo verifica lo que hace que un agente cargue instrucciones equivocadas o ignore una skill sin dar error: `CLAUDE.md` y `GEMINI.md` como archivos (no symlinks) con exactamente `@AGENTS.md`, que `AGENTS.md` no importe `@PROJECT.md`, y para cada `.agents/skills/<slug>/SKILL.md`: frontmatter abierto en la línea 1 y cerrado, `name` igual a la carpeta, `description` no vacía y de ≤1024 caracteres, y el symlink `.claude/skills/<slug> -> ../../.agents/skills/<slug>`. Además falla si bajo `.claude/skills/` hay contenido real trackeado o un symlink que no lleva a una skill. También falla si hay algún plan trackeado bajo `.agents/plans/` (los planes nunca se versionan). Lo que requiere criterio (estructura, largo, portabilidad del texto) va en los chequeos manuales.

Reporta cada `FAIL` tal cual lo imprime el script.

### 2. Chequeos manuales (lo que el script no puede ver)

- **Estructura de `AGENTS.md` (estándar §2):** línea 1 `# <nombre-del-repo>`, exactamente los seis encabezados de nivel 2 en orden y literal, y ≤500 líneas.
- **Tamaño y frontmatter de skills (estándar §6):** cada `SKILL.md` con <500 líneas y <24 KB, y solo `name` y `description` en el frontmatter.
- **Evidencia de invariantes:** cada ítem de `## Invariantes` cita `archivo:línea` o el check que lo verifica. Abre cada referencia y confirma que la línea existe y dice lo que el invariante afirma. Referencia rota o que no respalda la regla = hallazgo.
- **Trampas verificables:** cada ítem de `## Trampas conocidas` es verificable en código o está marcado `(observado en incidente AAAA-MM-DD)`; si no hay ninguno, la sección dice `Ninguna documentada.`.
- **Sin duplicación con PROJECT.md:** ninguna regla de `AGENTS.md` repite lógica de negocio de `PROJECT.md`. Si hay duplicado, el destino correcto lo define la tabla de conservación del estándar (§4).
- **Lectura bajo demanda enruta bien:** cada fila `Si vas a tocar… | Lee antes…` apunta a un archivo y sección que existen (`PROJECT.md §x`, spec, skill local) y que de verdad tratan ese tema. Ninguna fila dice "lee PROJECT.md completo".
- **Comandos reales:** cada comando de `## Comandos` existe en el repo (target del `Makefile`, script de `package.json`, `./mvnw`). El comando de verificación corre lo mismo que el gate de CI sin recursos remotos.
- **Copia del gate al día:** `diff <skill_dir>/scripts/check-agents-md.sh scripts/check-agents-md.sh` no muestra diferencias; si las hay, la copia del repo está desactualizada (hallazgo: cópiala de nuevo).
- **Planes sin versionar:** `.agents/plans/` está en `.gitignore` (y `openspec/changes/**/plan.md` si el repo usa OpenSpec).
- **Gate y CI (estándar §7 y §8):** `.github/workflows/ci.yaml` solo ejecuta el comando de verificación; actions fijadas por SHA; versiones de herramientas fijadas en el `Makefile`; nada que dependa de una base de vulnerabilidades dentro de `verify`; Sonar como `.bk`; sin `vuln.yaml` (las alertas de Dependabot ya cubren las dependencias).
- **Contenido prohibido:** sin personajes/roles, "ideología", plantillas de código largas, env vars, quick start, sección de ramas y despliegue, ni listas de lo que un agente puede o no ejecutar.
- **Skills locales portables:** cada skill describe acciones ("lee el archivo", "ejecuta el comando") en lugar de nombres de herramientas o sustituciones de variables propios de un agente, y cita sus archivos extra con rutas relativas a su carpeta (estándar §6). Lo obligatorio está en `AGENTS.md`, no solo en una skill.
- **Idioma:** prosa en español; identificadores, comandos y bloques de código en inglés; un idioma por archivo.
- **Referencias a PROJECT.md:** `grep -rn 'PROJECT.md' .` no devuelve referencias a secciones que ya no existen.

### 3. Reporte de auditoría

Primera línea: `cumple` / `no cumple`. Luego los `FAIL` del script y los hallazgos manuales, cada uno con `archivo:línea` y el destino o corrección propuesta. No modifiques archivos durante una auditoría salvo que lo pidan.

## Crear o reestructurar

1. **Inventario:** lee el `AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, `PROJECT.md` y `README.md` actuales (si existen), el `Makefile` / `package.json` / `pom.xml`, los workflows de CI (`.github/workflows/`, `cloudbuild*.yaml`) y `.gitignore`.
2. **Clasificación:** asigna cada párrafo existente a exactamente un destino de la tabla de conservación (estándar §4). Nada se borra salvo filosofía/estilo genérico ya cubierto por las reglas globales del dueño, y eso se lista.
3. **Evidencia:** para cada invariante y trampa candidata, busca la línea de código o el check que la respalda. Lo que no puedas respaldar no entra como invariante; repórtalo como `assumption: …` en tu respuesta, no en el archivo.
4. **Escritura de `AGENTS.md`:** línea 1 `# <nombre-del-repo>`, los seis encabezados en orden, ≤500 líneas, contenido por sección según el estándar §2.
5. **`CLAUDE.md` y `GEMINI.md`:** una línea `@AGENTS.md` cada uno, trackeados; ajusta `.gitignore` (incluido des-ignorar los symlinks de `.claude/skills/`) y quita `link-claude` / `link-gemini` del `Makefile` (estándar §3).
6. **`PROJECT.md`:** solo negocio, sin tope de tamaño; actualiza toda referencia a secciones movidas (estándar §5). Si no existe, no lo crees.
7. **Skills locales:** solo si hay procedimientos o plantillas que extraer (estándar §6). Fuente única en `.agents/skills/<slug>/SKILL.md` y, por cada una, el symlink relativo trackeado `.claude/skills/<slug> -> ../../.agents/skills/<slug>` (`ln -s ../../.agents/skills/<slug> .claude/skills/<slug>`; `git ls-files -s .claude/skills` debe mostrar modo `120000`). Si el repo tenía skills en `.claude/skills/`, muévelas con `git mv` antes de crear los symlinks.
8. **Comando de verificación y CI:** crea o ajusta `verify` y `ci.yaml` desde las plantillas de `references/ci/` (estándar §7 y §8), copia `scripts/check-agents-md.sh` al repo, agrega `.agents/plans/` al `.gitignore` y ejecuta `verify` (skill `verify`).
9. **Validación:** corre el script de la sección Auditar hasta obtener `OK`, y haz los chequeos manuales (incluida la estructura, que el script ya no verifica).
10. **Reporte:** archivos creados / modificados, tabla `sección original → destino` (y lo eliminado), salida real del script y del comando de verificación, y los `assumption:` pendientes.
