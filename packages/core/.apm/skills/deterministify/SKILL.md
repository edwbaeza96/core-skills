---
name: deterministify
description: Convierte las convenciones de un repo en reglas deterministas (config de linter, reglas de lint propias, tests de arquitectura) que fallan en segundos dentro del comando de verificación. Primero las escritas (AGENTS.md, openspec/specs, PROJECT.md, README), después los patrones que solo muestra el código. Cubre Go (golangci-lint v2), Rust (clippy), Python (ruff), Java (ArchUnit) y TypeScript (ESLint), con baseline que solo se achica. Úsala solo cuando el usuario la pida explícitamente; no la invoques por tu cuenta.
---

# Deterministify

Una convención se cumple solo si el agente la carga, la lee como la lee el equipo y un revisor detecta el error. Donde el código hace un mismo trabajo de dos formas, el agente copia la que lee primero. Esta skill convierte cada convención que el código puede verificar en una **regla** que falla en segundos, para que el agente se corrija solo.

Para una sola convención nueva (por ejemplo, después de que el usuario te corrija), usa la skill `create-rule`.

## Argumentos

`deterministify [docs | conventions | patterns] [ruta …]`, ambos opcionales y tomados de la solicitud del usuario. La primera palabra es un modo solo si es exactamente `docs`, `conventions` o `patterns`; los dos últimos son el mismo modo, `patterns`. Cualquier otra cosa es una ruta: `./docs` para una carpeta con ese nombre.

| Modo | Convenciones que hace cumplir | Qué pregunta antes |
|---|---|---|
| (ninguno) | Primero las escritas, luego las que solo muestra el código | Una vez, y solo donde la evidencia es débil |
| `docs` | Escritas: `AGENTS.md`, `openspec/specs/`, `PROJECT.md`, README, ADRs | Nada, salvo los dos casos del paso 4 |
| `patterns` | Extraídas: trabajos que el código hace de más de una forma | Cuál forma es la vigente, donde hay duda |

Donde esta skill dice modo `patterns`, incluye su alias `conventions`.

Una ruta acota la corrida y, sola, elige el modo por lo que contiene:

- **Documentos** (uno, varios, una carpeta de ellos): modo `docs` solo sobre esos documentos. Así se hace cumplir una convención o un conjunto.
- **Un área de código**: sin modo. Las convenciones escritas cuyo alcance llega al área, y luego los patrones extraídos dentro de ella.

Sin ruta, procesa el repo completo.

## Principios

- **Lo escrito primero.** Una convención escrita es una decisión que el equipo ya tomó: hazla cumplir sin preguntar. Una extraída es evidencia: el usuario la confirma donde la evidencia deja duda. Lo escrito manda sobre lo extraído.
- **Exacta u omitida.** Haz cumplir una convención cuando una regla la cubre completa y reporta solo violaciones reales. El esfuerzo de escribir la regla no es motivo para omitirla. Una regla que tiene que adivinar (qué clase es un agregado, qué archivo es un entrypoint) sí lo es.
- **Baseline.** La regla es un error para el código nuevo. El código que ya la rompía el día que llegó es su **baseline**: la regla lo ignora y la baseline solo se achica. Ese código se queda como está.
- **Rojo, luego verde.** Una regla cuenta cuando la viste fallar sobre una violación y viste pasar el repo.
- **Dos paradas.** Una pregunta antes de hacer cumplir, solo con lo que el repo no puede responder. Una oferta al final.
- **Sin commits.** Preparas los cambios y sugieres los mensajes; el dueño hace el commit.

## Pasos

### 1. Revisar el tooling

Lee la configuración de lint, formato, tests, hooks y CI: `AGENTS.md` § Comandos, el `Makefile` (o `package.json`, `pom.xml`), `.github/workflows/ci.yaml` y las configs de cada linter. Listo cuando puedas decir:

- el comando único de verificación (`make verify`, `pnpm verify`, `./mvnw -B verify`) y que el CI solo ejecuta ese comando
- cada herramienta determinista que corre ese comando, los lenguajes que parsea, la versión fijada y el archivo donde cada una recibe una regla nueva
- cómo se comporta una regla cuando dos bloques de configuración aplican al mismo archivo: ¿se fusionan sus opciones o el último reemplaza a los otros?
- cómo exime hoy el repo al código existente de una regla (en Go, el `--new-from-merge-base` del target `lint` ya es una baseline implícita: lee `references/escalones.md`)
- dónde viven los tests de reglas y qué comando los corre, si existen
- el hook que hace lint de los archivos cambiados antes de un commit, si existe

