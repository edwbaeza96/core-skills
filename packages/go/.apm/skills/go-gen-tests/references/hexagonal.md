# Modo arquitectura hexagonal

Referencia de la skill `go-gen-tests`. Aplica **solo cuando el Step 0 de [SKILL.md](../SKILL.md) confirma arquitectura hexagonal**. Identifica por su ruta a qué capa pertenece el archivo objetivo y sigue la sub-sección correspondiente, además de los pasos generales.

## Identificación de capa

| Patrón de ruta | Capa | Qué se prueba |
|---|---|---|
| `internal/implementation/*` | **Service** | Lógica de negocio, orquestación de ports |
| `internal/infrastructure/adapters/repository/*` | **Repository adapter** | Acceso a datos (integración, o unitario con mock del driver) |
| `internal/infrastructure/driver/rest/*` | **REST handler** | Ruteo HTTP, parseo del request, status codes |
| `internal/infrastructure/driver/grpc/*` | **gRPC handler** | Ruteo RPC, marshalling de proto, status codes |
| `internal/domain/entities/*` | **Entity** | Rara vez necesita tests; solo si tiene métodos con lógica |

---

## H1 — Capa de service (`internal/implementation/*`)

**Las dependencias** son interfaces de ports de `internal/domain/ports/`. Mockea cada port.

**Infraestructura global — NO se mockea:**
- `tracer.GetTracer()` — tracer global de OpenTelemetry. En tests es un no-op por defecto. No lo inyectes ni lo mockees.
- `dbg.GetLogger()` — logger global de Zap. Es seguro llamarlo en tests. No lo inyectes ni lo mockees.

**Patrón de un test de service:**

```go
package product_test

import (
    "context"
    "errors"
    "testing"

    "github.com/stretchr/testify/require"
    "github.com/stretchr/testify/mock"

    "github.com/<org>/<repo>/internal/implementation/product"
    "github.com/<org>/<repo>/internal/implementation/product/mocks"
)

func TestProductService_Create(t *testing.T) {
    t.Parallel()

    type fields struct {
        repo *mocks.IProductRepository
    }

    tests := []struct {
        name    string
        setup   func(f *fields)
        input   /* entity or DTO */
        want    /* expected return */
        wantErr bool
    }{
        {
            name: "success",
            setup: func(f *fields) {
                f.repo.On("Save", mock.Anything, mock.AnythingOfType("entities.Product")).
                    Return(nil).Once()
            },
            input:   /* valid product */,
            wantErr: false,
        },
        {
            name: "repository save fails",
            setup: func(f *fields) {
                f.repo.On("Save", mock.Anything, mock.AnythingOfType("entities.Product")).
                    Return(errors.New("mongo: write conflict")).Once()
            },
            input:   /* same input */,
            wantErr: true,
        },
    }

    for _, tt := range tests {
        tt := tt
        t.Run(tt.name, func(t *testing.T) {
            t.Parallel()

            f := &fields{
                repo: mocks.NewIProductRepository(t),
            }
            tt.setup(f)

            svc := product.NewProductService(f.repo)
            got, err := svc.Create(context.Background(), tt.input)

            if tt.wantErr {
                require.Error(t, err)
                return
            }
            require.NoError(t, err)
            require.Equal(t, tt.want, got)
        })
    }
}
```

**Reglas adicionales para tests de service:**
- El ciclo de vida del span (`tracer.GetTracer().Start` / `defer span.End()`) lo cubre el tracer real; no requiere assertion.
- Las llamadas de log (`dbg.GetLogger().Errorw(...)`) se ejecutan contra el logger real; no requieren assertion salvo que el test sea específicamente sobre la salida de log.
- Si el service llama a varios ports, agrega un caso de fallo por cada port.

---

## H2 — Repository adapter (`internal/infrastructure/adapters/repository/*`)

Los repository adapters hablan directo con MongoDB/Redis. Tienen dos estrategias de test válidas:

**Opción A — Test de integración (preferida cuando hay una DB real disponible):**
- Levanta una instancia real de MongoDB (local o con `testcontainers-go`).
- Prueba las queries reales, el comportamiento de los índices y las condiciones de error.
- Márcalos con `t.Skip("integration")` o con un build tag para que CI pueda aislarlos:

```go
//go:build integration

package mongo_test
```

