# Convenciones escritas

Paso 2 de la skill `deterministify` (`SKILL.md` de esta carpeta), para lo que el equipo dejó por escrito.

## Fuentes

Los documentos del argumento. Sin ellos, busca las fuentes tú mismo:

- `AGENTS.md`: § Invariantes, § Trampas conocidas y § Comandos. `CLAUDE.md` y `GEMINI.md` solo importan `@AGENTS.md`.
- `openspec/specs/**/spec.md`, si el repo usa OpenSpec: los requirements (`SHALL`/`MUST`) que el código puede verificar de forma estática.
- `PROJECT.md`, si existe (repos sin OpenSpec): solo las reglas de negocio que el código puede verificar de forma estática.
- `README.md`, ADRs, guías de contribución o de review, y las skills locales del repo (`.agents/skills/*/SKILL.md`).
- Comentarios en las configs de lint que describen una convención sin hacerla cumplir.

Cuando el argumento es un área de código, conserva solo las declaraciones cuyo alcance llega a esa área, y hazlas cumplir solo dentro de ella.

## La declaración es la unidad

Una **declaración** es un chequeo que el código cumple o rompe. Un documento tiene varias, y una sola oración también puede tenerlas: divide hasta que cada declaración sea un único chequeo. Haz cumplir u omite cada declaración por separado: cuando una regla cubre solo parte de una oración, esa parte es una declaración que se hace cumplir y el resto es otra, omitida.

Para cada declaración, registra:

- el archivo fuente y la oración
- su alcance: qué carpetas, capas o tipos de archivo. Tómalo de la oración, luego de los ejemplos y enlaces del documento, luego de las instrucciones de la carpeta de la que habla (en Go hexagonal, `internal/domain`, `internal/application`, `internal/infrastructure/driven|driving`)
- las excepciones que permite la documentación, en este documento o en otro
- la regla que la hace cumplir, si el documento nombra una: una línea `Enforced by: <herramienta> · <regla>`, una evidencia `archivo:línea` que apunta a un check, o cualquier mención en prosa

## Clasificar

- **Aplicada**: el documento nombra su regla. Corre el chequeo rojo del paso 6 contra esa regla. Compara el alcance que cubre la regla con el de la declaración dentro de esta corrida: la parte que la regla deja fuera es convertible, y la misma regla crece para cubrirla. Una regla que queda en verde ante una violación está rota: la declaración vuelve a ser convertible, y su mecanismo es reparar esa regla donde vive.
- **Convertible**: una regla puede cubrir la declaración completa sin adivinar.
- **Omitida**: criterio, gusto, o un alcance que ninguna fuente fija. Descártala y no digas nada de ella.

Un documento que se contradice, o que el código existente no puede seguir, no es motivo para preguntar: toma la lectura que respaldan sus ejemplos y el código existente, y reporta la divergencia en el informe final (documento, oración y la lectura que tomaste): no la resuelvas en silencio. Una declaración en un documento y su excepción en otro no se contradicen: codifica la excepción. Dos declaraciones convertibles que ningún código puede cumplir a la vez sí: retén el par para el paso 4.

Listo cuando cada declaración de cada fuente está aplicada y probada, convertible, omitida o retenida.
