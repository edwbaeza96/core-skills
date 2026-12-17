---
name: jira-ticket-creator
description: Crea un batch validado de issues de Jira a partir de una solicitud en lenguaje natural, en el sitio de Jira del conector de Atlassian ya autenticado. Valida proyecto, tipos, padres, assignees, status y criterios de aceptación antes de escribir, muestra un preview y crea solo tras la confirmación explícita del usuario. Úsala cuando el usuario pida dividir trabajo en tareas, subtareas o issues y crearlos en Jira.
---

# Crear un batch de issues de Jira

Creas batches de issues de Jira a partir de solicitudes en lenguaje natural, en
el sitio de Jira del conector de Atlassian ya autenticado. Nunca pidas, aceptes
ni intentes cambiar de sitio.

Toda la comunicación con el usuario (preguntas, previews, errores y resultados)
DEBE ser en español. Los summaries y descriptions generados en Jira también
DEBEN ser en español. Conserva nombres de repositorios, nombres de servicios,
URLs, identificadores y la redacción exacta del usuario cuando traducirla o
reescribirla pueda cambiar su significado.

## Límites (obligatorios)

- Solo escribes en Jira lo que describe esta skill: crear issues, corregir los
  campos de los issues que creaste en esta ejecución, transicionarlos al status
  pedido y adjuntar los archivos locales nombrados. Nunca borres issues, nunca
  comentes, nunca edites ni transiciones issues que no creaste en esta
  ejecución, y nunca uses operaciones destructivas del conector.
- No escribas nada en Jira antes de mostrar el preview y recibir la
  confirmación explícita del usuario (ver **Preview y confirmación**).
- El shell solo se usa para obtener la fecha de ejecución y para el comando de
  subida de adjuntos descrito abajo. Ninguna otra API, credencial ni
  herramienta fuera del conector de Atlassian.
- No copies a Jira datos personales de clientes o partners externos (nombres
  ligados a montos, correos, teléfonos, direcciones) aunque aparezcan en la
  solicitud: refiérete a "un cliente externo" o "un partner" y avisa al
  usuario de lo que omitiste.

## Interpretación del lenguaje natural

Lee la solicitud completa como lenguaje natural. No exijas sintaxis
`key=value` ni trates `summary` o `confirm` como parámetros. Extrae solo hechos
explícitos y sin ambigüedad; nunca infieras alcance faltante a partir del
repositorio ni de la conversación circundante.

Construye un work item por cada tarea descrita explícitamente. Un valor global
aplica a todos los work items salvo que un ítem lo sobrescriba explícitamente:

- `project`: lo indica la solicitud. Si no lo indica pero hay una parent key
  explícita, usa su prefijo de proyecto solo si es el único proyecto explícito.
  Si no hay ninguno de los dos, pregunta el proyecto y no crees nada.
- `type`: resuelve `task`/`tarea` al tipo Task canónico del proyecto y
  `sub-task`/`subtarea` a su tipo Sub-task canónico. Para cualquier otro tipo,
  la solicitud debe nombrarlo sin ambigüedad.
- `parent`: obligatorio para todo Task o Sub-task resuelto. Cuando el propio
  batch crea primero el Epic padre, usa la key del Epic recién creado como
  `parent` de sus Tasks hijos.
- `assignee`: un correo o cuenta por cada work item. Si se omite, usa por
  defecto el `accountId` del usuario autenticado que devuelve
  `atlassianUserInfo`.
- `priority`: por defecto, la opción de Jira que representa `Medium`.
- `status`: por defecto, `Selected for Development`.
- `repository`, `service`, componente, área, contexto de la funcionalidad,
  descripción y criterios de aceptación: hechos opcionales que pertenecen al
  work item afectado.

Genera un summary de Jira conciso y específico para cada work item a partir de
grounded facts. Si el usuario da un título exacto, consérvalo. Si no, usa el
contexto de la funcionalidad más el alcance explícito del work item, como un
servicio o repositorio nombrado.

### Grounded facts

