---
name: openspec-create-spec-from-code
description: Escribe las specs base de OpenSpec (openspec/specs/<capability>/spec.md) del comportamiento que ya existe en el código, para que el siguiente cambio pueda modificarlo o quitarlo en lugar de solo agregar requisitos. Solo aplica a repos que usan SDD con OpenSpec (carpeta openspec/ con config.yaml); en repos sin OpenSpec no se usa, porque el negocio vive en PROJECT.md. Incluye en references/codely-spec-plan/ un esquema de OpenSpec (specs + un plan.md que es también la lista de tareas) que se puede instalar en el repo. Úsala solo cuando el usuario la pida explícitamente; no la invoques por tu cuenta.
---

# Crear specs de OpenSpec a partir del código existente

## Cuándo aplica

Solo en repos que usan SDD con OpenSpec: existe una carpeta `openspec/` con `config.yaml`. En un repo sin OpenSpec esta skill no se usa: el negocio vive en `PROJECT.md` y no se crea `openspec/` para esto. Úsala solo cuando el usuario la pida.

Un cambio de OpenSpec solo puede hacer `MODIFY` o `REMOVE` de un requisito que ya vive en `openspec/specs/`. El comportamiento construido antes de adoptar OpenSpec no tiene spec, así que todo cambio sobre él entra como `ADDED` y la spec olvida lo que había antes. Esta skill escribe esa **línea base** que falta: specs principales del comportamiento que ya está en producción.

La línea base es la spec que OpenSpec habría archivado si la funcionalidad se hubiera construido con él: **intención implementada y verificada**. Cada frase se sostiene contra el código y cada requisito es algo que alguien quiso. Una línea base que maquilla el código es peor que no tenerla, porque la siguiente propuesta se construye sobre ella.

## Entrada

El usuario da texto libre. Interprétalo como uno de estos casos:

| Entrada | Ejemplo | Alcance |
| --- | --- | --- |
| Nada, o una pregunta sobre qué no tiene spec | `¿qué funcionalidades no tienen spec?` | El inventario de la sección «Inventario» de `references/evidence-guidelines.md`. Constrúyelo y detente hasta que el usuario elija una fila. |
| Una capability | `order-cancellation` | Esa capability. |
| Un cambio que el usuario va a hacer | `agregar cancelación parcial de órdenes` | El comportamiento actual que el cambio va a tocar. El comportamiento nuevo es del cambio, no de la línea base. |
| Una ruta o una pantalla | `internal/application/orders` | El concepto de negocio al que sirve esa ruta, rastreado desde ella. |

## Pasos

### 1. Revisar las precondiciones

- Ejecuta `openspec --version`. Si falla, detente y pide al usuario que instale el CLI de OpenSpec: es una herramienta global y no la instalas por tu cuenta.
- Ubica la raíz de OpenSpec: la carpeta `openspec/` que contiene `config.yaml`. Si esa configuración apunta a un store, las specs viven en el store.
- Lee el `context:` de `config.yaml`: ahí se fija el idioma de las specs (en este equipo, español). Si no fija el idioma, no lo decidas tú: propón al usuario la línea a agregar en `context:` (por ejemplo `Escribe specs y planes en español; encabezados estructurales y SHALL/MUST en inglés.`) y espera su respuesta. No edites `config.yaml`.
- Si el repo tiene `PROJECT.md`, léelo como fuente de nivel documentación (pista para encontrar el código, no verdad). Un repo con OpenSpec no debería tenerlo; anótalo para el cierre.

Listo cuando el CLI responde y sabes en qué carpeta van las specs y en qué idioma.

### 2. Delimitar la capability

- Una capability es una carpeta bajo `openspec/specs/`, en kebab-case y con el nombre del concepto de negocio (`order-cancellation`, `shipment-tracking`), nunca el de una clase, una tabla o una carpeta.
- Ejecuta `openspec list --specs`. Si una spec existente ya cubre parte del comportamiento, extiende esa spec.
- Si las áreas involucradas no comparten un concepto de negocio, son varias capabilities: propón la división al usuario.
- Para un cambio que el usuario va a hacer, lista el comportamiento existente que va a tocar y confirma ese alcance con el usuario.
- Ejecuta `openspec list` y busca `openspec/changes/<change>/specs/<capability>/` en cada cambio activo. Si un cambio activo tiene un delta sobre la capability, avisa al usuario que extender la spec principal puede romper el archive de ese cambio, y pregunta si sigues.

Listo cuando el usuario confirmó cada capability y si es nueva o extendida.

### 3. Reunir la evidencia

Lee `references/evidence-guidelines.md` y lanza los subagentes que describe. Delega la exploración: tu trabajo es cruzar los reportes, no leer el código completo.

Listo cuando cada área de cada capability tiene un reporte y cada comportamiento candidato trae su evidencia.

### 4. Clasificar

Asigna cada comportamiento candidato a uno de los cuatro casos de la sección «Los cuatro casos» de `references/evidence-guidelines.md`. Luego pregunta al usuario por todos los candidatos **ambiguos** en una sola ronda, ofreciendo opciones, como describe ese archivo.

