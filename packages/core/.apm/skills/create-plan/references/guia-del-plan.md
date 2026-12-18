# Guía del plan de trabajo

Referencia de la skill `create-plan`, y de `implement-plan-phase` al leer y actualizar un plan. Define cómo se forma un plan, sea cual sea el medio donde se guarde.

## Inputs vinculantes

Los parámetros, criterios y restricciones de la solicitud son inputs vinculantes. Mapéalos así:

- criterios de éxito → "Objetivo" ("listo cuando …");
- restricciones → "Decisiones y supuestos";
- criterios de aceptación → "Plan de verificación".

Si alguno es ambiguo o choca con lo que dice el código, levántalo en "Needs review / aprobación". Nunca lo descartes ni lo reinterpretes en silencio.

## Secciones

El plan tiene estas ocho secciones, con encabezado de nivel 2, en este orden. Omite las que queden vacías, salvo "Riesgos y mitigación": esa solo se omite si de verdad no hay riesgos, nunca se rellena con "sin riesgos".

1. `## Objetivo`
2. `## Estado actual`
3. `## Decisiones y supuestos`
4. `## Cambios y fases`
5. `## Needs review / aprobación`
6. `## Plan de verificación`
7. `## Fuera de scope / para después`
8. `## Riesgos y mitigación`

Después de la sección 8, la última línea del archivo es `Siguiente paso: …` (no es parte de "Riesgos y mitigación"). `implement-plan-phase` la reescribe en cada fase.

### 1. Objetivo

- 1 a 3 oraciones: el problema, qué se construye y por qué importa.
- Una línea `Listo cuando: …` con los criterios de éxito verificables.
- En repos con OpenSpec, cita el change o las specs que el plan implementa (`openspec/changes/<change>/`), sin repetir los requisitos.

### 2. Estado actual

- Cómo funciona hoy lo que se va a cambiar, con evidencia: `archivo:línea`, comportamiento observado (comando y output), contrato formal.
- Los archivos y carpetas relevantes, con su ruta relativa a la raíz del repo, para que el usuario pueda revisarlos.
- Qué se revisó para establecerlo: secciones de `AGENTS.md` (Invariantes y Trampas conocidas que aplican), lo que enruta `## Lectura bajo demanda` (sección de `PROJECT.md`, specs de `openspec/specs/` o, en repos no migrados, archivos de `docs/`), código y tests.
- Lo que no se pudo verificar va etiquetado `assumption: …`. Un plan construido sobre comentarios, README o nombres de cosas es una adivinanza.

### 3. Decisiones y supuestos

- Una línea por decisión no explícita en la solicitud, con su porqué; nombra la alternativa descartada cuando no sea obvia ("X en lugar de Y porque Z").
- Supuestos etiquetados `assumption: …`.
- Los puntos de "Needs review / aprobación" que el usuario resolvió pasan aquí con el sufijo `(resuelto: <opción elegida>)` y salen de "Needs review / aprobación".

### 4. Cambios y fases

Una subsección por fase (`### Fase N: <slice>`), con este contenido:

- Qué entrega la fase y qué puede ver, usar o ejecutar el usuario al terminarla.
- `Archivos:` los archivos que toca (existentes y nuevos).
- `**Contratos**`: ver "Contratos públicos". Si la fase no toca ninguno, en lugar del bloque escribe la línea `Sin cambios en contratos públicos`.
- `**Tests**`: ver "Estrategia de tests".
- `Checkpoint:` cómo saber que la fase está lista y es segura (además del comando de verificación: qué comportamiento queda demostrado y por qué test).
- La lista de tareas con checkboxes (`- [ ] …`). Cita en cada tarea el código existente del que copiar el patrón cuando lo haya (`archivo:línea`).
- Las dos últimas tareas de cada fase, siempre en este orden:
  1. `- [ ] Verificar la fase con el comando de verificación del repo (AGENTS.md § Comandos; skill verify), con BASE_REF=origin/<rama destino del PR> si el comando lo usa, y corregir lo que falle.`
  2. `- [ ] STOP. Presentar los cambios para revisión y sugerir mensajes de commit. No seguir con la siguiente fase hasta que el usuario lo pida explícitamente.`

Solo las tareas de las fases llevan checkbox: cada `- [ ]` del archivo cuenta como una tarea pendiente. No uses checkboxes en ninguna otra sección.

`BASE_REF`: en repos cuyo comando de verificación acota el lint y el escaneo de secretos al diff con `BASE_REF` (el Makefile Go del estándar, default `origin/HEAD`), se corre igual que en CI: `make verify BASE_REF=origin/<rama destino del PR>`. `origin/HEAD` puede apuntar a otra rama y dar un resultado distinto al de CI.

