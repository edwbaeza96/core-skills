# La única pregunta

Paso 4 de la skill `deterministify` (`SKILL.md` de esta carpeta). Pregunta en el chat como texto plano, en español, aunque tengas una herramienta de preguntas: un solo mensaje muestra todo junto y se lee igual en cualquier agente. Usa palabras simples en lugar de los términos de esta skill (por ejemplo "código que ya existe y queda exento" en vez de "baseline").

1. Una línea por tipo de hallazgo: cuántos tiene.
2. Lo que ya hiciste cumplir sin preguntar, como lista simple sin números, una línea cada uno. Informa y no pregunta nada: di una vez que cada línea queda como un cambio separado con su mensaje de commit sugerido. Para un trabajo claro: `<forma vieja> → <forma vigente> (<n> archivos conservan la forma vieja)`. Con más de quince líneas, agrúpalas por área y da conteos.
3. Lo que necesita respuesta, como **tarjetas** numeradas: una por cada cosa que deja duda, escrita o extraída, sin límite. Primero las dependencias (y los cambios del target de lint del `Makefile`) y las contradicciones, luego los trabajos extraídos, la evidencia más fuerte primero.
4. Los trabajos sin ganador claro, por nombre.
5. Una pregunta de cierre: "Responde `sí` para aceptar todas las sugerencias, o dime qué tarjetas cambiar u omitir."

## Tarjetas

El usuario lee una tarjeta en diez segundos. Muestra solo la parte clave de cada variante: de una a tres líneas de código real del repo, con los argumentos recortados hasta que la diferencia salte a la vista. Si el código real tiene datos de clientes, partners o empleados (teléfonos, correos, direcciones, nombres, IDs, guías), reemplázalos por valores ficticios.

```markdown
### 1 · <el trabajo, en palabras simples> (<dónde aplica>)

- **Usar**: `<parte clave de la variante propuesta>`
- **Dejar de usar**: `<parte clave de la variante vieja>`

- **Por qué**: <la razón más fuerte, en una oración>
- **Código existente**: <n> archivos usan la forma vieja. Se quedan como están: la regla los exime.
```

Un conflicto, entre las variantes de un trabajo o entre dos declaraciones escritas, igual lleva una sugerencia, para que `sí` resuelva todas las tarjetas. Su título dice que es un conflicto, y muestra **Sugerida** y una **Alternativa** por cada otra opción, cada una con lo que la respalda en una línea. Sugiere la opción que respalda la intención, luego la que respalda la dirección. Entre dos declaraciones escritas, sugiere la que sigue el código existente.

Una tarjeta de dependencia muestra **Instalar** (paquete y versión fijada), **Cubre** (las convenciones que la necesitan), **Cambia el gate** (si toca el `Makefile` o el comando de verificación, por ejemplo un binario propio de golangci-lint) y **Por qué** (la documentación que revisaste).