### 2. Reunir las convenciones

- Escritas: sigue `references/docs.md`. Omítelo en modo `patterns`.
- Extraídas: sigue `references/patterns.md`. Omítelo en modo `docs`.

Con ambos, la pasada escrita es evidencia para la extraída: un trabajo queda fuera de alcance cuando una regla ya lo hace cumplir o una declaración convertible lo decide, haga lo que haga el código reciente. Un trabajo que decide un par de declaraciones retenido no lleva tarjeta propia: la tarjeta del par lo resuelve. Y una declaración que nombra la forma vigente de un trabajo es intención para ese trabajo, aunque la pasada escrita la haya omitido.

Listo cuando se cumple el criterio de cierre de cada archivo que seguiste. Sin nada que hacer cumplir, dilo en una línea, nombra los trabajos sin ganador claro y termina.

### 3. Elegir el mecanismo

Dale a cada convención que todavía no tiene una regla funcionando el primer **escalón** que la cubra, según `references/escalones.md` (los seis escalones, concretados para Go, Rust, Python, Java y TypeScript). Confirma que la versión instalada de la herramienta tiene la regla antes de elegirla. No instales nada todavía. Una convención cuya regla existe pero está rota conserva esa regla como mecanismo: repárala y no agregues una segunda.

Cada convención lleva su propia regla, con su propio mensaje y su propia baseline. Si una regla genérica ya está configurada para los mismos archivos, por el repo o por otra convención de esta corrida, y sus opciones se reemplazan en vez de fusionarse (paso 1), baja un escalón.

Listo cuando cada convención tiene un escalón, una dependencia que proponer o una omisión.

### 4. Preguntar una vez

Tres cosas necesitan al usuario: una dependencia que instalar (o cambiar la versión o la herramienta del linter, como un binario propio de golangci-lint), dos declaraciones convertibles que se contradicen, y un trabajo extraído cuya evidencia deja duda (`references/patterns.md` dice cuáles). Cada una es una **tarjeta**. Agregar targets a `verify` (por ejemplo `lint-rules` y `lint-rules-test`) para correr reglas con herramientas que ya están fijadas no necesita tarjeta. Las convenciones que no dependen de ninguna tarjeta no esperan ni se votan: llévalas primero por los pasos 5 a 7.

Luego envía el único mensaje de `references/ask.md`. Sin tarjetas, no preguntes nada: di qué hiciste cumplir y sigue.

Listo cuando el usuario respondió, o de inmediato si no preguntaste. Lleva por los pasos 5 a 7 lo que aceptó, y solo eso. Una tarjeta donde eligió una alternativa pasa antes por el paso 3, con las herramientas ya instaladas o aprobadas. De aquí al paso 8 no preguntes nada más:

- Una tarjeta rechazada: omite su convención.
- Una dependencia rechazada: no instales nada y baja cada convención que la necesitaba un escalón, a una herramienta ya instalada, u omítela.

### 5. Escribir la regla

Para cada convención que todavía no pasó por este paso:

1. Agrega la regla como error para todo el alcance de la convención. Cuando el argumento es un área de código, la regla cubre solo la parte del alcance dentro del área, y su baseline también. Si una regla ya hace cumplir parte de esta misma convención, extiéndela. Nunca agregues la convención a una regla que sirve a otra: el paso 3 le dio la suya. Codifica en la regla o en su alcance las excepciones que permita la documentación, con un comentario que nombre dónde está escrita.
2. Escribe su mensaje para el agente que lo va a leer: qué hacer en su lugar y dónde vive la convención (`Convention: AGENTS.md § Invariantes`, la ruta del spec en `openspec/specs/`, o la ruta del ejemplo canónico). Si la regla no acepta mensaje propio, pon esa línea como comentario junto a la regla.
3. Corre la regla sobre el repo. Lo que falla es la baseline. Cuenta con esta corrida, nunca con una búsqueda de texto: la regla encuentra casos que una búsqueda no ve.
4. Registra la baseline por la unidad más chica que la herramienta sepa nombrar: un archivo, o un objeto dentro de él (un símbolo) cuando un archivo tiene muchos. Usa el primer mecanismo disponible: el archivo nativo de supresiones de la herramienta, luego una lista de unidades exentas en la configuración de la regla, luego comentarios inline. Escapa cada ruta donde la herramienta la lea como patrón. Di junto a ella que solo se achica, y haz que sea cierto: con cualquier mecanismo, un check falla cuando una unidad de la baseline ya no rompe la regla. `references/escalones.md` da el mecanismo de cada stack.
5. Corrige violaciones en lugar de agregarlas a la baseline solo cuando la herramienta tiene un autofix seguro o son unos pocos cambios de una línea.

