# Guía de evidencia

Cómo encontrar lo que el código hace de verdad y cómo decidir qué parte de eso entra en la spec.

## Orden de autoridad

Cada fuente responde una pregunta distinta, y las posteriores corrigen a las anteriores:

1. **Contratos**: esquemas de API (OpenAPI, `.proto`), firmas de los handlers, tipos públicos, payloads de eventos. Lo que el sistema **promete**.
2. **Implementación**: application services, reglas de dominio, validaciones, persistencia, pantallas con sus estados y sus textos. Lo que el sistema **hace**. En repos Go con layout hexagonal: `internal/domain`, `internal/application` e `internal/infrastructure/driven|driving`.
3. **Tests**: la fuente **decisiva**. Un comportamiento que un test afirma está verificado. Si la implementación y un test discrepan, el test declara la intención.
4. **Documentación**: `README`, `AGENTS.md` (`## Invariantes`, `## Trampas conocidas`) y `PROJECT.md` si existe. Léela primero para encontrar el código rápido, y créele solo donde el código o un test la confirman. Un comportamiento que solo describe la documentación es una aspiración, no comportamiento.

## Subagentes

Lanza **un subagente por área independiente** de la capability: un contexto de backend, un conjunto de pantallas, un worker, una integración. Una capability chica que vive en una sola área necesita un solo subagente.

Cada subagente lee la implementación **y los tests** de su área. Cruzar el código con sus tests es lo que hace aparecer las anomalías, así que van en el mismo reporte.

- Usa para los subagentes un modelo de nivel medio, configurable por el usuario.
- Lánzalos en paralelo, en un solo lote.
- Dale a cada uno su área, la capability y el contrato de reporte de abajo. Reporta hechos; tú decides qué entra en la spec.

### Contrato de reporte

Pide a cada subagente una lista de **comportamientos candidatos**. Cada uno trae:

- **Comportamiento**: una frase, como lo observa un usuario o un cliente del área.
- **Evidencia**: `archivo:línea` del código que lo implementa.
- **Test**: `archivo:línea` del test que lo afirma, o `ninguno`.
- **Valores**: los identificadores, entradas y salidas concretos de tests, fixtures o seed data, para escribir escenarios ejecutables. Siempre anonimizados (regla de abajo).
- **Anomalía**: cualquier cosa que contradiga el resto de la evidencia o parezca no intencional, con ambas fuentes. `ninguna` si todo coincide.

### Datos personales en los valores

Los fixtures, seeds y tests a veces traen datos reales copiados de producción. Ni el reporte del subagente ni la spec los repiten: nunca teléfonos, correos, direcciones, nombres, IDs nacionales, IDs reales de clientes, partners o empleados, ni números de guía reales. Usa valores sintéticos con la misma forma (un teléfono de 10 dígitos sigue siendo de 10 dígitos, un correo sigue teniendo `@`), y si un fixture parece contener datos reales, menciónalo en el reporte final sin copiar el valor.

## Los cuatro casos

Cada comportamiento candidato cae en exactamente un caso. La spec contiene solo el primero.

| Caso | Señal | Ejemplo | Qué pasa |
| --- | --- | --- | --- |
| **Intencional y verificado** | Un test lo afirma, o el código lo declara a propósito y nada lo contradice. | Cancelar una orden ya entregada se rechaza, y un test lo afirma. | Un requisito, con escenarios construidos con los valores del test. |
| **Bug** | El código contradice una intención que el resto de la evidencia deja clara. | Un endpoint permite cancelar una orden en tránsito, mientras todos los demás caminos validan el estatus. | El requisito declara la intención con los escenarios que se cumplen. El escenario que se rompe queda fuera de la spec y va al cierre como bug. |
| **Accidental** | Nadie lo decidió: es un efecto secundario de cómo está escrito el código. | El listado de órdenes sale en orden de inserción porque la consulta no ordena. | Fuera de la spec. |
| **Muerto** | Nada alcanzable lo dispara. | Un método `CancelOrder` del application service que ningún handler ni worker llama. | Fuera de la spec, y listado en el reporte. |

Deja fuera un candidato al grano más fino que mantenga la spec verdadera: un escenario roto quita ese escenario, no el requisito completo.

### Candidatos ambiguos

Un candidato es **ambiguo** cuando la evidencia no permite decir su caso: comportamiento observable sin test, donde intención y accidente son igual de plausibles. Por ejemplo, el endpoint acepta órdenes sin referencia del cliente y ningún test ni documento dice si es a propósito.

Clasifica tú los candidatos claros. Junta todos los ambiguos y pregunta al usuario en una sola ronda, ofreciendo opciones. Para cada uno da el comportamiento, su evidencia y el caso que recomiendas, y deja que el usuario elija:

- **Intencional**: se convierte en requisito.
- **Bug**: queda fuera de la spec y va al cierre como bug.
- **Irrelevante**: queda fuera de la spec.

## Inventario

Cuando el usuario pregunta qué no tiene spec, construye esta tabla y detente:

1. Lista las capabilities existentes con `openspec list --specs`.
2. Lista los conceptos de negocio que contiene el código: contextos o módulos de backend, grupos de rutas, pantallas de primer nivel.
3. Únelos por concepto de negocio.

| Capability candidata | Áreas de código | Spec existente |
| --- | --- | --- |
| `order-cancellation` | `internal/application/orders`, `internal/infrastructure/driving/http/orders` | — |

Nombra cada candidata en kebab-case con el nombre de su concepto de negocio, y deja que el usuario elija las filas a crear.
