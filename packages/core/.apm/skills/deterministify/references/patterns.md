# Patrones del código

Paso 2 de la skill `deterministify` (`SKILL.md` de esta carpeta), para lo que solo muestra el código. Un código tiene **patrones en competencia** cuando hace un mismo **trabajo** de dos o más formas: una forma legacy y una vigente que conviven.

- **Git propone, el humano decide.** La evidencia ordena las variantes. Solo el usuario nombra la vigente.
- **La forma vigente ya existe en el repo.** Apunta a un **ejemplo canónico**: un archivo real que lo hace bien.

## Extraer

Cuando el argumento es un área de código, extrae solo dentro de ella: cada conteo, curva y baseline cubre solo esa área.

Compara los módulos más viejos y los más nuevos (git dice cuáles son) y busca trabajos hechos de más de una forma: arquitectura y layout de carpetas, límites entre módulos y estilo de imports, acceso a datos, manejo y wrapping de errores, logging, nulabilidad, cliente HTTP, configuración, estilo de componentes, data fetching, estilos, uso de librerías de UI, setup de tests, datos de prueba, mocks. Nombres como `Legacy`, `Old`, `V2`, `Deprecated` y `@deprecated` son pistas.

Para cada variante de cada trabajo, registra:

- una **firma**: la regex, la ruta de import o la forma sintáctica que la encuentra
- la cantidad de archivos que coinciden
- su **curva de adopción**: cuántos archivos que coinciden se crearon en cada periodo, y cuántos en los últimos 12 meses
- un ejemplo canónico
- lo que dice la documentación sobre ella, si dice algo

Mide la curva sobre archivos trackeados (`git ls-files`) con `git log -m --follow --diff-filter=A`: una reestructura masiva (por ejemplo, la migración a layout hexagonal) reinicia la fecha de un archivo en su ruta actual, y `--follow` llega a su origen. Si un archivo adoptó el patrón después de crearse, fecha el patrón con `git log -S`. En un repo joven, usa trimestres en lugar de años. Sin historia utilizable (un clon superficial, un único commit de importación), la dirección es desconocida: solo la intención hace una propuesta.

En un repo grande, extrae cada área (backend, frontend, tests) por separado, en un subagente con este archivo si puedes delegar.

## Ponderar

En este orden:

1. **Intención**: el equipo dijo qué variante es la vigente. Un tag `@deprecated`, un nombre `Legacy`, un commit de migración, o un documento que nombra a la ganadora. El código y su historia bastan: un repo sin documentación igual tiene intención.
2. **Dirección**: la variante que eligen los archivos más nuevos. Una convención joven tiene pocos archivos y aun así gana si el código reciente se mueve hacia ella.
3. **Volumen**: el conteo total. Da el tamaño de la baseline. Nunca elige a la ganadora.

## Veredicto

- **Resto legacy**: la intención o la dirección apunta a una variante y la otra se detuvo. Propón la primera.
- **Regresión**: el código más nuevo abandona un patrón que siguen la intención y el resto del repo. Propón la variante establecida.
- **Conflicto**: la intención y la dirección apuntan a variantes distintas. Sugiere la que respalda la intención y muestra la otra como alternativa: el usuario elige.
- **Sin ganador claro**: no hay intención y todas las variantes siguen creciendo. No propongas nada.

Un trabajo queda fuera de alcance si tiene una sola variante, o si ninguna firma separa sus variantes.

Ordena los trabajos con propuesta para el paso 4, para que el usuario gaste atención solo donde importa su criterio:

- **Claro**: una señal de intención nombra la forma vigente y ningún archivo reciente usa la vieja.
- **Criterio**: cualquier otro resto legacy o regresión, y todo conflicto.

Listo cuando cada trabajo que encontraste tiene el registro de cada variante, un veredicto y un grupo, y cada trabajo que descartaste tiene un motivo de una línea.
