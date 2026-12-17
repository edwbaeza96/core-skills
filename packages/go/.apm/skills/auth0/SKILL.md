---
name: auth0
description: Protege endpoints y rutas HTTP con autenticación Auth0 (JWKS) y control de permisos (scopes/claims). Solo aplica a repos Go con el layout hexagonal de template-ddh-go (driven vendors, driving/http/middleware). Úsala al requerir autenticación JWT, validar firmas RSA, autorizar por roles/permisos o asegurar rutas.
---

# Autenticación y autorización con Auth0 (JWKS)

Aplica solo a repos con el layout hexagonal de template-ddh-go. Ese template incluye soporte modular y standalone para autenticar requests HTTP con tokens JWT emitidos por Auth0, validando firmas RSA contra endpoints JWKS y autorizando por permisos (`permissions`, `https://oauth.99minutos.com/permissions` o `scope`).

## Estructura de componentes

| Capa | Archivo | Responsabilidad |
| :--- | :--- | :--- |
| **Driven vendor** | `internal/infrastructure/driven/vendors/auth0/jwks.go` | Gestor JWKS concurrente con cache en memoria y `Keyfunc` para `golang-jwt`. |
| **Driving middleware** | `internal/infrastructure/driving/http/middleware/auth0.go` | Middlewares `ValidateAuth0`, `RequirePermissions`, `RequireAnyPermission` y helpers de contexto. |
| **Configuración** | `internal/shared/envs/envs.go` | Variables `AUTH0_JWKS_URL` y `AUTH0_ALLOWED_CLIENT_IDS`. |
| **Errores** | `internal/domain/errcodes/errcodes.go` | `KindUnauthorized` (401) y `KindForbidden` (403). |

---

## 1. Variables de entorno

| Variable | Default | Descripción |
| :--- | :--- | :--- |
| `AUTH0_JWKS_URL` | `https://99minutos.us.auth0.com/.well-known/jwks.json` | URL del endpoint público JWKS de Auth0. |
| `AUTH0_ALLOWED_CLIENT_IDS` | `""` (vacío = permite todos los emitidos por el JWKS) | Lista separada por comas de Client IDs autorizados. |

---

## 2. Inicialización en `main.go`

Para usar Auth0 en el servicio:

```go
import (
    auth0dvn "service/internal/infrastructure/driven/vendors/auth0"
)

func main() {
    // ...
    // Initialize the JWKS key manager (reads AUTH0_JWKS_URL from envs automatically)
    auth0JWKSManager := auth0dvn.NewJWKSManager("")

    // Inject it into the driving handler that must protect routes
    orderHandler := httpdrv.NewOrderHandler(orderSvc, auth0JWKSManager)
    // ...
}
```

---

## 3. Protección de rutas en handlers driving

### A. Proteger un grupo completo de rutas

```go
package http

import (
    "service/internal/infrastructure/driven/vendors/auth0"
    "service/internal/infrastructure/driving/http/middleware"
    "github.com/gofiber/fiber/v3"
)

type OrderHandler struct {
    service     *application.OrderService
    jwksManager *auth0.JWKSManager
}

func NewOrderHandler(service *application.OrderService, jwksManager *auth0.JWKSManager) *OrderHandler {
    return &OrderHandler{
        service:     service,
        jwksManager: jwksManager,
    }
}

func (h *OrderHandler) RegisterRoutes(router fiber.Router) {
    // Group protected by Auth0
    ordersGroup := router.Group("/orders", middleware.ValidateAuth0(h.jwksManager))

    // Routes with specific permissions
    ordersGroup.Get("/", middleware.RequirePermissions("orders:read"), h.List)
    ordersGroup.Post("/", middleware.RequirePermissions("orders:write"), h.Create)
    ordersGroup.Delete("/:id", middleware.RequireAnyPermission("orders:delete", "admin:all"), h.Delete)
}
```

### B. Proteger un endpoint específico con permisos requeridos directos

```go
// Requires authentication and the "orders:write" permission in a single call:
router.Post("/orders", middleware.ValidateAuth0(h.jwksManager, "orders:write"), h.Create)
```

---

## 4. Lectura de metadatos y claims en handlers

Dentro de cualquier handler protegido, los datos del token están disponibles en el `context.Context` mediante los helpers tipados:

```go
func (h *OrderHandler) Create(fctx fiber.Ctx) error {
    ctx := fctx.Context()

    // Helpers available in middleware:
    sub := middleware.GetAuth0Subject(ctx)             // "auth0|64f..."
    clientId := middleware.GetAuth0ClientID(ctx)       // Client ID of the calling app
    email := middleware.GetAuth0Email(ctx)             // Email if present in the token
    permissions := middleware.GetAuth0Permissions(ctx) // []string{"orders:read", ...}

    // Or the full claims struct:
    claims, ok := middleware.GetAuth0Claims(ctx)
    if ok {
        _ = claims.HasPermission("orders:admin")
    }

    // Continue with the use case, passing only clean types to the application layer...
}
```

---

## 5. Estrategia de tests unitarios

Para probar handlers o middlewares sin depender de internet ni de servidores reales de Auth0, usa un servidor `httptest.NewServer` que sirva claves RSA sintéticas:

```go
// 1. Generate an RSA key pair in memory
privKey, _ := rsa.GenerateKey(rand.Reader, 2048)
nStr := base64.RawURLEncoding.EncodeToString(privKey.N.Bytes())
eBytes := big.NewInt(int64(privKey.E)).Bytes()
eStr := base64.RawURLEncoding.EncodeToString(eBytes)

// 2. Serve a fake JWKS
server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
    w.Header().Set("Content-Type", "application/json")
    jwks := auth0.JWKS{
        Keys: []auth0.JSONWebKey{{
            Kty: "RSA", Use: "sig", Kid: "test-kid", Alg: "RS256", N: nStr, E: eStr,
        }},
    }
    b, _ := codec.Marshal(jwks)
    _, _ = w.Write(b)
}))
defer server.Close()

// 3. Create a JWKSManager pointing to the test server
jwksManager := auth0.NewJWKSManager(server.URL)
jwksManager.SetHTTPClient(server.Client())

// 4. Sign a test token
claims := middleware.Auth0Claims{
    RegisteredClaims: jwt.RegisteredClaims{
        Subject:   "user-123",
        ExpiresAt: jwt.NewNumericDate(time.Now().Add(1 * time.Hour)),
    },
    Permissions: []string{"orders:read"},
}
tok := jwt.NewWithClaims(jwt.SigningMethodRS256, claims)
tok.Header["kid"] = "test-kid"
tokenString, _ := tok.SignedString(privKey)

// 5. Send the request with Authorization: Bearer <tokenString>
req := httptest.NewRequest(http.MethodGet, "/orders", nil)
req.Header.Set("Authorization", "Bearer " + tokenString)
```