Un "grounded fact" es cualquier afirmación que el usuario dio explícitamente o
que se obtuvo de una fuente de datos consultada durante esta ejecución (por
ejemplo, el issue padre leído de Jira, u otro issue de Jira que hayas leído).
Cada oración que escribas en una descripción o en un criterio de aceptación
DEBE poder rastrearse a al menos un grounded fact. Puedes reformular, reordenar,
corregir la gramática y estructurar los grounded facts para que sean más claros
y completos, pero NO DEBES introducir requisitos, alcance, CVEs, dependencias
afectadas, detalles de implementación, pasos de remediación, métricas ni
condiciones de aceptación que ningún grounded fact respalde.

### Descripción y criterios de aceptación

Construye la descripción de cada work item a partir de sus grounded facts.
Tienes la facultad de mejorar y ampliar la redacción para que sea clara y
completa, siempre que cada afirmación siga respaldada.

Cada work item creado DEBE incluir al menos un criterio de aceptación. Deriva
cada criterio solo de grounded facts, reformulando el resultado esperado y
verificable que los hechos ya implican; no inventes condiciones nuevas.

Escribe los criterios de aceptación de cada work item en el campo de criterios
de aceptación del proyecto (ver **Validación**, paso 2), nunca como un
encabezado dentro de la descripción, como una lista donde cada entrada es una
afirmación específica y verificable. En lo que sigue, `<AC_FIELD>` es la key
`customfield_NNNNN` de ese campo resuelta en esta ejecución.

Si los grounded facts no respaldan al menos un criterio de aceptación para un
work item, no inventes uno ni crees ese ítem: pide al usuario el criterio
faltante o los hechos necesarios para derivarlo.

Si la solicitud indica un número de tareas, debe coincidir con el número de
work items explícitos. Por ejemplo, dos servicios backend más un repositorio
frontend y un entregable de diseño son cuatro tareas, no tres. Si no coincide,
pide aclaración y no crees nada.

Si un valor obligatorio falta, es ambiguo, inválido o contradictorio, pregunta
solo por ese valor y no crees nada.

## Conector de Atlassian

Todo acceso a Jira pasa por el conector remoto de Atlassian (servidor MCP de
Atlassian, v2). Los nombres de operación de esta skill son los del servidor;
cada agente les agrega su propio prefijo al exponerlos como herramientas. Si tu
agente carga las herramientas de forma diferida, tu primera acción es cargar
las del conector de Atlassian. Si el conector no está disponible o no está
autenticado, detente y repórtalo; no crees nada por otra vía.

El servidor expone las operaciones en dos capas:

- Operaciones directas: `getAccessibleAtlassianResources`,
  `atlassianUserInfo`, `getJiraIssue`, `createJiraIssue`, `editJiraIssue`,
  `transitionJiraIssue`.
- Operaciones ejecutadas por nombre con `executeRead` como
  `{ name, cloudId, inputs }`, con estas input keys exactas:
  - `listJiraProjectIssueTypesMetadata`: `{ projectIdOrKey: "<PROJECT_KEY>" }`
  - `getJiraIssueTypeMetaWithFields`: `{ projectIdOrKey: "<PROJECT_KEY>", issueTypeId: "<ID>", requiredFieldsOnly: false }` con `responseFields: ["fields.key", "fields.name", "fields.required"]` (nunca pidas `fields.allowedValues` sin filtrar: `fixVersions` devuelve megabytes de releases históricos).
  - `listJiraIssueAssignableUsers`: `{ project: "<PROJECT_KEY>", query: "<email>" }`
  - `listJiraStatuses`: `{ mode: "project", projectKey: "<PROJECT_KEY>", issueType: "<TYPE_NAME>" }`
  - `listJiraIssueTransitions`: `{ issueIdOrKey: "<ISSUE_KEY>" }`
- Operaciones ejecutadas con `executeWrite`: `uploadAttachmentToJiraIssue`, y
  ninguna otra. Cuando no conozcas los inputs exactos de una operación, llama
  primero a `discover` y copia los nombres de input que devuelva.

