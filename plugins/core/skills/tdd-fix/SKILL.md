---
name: tdd-fix
description: Corrige un bug con TDD - primero un test de regresión que falla por la razón correcta, luego el fix mínimo, luego el test en verde más el comando de verificación del repo. Úsala cuando pidan arreglar un bug, una regresión o un comportamiento incorrecto reproducible.
---

# Fix de bugs con TDD

Flujo obligatorio en cuatro pasos. No saltes ni reordenes pasos.

## 1. Reproducir con un test de regresión que falle

1. Ubica el código responsable (`archivo:línea`) y los tests existentes del módulo. Sigue sus convenciones (paquete, helpers, estilo table-driven, nombres).
2. Escribe el test más chico que exprese el comportamiento correcto esperado. Nómbralo por el comportamiento, no por el ticket.
3. Ejecuta solo ese test y **muestra el output real de la falla**.
4. Confirma que falla **por la razón correcta**: la assertion sobre el comportamiento del bug, no un error de compilación, un import faltante, un fixture roto o un timeout. Si falla por otra cosa, corrige el test y vuelve a ejecutarlo.

Si el test pasa sin cambiar el código, el bug no está reproducido: revisa la hipótesis antes de tocar nada.

## 2. Fix mínimo

- Cambia solo lo necesario para que el comportamiento sea el correcto. Sin refactors ni limpiezas no pedidas en el mismo cambio.
- Si el fix modifica un contrato del que otros dependen (API, schema, firma pública), detente y confirma antes de seguir.

## 3. Verde y verificación

1. Ejecuta el test de regresión: ahora debe pasar. Muestra el output.
2. Ejecuta el comando único de verificación del repo (skill `core:verify`: `AGENTS.md` § "Comandos", o `make verify` / `pnpm verify` / `./mvnw -B verify`). Pega la cola real del output.
3. Si otro test se rompe:
   - describe el comportamiento viejo y el nuevo es lo que se pidió → actualízalo y avísalo;
   - el código no hace lo que debería → el test tiene razón; arregla el código.

## 4. Reporte

- Causa raíz con evidencia (`archivo:línea`).
- Test de regresión: nombre, archivo, y el output de la falla antes del fix.
- Fix: qué cambió y dónde.
- Verificación: comando ejecutado y cola real del output.
- Lo que quedó sin verificar, etiquetado `assumption: …`.

## Prohibido

- Debilitar assertions, borrar tests o marcarlos `skip` para conseguir verde.
- Hardcodear el resultado esperado en el código de producción, o detectar el caso del test para tratarlo distinto.
- Escribir un test que pasa antes del fix y presentarlo como reproducción.
- Silenciar el error (catch vacío, `_ =`, log y seguir) en lugar de corregirlo.

## Cuando el bug no se puede reproducir en un test

Algunos bugs dependen de infraestructura, timeouts, red, configuración de despliegue o datos de producción. En ese caso:

1. Dilo explícitamente y explica por qué no es reproducible en un test (qué dependencia lo impide).
2. Propón el chequeo observable más cercano: un test del componente con la dependencia simulada (por ejemplo un servidor `httptest` que demora o corta la conexión), un comando que muestre la configuración efectiva, o la consulta de logs/métricas que confirmaría el fix después del despliegue.
3. No finjas una reproducción: no escribas un test que no ejercita la causa real ni lo reportes como evidencia del fix.
