---
name: new-client
description: Crea un driven client HTTP para un servicio externo (tipo concreto, sin interfaz) y lo conecta a la capa de application. Solo aplica a repos Go con el layout hexagonal de template-ddh-go (internal/infrastructure/driven/vendors, internal/shared/codec). Úsala al integrar o consumir una API externa, pasarela o servicio de terceros.
---

# Nuevo cliente HTTP externo (driven adapter)

Aplica solo a repos con el layout hexagonal de template-ddh-go.

Archivo ejemplar: `internal/infrastructure/driven/vendors/payment/client.go`.

## Reglas obligatorias

- **Cliente HTTP estándar con Resty:** usar `github.com/go-resty/resty/v2` configurado en el constructor con `SetBaseURL`, `SetTimeout`, `SetJSONMarshaler(codec.Marshal)` y `SetJSONUnmarshaler(codec.Unmarshal)`.
- **Struct concreto:** struct `{Service}Client` en `internal/infrastructure/driven/vendors/{service}/client.go`, **SIN interfaz y SIN port**. En los tests se simula a nivel HTTP (`httptest.NewServer`).
- **DTOs de transporte:** los DTOs de request y response viven junto al cliente (por ejemplo `ChargeRequest` / `ChargeResponse`), con tags `json` en `snake_case`.
- **Serialización exclusiva:** toda serialización/deserialización fuera del framework HTTP usa `internal/shared/codec`, integrado en Resty.
- **Timeouts y contextos:** los requests siempre van ligados al `ctx context.Context` con `r.SetContext(ctx)`.
- **Observabilidad:** todo método público inicia un span de OpenTelemetry y usa el logger estructurado.
- **Encapsulación:** nunca filtrar a la capa superior detalles internos del protocolo HTTP ni respuestas crudas del proveedor sin envolver.

## Patrón de implementación con Resty

```go
type PaymentClient struct {
    baseUrl string
    client  *resty.Client
}

func NewPaymentClient(baseUrl string) *PaymentClient {
    client := resty.New().
        SetBaseURL(baseUrl).
        SetTimeout(10 * time.Second).
        SetHeader("Content-Type", "application/json").
        SetJSONMarshaler(codec.Marshal).
        SetJSONUnmarshaler(codec.Unmarshal)

    return &PaymentClient{
        baseUrl: baseUrl,
        client:  client,
    }
}
```

## Pasos

1. Crear `internal/infrastructure/driven/vendors/{service}/client.go` con el constructor `New{Service}Client(...) *{Service}Client`.
2. Registrar las variables de entorno necesarias en:
   - `internal/shared/envs/envs.go`
   - `.env.example`
   - la tabla de variables de `PROJECT.md`
   - `build/cloudbuild.yaml`, si aplica despliegue en Google Cloud.
3. Inyectar el puntero concreto `*{service}.{Service}Client` en el constructor del application service o del componente compartido.
4. Hacer el wiring de la instancia en `cmd/service/main.go`, en la sección de driven clients.

Verificar con:

```bash
go build ./... && go vet ./...
```
