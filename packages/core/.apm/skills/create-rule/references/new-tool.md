# Más allá de los linters instalados

Último escalón del paso 3 de la skill `create-rule` (`SKILL.md` de esta carpeta): un lenguaje sin linter instalado (incluido el principal), archivos que no son código (YAML de workflows, `cloudbuild*.yaml`, Dockerfiles, Terraform), o un chequeo que cruza archivos.

Elige una:

- **Regla propia** sobre el parser de ese lenguaje, corrida como test por el framework de tests que el repo ya tiene (en Go, `go/parser` desde un `go test`, sin dependencias; ver `references/escalones.md`). Prefiérela: no agrega dependencias.
- **Un linter estándar**, solo si cubre esta convención con una regla incluida y el repo tiene otras convenciones del mismo tipo que podría tomar después. Estándar quiere decir la herramienta más adoptada para ese tipo de chequeo, gratuita, con releases recientes, e instalable con el gestor de paquetes que el repo ya usa (en Go, con `go run <módulo>@<versión>` fijada en el `Makefile`, sin tocar `go.mod`). Compara candidatos en su documentación oficial y en el registro de paquetes. Antes de proponer una, revisa si el target `harness` del `Makefile` ya corre algo que la cubre (por ejemplo actionlint para los workflows). Es una dependencia: pregúntale al usuario antes de instalarla.

Sin framework de tests y sin un linter estándar que el usuario acepte, la convención no es determinista: ve al paso 6 de `create-rule`.

Inspecciona el código fuente cuando declara el estado final. Inspecciona un artefacto generado (una base de datos corriendo, una salida de build) solo cuando ningún archivo declara ese estado, y nunca uno remoto o compartido (staging, producción).

Confirma que el parser conserva lo que verifica la convención: un árbol de sintaxis puede normalizar operadores o truncar nombres, y entonces la regla tiene que leer los tokens.
