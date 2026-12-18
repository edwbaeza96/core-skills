---
name: create-plan
description: Crea un plan de trabajo por fases (slices verticales) con las ocho secciones del estándar de planes del dueño, contratos públicos y estrategia de tests por fase, y checklist de tareas que la skill implement-plan-phase ejecuta fase por fase. Explora el código (con subagentes en paralelo si la tarea abarca varias áreas), propone el plan y solo lo guarda en .agents/plans/<fecha>-<slug>/plan.md, sin versionar, cuando el usuario aprueba fases y contratos. Úsala solo cuando el usuario la pida explícitamente; no la invoques por tu cuenta.
---

# Crear un plan de trabajo

La forma del plan (secciones, fases, contratos, tests, plantilla) está en [references/guia-del-plan.md](references/guia-del-plan.md) (ruta relativa a la carpeta de esta skill). Léela antes de proponer nada.

Reglas que no se negocian:

- No escribas el archivo del plan hasta que el usuario apruebe las fases y los contratos.
- El plan nunca se versiona: no lo agregues al índice de git, no lo incluyas en un commit ni en un PR, y no sugieras hacerlo.
- No implementes nada desde esta skill. La implementación es de `implement-plan-phase`, una fase por invocación.

## Pasos

### 1. Tarea y ticket

1. Si el usuario no indicó la tarea, pregúntasela. Los parámetros, criterios y restricciones que dé son vinculantes (ver la guía, "Inputs vinculantes").
2. Toma el ticket de Jira del nombre de la rama actual (`git branch --show-current`): la primera coincidencia de `[A-Z][A-Z0-9]+-[0-9]+` (por ejemplo `feat/INF-1234/cancel-order` → `INF-1234`). Si la rama no tiene ticket, el plan va sin ticket; no crees uno desde esta skill.

### 2. Contexto del repo

Lee, en este orden, lo que aplique:

1. `AGENTS.md`: `## Comandos` (comando de verificación), `## Mapa`, `## Invariantes`, `## Trampas conocidas` y, de `## Lectura bajo demanda`, solo las filas que correspondan a lo que la tarea va a tocar.
2. Lo que enrute `## Lectura bajo demanda` para lo que la tarea toca: la sección de `PROJECT.md`, las specs o, en repos aún no migrados al estándar, archivos de `docs/`. Nunca el archivo completo si la fila apunta a una sección. En repos con OpenSpec (carpeta `openspec/`), además las specs de las capacidades afectadas en `openspec/specs/` y, si hay un change activo para esta tarea en `openspec/changes/<change>/`, su propuesta y sus specs delta: el plan implementa esas specs y no las repite.
3. El código afectado: puntos de entrada, contratos existentes, tests del módulo y el código del que se copiarán patrones.

Las convenciones no se suponen: si algo no está en `AGENTS.md`, en lo que enruta `## Lectura bajo demanda` o en el código, no lo des por hecho.

El "Estado actual" del plan se apoya en evidencia de nivel 1 a 3 (comportamiento observado, código leído con `archivo:línea`, tipos y contratos formales). Lo que venga de comentarios, README o tickets es una hipótesis: verifícala o etiquétala `assumption: …`.

### 3. Exploración con subagentes (si la tarea abarca más de un área)

Si tu entorno puede lanzar subagentes y la tarea toca más de un área independiente (varios repos, servicios, capas o bounded contexts, o backend y UI), delega la exploración en vez de leer todo tú:

- Decide cuántos según la tarea: uno por área de investigación independiente, máximo 4. Un cambio chico y localizado no necesita subagentes: explóralo tú.
- Lánzalos en paralelo, en un solo lote, para que la exploración no sea secuencial. Si ya existe un subagente de exploración en la sesión, reutilízalo.
- Dale a cada uno un encargo acotado y autocontenido (por ejemplo: "en el repo X, contratos HTTP y gRPC que expone el servicio Y y quién los consume", "cómo persiste hoy la entidad Z en Mongo y qué índices tiene").
- Pide que reporten rutas concretas (`archivo:línea`), los contratos existentes que tocaría el cambio y las convenciones a seguir, no archivos completos.
- Sintetiza tú los reportes antes de proponer el plan. Lee directamente solo los archivos que necesites para confirmar un contrato o una convención.

### 4. Fases

Divide la tarea en slices verticales según la guía ("Fases"). Pregunta al usuario cuántas fases quiere, ofreciendo solo las alternativas viables, cada una con las tareas que entrarían en cada fase:

- Mínima: 1 fase.
- Intermedia: 2 a 3 fases.
- Granular: más de 3 fases.

Recomienda una y di por qué. Si la tarea es atómica (sus partes solo valen juntas), propone una sola fase y dilo; no inventes alternativas intermedias o granulares para cumplir la lista. Si el entorno tiene una herramienta para preguntar con opciones, úsala; si no, pregunta en el texto con las opciones numeradas.

