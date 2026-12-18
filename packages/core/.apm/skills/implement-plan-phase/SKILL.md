---
name: implement-plan-phase
description: Implementa una sola fase de un plan creado con la skill create-plan (.agents/plans/<fecha>-<slug>/plan.md), la primera con checkboxes sin marcar. Marca las tareas, actualiza el frontmatter y la línea "Siguiente paso" del plan, corre el comando de verificación del repo, cierra con el bloque de verificación y cierre, sugiere tres mensajes de commit y se detiene para revisión. Nunca hace commit ni push por su cuenta. Úsala solo cuando el usuario la pida explícitamente; no la invoques por tu cuenta.
---

# Implementar una fase del plan

Reglas que no se negocian:

- Implementa **una sola fase** por invocación. Al terminarla, **detente** y espera la revisión del usuario. Nunca sigas con la siguiente fase sin que lo pida explícitamente.
- **Nunca hagas commit ni push por tu cuenta.** Solo sugiere mensajes; el usuario decide cuándo commitear.
- El plan nunca se versiona: no lo agregues al índice de git ni a un commit.

La forma del plan (secciones, tareas, contratos, tests) la define la guía de la skill `create-plan`. Si el plan se aparta de ella, trabaja con lo que tenga y avisa en el cierre.

## 1. Encontrar el plan

1. Si el usuario indicó el plan, usa ese archivo.
2. Si no, lista `.agents/plans/*/plan.md` en la raíz del repo y descarta los que tengan `has_completed_all_phases: "true"` en el frontmatter. Si queda uno, propónselo al usuario y confirma antes de seguir. Si quedan varios, pregunta cuál ofreciendo las opciones. Si no hay ninguno, dilo y sugiere la skill `create-plan`.

## 2. Determinar la fase actual

La fase actual es la primera fase (`### Fase N: …` dentro de `## Cambios y fases`) con al menos una tarea sin marcar (`- [ ]`).

- Si todas las tareas están marcadas, informa que el plan está completo, asegúrate de que el frontmatter diga `has_completed_all_phases: "true"` y no implementes nada.
- Si la fase actual tiene tareas ya marcadas (una invocación anterior quedó a medias), retoma desde la primera sin marcar y no rehagas lo marcado; antes, comprueba en el código que lo marcado esté realmente hecho.

## 3. Antes de tocar código

1. Lee la fase completa: lo que entrega, archivos, contratos, tests, checkpoint y tareas. Lee también "Decisiones y supuestos": los puntos con `(resuelto: …)` ya están decididos y no se vuelven a preguntar. Pregunta antes de implementar solo por los puntos que sigan en "Needs review / aprobación" y afecten a la fase (con el default que el plan indica); al resolverlos, muévelos a "Decisiones y supuestos" con `(resuelto: <opción elegida>)`.
2. Lee lo que aplique de `AGENTS.md`: `## Invariantes`, `## Trampas conocidas` y lo que enruten las filas de `## Lectura bajo demanda` que correspondan a lo que la fase toca (la sección de `PROJECT.md`, specs de `openspec/specs/` o, en repos no migrados, archivos de `docs/`). Las convenciones no se suponen fuera de lo enrutado.
3. Rama: obtén la rama actual (`git branch --show-current`).
   - Si es la rama por defecto o una rama compartida (`main`, `master`, `production`, `develop`, `uat`, `staging`), avisa y propone crear una rama de trabajo (`<type>/<TICKET>/<slug>`, con el ticket del frontmatter del plan) antes de cambiar código.
   - Si `AGENTS.md` declara una convención de nombres de rama, valida el nombre contra ella y, si no cumple, avísalo en una línea sin bloquear.
   - Si el ticket de la rama no coincide con el `ticket` del plan, avísalo en una línea.
   - Identifica la rama destino del PR (la que diga el usuario o el plan; si no está clara, pregúntala con default la rama por defecto del remoto): la necesitas para `BASE_REF` en la verificación.
4. Contrasta el plan con el código: si un archivo se movió, un contrato es distinto a lo que el plan asume o una tarea ya no tiene sentido, detente y reporta la divergencia con `archivo:línea`. El código manda sobre lo que es; no ajustes el plan ni el código en silencio.

## 4. Implementar

- Ejecuta las tareas de la fase actual en orden, y solo esas. No implementes nada de otra fase, aunque sea "pequeño".
- Sigue el estilo, naming y patrones del código existente; cuando la tarea cita un patrón (`archivo:línea`), cópialo.
- Implementa los tests que define la estrategia de tests de la fase (aceptación por objetivo, unitarios de application services con particiones de equivalencia y valores límite, contrato entre repos). No dupliques un comportamiento en dos niveles, salvo que el `AGENTS.md` del repo declare esa convención de tests. En tareas de tooling, gate o refactor sin comportamiento observable nuevo, la prueba de aceptación puede ser el propio comando del gate o los tests y goldens existentes, como diga la fase.
- Contratos: implementa los que el plan aprobó, con esas firmas. Si necesitas crear o cambiar un contrato que el plan no tiene, o uno del que otros dependen, detente y confirma con el formato "Voy a [X]. Implica [riesgo]. ¿Sigo?". Prefiere el cambio aditivo.
- Nunca copies datos personales de clientes, partners o empleados a código, fixtures, tests ni al plan: anonimiza.
- Tras unos 3 intentos fallidos con el mismo obstáculo, detente y reporta qué intentaste.

## 5. Verificar

Ejecuta la tarea de verificación de la fase: el comando de verificación del repo (`AGENTS.md` § Comandos; la skill `verify` lo resuelve y reporta). Corrige lo que falle por tu cambio y vuelve a ejecutarlo.