## Fases

- Cada fase es un slice vertical: implementa una parte funcional de punta a punta, atravesando todas las capas y repos que esa parte necesita (contrato de API, UI, lógica y persistencia juntos), en vez de construir capas técnicas por separado.
  - Incorrecto: el port y el adapter de Mongo en la Fase 1, el application service en la Fase 2 y el handler HTTP en la Fase 3.
  - Incorrecto: la acción de la UI en la Fase 1 y el endpoint de backend que invoca en la Fase 2.
  - Correcto: para un endpoint que edita datos de una orden, la Fase 1 implementa el camino feliz por todas las capas (handler HTTP, application service, port y adapter de Mongo, cada uno con sus tests); las fases siguientes agregan las validaciones de casos límite con sus tests.
  - Correcto: para avisar por webhook cuando una orden cambia de estado según las suscripciones del cliente, la Fase 1 implementa la suscripción (con sus tests) y la Fase 2 el envío del webhook (con sus tests).
- Una fase por cada parte del cambio que vale por sí sola, aunque el resto nunca se construyera: con ella alguien puede cumplir un objetivo. Las partes que solo valen juntas forman una sola fase.
- No mezcles responsabilidades en la misma fase. Por ejemplo, no agregues dependencias nuevas en la misma fase que el primer caso de uso que las usa.
- Cada fase compila, pasa el comando de verificación del repo por sí sola y nunca deja el sistema en un estado de negocio incorrecto: se puede commitear sin romper el build, y el código agregado tiene sentido como unidad aislada. Todas las fases van en la misma rama y en un solo PR, salvo que el usuario pida otra cosa.
- Prioriza el feedback temprano: la Fase 1 siempre produce algo que el usuario puede ver, usar o ejecutar (un endpoint que responde el camino feliz en local, una página navegable aunque tenga contenido provisional, un comando que corre), para validar la dirección antes de invertir en pulir.

### Cantidad de fases

Deja que el usuario elija entre las alternativas viables, mostrando qué tareas entran en cada fase de cada una:

- Mínima: 1 fase.
- Intermedia: 2 a 3 fases.
- Granular: más de 3 fases.

Ofrece solo las que respeten las reglas de fases de arriba. Si la tarea es atómica (sus partes solo valen juntas), propone una sola fase y dilo; no inventes alternativas intermedias o granulares.

## Contratos públicos

Solo firmas públicas, en el lenguaje en que se escribe cada una, agrupadas por tipo con el tipo como comentario. Sin dependencias de constructores. Omite los tipos sin cambios. Para cada uno, indica si se crea, se modifica o se elimina. Si la fase no toca ninguno (tooling, gate, refactor interno), escribe `Sin cambios en contratos públicos` y no preguntes por contratos.

Tipos a considerar:

- Endpoints HTTP (método, ruta, request y response) y servicios gRPC (mensajes y RPCs del `.proto`).
- Ports y adapters: las interfaces en `internal/domain/ports` (o su equivalente en el repo) y qué adapter las implementa.
- Application services y la firma de cada método.
- Eventos y topics de Pub/Sub, con su payload.
- Colecciones de Mongo y sus índices; esquemas SQL si el repo usa SQL.
- Variables de entorno nuevas o cambiadas (nombre, default, quién las define en el deploy).
- Textos visibles para el usuario final (UI, correos, mensajes de error públicos).

Ejemplo de bloque de contratos en un repo Go:

```go
// HTTP (new): POST /api/v1/orders/{id}/cancel
// request:  {"reason": "string"}
// response: 200 {"id": "string", "status": "cancelled"}

// Port (modified): internal/domain/ports/order_repository.go
type OrderRepository interface {
    Cancel(ctx context.Context, id string, reason string) error
}

// Application service (new)
func (s *OrderService) Cancel(ctx context.Context, id string, reason string) error
```

Modificar un contrato del que otros dependen (otro servicio, otro repo, un cliente externo) exige detenerse y confirmar: va en "Needs review / aprobación", con la alternativa aditiva como opción.

## Estrategia de tests

Por fase, la estrategia que demuestra su comportamiento con la menor cantidad de tests posible:

- Una prueba de aceptación por objetivo del usuario, a través de la API pública o de la UI.
- Tests unitarios de los application services para las reglas, con casos elegidos por particiones de equivalencia y valores límite. En repos Go con layout hexagonal, la skill `app-tests` define el formato (table-driven, mocks de los ports), si está instalada.
- Entre repos, tests de contrato contra el contrato de la API en lugar de tests end-to-end.
- Nunca pruebes el mismo comportamiento dos veces en niveles distintos.
- Lista cada suite con los comportamientos que cubre, no cada caso de test.

