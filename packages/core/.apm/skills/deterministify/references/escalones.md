# Escalones del mecanismo, por stack

Referencia compartida por las skills `deterministify` y `create-rule`: el archivo es idéntico en ambas. Toma el primer escalón que cubra la convención completa sin adivinar. Antes de elegir una regla, confirma que existe en la versión instalada de la herramienta (la fijada en el `Makefile`, el lockfile o el `pom.xml`), no solo en la documentación más reciente.

Lo marcado `assumption:` no está verificado en la documentación oficial de la herramienta: confírmalo en el repo (ejecutándolo) antes de apoyarte en ello.

## Los seis escalones

1. **Tipos o formatter**: el compilador, el type checker o el formatter ya lo impiden (visibilidad, tipos propios, constructores obligatorios).
2. **Regla incluida** de un linter instalado: se habilita por nombre o código.
3. **Regla genérica configurable** de un linter instalado: imports restringidos, APIs o identificadores prohibidos, sintaxis restringida.
4. **Plugin de la comunidad** para un linter instalado. Es una dependencia nueva: necesita el sí del usuario.
5. **Regla propia en el plugin local** de un linter instalado.
6. **Fuera del alcance de los linters instalados** (un lenguaje sin linter, archivos que no son código, un chequeo que cruza archivos): una regla propia sobre el parser del lenguaje corrida como test, o una herramienta nueva. Sigue `references/new-tool.md`.

## Común a todos los stacks

- **Dónde corre**: dentro del comando único de verificación que declara `AGENTS.md` § Comandos (`make verify`, `pnpm verify`, `./mvnw -B verify`). El CI (`.github/workflows/ci.yaml`) solo ejecuta ese comando: una regla fuera de él no existe para CI.
- **Mensaje**: qué hacer en su lugar y dónde vive la convención, en inglés como el resto del código: `Convention: AGENTS.md § Invariantes` (o la ruta del spec en `openspec/specs/`). Si la herramienta no acepta mensaje propio, pon esa línea como comentario junto a la regla.
- **Baseline**: la unidad más chica que la herramienta sepa nombrar (archivo, o símbolo cuando un archivo tiene muchos), con un comentario que diga que solo se achica, y un check que falle cuando una entrada ya no rompe la regla.
- **Tests de reglas**: un caso rojo (la regla falla sobre una violación fuera de la baseline, y la salida nombra el id de la regla) y uno verde (pasa sobre código que cumple), fuera del lint real. Un rojo que solo exige un exit distinto de 0 deja pasar un fixture que no compila. Si el formatter del gate recorre todos los archivos trackeados, los fixtures quedan formateados. Si tomas el caso de código real, anonimiza cualquier dato de clientes, partners o empleados (teléfonos, correos, direcciones, nombres, IDs, guías con destinatario).

## Go

Tooling del equipo: `gofmt` del toolchain de `go.mod`, `go vet`, golangci-lint v2 fijado en el `Makefile` (`go run github.com/golangci/golangci-lint/v2/cmd/golangci-lint@$(GOLANGCI_LINT_VERSION)`) con `--new-from-merge-base=$(BASE_REF)`, y `go test -race -count=1 ./...`. Layout hexagonal: `internal/domain`, `internal/application`, `internal/infrastructure/driven|driving`.

**Escalones:**

1. Tipos: tipos no exportados con constructor, ports como interfaces en `internal/domain`, `go vet`.
2. Linters incluidos en golangci-lint v2: se habilitan en `linters.enable` de `.golangci.yml` (por ejemplo `errorlint`, `noctx`, `bodyclose`, `sloglint`, `testifylint`).
3. Genéricos configurables en `linters.settings`:
   - `depguard`: imports prohibidos por capa. Cada regla con nombre lleva `files` (globs) y `deny` (`pkg` + `desc`). Ejemplo: en `**/internal/domain/**`, `deny` de `<module>/internal/infrastructure` con `desc` que diga qué usar. Si se habilita sin `rules`, su default solo permite la stdlib en todos los archivos: define siempre `rules`. Una regla con nombre propio por convención: cada regla con nombre es una lista independiente que se evalúa sobre los archivos de su `files`. `pkg` es un prefijo: `log` bloquea también `log/slog`; para un paquete exacto usa `log$`, y para un árbol de paquetes termina con `/`.
   - `forbidigo`: llamadas o identificadores prohibidos por regex (`forbid` con `pattern` y `msg`). Con `analyze-types: true` resuelve alias de import. La lista `forbid` es una sola para todo el repo; el alcance por carpeta se hace con `linters.exclusions.rules` (`path` + `linters: [forbidigo]`).
   - `gocritic` con `ruleguard`: patrones de AST en un archivo de reglas (`settings.gocritic.settings.ruleguard.rules: '${base-path}/…'`, con `failOn: dsl,import` para que un archivo de reglas roto falle en vez de ignorarse). assumption: el archivo de reglas importa `github.com/quasilyte/go-ruleguard/dsl` y ese módulo tiene que resolverse desde el `go.mod` del repo, lo que en la práctica es una dependencia nueva: trátalo como escalón 4 y pide el sí.