### 5. Contratos públicos por fase

Para cada fase, lista los contratos públicos que se crean, modifican o eliminan (tipos en la guía, "Contratos públicos"). Pregunta al usuario cuáles considera; si no los da, propónlos a partir de la tarea y del código. Omite los tipos de contrato sin cambios. Si la tarea no toca ningún contrato público (tooling, gate, refactor interno), escribe `Sin cambios en contratos públicos` en la fase y no preguntes por contratos.

Si una fase modifica un contrato del que otros dependen (un endpoint o proto que consume otro servicio, el payload de un topic de Pub/Sub, una colección que otro servicio lee, una variable de entorno que define el deploy), márcalo en "Needs review / aprobación" y pide confirmación explícita. Prefiere el camino aditivo (campo nuevo opcional, endpoint o versión nueva) antes que el breaking.

### 6. Proponer y pedir aprobación

Presenta el plan completo en la conversación, con las ocho secciones de la guía en orden. Pide que el usuario apruebe las fases y los contratos, y que responda los puntos de "Needs review / aprobación" (cada uno con su default). Ajusta y vuelve a proponer hasta que apruebe. No crees el archivo antes.

Al aprobar, cada punto resuelto sale de "Needs review / aprobación" y pasa a "Decisiones y supuestos" con el sufijo `(resuelto: <opción elegida>)`. En "Needs review / aprobación" quedan solo los puntos que el usuario dejó abiertos; si no queda ninguno, la sección se omite.

### 7. Asegurar que el plan no se versione

Antes de guardar, desde la raíz del repo:

```bash
git check-ignore -q .agents/plans/probe.md && echo ignored || echo not-ignored
```

- `ignored`: sigue; no toques el `.gitignore`.
- `not-ignored`: propone agregar la línea `.agents/plans/` al `.gitignore` del repo, mostrando el cambio. Agrégala solo si el usuario acepta. Esa línea sí es un cambio del repo y viaja en el PR del trabajo: agrega `.gitignore` al `Archivos:` de la Fase 1 y, como primera tarea de esa fase, `- [ ] Ignorar .agents/plans/ en .gitignore (la línea se agregó al guardar el plan: confirmarla e incluirla entre los archivos de la fase).`, para que `implement-plan-phase` la lleve en los archivos de la fase. Si no acepta, guarda igual y avisa que el plan queda sin ignorar, que nunca debe agregarse a un commit y que, si la copia de `scripts/check-agents-md.sh` del repo está al día con la skill `agents-md`, el gate falla con un plan trackeado.
- Si el repo ya trackea algo bajo `.agents/plans/` (`git ls-files .agents/plans`), dilo; no lo borres sin confirmación.

### 8. Guardar

- Ruta: `.agents/plans/<YYYY-MM-DD>-<slug>/plan.md`, con la fecha local de hoy (`date +%Y-%m-%d`) y un slug en inglés, kebab-case, semántico (por ejemplo `.agents/plans/2026-12-18-cancel-order-endpoint/plan.md`).
- Contenido: la plantilla de la guía, con el plan aprobado y el frontmatter de abajo.

Frontmatter (exactamente estas claves; omite `ticket` si la rama no tiene):

```markdown
---
name: "<slug>"
description: "<una oración con lo que se construye>"
created_at: "<YYYY-MM-DDTHH:MM:SSZ>"
ticket: "<KEY-123>"
---
```

- `created_at`: fecha y hora actual en UTC, RFC 3339 (`date -u +%Y-%m-%dT%H:%M:%SZ`).
- No agregues autoría, herramienta ni modelo al frontmatter ni al cuerpo. `implement-plan-phase` agrega después `last_implementation_at` y `has_completed_all_phases`.

### 9. Siguientes pasos

Una vez guardado, da la ruta del archivo y pregunta al usuario qué quiere hacer, ofreciendo estas opciones:

1. Nada más por ahora.
2. Implementar la Fase 1 con la skill `implement-plan-phase`.

Si elige implementar, implementa solo la Fase 1, siguiendo `implement-plan-phase`. Nunca implementes todas las fases de una vez.

## Prohibido

- Escribir el plan antes de la aprobación de fases y contratos.
- Versionar el plan o sugerir commitearlo.
- Copiar datos personales de clientes, partners o empleados (nombres, teléfonos, correos, direcciones, IDs nacionales, tracking con destinatario) al plan: usa valores anonimizados (`<phone>`, `cliente-A`, `ORD-0001`).
- Afirmar en "Estado actual" algo que no leíste ni observaste, sin etiquetarlo `assumption: …`.
- Firmas, frases de cierre o emojis en el plan.

Adaptada de CodelyTV/agent-harness (© Codely, licencia MIT según su frontmatter). Uso interno del equipo.