**Opción B — Test unitario con mock del driver (cuando no hay infraestructura de integración):**
- Mockea las interfaces `mongo.Collection` / `mongo.Client` si el proyecto las tiene, o envuélvelas detrás de una interfaz delgada y mockea esa.
- Es frágil: evítala salvo que el proyecto ya tenga abstracciones del driver.

**Incluye siempre en los tests de repository:**
- Tracing: verifica que `ctx` se propaga (usa `mock.MatchedBy` sobre el contexto si hace falta).
- Wrapping de errores: asegura que los errores de DB se propagan (no se tragan).
- Correctitud de `defer span.End()`: el span debe cerrarse también en los caminos de error; verifícalo revisando que tanto el camino de error como el de éxito llegan a la llamada diferida.

**Si el usuario pide solo tests unitarios** y no existe una abstracción de mongo, infórmale:
> "Este repository adapter llega directo a MongoDB. Puedo generar un esqueleto de test de integración (requiere una instancia real de Mongo) o un test unitario que mockea `*mongo.Collection`; ¿cuál prefieres?"

---

## H3 — REST handler (`internal/infrastructure/driver/rest/*`)

Usa el helper de test integrado de Fiber. La dependencia de service es una interfaz de port: mockéala.

**Patrón:**

```go
package rest_test

import (
    "bytes"
    "encoding/json"
    "net/http"
    "net/http/httptest"
    "testing"

    "github.com/gofiber/fiber/v2"
    "github.com/stretchr/testify/require"
    "github.com/stretchr/testify/mock"

    "github.com/<org>/<repo>/internal/infrastructure/driver/rest"
    "github.com/<org>/<repo>/internal/infrastructure/driver/rest/mocks"
)

func TestProductHandler_Create(t *testing.T) {
    t.Parallel()

    type fields struct {
        svc *mocks.IProductService
    }

    tests := []struct {
        name       string
        setup      func(f *fields)
        body       any
        wantStatus int
    }{
        {
            name: "201 success",
            setup: func(f *fields) {
                f.svc.On("Create", mock.Anything, mock.AnythingOfType("entities.Product")).
                    Return(createdProduct, nil).Once()
            },
            body:       validRequestBody,
            wantStatus: http.StatusCreated,
        },
        {
            name: "400 invalid body",
            setup: func(f *fields) {
                // service not called — body parsing fails first
            },
            body:       "not-json",
            wantStatus: http.StatusBadRequest,
        },
        {
            name: "500 service error",
            setup: func(f *fields) {
                f.svc.On("Create", mock.Anything, mock.AnythingOfType("entities.Product")).
                    Return(nil, errors.New("internal")).Once()
            },
            body:       validRequestBody,
            wantStatus: http.StatusInternalServerError,
        },
    }

    for _, tt := range tests {
        tt := tt
        t.Run(tt.name, func(t *testing.T) {
            t.Parallel()

            f := &fields{
                svc: mocks.NewIProductService(t),
            }
            tt.setup(f)

            app := fiber.New()
            handler := rest.NewProductHandler(f.svc)
            app.Post("/products", handler.Create)

            bodyBytes, _ := json.Marshal(tt.body)
            req := httptest.NewRequest(http.MethodPost, "/products", bytes.NewReader(bodyBytes))
            req.Header.Set("Content-Type", "application/json")

            resp, err := app.Test(req, -1)
            require.NoError(t, err)
            require.Equal(t, tt.wantStatus, resp.StatusCode)
        })
    }
}
```

**Reglas para tests de handler:**
- Usa `app.Test(req, -1)`: el `-1` desactiva el timeout por defecto.
- Una función de test por cada método del handler.
- Cubre: status code de éxito, body malformado (400), error del service (500), campos requeridos faltantes.
- Verifica `resp.StatusCode` con `require.Equal`. Decodifica y verifica el body de la respuesta solo cuando su forma importa para el contrato.
- NO levantes un servidor real; usa `fiber.New()` + `app.Test()` inline.

---

## H4 — Convención de ubicación de mocks en hexagonal

Al generar comandos de mockery o imports de mocks, sigue esta convención (verifícala primero contra el proyecto):

```
internal/implementation/<name>/mocks/       ← mocks for ports used by the service
internal/infrastructure/driver/rest/mocks/  ← mocks for service interfaces used by handlers
```

Si el proyecto usa un único directorio `mocks/` en la raíz, usa ese; confírmalo siempre buscando archivos que coincidan con `mocks/**/*.go`.