4. Plugin de la comunidad: golangci-lint no carga plugins en tiempo de ejecución; hay que construir un binario propio con `.custom-gcl.yml` (`version`, `plugins` con `module` y `version`) y `golangci-lint custom`. Eso cambia el target `lint` del `Makefile` (deja de ser `go run …@versión`): es dependencia y cambio del gate, va en una tarjeta.
5. Plugin local: el mismo `.custom-gcl.yml` con un analizador propio del repo (`plugins` con `path:` local). Mismo costo que el 4; casi siempre conviene el 6.
6. Test de arquitectura: un paquete de test propio (por ejemplo `internal/archtest`) que recorre los archivos de `git ls-files '*.go'` con `go/parser` y `go/ast` (stdlib, sin dependencias) y falla con `t.Errorf("<archivo>:<línea>: <mensaje>")`. Corre en `go test -race -count=1 ./...`, que `make verify` ya ejecuta, así que no toca el `Makefile`. Si necesitas tipos, `golang.org/x/tools/go/packages`; si no está en `go.mod`, es una dependencia nueva.

**Baseline:**

- golangci-lint: entradas en `linters.exclusions.rules` con `path` (regex: escapa los `.` como `\.`), `linters: [<linter>]` y `text` (el fragmento del mensaje que identifica la violación), bajo un comentario `# baseline of <convention>: only shrinks`. En v2 los `path` de las exclusiones se resuelven relativos a la config (`run.relative-path-mode`): una config temporal fuera de la raíz rompe todas las exclusiones. La config de reglas vive en la raíz del repo (`.golangci.rules.yml`).
- Conteo: la config de reglas lleva `issues.max-issues-per-linter: 0` y `issues.max-same-issues: 0`. Sin eso golangci-lint recorta los issues repetidos (en el piloto, la misma corrida reportó 3 issues en vez de 25) y la baseline se cuenta mal.
- Test de arquitectura: una lista de unidades exentas en el propio test (archivo o `archivo:símbolo`), y el test falla si una unidad de la lista ya no rompe la regla.
- Lo que ya hace `--new-from-merge-base`: el target `lint` del `Makefile` solo reporta issues en líneas cambiadas desde `BASE_REF`, para TODOS los linters. Eso es una baseline implícita: lo preexistente queda oculto sin contarse, sin verse y sin obligación de achicarse, y un issue que el linter reporta en una línea que el diff no tocó (por ejemplo, un chequeo que señala otro archivo) también se oculta. Una regla nueva con baseline explícita es más estricta: corre sobre todo el repo, su baseline se cuenta y solo se achica. Para que la baseline explícita tenga efecto, la regla tiene que correr en una invocación sin `--new-from-merge-base`: una config aparte (`.golangci.rules.yml` con `linters.default: none`, solo los linters de convenciones, sus settings y sus baselines) y un target `lint-rules` dentro de `verify` que corra `run -c .golangci.rules.yml ./...` con la misma versión fijada. Si la regla queda solo en el `.golangci.yml` normal, la baseline explícita es redundante con el filtro del diff: dilo en el reporte.
- Solo se achica: con `linters.exclusions.warn-unused: true`, golangci-lint imprime `level=warning ... Skipped 0 issues by rules: [...]` cuando una exclusión ya no oculta nada, y aun así sale con 0. El target `lint-rules` captura la salida y falla (exit distinto de 0) si aparece esa línea.

**Patrón para Go (observado en un piloto):**

- `lint-rules`: golangci-lint con la versión fijada del `Makefile`, `run -c .golangci.rules.yml ./...`, sin `--new-from-merge-base`, sobre todo el repo, con el grep de `Skipped 0 issues by rules` descrito arriba.
- `lint-rules-test`: corre la misma config sobre los fixtures `internal/archtest/testdata/<regla>/bad` y `…/good`.
- Ambos targets entran en `verify`. Agregarlos no requiere tarjeta, porque usan herramientas ya fijadas; actualiza `AGENTS.md` § Comandos para que diga qué corre `verify`.