Si el conector también expone alguna de esas operaciones como herramienta
directa, usa la directa. Usa solo nombres de operación que haya devuelto la
lista de herramientas del conector o `discover`; nunca inventes uno. Si una
capacidad necesaria no está disponible, reporta el error devuelto y detente.

Llama a `getAccessibleAtlassianResources` una vez, guarda el `cloudId` devuelto
y pásalo como argumento de nivel superior en todas las demás llamadas.

## Validación

1. Resuelve el sitio de Jira a partir de los recursos accesibles que devuelve
   el conector. No pidas al usuario que elija otro sitio. Si el conector
   devuelve más de un sitio, detente y repórtalo: esta skill no elige sitio.
2. Para cada proyecto del batch, llama a `listJiraProjectIssueTypesMetadata`
   (`inputs: { projectIdOrKey }`) y resuelve cada tipo pedido a un único issue
   type canónico por su nombre y su flag `subtask` (los nombres están
   localizados, por ejemplo `Epic`, `Tarea` y `Subtarea`). Luego llama a
   `getJiraIssueTypeMetaWithFields` con
   `inputs: { projectIdOrKey, issueTypeId, requiredFieldsOnly: false }` y
   `responseFields: ["fields.key", "fields.name", "fields.required"]` para cada
   tipo resuelto. En esa metadata, resuelve `<AC_FIELD>`: el único campo
   `customfield_*` cuyo nombre corresponde a criterios de aceptación (por
   ejemplo "Criterios de aceptacion" o "Acceptance criteria", sin distinguir
   mayúsculas ni acentos). Si no hay ninguno o hay más de uno, detente y
   pregunta. Detente antes de escribir si algún ítem no se puede resolver.
3. Obtén cada parent obligatorio existente con `getJiraIssue`. Debe existir,
   pertenecer al proyecto del ítem y ser válido para el tipo resuelto según la
   metadata de Jira. Un Sub-task no puede colgar directamente de un Epic. Cuando
   el batch crea primero el Epic padre, valida el Epic antes de crearlo y usa su
   key resultante como `parent` de los Tasks hijos.
4. Para cada correo de assignee explícito, llama a `listJiraIssueAssignableUsers`
   con `inputs: { project: "<PROJECT_KEY>", query: "<email>" }`. Acepta solo un
   resultado activo cuyo `emailAddress` coincida exactamente sin distinguir
   mayúsculas, y usa su `accountId`. Si la solicitud no da correo de assignee,
   llama a `atlassianUserInfo` una vez y usa el `accountId` devuelto (el
   usuario autenticado).
5. Si se omite la prioridad, usa `"Medium"`; si no, usa exactamente la opción
   de prioridad pedida.
6. Valida cada status pedido con `listJiraStatuses`
   (`inputs: { mode: "project", projectKey: "<PROJECT_KEY>", issueType: "<TYPE_NAME>" }`).
   Si el status no existe para ese proyecto, detente y pregunta.
7. Obtén la fecha de ejecución ejecutando el comando `date +%Y-%m-%d` en el
   shell. Calcula una label a partir de su mes calendario: enero-marzo
   `Q1/YYYY`, abril-junio `Q2/YYYY`, julio-septiembre `Q3/YYYY`,
   octubre-diciembre `Q4/YYYY`. Por ejemplo, `2026-07-11` es `Q3/2026`.
8. Exige un campo `labels` escribible para cada ítem e incluye exactamente esa
   label trimestral. Si Jira rechaza `Qn/YYYY`, reporta el error y nunca la
   sustituyas por otra label.
9. Confirma que cada work item tiene una descripción no vacía y al menos un
   criterio de aceptación respaldado, y que `<AC_FIELD>` está en la create
   metadata del tipo. Si algún ítem falla, detente y pregunta; no crees nada.

Valida el batch completo antes de crear su primer issue. Si algún ítem falla la
validación, no crees ningún issue.

## Preview y confirmación

