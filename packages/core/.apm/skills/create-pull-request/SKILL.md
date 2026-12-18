---
name: create-pull-request
description: Escribe el título y la descripción de un pull request con la plantilla del equipo. Título en inglés con formato type(TICKET) y resumen, con el ticket tomado de la rama; cuerpo en español con por qué, qué cambia, evidencia antes/después sin datos personales (mismo input y su salida en backend, capturas o video solo con cambio visual, diagramas Mermaid si cambia la arquitectura), cómo se verificó, complejidad, pasos de deploy y rollback para Cloud Run. Un solo PR con todo hacia la rama destino. Úsala antes de crear o editar un PR y después de pushear commits a una rama con PR abierto.
---

# Cómo escribir un pull request

Título en inglés; cuerpo en español. Comandos, identificadores, rutas, nombres de campos y outputs se copian tal cual, sin traducir. Aplica estas reglas también al actualizar el PR.

## 0. Antes de escribir

1. **Permiso.** Crear o editar el PR, y pushear la rama, solo si el usuario lo pidió. Si no lo pidió, entrega el título y el cuerpo listos para que los revise.
2. **Un solo PR.** Todo el trabajo va en un PR hacia la rama destino (main, develop, uat, rama de feature o de épica…), salvo que el usuario pida otra cosa. Nada de un PR por fase.
   - Revisa si la rama ya tiene un PR abierto: `gh pr view --json number,state,baseRefName,url`. Si existe, edítalo (paso 6); no abras otro.
3. **Rama destino.** Usa la que indique el usuario y pásala siempre con `--base <rama-destino>`. Si no la indica y no se deduce sin ambigüedad (por ejemplo, la rama salió de una rama de épica), pregunta ofreciendo las ramas de integración del repo; no la adivines.
4. **PR a producción.** Si el destino es la rama de producción (`main`, `master`, `production`…), la rama debe salir de esa misma rama y llevar solo el cambio de la tarea. Comprueba `git log --oneline origin/<rama-destino>..HEAD`: si aparecen commits ajenos a la tarea (por ejemplo, una promoción de `develop` o `staging`), detente y avisa. Nunca abras un PR `develop`→`main` ni `staging`→`production` para llevar un cambio.
5. **Ticket.** Toma el ticket de Jira del nombre de la rama (`feat/INF-1234/slug` → `INF-1234`). Si la rama no tiene ticket y el cambio lo requiere, usa la skill `change-ticket` si está disponible; si no, pregunta al usuario. No inventes una key.
6. **Gate.** Si no corriste el comando de verificación del repo después del último cambio (skill `verify`: `AGENTS.md` § Comandos, o `make verify` / `pnpm verify` / `./mvnw -B verify`), córrelo antes de escribir "Cómo lo verifiqué".

## 1. Título

- Formato: `type(TICKET): summary`, en inglés, imperativo y en minúsculas (`fix(INF-1234): retry pub/sub publish on timeout`). Sin ticket en la rama: `type: summary`.
- `type` sale del prefijo de la rama (`feat`, `fix`, `chore`, `refactor`, `docs`, `test`…). Si la rama no lo indica, decídelo según el cambio.
- Si el repo restringe el título (un script, un archivo de config o un check de CI que lo valida), cumple esa regla.

## 2. Assignee y etiquetas

- Si `gh` usa las credenciales del dueño (CLI local, escritorio), agrega `--assignee @me`.
- Si `gh` usa una cuenta de bot o de app, asigna solo si conoces el usuario de GitHub de quien pidió el trabajo; si no, no lo adivines: crea el PR sin assignee y dilo.
- No agregues etiquetas que el repo o el usuario no pidan.

## 3. Cuerpo

`gh pr create --body` ignora la plantilla de GitHub. Arma el cuerpo explícitamente:

1. Lee la plantilla del repo, `.github/pull_request_template.md` (GitHub también acepta `PULL_REQUEST_TEMPLATE.md` y la raíz del repo). Si no existe, usa [`references/pull-request-template.md`](references/pull-request-template.md). Con la plantilla del repo, respeta sus encabezados tal cual y llena el contenido en español.
2. Cópiala a un archivo temporal fuera del repo, por ejemplo `"${TMPDIR:-/tmp}/pr-body.md"`.
3. Llena cada sección con hechos del diff (`git diff origin/<rama-destino>...HEAD`) y de tu sesión.
4. Borra las secciones que no apliquen y todos los comentarios HTML.
5. Pasa el archivo con `--body-file`.

Reglas del cuerpo completo:

- Describe lo que hace el diff, no la intención. No afirmes nada que no puedas respaldar con el diff, un comando ejecutado o el código.
- **Datos personales:** nunca copies datos de clientes, partners o empleados (nombres, teléfonos, correos, direcciones, IDs nacionales, tracking con destinatario, apikeys, tokens). Anonimiza cada valor (`+52 55 0000 0000`, `cliente@example.com`, `<apikey>`) y conserva solo la forma que prueba el cambio.
- **Sin atribución:** sin sección de autoría, sin co-autores y sin pies tipo "Generated with …", aunque la herramienta los agregue por defecto. El PR lleva solo la identidad de la cuenta de `gh`.

Reglas de cada sección de la plantilla incluida (con la plantilla del repo, aplica las de las secciones que comparta):

- **Por qué:** el problema, no la solución, en 1–3 frases. Enlaza el ticket de Jira y la discusión si los conoces.
- **Qué cambia:** 2–5 viñetas con decisiones, trade-offs y efectos no obvios. No repitas la lista de commits. Si cambia un contrato del que otros dependen (API, schema, evento, firma pública), dilo en la primera viñeta.
- **Evidencia:** ver "4. Evidencia".
- **Cómo lo verifiqué:** solo comandos que ejecutaste, con su resultado real (exit code y la línea que lo prueba). Después, una línea `No verificado: …` con lo que no comprobaste (e2e, entorno real, carga…). Nunca escribas un chequeo que no hiciste.
- **Complejidad:** una línea, `**Nivel:** bajo / medio / alto · <qué lo hace así>`, por ejemplo `**Nivel:** medio · endpoint nuevo, caso de uso y colección`. Mide qué tan difícil es revisar el cambio, no es un veredicto. Si el repo tiene `REVIEW.md` con niveles definidos, usa esa definición y nombra el criterio que aplica.
- **Pasos de deploy:** opcional. Ver "Pasos de deploy" abajo.
- **Rollback:** ver "Rollback" abajo.

### Pasos de deploy

Antes de escribirla, lee qué pasa al mezclar: `.github/workflows/`, `cloudbuild*.yaml` y `AGENTS.md` (§ Trampas conocidas). Busca si el merge crea un tag de release automático, qué entorno despliega y si el servicio tiene el tráfico fijado.

- Si alguien debe hacer algo a mano para que el cambio llegue a producción (subir tráfico, correr un script o una query, cambiar una variable de entorno, un secret o un flag, configurar un servicio externo), escribe un paso por acción, en orden, como checkbox numerado (`1. [ ] …`). Empieza cada paso con cuándo correrlo en negrita (**Antes de mezclar:**, **Después del deploy:**…), luego dónde y el comando, query o flag exacto en un bloque de código. Nunca marques una casilla que no ejecutaste.
- Si no hay pasos manuales pero el merge dispara algo que el revisor debe saber (tag de release automático, deploy a un entorno), deja solo una línea `Al mezclar: …` con lo que dispara el pipeline según los archivos que leíste (cita el archivo).
- Si no hay ni lo uno ni lo otro, borra la sección.
- **Cloud Run con tráfico fijado:** el pipeline crea la revisión nueva al 0% y el tráfico se sube a mano. Escribe los pasos: confirmar la revisión nueva y anotar la que sirve hoy (será la del rollback), luego subir por etapas. Nunca uses `--to-latest` en esos servicios: haría que el próximo merge salga al 100% sin control.

  ```bash
  gcloud run revisions list --service <servicio> --region <región> --limit 3
  gcloud run services update-traffic <servicio> --region <región> --to-revisions <revisión-nueva>=10
  ```

  Repite el segundo comando con 50 y 100, y escribe entre etapas qué métrica o log revisar.