**Tests de reglas:**

- Linters de golangci: fixtures en `testdata/`, por ejemplo `internal/archtest/testdata/<regla>/bad/` y `…/good/`. El comando `go` ignora esos directorios en `./...`, así que no entran al lint real ni al build, y golangci-lint los acepta cuando la ruta se pasa explícitamente. Sí pasan por el formatter: `fmt-check` recorre `git ls-files '*.go'`, así que los fixtures deben quedar formateados con `gofmt`. La ruta del fixture tiene que coincidir con el `files`/`path` de la regla (para una regla sobre `**/internal/domain/**`, el fixture vive bajo un `internal/domain/` dentro de `testdata/`).
- `lint-rules-test` exige en `bad` un exit distinto de 0 y además que la salida nombre el id de la regla (en forbidigo, ponlo en `msg`; en depguard, el nombre de la regla), y en `good` un exit 0. Con solo el exit distinto de 0, un fixture que no compila pasaría como rojo.
- Test de arquitectura: el rojo es un test unitario que pasa un snippet en memoria (`parser.ParseFile` con `src`) a la función que chequea; el verde es el recorrido del repo real.

## Rust

Tooling del equipo: `cargo fmt --check`, `cargo clippy --locked --all-targets -- -D warnings`, `cargo test --locked`.

**Escalones:**

1. Tipos: newtypes, `pub(crate)`, constructores que validan, `#[must_use]`.
2. Lints incluidos de clippy, por ejemplo del grupo `restriction` (`clippy::unwrap_used`, `clippy::expect_used`, `clippy::print_stdout`, `clippy::dbg_macro`), habilitados en `[lints.clippy]` del `Cargo.toml` o con `#![deny(...)]` en la raíz del crate. assumption: la tabla `[lints]` requiere Rust 1.74 o posterior.
3. `clippy.toml`: `disallowed-methods` y `disallowed-types`, cada entrada con `path` (ruta completa), `reason` y opcionalmente `replacement`. assumption: estos lints avisan por default como warning y el `-D warnings` del gate los convierte en error.
4. Plugin de la comunidad: dylint con una librería publicada. Dependencia y cambio del gate: tarjeta.
5. Regla propia: una librería dylint local. Mismo costo que el 4.
6. Test de integración en `tests/` que parsea los `.rs` con `syn`; si `syn` no es dependencia de desarrollo, es una dependencia nueva.

**Baseline:** sin archivo de supresiones nativo. Por ítem: `#[expect(clippy::disallowed_methods, reason = "baseline of <convention>: only shrinks")]`. assumption: `#[expect]` es estable desde Rust 1.81 y, cuando ya no se cumple, emite `unfulfilled_lint_expectations`, que `-D warnings` vuelve error: la baseline se achica sola. Con un toolchain anterior, `#[allow(...)]` y un check aparte.

**Tests de reglas:** un crate de fixtures fuera del workspace (`exclude` del workspace), por ejemplo `tests/rule-fixtures/<regla>/`, con un caso `bad` y uno `good`, corrido con `cargo clippy --manifest-path … -- -D warnings` esperando falla y éxito. assumption: clippy busca `clippy.toml` en el directorio del manifest y en sus padres, o en `CLIPPY_CONF_DIR`. Si compilar el fixture tarda más que unos segundos, prueba el rojo con un archivo temporal y bórralo.

## Python

Tooling del equipo: ruff con versión fija; el gate selecciona solo las reglas de error (`E9,F63,F7,F82`) y corre los targets de test existentes.

**Escalones:**

1. Tipos: solo si el repo ya corre un type checker en el gate.
2. Regla incluida de ruff por código: agrega solo ese código a `lint.select` (no la familia entera).
3. `lint.flake8-tidy-imports.banned-api`: `"<modulo.miembro>".msg = "<qué usar en su lugar>"`, regla `TID251` (agrégala a `lint.select`). El alcance se recorta con `lint.per-file-ignores` (glob → lista de códigos).
4. y 5. assumption: ruff no carga plugins de terceros ni reglas locales; estos escalones no existen y se pasa al 6.
6. Test con `ast` (stdlib) bajo el runner de tests del repo, recorriendo los archivos de `git ls-files '*.py'`.

