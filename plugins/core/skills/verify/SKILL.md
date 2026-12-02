---
name: verify
description: Ejecuta el comando único de verificación del repo (el mismo gate que CI) y reporta la cola real del output. Lo obtiene de AGENTS.md § "Comandos" o, si no está, prueba make verify, pnpm verify y ./mvnw -B verify en ese orden. Úsala antes de dar por terminado un cambio, cuando pidan verificar, correr el gate o confirmar que algo pasa.
---

# Comando único de verificación

Objetivo: ejecutar el gate del repo y reportar lo que realmente pasó. Nunca afirmes que algo pasa sin haberlo ejecutado en esta sesión.

## 1. Encontrar el comando

1. Lee `AGENTS.md` en la raíz del repo, sección `## Comandos`. Usa el comando que esa sección declare como verificación (por ejemplo `make verify` o `pnpm verify`) tal cual está escrito.
2. Si no hay `AGENTS.md`, o la sección no declara un comando de verificación, usa el primero de esta lista que exista en el repo:

   | Comando | Existe si… |
   |---|---|
   | `make verify` | `Makefile` tiene un target `verify:` (`grep -E '^verify:' Makefile`) |
   | `pnpm verify` | `package.json` tiene `scripts.verify` |
   | `./mvnw -B verify` | existe `./mvnw` (wrapper de Maven) |

3. Si ninguno existe, no inventes uno: dilo y lista qué comandos de build/test sí encontraste (targets del `Makefile`, `scripts` de `package.json`, etc.) para que el usuario decida.

## 2. Revisar antes de ejecutar

Lee qué ejecuta el comando (el target del `Makefile`, el script de `package.json`, los plugins de Maven). **No lo ejecutes** si toca recursos remotos o compartidos:

- bases de datos de staging/producción, buckets, colas o APIs reales;
- credenciales reales en `.env` o variables apuntando a entornos compartidos;
- deploys, migraciones o cambios de tráfico.

En ese caso detente, explica qué recurso remoto usa (`archivo:línea`) y qué parte se podría correr localmente sin él. Las dependencias del lockfile (`go mod download`, `pnpm install --frozen-lockfile`) y los servicios locales en Docker definidos en el repo sí se pueden usar.

## 3. Ejecutar

Corre el comando desde la raíz del repo, sin filtrar ni truncar el output al ejecutarlo. Si tarda, usa el timeout más largo disponible en lugar de cortarlo.

## 4. Reportar

- Primera línea: veredicto (`pasa` / `falla` / `no ejecutado`) con el exit code real.
- Pega la cola real del output (las últimas ~30 líneas, o el bloque del primer error si falla). No la resumas ni la parafrasees.
- Si falla: indica el primer error real (`archivo:línea` cuando el output lo da) y si parece causado por el cambio actual o preexistente. Si es preexistente y ajeno al cambio, repórtalo; no lo arregles sin que te lo pidan.
- Si no se ejecutó: di por qué (comando inexistente, recursos remotos) y qué quedó sin verificar.

## Prohibido

- Declarar éxito sin haber ejecutado el comando, o con base en una ejecución anterior a los últimos cambios.
- Debilitar assertions, borrar tests, marcarlos `skip`, subir umbrales o editar la configuración del gate para conseguir verde.
- Reemplazar el comando por uno más laxo (por ejemplo correr solo un paquete) y reportarlo como si fuera el gate completo.
