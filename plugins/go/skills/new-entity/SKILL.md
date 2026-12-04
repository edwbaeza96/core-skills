---
name: new-entity
description: Crea el slice vertical completo de una entidad de dominio nueva (entidad, port de salida, adapter Mongo, application service, HTTP handler, test unitario y wiring en main.go). Solo aplica a repos Go con el layout hexagonal de template-ddh-go (internal/domain, internal/application, internal/infrastructure, cmd/service/main.go). Úsala al agregar una entidad, recurso, modelo o colección nueva.
---

# Nueva entidad (slice vertical completo)

Aplica solo a repos con el layout hexagonal de template-ddh-go.

Archivos de referencia a consultar antes de codificar:

- `internal/domain/entities/order.go`: entidad, triple tag (`json` + `bson` + `msgpack`).
- `internal/domain/ports/order.go`: port de salida.
- `internal/infrastructure/driven/adapters/order/mongo.go`: adapter Mongo con verificación de interfaz en tiempo de compilación.
- `internal/application/order.go`: application service.
- `internal/infrastructure/driving/http/product_handler.go`: handler Fiber y registro de rutas.
- `cmd/service/main.go`: wiring e inyección de dependencias ordenada.

## Archivos a crear (en este orden)

Para una entidad `{Entity}` / `snake_case` `{entity}` / plural `{entities}`:

1. **`internal/domain/entities/{entity}.go`**
   - Identificador `Id primitive.ObjectID` con tags `json:"id" bson:"_id,omitempty" msgpack:"id"`.
   - **TODOS** los campos llevan triple tag con nombres idénticos en `snake_case`.
   - Inicialismos como palabras en los atributos: `Id`, `Sku`, `Url`, `CustomerId`.
   - `primitive.ObjectID` es la **ÚNICA** dependencia externa permitida en `domain/`.
2. **`internal/domain/ports/{entity}.go`**
   - Interfaz `{Entity}Port`, solo métodos de salida (`Save`, `FindByID`, etc.), con `ctx context.Context` como primer parámetro.
3. **`internal/infrastructure/driven/adapters/{entity}/mongo.go`**
   - Struct `{Entity}Adapter`, nombre de colección en `snake_case` plural (`"{entities}"`).
   - Verificación de interfaz: `var _ ports.{Entity}Port = (*{Entity}Adapter)(nil)`.
   - Span de OpenTelemetry y logger en todo método público.
   - Id inválido o documento no encontrado → `errcodes.ErrNotFound`.
4. **`internal/application/{entity}.go`**
   - Struct `{Entity}Service` que recibe `ports.{Entity}Port` en el constructor y retorna el tipo concreto `*{Entity}Service`.
   - Nombres de métodos directos, sin redundancia (`Create`, `GetByID` en lugar de `Create{Entity}`).
   - Envolver los centinelas con Kinds de dominio: `errcodes.Wrap(errcodes.ErrNotFound, errcodes.Kind{Entity}NotFound, "...")`.
5. **`internal/infrastructure/driving/http/{entity}_handler.go` (y DTOs en `*_dtos.go`)**
   - DTOs de entrada (`*Input`) y salida (`*Output`) confinados exclusivamente a esta capa externa.
   - Handler con métodos `Create`, `GetByID`, etc., que siguen el flujo de 5 pasos (parsear DTO → validación sintáctica → llamada al service con tipos limpios/de dominio → mapeo a la salida → `SendSuccess`).
   - Ante error: `return err`; **NUNCA** llamar a `SendError` a mano.
   - Éxito: `SendSuccess(fctx, status, result)`.
   - Rutas en `kebab-case` plural registradas en `RegisterRoutes(group fiber.Router)`.
6. **`internal/application/{entity}_test.go`**
   - Tests unitarios con mocks, siguiendo la skill `app-tests`.
7. **Kinds de error nuevos:**
   - Declararlos en `errcodes.go` y mapearlos en `HTTPStatus()` siguiendo la skill `error-flow`.

## Archivos a modificar

8. **`internal/infrastructure/driving/http/routes.go`**
   - Agregar el campo `{Entity}Handler *{Entity}Handler` al struct `RouterConfig`.
   - Invocar `cfg.{Entity}Handler.RegisterRoutes(v1)` dentro de `RegisterRoutes()`.
9. **`cmd/service/main.go`**
   - Wiring en las secciones correspondientes:
     - Sección adapters: `{entity}Adapter := {entity}.New{Entity}Adapter(db)`
     - Sección services: `{entity}Srv := application.New{Entity}Service({entity}Adapter)`
     - Sección handlers: `{entity}Handler := http.New{Entity}Handler({entity}Srv)`
     - Sección router: pasar `{Entity}Handler: {entity}Handler` en `http.RouterConfig{...}`.
10. **`PROJECT.md`**
    - Documentar la entidad nueva en la tabla de entidades y detallar sus use cases.

## Verificación

```bash
go build ./... && go vet ./... && go test ./...
bash <skill_dir>/../hex-audit/check.sh
```

El segundo comando es el script de la skill `hex-audit`: `<skill_dir>` es la carpeta de esta skill y `../hex-audit/check.sh` es relativa a ella (las dos skills se instalan juntas). Córrelo desde dentro del repo auditado. Si `hex-audit` no está instalada, omite ese comando y repórtalo.
