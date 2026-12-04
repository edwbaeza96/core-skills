---
name: new-cache
description: Agrega un cache adapter de Redis (patrón cache-aside) para una entidad. Solo aplica a repos Go con el layout hexagonal de template-ddh-go (internal/infrastructure/driven/adapters, internal/application). Úsala al pedir cache para una entidad, optimizar lecturas o agregar Redis.
---

# Cache adapter de Redis (patrón cache-aside)

Aplica solo a repos con el layout hexagonal de template-ddh-go.

Archivos ejemplares: `internal/infrastructure/driven/adapters/order/redis.go` (adapter) y su integración en `internal/application/order.go` (`GetByID` para la lectura cache-aside, `Create` para la escritura).

## Reglas de implementación

- **Tipo concreto:** struct `{Entity}CacheAdapter` en `internal/infrastructure/driven/adapters/{entity}/redis.go`. Sin interfaces de port.
- **Inyección:** el constructor recibe `*redis.Client`; los TTL se configuran internamente.
- **Serialización exclusiva:** usar `internal/shared/codec`; nunca importar `encoding/json` ni `sonic` directamente.
- **Cache miss:** un miss retorna `(nil, nil)` y no se considera error (verificar `redis.Nil`).
- **Nomenclatura de llaves:** generar las llaves con prefijos claros mediante un helper `CacheKey(id string)`.
- **Trazabilidad y logs:** iniciar un span de OpenTelemetry y obtener el logger en cada método público.

## Patrón cache-aside en el application service

```go
cached, err := s.cache.Get(ctx, id)
if err != nil {
    logger.GetLogger(ctx).Warnw("cache read failed", "id", id, "error", err) // Degrade gracefully, do not fail the request
}
if cached != nil {
    return cached, nil
}

entity, err := s.port.FindByID(ctx, id) // MongoDB is the source of truth
if err != nil {
    return nil, err // Wrap with a Kind as appropriate
}

if err := s.cache.Set(ctx, entity); err != nil {
    logger.GetLogger(ctx).Warnw("cache write failed", "id", id, "error", err)
}

return entity, nil
```

_Invariante:_ las fallas temporales de Redis nunca deben abortar el request del usuario si la base de datos principal está disponible.

## Pasos

1. Crear `internal/infrastructure/driven/adapters/{entity}/redis.go` implementando `CacheKey`, `Get`, `Set` y `Delete`.
2. Inyectar el puntero concreto `*{entity}.{Entity}CacheAdapter` en el constructor del application service.
3. Hacer el wiring en `cmd/service/main.go`, en la sección de driven adapters.
4. Mantener la coherencia de datos en las escrituras (`Set` tras un `Save` exitoso; `Delete` en modificaciones o cancelaciones).

Verificar con:

```bash
go build ./... && go vet ./...
```