Excepciones:

- Tareas de tooling, gate o refactor sin comportamiento observable nuevo: la prueba de aceptación puede ser el propio comando del gate (vet, lint, el test de una regla) o los tests y goldens existentes que ya cubren el comportamiento. No exijas una prueba a través de la API o la UI.
- Si el `AGENTS.md` del repo declara convenciones de tests (niveles obligatorios, goldens, tests de contrato), respétalas aunque parezcan probar lo mismo dos veces.

## Secciones 5 a 8

- "Needs review / aprobación": cada punto abierto con sus opciones ordenadas, la sugerencia principal y su porqué, y un default ("si no respondes, asumo X"). Solo puntos sin resolver: los resueltos pasan a "Decisiones y supuestos" con `(resuelto: <opción elegida>)`. Sin puntos abiertos, la sección se omite.
- "Plan de verificación": comandos concretos (el de `AGENTS.md` § Comandos, con `BASE_REF=origin/<rama destino del PR>` si lo usa, y los tests de cada fase) y los criterios de aceptación. Separa lo que se va a ejecutar de lo que solo se puede razonar. Las pruebas end-to-end solo si el usuario las pidió; si el cambio toca contratos, auth, pagos, datos personales, migraciones, infra o routing, o la integración entre servicios, agrega una línea `e2e recomendado: X porque Y`.
- "Fuera de scope / para después": lo que deliberadamente no se hace y por qué.
- "Riesgos y mitigación": cada riesgo con su impacto, una mitigación o condición para detenerse, y el camino de rollback (revertir el PR, volver a la revisión anterior de Cloud Run, desactivar la variable).

## Escritura

- Contenido en español. Identificadores, rutas, comandos, bloques de código y el slug, en inglés.
- No uses el carácter `—` para aclaraciones: usa `:` o `-` (por ejemplo, "`OrderService`: application service de órdenes").
- Nunca copies datos personales de clientes, partners o empleados: anonimiza los ejemplos (`<phone>`, `cliente-A`, `ORD-0001`).
- Sin firmas, frases de cierre ni emojis.

## Plantilla

````markdown
---
name: "<slug>"
description: "<una oración>"
created_at: "<YYYY-MM-DDTHH:MM:SSZ>"
ticket: "<KEY-123>"
---

# <Título del plan>

## Objetivo

<1 a 3 oraciones.>

Listo cuando: <criterios de éxito verificables>.

## Estado actual

- <cómo funciona hoy, con `archivo:línea`>
- Revisado: <AGENTS.md § Invariantes / Trampas conocidas, specs o PROJECT.md §x, código y tests>

## Decisiones y supuestos

- <decisión> (en lugar de <alternativa descartada>, porque <porqué>)
- assumption: <supuesto>
- <punto que estaba en Needs review> (resuelto: <opción elegida>)

## Cambios y fases

### Fase 1: <slice vertical>

<Qué entrega y qué puede ver o ejecutar el usuario al terminarla.>

Archivos: `<ruta>`, `<ruta>`

**Contratos**

<Bloque de código con las firmas por tipo de contrato, o la línea "Sin cambios en contratos públicos".>

**Tests**

- `<suite>`: <comportamientos que cubre>

Checkpoint: <qué queda demostrado y con qué test>.

- [ ] <tarea> (patrón: `<archivo:línea>`)
- [ ] Verificar la fase con el comando de verificación del repo (AGENTS.md § Comandos; skill verify), con BASE_REF=origin/<rama destino del PR> si el comando lo usa, y corregir lo que falle.
- [ ] STOP. Presentar los cambios para revisión y sugerir mensajes de commit. No seguir con la siguiente fase hasta que el usuario lo pida explícitamente.

## Needs review / aprobación

- <punto>: opciones <A> (sugerida, porque …) / <B>. Si no respondes, asumo <A>.

## Plan de verificación

- Se ejecuta: `<comando de verificación>`; <tests de cada fase>.
- Solo se razona: <lo que no se puede ejecutar y por qué>.
- Criterios de aceptación: <…>

## Fuera de scope / para después

- <qué no se hace> (<por qué>)

## Riesgos y mitigación

- <riesgo>: impacto <…>; mitigación <…>; rollback <…>.

Siguiente paso: implementar la Fase 1 con la skill implement-plan-phase.
````

Adaptada de CodelyTV/agent-harness (© Codely, licencia MIT según su frontmatter). Uso interno del equipo.