Si el comando acota el lint o el escaneo de secretos al diff con `BASE_REF` (el Makefile Go del estándar, default `origin/HEAD`), córrelo igual que CI, contra la rama destino del PR: `make verify BASE_REF=origin/<rama destino>`. `origin/HEAD` puede apuntar a otra rama y dar un resultado distinto al de CI. Reporta en el cierre el `BASE_REF` usado.

- Tests que fallan: si describen el comportamiento viejo y el nuevo es lo que pide el plan, actualízalos y avísalo; si el código no hace lo que debería, el test tiene razón y se arregla el código.
- Prohibido debilitar assertions, borrar tests, marcarlos `skip`, silenciar errores o hardcodear el resultado esperado para conseguir verde.
- Si falla por algo ajeno a tu cambio, repórtalo con el output real y no lo arregles.

## 6. Actualizar el plan

### Tareas

- Marca `- [x]` cada tarea de la fase que quedó hecha en esta sesión.
- La tarea de verificación se marca solo si el comando pasó en esta sesión, después del último cambio.
- La tarea STOP se marca al presentar la fase para revisión, solo si todas las demás tareas de la fase están marcadas. Si alguna quedó pendiente, déjala sin marcar: así la próxima invocación retoma esta misma fase.
- No toques las tareas de otras fases ni el resto del contenido aprobado.

### Frontmatter

No modifiques las claves existentes. Agrega o actualiza solo estas dos:

```markdown
last_implementation_at: "<YYYY-MM-DDTHH:MM:SSZ>"
has_completed_all_phases: "<true | false>"
```

- `last_implementation_at`: fecha y hora actual en UTC, RFC 3339 (`date -u +%Y-%m-%dT%H:%M:%SZ`).
- `has_completed_all_phases`: `"true"` solo si ya no queda ningún `- [ ]` en el archivo.
- No agregues autoría, herramienta ni modelo.

### Siguiente paso

Reescribe la última línea del archivo, `Siguiente paso: …` (agrégala como última línea si no existe, después de la última sección):

- Si queda una fase pendiente: `Siguiente paso: implementar la Fase N (<nombre>) con la skill implement-plan-phase.`
- Si la fase actual quedó a medias: `Siguiente paso: completar la Fase N (<nombre>): <tareas pendientes>.`
- Si todas las fases están completas: `Siguiente paso: abrir un solo PR con todo el trabajo hacia la rama destino (skill create-pull-request).`

## 7. Detenerte y presentar

Cierra con un solo bloque con las secciones de "Verificación y cierre" de las reglas globales, en este orden y omitiendo las vacías:

- **NEEDS REVIEW**: decisiones sin confirmar y desviaciones del plan sin aprobar (primero, si hay).
- **Resultado vs plan**: por cada tarea de la fase, hecho, parcial o descartado, y por qué; señala las desviaciones ("se planeó X, se hizo Y porque Z").
- **Cambios**: qué y dónde; resalta los contratos nuevos o modificados.
- **Decisiones y supuestos**: avisos acumulados; qué supuestos del plan se confirmaron o se refutaron.
- **Verificado con**: comando ejecutado y la cola real del output; lo que no se ejecutó, listado como no verificado. Si la fase toca contratos, auth, pagos, datos personales, migraciones, infra o routing, o la integración entre servicios, agrega `e2e recomendado: X porque Y`.
- **Pendiente / para después**: qué quedó fuera o bloqueado, por qué, y el próximo paso concreto.
- **Riesgos**: riesgos del plan que se materializaron, nuevos descubiertos y estado de las mitigaciones.

Después, pide al usuario que revise los cambios y sugiere **3 mensajes de commit alternativos, numerados**, con la convención del dueño:

- Formato `type(TICKET): short description`, en inglés, imperativo y corto. `TICKET` sale del nombre de la rama actual (`feat/INF-1234/cancel-order` → `INF-1234`); si la rama no tiene ticket, `type: short description`.
- `type` sale de la rama: si la rama trae tipo (`feat/`, `fix/`, `chore/`, `refactor/`…), las 3 alternativas usan ese tipo y varían la descripción. Solo si la rama no trae tipo, propón 3 tipos distintos y plausibles según el cambio (por ejemplo `feat`, `refactor`, `test`).
- Sin trailers de autoría ni líneas de atribución a un agente.
- Si la fase tocó más de un repo, sugiere los mensajes por repo.

Haz que elegir sea simple: "Responde, por ejemplo, «commit con el mensaje 2»". Si el usuario lo pide, haz el commit con ese mensaje exacto, incluyendo solo los archivos de la fase (nunca el plan) y sin push, salvo que también lo pida. Si la fase tiene la tarea de ignorar `.agents/plans/`, el `.gitignore` es uno de los archivos de la fase.

### Al terminar la última fase

Si con esta fase `has_completed_all_phases` quedó en `"true"`, recuerda que todo el trabajo va en **un solo PR** hacia la rama destino que corresponda (`main`, `develop`, `uat`, una rama de feature o de épica), salvo que el usuario pida otra cosa, y sugiere la skill `create-pull-request`. El plan no va en el PR.

## Prohibido

- Implementar más de una fase en una invocación, o adelantar trabajo de otra fase.
- Commitear o pushear sin que el usuario lo pida.
- Versionar el plan o incluirlo en un commit o PR.
- Marcar como hecha una tarea que no se hizo, o la verificación sin haberla ejecutado después del último cambio.
- Agregar autoría, herramienta o modelo al plan, a los commits o a los PRs.

Adaptada de CodelyTV/agent-harness (© Codely, licencia MIT según su frontmatter). Uso interno del equipo.