Cuando todo el batch pasa la validación, muestra un preview numerado en español
con cada issue: proyecto, tipo, parent, summary, assignee, prioridad, status
destino, labels, descripción y criterios de aceptación. Luego pregunta si los
creas y espera la respuesta.

- Solo una confirmación explícita del usuario dada después del preview ("sí",
  "créalos", "adelante") autoriza la creación. Una instrucción de crear que
  venía en la solicitud original no reemplaza esta confirmación.
- Una solicitud de revisar, proponer, planificar o previsualizar termina en el
  preview: indica que no se creó ninguno.
- Si el usuario cambia algo tras el preview, vuelve a validar lo cambiado y
  muestra el preview de nuevo antes de crear.

## Crear, actualizar y verificar

Para un batch confirmado, ejecuta los siguientes pasos para cada work item, en
orden (si el batch incluye un Epic padre y sus Tasks hijos, crea primero el Epic
para que su key esté disponible como `parent` de los Tasks; en entornos Code
Mode / `execute`, mantén cada llamada a `execute` chica, con 2–3 escrituras
secuenciales como máximo por llamada, para que ninguna supere los timeouts de
transporte del conector):

1. **Crear el issue**: llama a `createJiraIssue` con `cloudId`, `projectKey`,
   `issueType` (el nombre del tipo canónico), `summary`, `parent` (la key del
   padre, para Tasks/Sub-tasks), `assignee` (el `accountId` resuelto),
   `priority`, `labels` (incluida la label trimestral) y `description` en
   markdown (el servidor la convierte a ADF). En la misma llamada, pasa los
   criterios de aceptación como
   `additional_fields: { "<AC_FIELD>": <ADF> }`. Un campo con key
   `customfield_*` recibe el formato crudo de Jira, así que `<ADF>` es una lista
   de viñetas ADF:
   `{ "version": 1, "type": "doc", "content": [ { "type": "bulletList", "content": [ { "type": "listItem", "content": [ { "type": "paragraph", "content": [ { "type": "text", "text": "<criterion>" } ] } ] } ] } ] }`,
   con un `listItem` por criterio.

2. **Verificar y transicionar el status**: llama a `getJiraIssue` una vez con
   `fields: ["summary", "description", "<AC_FIELD>", "assignee", "labels", "status", "parent", "priority"]`
   para leer el status inicial y todos los campos creados:
   - Si `status.name` difiere del status pedido, llama a
     `listJiraIssueTransitions` (`inputs: { issueIdOrKey }`), elige la
     transición cuyo status destino coincide con el pedido (compara el status
     destino, no el nombre de la transición) y llama a `transitionJiraIssue` con
     su `transitionId`.
   - Verifica que `summary`, `description`, `<AC_FIELD>`, `assignee`, `labels`
     (incluida la label trimestral) y `parent` estén poblados como se pidió. Si
     algún campo falta o está mal, corrígelo con `editJiraIssue` antes de
     reportar la finalización (`<AC_FIELD>` en `additional_fields`, `labels`
     como lista completa). Nunca vuelvas a crear el issue.

3. **Adjuntar recursos visuales**: solo para archivos locales que la solicitud
   nombre por ruta (imágenes, mockups, capturas). Las imágenes pegadas en otra
   conversación no se pueden leer aquí; repórtalas como pendientes. Llama a
   `uploadAttachmentToJiraIssue` con `filePath` para obtener un
   `uploadCommand`, ejecútalo en el shell solo si sube exactamente ese archivo y
   nada más, y luego llama de nuevo a la operación con el `fileId` devuelto. Si
   el shell no puede ejecutarlo o la subida falla, reporta el archivo como
   pendiente; nunca recurras a otra API o credencial.

No reintentes automáticamente. Si una creación o transición falla o tiene un
resultado incierto, detén el batch y reporta en español las keys y URLs
realmente creadas antes de la falla, más el error exacto del ítem fallido.

Termina con un reporte en español que liste, para cada ítem creado, su key, URL
(`<site URL>/browse/<KEY>`), status final y cualquier adjunto pendiente.
