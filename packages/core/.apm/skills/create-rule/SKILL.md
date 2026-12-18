---
name: create-rule
description: Convierte una convención nueva en una regla determinista (config de linter, regla de lint propia o test de arquitectura) que falla en segundos dentro del comando de verificación, con baseline que solo se achica. Si ninguna regla puede verificarla de forma exacta, la deja escrita en AGENTS.md (Invariantes o Trampas conocidas) con el motivo. Cubre Go, Rust, Python, Java y TypeScript. Úsala después de que el usuario te corrija sobre una convención del repo, o cuando describa una convención para hacer cumplir.
---

# Crear una regla

Una convención escrita se cumple solo si el agente la carga, la lee como la lee el equipo y un revisor detecta el error. Una **regla** falla en segundos y le dice al agente qué hacer en su lugar, así que el agente se corrige solo. Esta skill toma una convención y la convierte en regla cuando se puede. Cuando no se puede, la deja escrita en pocas líneas en `AGENTS.md`, con el motivo por el que ninguna regla la verifica.

Para hacer cumplir las convenciones que un repo ya tiene, usa la skill `deterministify`.

## Argumentos

`create-rule [convención]`, tomado de la solicitud del usuario.

- **Sin argumentos:** toma la convención de la conversación: en qué te corrigió el usuario, y tu versión antes de la corrección.
- **Con una descripción:** toma la convención de ella y del código.

## Principios

- **Exacta o escrita.** Escribe una regla cuando cubre la convención completa y reporta solo violaciones reales. El esfuerzo de escribir la regla no es motivo para no hacerla. Una regla que tiene que adivinar (qué clase es un agregado, qué archivo es un entrypoint) sí lo es: en ese caso deja la convención escrita.
- **Baseline.** La regla es un error para el código nuevo. El código que ya la rompe es su **baseline**: la regla lo ignora y la baseline solo se achica. Ese código se queda como está.
- **Rojo, luego verde.** Una regla cuenta cuando la viste fallar sobre una violación y viste pasar el repo.
- **La regla tiene el cómo, el texto tiene el porqué.** Toda convención termina con una entrada mínima en `AGENTS.md` (o junto a su requirement en `openspec/specs/`). Con regla, la entrada la nombra y no lleva ejemplos.
- **Sin commits.** Preparas el cambio y sugieres el mensaje; el dueño hace el commit.

## Pasos

### 1. Precisar la convención

Listo cuando puedas decir, en una oración cada una:

- qué debe hacer o no hacer el código
- su alcance: qué carpetas, capas o tipos de archivo (en Go hexagonal, `internal/domain`, `internal/application`, `internal/infrastructure/driven|driving`)
- sus excepciones, si el usuario o la documentación mencionan alguna
- por qué la quiere el equipo, si la conversación o el repo lo dicen
- un ejemplo real que la cumple y uno que la rompe: el código corregido y tu primera versión, o archivos del repo. Si el ejemplo tiene datos de clientes, partners o empleados, reemplázalos por valores ficticios.

Pregunta solo si la convención se puede leer de dos formas o su alcance no está claro. Pregunta una sola vez, con todas las preguntas juntas, y con un default para cada una.

### 2. Revisar el tooling

Lee la configuración de lint, formato, tests, hooks y CI: `AGENTS.md` § Comandos, el `Makefile` (o `package.json`, `pom.xml`), `.github/workflows/ci.yaml` y las configs de cada linter. Listo cuando puedas decir:

- el comando único de verificación (`make verify`, `pnpm verify`, `./mvnw -B verify`) y que el CI solo ejecuta ese comando
- cada herramienta determinista que corre ese comando, los lenguajes que parsea, la versión fijada y el archivo donde cada una recibe una regla nueva
- cómo se comporta una regla cuando dos bloques de configuración aplican al mismo archivo: ¿se fusionan sus opciones o el último reemplaza a los otros?
- cómo exime hoy el repo al código existente de una regla (en Go, el `--new-from-merge-base` del target `lint` ya es una baseline implícita: lee `references/escalones.md`)
- dónde viven los tests de reglas y qué comando los corre, si existen
- si una regla ya hace cumplir esta convención, o parte de ella

### 3. Elegir el mecanismo

Toma el primer **escalón** que cubra la convención completa sin adivinar, según `references/escalones.md` (los seis escalones, concretados para Go, Rust, Python, Java y TypeScript). Confirma que la versión instalada de la herramienta tiene la regla antes de elegirla. El último escalón sigue `references/new-tool.md`.

Si una regla ya hace cumplir parte de la convención, extiéndela. Si existe pero queda en verde ante una violación, repárala. Si una regla genérica ya está configurada para los mismos archivos y sus opciones se reemplazan en vez de fusionarse, baja un escalón.

Una dependencia nueva (escalones 4 y 6), o cambiar la versión o la herramienta del linter (por ejemplo un binario propio de golangci-lint), necesita el sí del usuario. Agregar targets a `verify` (por ejemplo `lint-rules` y `lint-rules-test`) para correr la regla con herramientas que ya están fijadas no lo necesita. Si lo rechaza, baja un escalón a una herramienta ya instalada.

Listo cuando la convención tiene un mecanismo, o ningún escalón la cubre de forma exacta. En ese caso ve al paso 6.

### 4. Escribir la regla