**Baseline:** `lint.per-file-ignores` con `"<ruta/archivo.py>" = ["TID251"]` bajo un comentario `# baseline of <convention>: only shrinks`. assumption: ruff no reporta entradas de `per-file-ignores` sin uso, así que hace falta un check aparte. Alternativa que se achica sola: `# noqa: TID251` por línea y `RUF100` seleccionado, que reporta directivas `noqa` sin uso; assumption: `RUF100` solo juzga códigos habilitados en esa corrida.

**Tests de reglas:** un test que ejecuta `ruff check --config <config> --stdin-filename <ruta> -` con el snippet por stdin y exige exit distinto de 0 en el rojo y 0 en el verde; no deja archivos de fixture que el lint real lea. Usa la misma versión de ruff que el `Makefile`. assumption: `--stdin-filename` aplica `per-file-ignores` según esa ruta.

## Java

Tooling del equipo: `./mvnw -B verify` (Maven, Quarkus).

**Escalones:**

1. Tipos: visibilidad de paquete, `sealed`, `record`, constructores que validan.
2. y 3. Si el `pom.xml` ya trae Checkstyle, PMD o Error Prone, sus reglas incluidas y genéricas (imports ilegales, regex). Si no trae ninguno, ArchUnit (`com.tngtech.archunit:archunit-junit5`, scope `test`): es una dependencia nueva, va en una tarjeta.
4. Plugin de la comunidad para el linter instalado.
5. Regla propia de ArchUnit (`ArchCondition` propia) o de la herramienta instalada.
6. Test JUnit propio sobre el parser (dependencia) o sobre los `.class` compilados.

Con ArchUnit, cada regla es un test (`@ArchTest`), por ejemplo `noClasses().that().resideInAPackage("..domain..").should().dependOnClassesThat().resideInAPackage("..infrastructure..")` con `.because("Convention: AGENTS.md § Invariantes")`.

**Baseline:** `FreezingArchRule.freeze(rule)`. El store de violaciones vive versionado en el repo (assumption: carpeta por default `archunit_store`, configurable con `freeze.store.default.path` en `archunit.properties`). ArchUnit saca del store las violaciones resueltas al correr, y `freeze.store.default.allowStoreCreation` es `false` por default, así que CI nunca crea un store nuevo. Para que la baseline solo se achique de forma verificable, el gate falla si el store cambió después de correr los tests (`git diff --exit-code <store>`): alguien resolvió violaciones y no versionó el store más chico. Nunca `freeze.refreeze=true` en el gate: acepta todo lo actual.

**Tests de reglas:** el rojo evalúa la regla sobre una clase de fixture en `src/test/java/…` importada con `new ClassFileImporter().importClasses(Bad.class)` y exige violación (assumption: `EvaluationResult.hasViolation()`); el fixture queda fuera del paquete que analiza la regla real. El verde es la regla sobre el código de producción.

## TypeScript

Tooling del equipo: `pnpm verify` (typecheck, lint, test, build) con `pnpm install --frozen-lockfile`.

**Escalones:**

1. Tipos: flags estrictos de `tsconfig.json`, tipos con marca, `readonly`.
2. Reglas incluidas de ESLint y de typescript-eslint.
3. `no-restricted-imports` (`paths` con `name` y `message`, `patterns` con `group` y `message`) y `no-restricted-syntax` (lista de `{ selector, message }` con selectores del AST). Para imports de solo tipos, la variante de typescript-eslint (assumption: opción `allowTypeImports`). assumption: en flat config, cuando dos bloques configuran la misma regla para el mismo archivo, las opciones del último reemplazan a las anteriores en vez de fusionarse: una segunda convención sobre la misma regla genérica baja un escalón o se une en un solo bloque.
4. Plugin de la comunidad (por ejemplo de límites entre módulos): dependencia, tarjeta.
5. Regla propia en un plugin local del repo, declarado en `eslint.config.*` y probado con `RuleTester` (casos `valid` e `invalid`).
6. Test con el parser de TypeScript bajo el runner del repo.

**Baseline:** el archivo nativo de supresiones, `eslint-suppressions.json`, generado con `eslint --suppress-rule <regla>`. Por default ESLint sale con código 2 si hay supresiones sin uso, así que la baseline se achica sola: `eslint --prune-suppressions` las limpia, y el gate nunca usa `--pass-on-unpruned-suppressions`. assumption: las supresiones masivas requieren ESLint 9.24 o posterior; confirma la versión instalada.

**Tests de reglas:** para reglas de configuración, un test con la API de Node de ESLint y la config real (`new ESLint()` y `lintText(code, { filePath })`): el rojo exige un mensaje con el id de la regla, el verde ninguno. Para reglas propias, `RuleTester`. Corren en el runner de tests de `pnpm verify`.
