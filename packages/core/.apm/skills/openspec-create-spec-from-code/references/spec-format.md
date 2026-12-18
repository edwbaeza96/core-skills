# Formato de la spec

Una spec principal vive en `openspec/specs/<capability>/spec.md`. El CLI de OpenSpec la interpreta por sus encabezados, así que este esqueleto es el contrato del que dependen `openspec validate`, `openspec show` y todo cambio posterior.

```markdown
# <capability> Specification

## Purpose

<De una a cuatro frases: el concepto de negocio, quién lo usa y de qué es responsable esta capability.>

## Requirements

### Requirement: <Nombre corto de un comportamiento>
<Frase normativa con SHALL, SHALL NOT o MAY, con las restricciones concretas: límites, formatos, orden, códigos de estado.>

#### Scenario: <El caso principal>
- **WHEN** <una acción concreta con valores concretos>
- **THEN** <el resultado observable, con los valores concretos esperados>

#### Scenario: <El caso de error o de borde>
- **WHEN** ...
- **THEN** ...
```

## Reglas de las que depende el parser

- El título es `# <capability> Specification`, y `<capability>` coincide con el nombre de la carpeta.
- Un `## Purpose` y un `## Requirements`, en ese orden.
- Cada encabezado de requisito empieza con `### Requirement: ` y su texto contiene `SHALL` o `MUST`.
- Cada requisito tiene al menos un `#### Scenario: ` con una viñeta `- **WHEN**` y una `- **THEN**`. Pueden seguir viñetas `- **AND**` tras cualquiera de las dos.
- Los nombres de los requisitos son únicos en la spec: los cambios posteriores los referencian por nombre.
- Una spec principal declara comportamiento, así que usa solo `## Requirements`. Las secciones `ADDED`, `MODIFIED`, `REMOVED` y `RENAMED` son de las specs delta de un cambio.
- Los encabezados estructurales y las palabras clave `SHALL`/`MUST` (y `WHEN`/`THEN`/`AND` de las viñetas) quedan en inglés, sea cual sea el idioma de la spec. El idioma del resto lo fija el `context:` de `openspec/config.yaml`.

## Qué hace útil una línea base

**La voz normativa.** Escribe `SHALL` sobre el comportamiento presente. Desde ahora la spec es la promesa, y el siguiente cambio propone un delta contra ella. Frases como "actualmente" o "el código hace" marcan el texto como una foto, y el siguiente autor no puede saber qué sigue garantizado.

**Un requisito, un comportamiento.** Divide cuando un cliente probaría dos comportamientos por separado. Une cuando dividir repetiría la misma frase normativa. "Cancelar una orden" y "cancelar una orden ya entregada se rechaza" son dos escenarios de un requisito.

**Valores concretos.** Los escenarios nombran los identificadores, cantidades y textos que aparecen en tests, fixtures y seed data, para que un lector pueda ejecutarlos contra la aplicación. "Una solicitud inválida se rechaza" no se puede ejecutar; "cancelar la orden `ORD-0001` con estatus `delivered` responde 409 con el mensaje 'order already delivered'" sí.

**Valores anonimizados.** Los valores concretos nunca son datos personales: ni teléfonos, correos, direcciones, nombres, IDs nacionales, IDs reales de clientes, partners o empleados, ni números de guía reales. Si el test usa un dato real, en la spec va un valor sintético con la misma forma (`ORD-0001`, `cliente-demo@example.com`, `5500000000`).

**Solo comportamiento observable.** Tablas, clases, carpetas y frameworks quedan fuera. La persistencia es observable como "se conserva al consultar de nuevo", no como "se guarda en la colección `orders`".

## Ejemplo

```markdown
### Requirement: Solo se cancelan órdenes que no han sido entregadas
El sistema SHALL rechazar la cancelación de una orden con estatus `delivered` y SHALL dejar la orden sin cambios.

#### Scenario: Orden pendiente de recolección
- **WHEN** el cliente cancela la orden `ORD-0001` con estatus `pending_pickup`
- **THEN** la respuesta es 200 y la orden `ORD-0001` queda con estatus `cancelled`

#### Scenario: Orden ya entregada
- **WHEN** el cliente cancela la orden `ORD-0002` con estatus `delivered`
- **THEN** la respuesta es 409 con el mensaje "order already delivered"
- **AND** la orden `ORD-0002` conserva el estatus `delivered`
```