1. Agrega la regla como error para todo el alcance de la convención. Codifica sus excepciones en la regla o en su alcance.
2. Escribe su mensaje para el agente que lo va a leer: qué hacer en su lugar y dónde vive la convención (`Convention: AGENTS.md § Invariantes`, o la ruta del spec en `openspec/specs/`). Si la regla no acepta mensaje propio, pon esa línea como comentario junto a la regla.
3. Corre la regla sobre el repo. Lo que falla es la baseline. Cuenta con esta corrida, nunca con una búsqueda de texto.
4. Registra la baseline por la unidad más chica que la herramienta sepa nombrar: un archivo, o un objeto dentro de él cuando un archivo tiene muchos. Usa el primer mecanismo disponible: el archivo nativo de supresiones de la herramienta, luego una lista de unidades exentas en la configuración de la regla, luego comentarios inline. Di junto a ella que solo se achica, y haz que sea cierto: un check falla cuando una unidad de la baseline ya no rompe la regla. `references/escalones.md` da el mecanismo de cada stack.
5. Corrige violaciones en lugar de agregarlas a la baseline solo cuando la herramienta tiene un autofix seguro o son unos pocos cambios de una línea.

### 5. Probarla

Bajo la configuración real del repo:

- **Rojo**: la regla falla sobre una violación fuera de la baseline. Usa el ejemplo que rompe la convención del paso 1.
- **Verde**: pasa sobre código que sigue la convención.

Conserva ambos casos como **tests de reglas** donde los encontró el paso 2, o crea ese lugar con el runner de tests que tiene el repo, mientras la suite completa corra en segundos. El caso rojo queda fuera del lint real y de cualquier otro chequeo que fallaría con él. Si el formatter recorre todos los archivos trackeados (en Go, `fmt-check` usa `git ls-files`), los fixtures pasan por él y deben quedar formateados. El rojo exige que la salida nombre el id de la regla, no solo un exit distinto de 0. Sin runner de tests, prueba el rojo con un archivo temporal y bórralo.

El comando único de verificación del paso 2 debe correr la regla y sus tests de reglas: el CI solo corre ese comando. Si `verify` gana targets nuevos, actualiza `AGENTS.md` § Comandos para que diga qué ejecuta. Si un hook hace lint de los archivos cambiados antes de un commit, también corre la regla.

Listo cuando la regla pasó por rojo y el comando de verificación está en verde sobre el repo (skill `verify`; pega la cola real del output).

### 6. Dejar la convención escrita

No crees `docs/` ni otro archivo de convenciones. La convención queda en `AGENTS.md` o, si el repo usa OpenSpec y la convención ya vive como requirement en `openspec/specs/`, junto a ese requirement. `AGENTS.md` tiene seis secciones fijas: no agregues secciones, y no pases de 500 líneas (si no entra, detente y dilo).

Con regla, la línea `Enforced by` va junto a la convención en la sección que le corresponde: `AGENTS.md` § Invariantes si cumple su criterio (si se rompe, rompe producción o un contrato), § Trampas conocidas si es algo aprendido de un incidente o una sorpresa del repo, o el requirement de `openspec/specs/`. En `AGENTS.md` la línea es además la evidencia que el estándar exige:

```markdown
- <qué exige, en una oración>. <Por qué, si se conoce.>
  Enforced by: <herramienta> · <regla>
```

Si no encaja en ninguna de esas secciones, la regla, su mensaje y el comentario junto a ella son su documentación: no la agregues a `AGENTS.md` y dilo en el reporte.

Sin regla, en `## Invariantes` si es obligatoria y verificable a mano, con su evidencia `archivo:línea`; o en `## Trampas conocidas` si es algo aprendido de un incidente o una sorpresa del repo, verificable en código o marcado `(observado en incidente AAAA-MM-DD)`:

```markdown
- <qué exige, en una oración>. <Por qué, si se conoce.> Evidencia: `<archivo:línea>`.
  Ejemplo: `<línea que cumple>` en vez de `<línea que la rompe>`.
  No verificable por regla: <por qué ninguna regla la verifica exacto, en una oración>.
```

El ejemplo es opcional y cabe en una línea; `AGENTS.md` no lleva plantillas de código largas. Si la convención no encaja en ninguna de las dos secciones, no la escribas: muestra en el reporte el texto que propondrías y deja que el usuario decida.

El porqué es opcional: si nadie lo dijo, muestra la oración que escribirías y pide el porqué en una línea. Sin respuesta, escríbela sin él.

Agrega una fila a `## Lectura bajo demanda` solo si la regla tiene documentación propia que valga enrutar (por ejemplo, el README de un paquete de reglas propias); la config de un linter no la necesita.

### 7. Preparar el cambio

No hagas commit ni push, ni abras un PR. Deja en el árbol de trabajo un solo cambio con la regla, sus tests de reglas, su baseline y la entrada de `AGENTS.md`; sin regla, solo la entrada. Sugiere un mensaje de commit con la convención del dueño: `type(TICKET): short description` en inglés e imperativo, con `TICKET` tomado de la rama (`feat/INF-1234/slug` → `INF-1234`; sin ticket en la rama, `type: …`) y `type` tomado de la rama o, si no lo indica, del cambio (agregar una regla suele ser `chore`; solo la entrada en `AGENTS.md`, `docs`). Sin atribución a ningún agente.

### 8. Reportar

Responde en pocas líneas:

- la convención, en pocas palabras
- la regla y el tamaño de su baseline, o por qué quedó solo escrita y dónde
- los archivos del cambio y el mensaje de commit sugerido
- con baseline: cómo migrar una unidad (cambia el código y sácala de la baseline)
- lo no verificado, como `assumption: …`

Adaptada de CodelyTV/agent-harness (© Codely, licencia MIT según su frontmatter). Uso interno del equipo.
