# Más allá de los linters instalados

Último escalón del paso 3 de la skill `deterministify` (`SKILL.md` de esta carpeta): un lenguaje sin linter instalado (incluido el principal), archivos que no son código (YAML de workflows, `cloudbuild*.yaml`, Dockerfiles, Terraform), o un chequeo que cruza archivos.

Agrupa estas convenciones por lo que inspeccionan y elige una vez por grupo:

- **Un linter estándar**, si cubre una gran parte del grupo con reglas incluidas o puede alojar reglas propias para el resto. Estándar quiere decir la herramienta más adoptada para ese tipo de chequeo, gratuita, con releases recientes, e instalable con el gestor de paquetes que el repo ya usa (en Go, con `go run <módulo>@<versión>` fijada en el `Makefile`, sin tocar `go.mod`). Compara candidatos en su documentación oficial y en el registro de paquetes. Es una dependencia: retenla para el paso 4. Antes de proponer una, revisa si el target `harness` del `Makefile` ya corre algo que la cubre (por ejemplo actionlint para los workflows).
- **Si no, reglas propias** sobre el parser de ese lenguaje, corridas como tests por el framework de tests que el repo ya tiene (en Go, `go/parser` desde un `go test`, sin dependencias; ver `references/escalones.md`).

Una herramienta por grupo: prefiere reglas propias a dos herramientas que se lo reparten. Un grupo de una sola convención no justifica una dependencia nueva, y las reglas propias necesitan un framework de tests: sin uno, omite el grupo.

Inspecciona el código fuente cuando declara el estado final. Inspecciona un artefacto generado (una base de datos corriendo, una salida de build) solo cuando ningún archivo declara ese estado, y nunca uno remoto o compartido (staging, producción).

Confirma que el parser conserva lo que verifica la convención: un árbol de sintaxis puede normalizar operadores o truncar nombres, y entonces la regla tiene que leer los tokens.
