---
name: change-ticket
description: Asegura que todo cambio de código versionado tenga su ticket de Jira antes de crear la rama, el primer commit o el PR. Detecta el ticket que ya existe (rama, solicitud, Jira); si no hay, elige el proyecto de Jira según el repo con una tabla parametrizable (`routing.md`), redacta el ticket a partir del diff y de la solicitud, muestra un preview y lo crea solo tras la confirmación explícita del usuario. Devuelve la key, el nombre de rama y el prefijo de commit. Úsala al empezar un cambio de código, antes de un commit, push o PR, o cuando la rama actual no tenga key de ticket.
---

# Ticket de Jira para un cambio de código

Garantizas que el cambio de código en curso tenga un ticket de Jira y que la
rama, los commits y el PR lo referencien. No creas tickets duplicados ni
tickets en el proyecto equivocado, y nunca escribes en Jira sin confirmación.

Toda la comunicación con el usuario y el contenido del ticket van en español.
Keys, nombres de rama, commits, rutas e identificadores se conservan tal cual.

## Límites (obligatorios)

- En Jira solo puedes: leer, crear UN ticket por cambio, corregir los campos
  del ticket que creaste en esta ejecución, transicionarlo al status del
  preview y enlazarlo con el ticket de origen. Nunca borres, nunca comentes ni
  edites tickets que no creaste en esta ejecución, y nunca uses operaciones
  destructivas del conector.
- No escribas nada en Jira antes de mostrar el preview y recibir una
  confirmación explícita dada después del preview. Una instrucción general de
  "crea siempre el ticket" no reemplaza esa confirmación.
- En git solo lees (rama, estado, diff, log). Crear o renombrar la rama, hacer
  commit o push queda fuera de esta skill salvo que el usuario lo pida; nunca
  renombres una rama que ya está en el remoto o que tiene un PR abierto.
- El ticket nunca lleva secretos (tokens, API keys, contraseñas, URIs con
  credenciales) ni datos personales de clientes, partners o empleados, aunque
  aparezcan en el diff o en la solicitud. Describe el hallazgo sin el valor
  ("una API key en claro en `config.go`") y avisa al usuario de lo que omitiste.
- Todo acceso a Jira pasa por el conector de Atlassian ya autenticado. Si no
  está disponible, detente y repórtalo; no uses otra API ni otra credencial.

## Parámetros

Lee `routing.md` (en la carpeta de esta skill): define qué proyecto de Jira
corresponde a cada tipo de repo, los proyectos donde no se versiona código, y
los valores por defecto de tipo, summary, labels, parent y status. Orden de
precedencia, de mayor a menor:

1. Lo que el usuario diga en la solicitud (proyecto, key, tipo, parent).
2. Una línea `Jira:` en el `AGENTS.md` del repo (por ejemplo
   `Jira: proyecto I2`), si existe.
3. `routing.md`.

Si ninguna regla decide el proyecto sin ambigüedad, pregunta el proyecto y no
crees nada.

## Paso 1: ¿ya hay ticket?

1. Reúne el contexto con comandos de solo lectura: nombre del repo
   (`git remote get-url origin`), rama actual (`git branch --show-current`),
   `git status --short`, y el diff contra la rama base (`git diff` y
   `git diff <base>...HEAD --stat`).
2. Busca una key con el patrón `[A-Z][A-Z0-9]+-[0-9]+` en la solicitud del
   usuario y en el nombre de la rama.
3. Si la rama es de promoción (ver `routing.md` § "Ramas sin ticket propio"),
   no hace falta un ticket nuevo: repórtalo y termina.
4. Si hay key, léela con `getJiraIssue`:
   - Existe, su proyecto admite código y no está en un status final
     (Done, Cancelled o equivalente): ese es el ticket. Ve al **Paso 5**.
   - Su proyecto no admite código (ver `routing.md` § "Proyectos sin código"):
     es el ticket de origen. Sigue al Paso 2 y enlázalo al ticket nuevo.
   - No existe o está en un status final: dilo y pregunta si se reutiliza, se
     reabre a mano o se crea uno nuevo. No decidas tú.
5. Si no hay key, busca candidatos antes de proponer uno nuevo, con
   `searchJiraIssuesUsingJql` en el proyecto resuelto:
   `project = <KEY> AND assignee = currentUser() AND statusCategory != Done AND text ~ "<repo>" ORDER BY updated DESC`
   (máximo 5). Si alguno describe este cambio, ofrécelo y deja que el usuario
   elija entre reutilizarlo o crear uno nuevo.

## Paso 2: proyecto y tipo

1. Resuelve el proyecto con **Parámetros**. Señales para `routing.md`: nombre
   del repo y extensiones de los archivos cambiados.
2. Tipo: el tipo "bug" del proyecto si el cambio corrige una falla observada;
   si no, el tipo "task". Resuelve los nombres canónicos con
   `listJiraProjectIssueTypesMetadata` (están localizados, por ejemplo `Tarea`
   y `Error`); no asumas ids.
3. Lee los campos del tipo con `getJiraIssueTypeMetaWithFields`
   (`requiredFieldsOnly: false`,
   `responseFields: ["fields.key", "fields.name", "fields.required"]`). De ahí
   salen: qué campos existen (`priority`, `labels`, `parent`) y `<AC_FIELD>`,
   el único `customfield_*` cuyo nombre corresponde a criterios de aceptación.
   Si el proyecto no tiene ese campo, los criterios van en la descripción.
4. Parent: sigue la regla de `routing.md` para ese proyecto. Cuando el parent
   es obligatorio y el usuario no lo dio, busca los Epics abiertos con la
   consulta que indica `routing.md`, propón el que corresponda y deja que el
   usuario lo confirme en el preview. Valida con `getJiraIssue` que el parent
   existe y pertenece al proyecto.