### Rollback

Los pasos para deshacer el PR en producción, en el orden en que se corren. Lee los workflows, las migraciones y los scripts del diff para escribirlos; nunca los adivines.

- **Servicio en Cloud Run:** el rollback inmediato es mover el tráfico a la revisión anterior por su nombre; después, revertir el PR para que el próximo deploy no lo vuelva a publicar.

  ```bash
  gcloud run services update-traffic <servicio> --region <región> --to-revisions <revisión-anterior>=100
  ```

  Si no conoces el nombre de la revisión anterior, deja el marcador y di cómo obtenerlo (la que servía el 100% antes de subir tráfico).
- **Sin servicio desplegado** (librería, CI, docs, config del repo): escribe solo "Revertir este PR." Si el repo publica tags de release (por ejemplo una librería Go), di que el tag ya publicado no se borra y que la corrección sale en un tag nuevo.
- **Estado fuera del código** (migraciones, backfills, flags, colas, tópicos y suscripciones de Pub/Sub, crons, variables de entorno o secrets, config externa, eventos publicados): escribe cada paso con el comando exacto, el nombre de la migración o el flag, y qué datos se pierden o se conservan. Deshaz también los pasos de deploy (por ejemplo, con la query inversa). Pon los pasos que deshacen estado antes del revert cuando el código viejo no puede correr con el estado nuevo, y después en el caso contrario.
- Si una parte no se puede deshacer (datos borrados, correos o webhooks enviados, eventos ya consumidos por otros servicios), dilo y escribe qué hacer en su lugar.

## 4. Evidencia

La evidencia prueba el cambio que describe "Por qué". Un revisor debe ver ese cambio sin correr el código.

- Captura el cambio principal, no un efecto secundario. Por ejemplo, si el fix evita un 500 en un endpoint, lo que prueba el fix es el request y su response antes y después, no un log nuevo.
- En un fix, el "antes" con la falla es la parte más importante. Captúrala en la forma que la muestra (response, error, output del comando).
- **La mayoría de los PRs del equipo son de backend y no llevan capturas.** Elige el formato según el cambio; un PR puede necesitar más de uno:
  - **Comportamiento sin cambio visual** (endpoints, consumers, jobs, scripts, CLI): el mismo input en cada lado y la salida de cada lado (request y response, mensaje y efecto, comando y output) en bloques de código. Recorta a los campos relevantes y anonimiza los datos personales.
  - **Cambio visual** (customers-ui u otro front en TypeScript: pantallas, componentes, correos): capturas. Ver "Capturas".
  - **Flujo** (varios pasos o una interacción en la UI): un video corto o GIF. Lee [`references/video-recording.md`](references/video-recording.md) antes de grabar.
  - **Cambio de arquitectura** (cómo se llaman los componentes, un flujo de decisión o ruteo, el orden de las llamadas, las dependencias entre módulos o servicios): diagramas Mermaid antes/después. Ver "Diagramas de arquitectura". Se suman a la otra evidencia, no la reemplazan.
- Borra la sección solo si nadie puede observar el cambio fuera de los tests y la arquitectura no cambia (YAML, config, CI, docs, tests, un refactor dentro de un componente…).

### Estructura de la sección