### 6. Probarla

Para cada regla, incluida o propia, bajo la configuración real del repo:

- **Rojo**: falla sobre una violación fuera de la baseline. Toma la violación de código real (anonimizando cualquier dato personal) o escribe la más chica posible.
- **Verde**: pasa sobre código que sigue la convención.

Conserva ambos casos como **tests de reglas** mientras la suite completa corra en segundos: una actualización de la herramienta puede romper una regla, y una regla rota se ve igual que una regla que todos cumplen. Usa el lugar que encontró el paso 1, o créalo con el runner de tests que tiene el repo. Los casos rojos quedan fuera del lint real y de cualquier otro chequeo que fallaría con ellos. Si el formatter recorre todos los archivos trackeados (en Go, `fmt-check` usa `git ls-files`), los fixtures pasan por él y deben quedar formateados. Sin runner de tests, o con una suite que tarda más, prueba el rojo con un archivo temporal y bórralo.

El comando único de verificación del paso 1 debe correr cada regla y sus tests de reglas: el CI solo corre ese comando. Si `verify` gana targets nuevos, actualiza `AGENTS.md` § Comandos para que diga qué ejecuta. Si un hook hace lint de los archivos cambiados antes de un commit, también corre las reglas nuevas.

Listo cuando cada regla pasó por rojo y el comando de verificación está en verde sobre el repo (skill `verify`; pega la cola real del output).

### 7. Preparar los cambios

No hagas commit ni push, ni abras un PR. Deja los cambios en el árbol de trabajo, agrupados por convención: la regla, sus tests de reglas, su baseline y, para una declaración escrita, la línea `Enforced by: <herramienta> · <regla>` junto a ella, nombrando solo lo que la regla verifica. Cuando la regla cubre menos que el alcance de la declaración, como en una corrida sobre un área, la línea dice dónde: `Enforced by: <herramienta> · <regla> (only in <área>)`. La línea va junto a la declaración, en la sección donde ya vive: `AGENTS.md` § Invariantes, `AGENTS.md` § Trampas conocidas, o el requirement de `openspec/specs/`. En `AGENTS.md` esa línea es además la evidencia que el estándar exige (el check que la verifica). Agrega una fila a `## Lectura bajo demanda` solo si la regla tiene documentación propia que valga enrutar (por ejemplo, el README de un paquete de reglas propias); la config de un linter no la necesita. No agregues secciones a `AGENTS.md` (tiene seis fijas) y no pases de 500 líneas: si no entra, detente y repórtalo.

Para cada grupo, sugiere un mensaje de commit con la convención del dueño: `type(TICKET): short description` en inglés e imperativo, con `TICKET` tomado de la rama (`feat/INF-1234/slug` → `INF-1234`; sin ticket en la rama, `type: …`) y `type` tomado de la rama o, si no lo indica, del cambio (agregar una regla suele ser `chore`). El tooling compartido va primero, en su propio grupo. Sin atribución a ningún agente en los mensajes.

### 8. Reportar y ofrecer

Responde con un bullet por regla, agrupados por mecanismo (configuración, reglas propias, dependencias nuevas): la convención en pocas palabras, si es escrita o extraída, la regla y el tamaño de su baseline. Con más de quince reglas, agrúpalas por área y da conteos. Di dónde hiciste cumplir menos de lo que dice la declaración y nombra los trabajos sin ganador claro. Luego la lista de grupos de cambios del paso 7: archivos de cada uno y su mensaje de commit sugerido. Cierra con cómo migrar un archivo de una baseline: cambia el código y sácalo de la baseline.

Después envía la oferta de `references/document.md`.

## Corridas grandes

Con docenas de convenciones, construye primero las piezas compartidas (el lugar de los tests de reglas, el mecanismo de baseline y su check). Luego, si puedes delegar en subagentes, reparte los pasos 5 a 7 por área entre subagentes dueños de sus archivos: un archivo de configuración por área, un archivo de regla y una baseline por regla.

Adaptada de CodelyTV/agent-harness (© Codely, licencia MIT según su frontmatter). Uso interno del equipo.