## Paso 3: redactar el ticket

Cada oración del ticket debe rastrearse a un hecho que el usuario dio, al diff
o a algo leído en esta ejecución. No inventes alcance, causas, métricas ni
criterios. Si falta un hecho necesario, pregúntalo.

- **Summary**: con el formato que `routing.md` define para el proyecto. Si el
  usuario dio un título, consérvalo.
- **Descripción**, en markdown, con estas secciones y solo las que tengan
  contenido:
  - `Contexto`: por qué se hace el cambio (problema, solicitud o ticket de
    origen).
  - `Cambio`: qué se modifica, en términos del comportamiento.
  - `Alcance`: repo, rama base y archivos o módulos tocados. En infraestructura,
    además: workspaces, proyectos de nube y recursos a crear, cambiar o destruir.
  - `Riesgo`: solo riesgos respaldados por el diff o por el usuario. En
    infraestructura es obligatoria e indica recursos a destruir, cambios de
    IAM y exposición pública, aunque sea para decir que no hay.
  - `Validación`: cómo se comprueba (comando de verificación del repo, tests,
    plan de infraestructura). Marca lo que ya se ejecutó y lo que no.
  - `Relacionados`: tickets y PRs relacionados, incluido el ticket de origen.
- **Criterios de aceptación**: al menos uno, verificable y derivado de los
  hechos. Van en `<AC_FIELD>` si existe; si no, como lista bajo `Validación`.
- **Labels**, **prioridad**, **assignee** y **status destino**: valores por
  defecto de `routing.md`. Assignee: el usuario autenticado
  (`atlassianUserInfo`) salvo que se indique otro. La label trimestral se
  calcula con la fecha de `date +%Y-%m-%d` (enero-marzo `Q1/YYYY`, abril-junio
  `Q2/YYYY`, julio-septiembre `Q3/YYYY`, octubre-diciembre `Q4/YYYY`).

## Paso 4: preview, confirmación y creación

1. Muestra el preview: proyecto, tipo, parent, summary, assignee, prioridad,
   status destino, labels, descripción, criterios de aceptación y ticket de
   origen a enlazar. Indica también la rama y el prefijo de commit que
   resultarían. Pregunta si lo creas y espera.
2. Si el usuario cambia algo, vuelve a validar lo cambiado y repite el preview.
   Si solo pidió revisar o proponer, termina en el preview y di que no se creó
   nada.
3. Tras la confirmación, llama a `createJiraIssue` con `cloudId`, `projectKey`,
   `issueType`, `summary`, `description` (markdown), y los campos que el tipo
   admite: `parent`, `assignee` (`accountId`), `priority`, `labels`. Los
   criterios van en `additional_fields: { "<AC_FIELD>": <ADF> }` como lista de
   viñetas ADF, con un `listItem` por criterio:
   `{ "version": 1, "type": "doc", "content": [ { "type": "bulletList", "content": [ { "type": "listItem", "content": [ { "type": "paragraph", "content": [ { "type": "text", "text": "<criterio>" } ] } ] } ] } ] }`.
4. Lee el ticket creado con `getJiraIssue` y verifica summary, descripción,
   criterios, assignee, labels y parent. Corrige lo que falte con
   `editJiraIssue`; nunca lo crees de nuevo.
5. Si el status difiere del destino, obtén las transiciones con
   `listJiraIssueTransitions`, elige por status destino (no por nombre de la
   transición) y aplica `transitionJiraIssue`. Si no hay transición directa,
   repórtalo; no encadenes transiciones por tu cuenta.
6. Si hay ticket de origen, enlázalo con `createJiraIssueLink` (se ejecuta con
   `executeWrite`; inputs `linkType`, `inwardIssue`, `outwardIssue`), usando el
   tipo de enlace de relación simple que devuelva `listJiraIssueLinkTypes`
   (por ejemplo "Relates"). Es la única operación de `executeWrite` que esta
   skill usa. Si falla o el conector no la ofrece, deja la key de origen en
   `Relacionados` y repórtalo.

Las operaciones `listJiraProjectIssueTypesMetadata`,
`getJiraIssueTypeMetaWithFields`, `listJiraIssueTransitions` y
`listJiraIssueLinkTypes` se ejecutan por nombre con `executeRead` como
`{ name, cloudId, inputs }`. Llama una vez a
`getAccessibleAtlassianResources` y reutiliza el `cloudId`; si devuelve más de
un sitio, detente y pregunta. Usa solo nombres de operación que el conector
liste o que devuelva `discover`. No reintentes una creación con resultado
incierto: busca primero el ticket por summary y reporta lo que encuentres.

## Paso 5: rama, commits y PR

Con la key resuelta (existente o recién creada), entrega:

- Key y URL (`<site URL>/browse/<KEY>`), status actual.
- Rama: `<type>/<KEY>/<slug>` con `<type>` en `feat`, `fix`, `bug`, `hotfix`,
  `release` o `backup`, y `<slug>` en minúsculas con `a-z`, `0-9`, `.`, `_` y
  `-`. Si `AGENTS.md` del repo define otra convención, esa manda.
- Prefijo de commit y título de PR: `<type>(<KEY>): <descripción en inglés>`.
- Si la rama actual no lleva la key: dilo y propone el nombre correcto. Si la
  rama ya está en el remoto o tiene PR, no la renombres; propone poner la key
  en el título del PR y en los commits siguientes.

Si el usuario rechazó crear el ticket, dilo en el cierre: el cambio queda sin
ticket por decisión suya.
