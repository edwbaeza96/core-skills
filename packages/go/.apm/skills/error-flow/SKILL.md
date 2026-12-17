---
name: error-flow
description: Flujo de creación, wrapping, logging y mapeo de errores a respuestas HTTP (contrato público/privado, severidad y cómo agregar un Kind nuevo). Solo aplica a repos Go con el layout hexagonal de template-ddh-go (internal/domain/errcodes y ErrorHandler central). Úsala al agregar códigos de error, manejar fallas nuevas o decidir qué retornar en cada capa.
---

# Flujo de manejo de errores (`errcodes` + handler centralizado)

Aplica solo a repos con el layout hexagonal de template-ddh-go.

Archivos fuente: `internal/domain/errcodes/errcodes.go` (`Err`, `Kind`, `Severity`, centinelas, `HTTPStatus`) e `internal/infrastructure/driving/http/response.go` (`SendError`, `LogErr`, envelope de respuesta JSON/MsgPack).

## Contrato público vs. privado: la regla central

| Componente del error | Visibilidad | Destino |
| :--- | :--- | :--- |
| `message` (2.º argumento de `New`/`Wrap`) | **PÚBLICO** | Se serializa en la respuesta JSON/MsgPack al cliente (`error.message`) |
| `Kind` | **PÚBLICO** | Identificador de máquina para que el cliente bifurque (`error.cause`) |
| Cadena `cause`, `.Internal(...)`, `.With(...)` | **PRIVADO** | Se registra exactamente una vez en logs, desde el ErrorHandler central |

Construcción canónica:

```go
return nil, errcodes.Wrap(err, errcodes.KindInternal, "order processing failed").
    Internal("payment gateway rejection"). // Private detail, logs only
    With("customer_id", input.CustomerId)  // Structured attribute, logs only
```

**Prohibido:** usar `errcodes.New(...)` cuando ya existe un `err` previo; destruye la cadena de errores y la causa raíz se pierde en los logs.

## Severidad y niveles de log

`LogErr` elige el nivel de log a partir de `Err.Severity()`:

- **Por defecto:** se deriva de la clase de status HTTP del Kind:
  - Códigos 4xx → **WARN** (rechazo de negocio o validación del cliente).
  - Códigos 5xx → **ERROR** (incidente de servidor o falla de infraestructura).
- **Override por error:** métodos encadenables `.AsInfo()`, `.AsWarn()`, `.AsError()`.

*Justificación:* las alertas de monitoreo vigilan el nivel ERROR; los rechazos de validación de clientes nunca deben saturar de alertas a la guardia.

## Contrato de manejo por capa

| Capa | Comportamiento ante error |
| :--- | :--- |
| **Driven adapter (DB)** | Retornar centinela (`errcodes.ErrNotFound`) o error estándar. Loguear solo si el contexto del driver se perdería de otro modo. |
| **Driven client (HTTP)** | Retornar `fmt.Errorf("context: %w", err)` o envolver con `errcodes.Wrap`. |
| **Application service** | Regla de negocio → `errcodes.New(kind, msg)` · Causa existente → `errcodes.Wrap(cause, kind, msg).Internal(...).With(...)` · Error de infraestructura → propagar. |
| **HTTP handler** | Exclusivamente `return err`. Nunca llamar a `SendError` a mano. |
| **Domain services y entidades** | Error puro o centinela; el dominio puro nunca loguea ni importa librerías de I/O. |

El handler centralizado de errores (`ErrorHandler`) emite **una sola línea de log rica por request fallido** (severidad, método, ruta, status, `trace_id` y la cadena completa de causas privadas) y responde al cliente con el envelope estructurado.

## Cómo agregar un `Kind` nuevo (dos pasos en el mismo archivo)

1. Declarar la constante en `internal/domain/errcodes/errcodes.go`:
   ```go
   KindNuevoError Kind = "NUEVO_ERROR"
   ```
2. Mapear el `Kind` en la función `HTTPStatus(k Kind)`:
   ```go
   case KindNuevoError:
       return http.StatusUnprocessableEntity
   ```