1. Empieza con una línea que diga de dónde sale cada lado: el commit base, la rama, el entorno y el input compartido. Por ejemplo: "Antes es `main` en `a3d91f2` y después es esta rama, ambos en local con `docker compose` y el mismo request."
2. Pon primero el cambio principal; después, los escenarios y las variantes.
3. Un bloque por cada cosa que probar: un encabezado `###` y una frase que diga al revisor qué mirar. Después, la evidencia.
4. Elige el layout de cada bloque:

| Layout | Úsalo para |
|---|---|
| Par de bloques de código Antes/Después | El cambio principal de backend (mismo input, salida de cada lado). |
| Tabla Antes/Después | El cambio principal visual. |
| Recorte de cerca | Un defecto de pocos píxeles. Mismo recorte y zoom en ambos lados. |
| Grilla de estados | Una columna por estado que el revisor no puede inferir del caso principal (vacío, error, largo). |
| Matriz de variantes | Una fila por variante (ancho, tema, idioma) y una columna por lado. |
| Una subsección por entorno | El mismo chequeo en varios entornos o plataformas. |
| GIF en línea y video enlazado | Un flujo corto como GIF y el recorrido completo como video. |
| Par de diagramas | Un cambio de arquitectura, con Antes arriba de Después. |

### Capturas

Solo para cambios visuales.

- En web, captura siempre escritorio (1440 px) y móvil (390 px), en ambos lados, en una matriz de variantes.
- Si el cambio existe en un solo ancho (por ejemplo, un menú que solo aparece en móvil), captura ese ancho y di por qué falta el otro.
- Agrega otras variantes (modo oscuro, tablet, idiomas…) solo si el cambio las afecta.
- Usa el mismo viewport y el mismo recorte en ambos lados de cada ancho.
- Usa datos de prueba: ninguna captura muestra datos reales de clientes.

### Diagramas de arquitectura

Lee [`references/architecture-diagrams.md`](references/architecture-diagrams.md) antes de dibujar.

- Elige el diagrama: decisión o ruteo → `flowchart TD`; orden de mensajes entre componentes → `sequenceDiagram`; estructura o dependencias → `flowchart LR`.
- Dibuja Antes y Después con los mismos nombres de nodos, uno arriba del otro. Mermaid no se renderiza dentro de una tabla.
- Verde para lo agregado, rojo punteado para lo eliminado (solo en Antes), ámbar para lo que cambia. Pon la línea de leyenda arriba del par.
- Para un flujo nuevo sin "antes", dibuja solo Después, todo marcado como agregado.
- Dibuja solo la parte afectada, con unos 12 nodos como máximo; un par por cada flujo afectado.

### Producir la evidencia

1. Crea un directorio temporal fuera del repo, por ejemplo `mkdir -p "${TMPDIR:-/tmp}/pr-evidence"`. Nunca hagas commit de capturas, videos ni outputs.
2. Captura el "antes" desde la rama destino y el "después" desde la rama, con el mismo input.
3. Corre ambos lados en local (tests, servidor local, servicios en Docker del repo). Si la evidencia necesita un entorno compartido (sandbox, staging) o credenciales reales, detente y confirma antes: tiene efectos fuera del repo. Si la usas, di de qué entorno sale y anonimiza.
4. Fuentes por tipo de cambio:
   - **Backend:** el mismo request (`curl`, `grpcurl`), mensaje o comando contra cada lado; o la salida de un test que ejercita el caso en cada lado (`git stash` / `git worktree` sobre la rama destino para el "antes").
   - **Web:** una herramienta de automatización de navegador (por ejemplo Playwright) contra el servidor local o el preview de cada lado.
   - **Arquitectura:** lee el código de cada lado (`git show origin/<rama-destino>:<ruta>` para el "antes") y dibuja los componentes que toca el diff.

## 5. Adjuntar imágenes y videos

Solo si hay capturas o videos. Usa el flag `--attach` de `gh pr create`, `gh pr edit` o `gh pr comment`. Requiere gh 2.99.0 o posterior (`gh --version`) y funciona solo en GitHub.com.

