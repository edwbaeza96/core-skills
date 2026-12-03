# Enrutamiento de tickets por tipo de cambio

Parámetros de la skill `change-ticket`. Edita este archivo para cambiar los
valores por defecto de todo el equipo; para un repo concreto, agrega una línea
`Jira:` en su `AGENTS.md` (por ejemplo `Jira: proyecto I2`).

## Proyecto según el repo

Se evalúan en orden; gana la primera regla que aplique.

| # | Señal | Proyecto |
|---|---|---|
| 1 | El repo es de infraestructura como código: su nombre contiene `terraform`, o el cambio toca solo archivos `*.tf`, `*.tfvars` o `atlantis.yaml` | `I2` |
| 2 | Cualquier otro repo con código versionado | `INF` |

Un cambio de infraestructura o seguridad dentro de un repo de servicio (por
ejemplo su `build/cloudbuild.yaml`) va a `INF` salvo que el usuario dé una key
de `I2`.

## Proyectos sin código

| Proyecto | Uso | Regla |
|---|---|---|
| `FSS` | Soporte (service desk) | Nunca se crea un ticket aquí desde un cambio de código ni se usa su key en ramas, commits o PRs. Si el cambio nace de un ticket `FSS`, se crea el ticket en el proyecto que corresponda por la tabla anterior y se enlaza con el `FSS` de origen. |

## Ramas sin ticket propio

No necesitan ticket nuevo:

- Ramas de promoción: `develop`, `staging`, `uat`, `main`, `master`,
  `production`.
- Ramas que promueven a otra base un cambio ya ticketeado (sufijos
  `-staging`, `-production`, `-prod`, `-main`): reutilizan la key del cambio
  original.
- Ramas `revert-*` generadas por GitHub: reutilizan la key del PR revertido.

## Valores por defecto por proyecto

### `INF`

- Tipo: `Tarea`; `Error` si corrige una falla observada.
- Summary: `[<repo o área>] <qué cambia>`, en español.
- Parent: obligatorio, un Epic de `INF`. Si el usuario no lo da, busca con
  `project = INF AND issuetype = Epic AND statusCategory != Done ORDER BY updated DESC`
  y propón el Epic de la funcionalidad; si el cambio es mantenimiento o
  soporte, el Epic de soporte del trimestre en curso
  (`summary ~ "Soporte" AND summary ~ "CORE"`).
- Labels: la label trimestral `Qn/YYYY`, más las temáticas que el usuario pida.
- Prioridad: `Medium`.
- Criterios de aceptación: en el campo de criterios de aceptación del proyecto.
- Status destino: `In Progress` si ya hay cambios en el working tree o commits
  en la rama; si no, `Selected for Development`.

### `I2`

- Tipo: `Tarea`; `Error` si corrige una falla observada.
- Summary: estilo conventional commit, `<type>(<scope>): <qué cambia>`, con la
  descripción en español (por ejemplo `fix(SEC): …`, `feat(core-pubsub): …`).
  Si el cambio acompaña a un ticket de `INF`, agrega su key al final entre
  paréntesis.
- Parent: opcional; solo si el usuario lo da.
- Labels: temáticas (proyecto de nube, área, `security` cuando aplique). Sin
  label trimestral salvo que el usuario la pida.
- Prioridad: el tipo no tiene campo de prioridad; no la envíes.
- Criterios de aceptación: el proyecto no tiene campo propio; van como lista
  bajo `Validación` en la descripción.
- Status destino: `In Progress` si ya hay cambios; si no, `To Do`.
- Descripción: `Alcance` y `Riesgo` son obligatorias (workspaces, proyectos de
  nube, recursos a crear, cambiar y destruir; cambios de IAM y exposición
  pública).