Listo cuando cada candidato tiene un caso y cada ambiguo tiene el veredicto del usuario.

### 5. Escribir las specs

Lee `references/spec-format.md` y escribe `openspec/specs/<capability>/spec.md` solo con el comportamiento **intencional y verificado**.

Los valores concretos de los escenarios salen de tests, fixtures o seed data, pero siempre anonimizados: nunca copies teléfonos, correos, direcciones, nombres, IDs nacionales, IDs reales de clientes, partners o empleados, ni números de guía reales. Usa valores sintéticos con la misma forma.

Al extender una spec existente, agrega requisitos y escenarios y deja cada uno de los existentes exactamente como está. Un requisito existente que el código contradice es **drift**: va al reporte, y cambiarlo es trabajo de un cambio de OpenSpec.

Listo cuando cada candidato intencional y verificado es un requisito o un escenario de la spec.

### 6. Validar

Ejecuta `openspec validate <capability> --type spec --strict` por cada spec que escribiste, corrige cada error y advertencia, y vuelve a ejecutarlo.

Listo cuando cada spec pasa la validación estricta.

### 7. Reportar y cerrar

Responde en el idioma del usuario. Reporta, en este orden:

1. Las specs escritas o extendidas, cada una con su id de capability.
2. Las decisiones de alcance: divisiones, extensiones, lo que quedó fuera del alcance y por qué.
3. Los candidatos que quedaron fuera de la spec, cada uno con su caso y su evidencia.
4. El drift entre requisitos existentes y el código.

No parafrasees las specs: los archivos son el entregable. Después cierra con los pasos que pidan los hechos de esta ejecución, en este orden:

- **Siempre**, la revisión:

  ```
  Revisa <rutas de las specs>: salen del código y desde ahora los agentes las tomarán como verdad. Cuando estés de acuerdo, el commit lo decides tú; mensaje sugerido: docs(<TICKET>): add <capability> baseline spec
  ```

  `<TICKET>` sale del nombre de la rama (`feat/INF-1234/slug` → `INF-1234`); sin ticket en la rama, el mensaje es `docs: add <capability> baseline spec`.

- **Si la entrada fue un cambio que el usuario va a hacer**, el camino de vuelta (`/openspec-explore` es el comando de exploración del propio OpenSpec; según cómo esté instalado puede llamarse `/opsx:explore`):

  ```
  Con la línea base lista, sigue con tu cambio: /openspec-explore <el cambio, como lo describió el usuario>
  ```

- **Si dejaste un bug fuera de la spec**, un comando listo para pegar por cada bug, con la evidencia en línea:

  ```
  <n> inconsistencias quedaron fuera de la spec. Para corregir una:
  - /openspec-explore <el comportamiento que pide la intención> falla cuando <el caso que lo rompe> (<archivo:línea>; <el test que lo cubre, o "ningún test lo cubre">)
  ```

- **Si el repo tiene `PROJECT.md`**, la recomendación: migrar su contenido de negocio a specs de OpenSpec y retirarlo, porque en un repo con OpenSpec las specs son la fuente del negocio. No lo migres ni lo borres tú.

## Límites

- Escribe solo bajo `openspec/specs/`. Los cambios, `config.yaml`, `PROJECT.md` y el código quedan como están.
- Deja las specs sin commit: el commit va después de la revisión del usuario, y lo hace el usuario o lo pide explícitamente.
- Nunca copies datos personales de clientes, partners o empleados a una spec ni al reporte.

## Esquema `codely-spec-plan` (opcional)

`references/codely-spec-plan/` es un esquema de OpenSpec para los cambios: en vez de `proposal.md`, `design.md` y `tasks.md`, cada cambio genera specs delta y un solo `plan.md` (objetivo, decisiones y fases en rebanadas verticales) que también es la lista de tareas. Esta skill no lo necesita para escribir la línea base, y no lo instala por su cuenta: hazlo solo si el usuario lo pide.

Para instalarlo en un repo con OpenSpec:

1. Copia la carpeta `references/codely-spec-plan/` (relativa a la carpeta de esta skill) a `openspec/schemas/codely-spec-plan/` en el repo.
2. En `openspec/config.yaml`, pon `schema: codely-spec-plan`. Los cambios creados antes conservan el esquema con el que empezaron.
3. Ejecuta `openspec schema validate codely-spec-plan` y corrige lo que reporte.
4. Agrega `openspec/changes/**/plan.md` al `.gitignore` del repo: el plan es de trabajo y no se versiona; las specs delta y las specs principales sí.

El bloque `apply` del esquema implementa una fase por ejecución, marca las tareas, actualiza `last_implementation_at` en el frontmatter de `plan.md`, sugiere mensajes de commit en la convención `type(TICKET): …` y se detiene: no hace commit. `plan.md` no se versiona; solo se versionan las specs.

Adaptada de CodelyTV/agent-harness (© Codely, licencia MIT según su frontmatter). Uso interno del equipo.