- Si el cuerpo referencia un archivo local y adjuntas el mismo archivo, gh lo sube y reescribe la referencia con la URL.
- Si el cuerpo no referencia un archivo adjunto, gh lo agrega al final del cuerpo.
- Usa la misma ruta absoluta en el cuerpo y en `--attach`. Corre `gh` desde la raíz del repo.
- El alt text de una referencia reescrita sale del Markdown. El sufijo `#` del flag (`--attach "<archivo>#<alt text>"`) solo aplica a imágenes agregadas al final. Un video no tiene alt text.
- Repite el flag por archivo; el límite es 50 archivos por comando. Cada video debe pesar menos de 10 MB; gh lo agrega al final del cuerpo: muévelo bajo su frase como dice "En el cuerpo" de [`references/video-recording.md`](references/video-recording.md).

Ejemplo de PR de backend (sin adjuntos):

```bash
gh pr create \
  --base <rama-destino> \
  --title "fix(INF-1234): return 422 when the phone is missing" \
  --body-file "${TMPDIR:-/tmp}/pr-body.md" \
  --assignee @me
```

Con capturas, agrega un `--attach "${TMPDIR:-/tmp}/pr-evidence/<archivo>.png"` por archivo, con la misma ruta absoluta que usa el cuerpo.

Si alguna subida falla, gh crea el PR, imprime su URL y sale con estado distinto de cero. Corre de nuevo `gh pr edit --body-file … --attach …` con los archivos que faltan. Abre el PR y confirma que no quedó ninguna ruta local en el cuerpo y que cada diagrama se renderiza.

## 6. Actualizar el PR después de nuevos commits

Después de cada push, corre `gh pr view --json number,body`. Si la rama tiene un PR abierto, actualiza su descripción:

1. Escribe el cuerpo actual en `"${TMPDIR:-/tmp}/pr-body.md"`.
2. Compara cada sección con el diff completo contra la rama destino (`git diff origin/<rama-destino>...HEAD`).
3. Actualiza las secciones que cambiaron:
   - **Qué cambia:** los cambios actuales de todo el PR.
   - **Evidencia:** captura nueva evidencia si el comportamiento, la pantalla o el flujo cambiaron; actualiza los diagramas si la arquitectura cambió. Agrega la sección si aparece un cambio observable o de arquitectura; bórrala si ya no queda ninguno.
   - **Cómo lo verifiqué:** los chequeos del estado actual, ejecutados de nuevo después del último commit.
   - **Complejidad:** el nivel y su motivo para el estado actual.
   - **Pasos de deploy:** agrega la sección si aparece un paso manual y bórrala si ya no queda ninguno. Conserva las casillas que alguien ya marcó.
   - **Rollback:** los pasos para el estado actual, incluidas migraciones o flags nuevos.
4. Aplícalo con `gh pr edit --body-file "${TMPDIR:-/tmp}/pr-body.md"`. Si el cuerpo referencia imágenes o videos locales nuevos, agrega un `--attach` por archivo como en el paso 5 y confirma que no quedó ninguna ruta local.

La descripción siempre describe el estado actual de todo el PR. No agregues un log de commits ni una lista de "cambios desde la última revisión". Si el título ya no describe el PR, actualízalo con `gh pr edit --title`. No cambies los assignees.

## Prohibido

- Abrir más de un PR para el mismo trabajo, o un PR por fase.
- Promover `develop`/`staging` completo a la rama de producción para llevar un cambio.
- Escribir en "Cómo lo verifiqué" un chequeo que no ejecutaste o que corriste antes del último cambio.
- Copiar datos personales, apikeys, tokens o URLs con credenciales al PR.
- Agregar autoría, co-autores o pies de atribución a un agente de IA.
- Hacer commit de la evidencia o del archivo del cuerpo.

Adaptada de CodelyTV/agent-harness (© Codely, licencia MIT según su frontmatter). Uso interno del equipo.
