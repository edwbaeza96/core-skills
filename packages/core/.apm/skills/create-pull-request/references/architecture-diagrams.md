# Diagramas de arquitectura

Escribe los diagramas en bloques de código Mermaid dentro del cuerpo. GitHub los renderiza, así que no necesitan subirse. Los nombres de nodos y participantes van como están en el código (en inglés); las frases y la leyenda, en español.

## Layout en el cuerpo

Escribe la línea de leyenda una vez, arriba del primer par:

```markdown
### Arquitectura: quién espera a quién

El consumer ahora revisa primero el id del evento y ya no espera la publicación del webhook.

Verde: agregado · Rojo punteado: eliminado (solo en Antes) · Ámbar: cambiado

**Antes**

(bloque Mermaid)

**Después**

(bloque Mermaid)
```

- Pon Antes arriba de Después. Mermaid no se renderiza dentro de una tabla.
- Usa los mismos IDs de nodo y las mismas etiquetas en ambos lados, para que el revisor vea qué se movió.
- Escribe la frase arriba del par en palabras simples: qué debe notar el revisor.
- Para un flujo nuevo sin "antes", escribe solo Después, todo marcado como agregado.
- Nada de datos reales en los diagramas: ni URLs de clientes, ni IDs de envíos, ni apikeys.

## Colores

### Flowcharts

Declara solo las clases que usa el diagrama:

```text
classDef added fill:#dafbe1,stroke:#1a7f37,color:#0f3d1e
classDef removed fill:#ffebe9,stroke:#cf222e,stroke-dasharray:5 5,color:#82071e
classDef changed fill:#fff8c5,stroke:#9a6700,color:#4d2d00
```

Colorea las aristas con `linkStyle`. El índice de una arista es su posición en el diagrama, desde 0, en el orden en que escribes las aristas:

```text
linkStyle 0,1 stroke:#1a7f37,stroke-width:2px
linkStyle 2 stroke:#cf222e,stroke-width:2px,stroke-dasharray:5 5
linkStyle 3 stroke:#9a6700,stroke-width:2px
```

### Diagramas de secuencia

Los diagramas de secuencia no tienen clases. Envuelve los mensajes en un `rect` de color:

```text
rect rgb(218, 251, 225)   agregado
rect rgb(255, 235, 233)   eliminado (solo en Antes)
rect rgb(255, 248, 197)   cambiado
```

## Elegir el diagrama

| El cambio trata de… | Diagrama |
|---|---|
| Una decisión o un flujo de ruteo | `flowchart TD` |
| El orden de los mensajes entre componentes o servicios | `sequenceDiagram` |
| La estructura o las dependencias de módulos | `flowchart LR` |

Un PR puede tener varios pares, de tipos distintos. Dibuja un par por cada flujo afectado.

## Ejemplos

### Decisión: `flowchart TD`

El handler ahora consulta la cotización en el cache antes de llamar al servicio externo, y solo llama al servicio si no hay entrada vigente.

**Antes**

```mermaid
flowchart TD
  A[POST /quotes] --> B[Call RatesClient]
  B --> C[Return quote]
  classDef changed fill:#fff8c5,stroke:#9a6700,color:#4d2d00
  class B changed
  linkStyle 0,1 stroke:#cf222e,stroke-width:2px,stroke-dasharray:5 5
```

**Después**

```mermaid
flowchart TD
  A[POST /quotes] --> E{"Cached quote? (TTL 5 min)"}
  E -->|Yes| C[Return quote]
  E -->|No| B[Call RatesClient]
  B --> F[Store in cache]
  F --> C
  classDef added fill:#dafbe1,stroke:#1a7f37,color:#0f3d1e
  classDef changed fill:#fff8c5,stroke:#9a6700,color:#4d2d00
  class E,F added
  class B changed
  linkStyle 0,1,3,4 stroke:#1a7f37,stroke-width:2px
  linkStyle 2 stroke:#9a6700,stroke-width:2px
```

### Orden de mensajes: `sequenceDiagram`

El consumer ahora ignora un evento repetido y ya no espera el envío del webhook para hacer ack.

**Antes**

```mermaid
sequenceDiagram
  participant P as Pub/Sub
  participant C as StatusConsumer
  participant W as WebhookSender
  P->>C: status.changed evt_1
  C->>W: send (sync)
  C-->>P: ack after 12 s
  rect rgb(255, 235, 233)
    P->>C: redelivery status.changed evt_1
    C->>W: send again
  end
```

**Después**

```mermaid
sequenceDiagram
  participant P as Pub/Sub
  participant C as StatusConsumer
  participant R as ProcessedEvents
  participant W as WebhookSender
  P->>C: status.changed evt_1
  rect rgb(218, 251, 225)
    C->>R: wasProcessed(evt_1)?
    R-->>C: no
  end
  C-->>P: ack in 180 ms
  rect rgb(255, 248, 197)
    C-)W: send (async)
  end
  rect rgb(218, 251, 225)
    P->>C: redelivery status.changed evt_1
    C->>R: wasProcessed(evt_1)?
    R-->>C: yes
    C-->>P: ack already_processed
  end
```

### Dependencias: `flowchart LR`

`CreateOrder` ya no llama directo a la facturación. Un módulo nuevo escucha `OrderCreated`.

**Antes**

```mermaid
flowchart LR
  H[OrderHandler] --> CO[CreateOrder]
  CO --> REPO[OrderRepository]
  CO --> INV[InvoicingClient]
  CO --> N[Notifier]
  classDef changed fill:#fff8c5,stroke:#9a6700,color:#4d2d00
  class CO changed
  linkStyle 2,3 stroke:#cf222e,stroke-width:2px,stroke-dasharray:5 5
```

**Después**

```mermaid
flowchart LR
  H[OrderHandler] --> CO[CreateOrder]
  CO --> REPO[OrderRepository]
  CO --> EB[EventPublisher]
  EB -->|OrderCreated| GI
  subgraph invoicing [invoicing module]
    GI[InvoiceOnOrderCreated] --> INV[InvoicingClient]
    GI --> N[Notifier]
  end
  classDef added fill:#dafbe1,stroke:#1a7f37,color:#0f3d1e
  classDef changed fill:#fff8c5,stroke:#9a6700,color:#4d2d00
  class EB,GI added
  class CO changed
  linkStyle 2,3 stroke:#1a7f37,stroke-width:2px
  linkStyle 4,5 stroke:#9a6700,stroke-width:2px
```

## Revisar los diagramas

- Pon entre comillas dobles una etiqueta con paréntesis, barras, dos puntos u otros caracteres especiales: `E{"Cached quote? (TTL 5 min)"}`.
- Si `npx` está disponible, renderiza cada diagrama antes de publicarlo: `npx -y @mermaid-js/mermaid-cli -i diagram.mmd -o "${TMPDIR:-/tmp}/diagram.svg"`. Un error de sintaxis detiene el comando. Descarga un paquete de npm: si el entorno no permite dependencias nuevas, pregunta antes.
- Después de crear o editar el PR, ábrelo y confirma que cada diagrama se renderiza.
