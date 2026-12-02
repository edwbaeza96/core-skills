---
name: new-endpoint
description: Agrega un endpoint u operación nueva a una entidad existente (método de port → implementación en el adapter → método en el application service → handler y ruta HTTP). Solo aplica a repos Go con el layout hexagonal de template-ddh-go (internal/domain/ports, driven/adapters, application, driving/http). Úsala al agregar una operación, consulta o endpoint a una entidad que ya existe.
---

# Nuevo endpoint en una entidad existente

Aplica solo a repos con el layout hexagonal de template-ddh-go.

Flujo de punta a punta:
`internal/domain/ports/{entity}.go` → `internal/infrastructure/driven/adapters/{entity}/mongo.go` → `internal/application/{entity}.go` → `internal/infrastructure/driving/http/{entity}_handler.go`.

## Análisis previo de puntos de contacto

- **¿Requiere una consulta nueva en base de datos?** → pasos 1 a 4.
- **¿Reutiliza consultas de persistencia existentes?** → solo pasos 3 y 4.
- **¿Regla de negocio pura sin I/O?** → va en `domain/services/{service}.go` (cero dependencias, cero I/O) y se consume desde el application service.
- **¿Sub-flujo reutilizable con I/O entre varios use cases?** → va en `internal/application/shared/`.

## Pasos de implementación

1. **Port de salida (`internal/domain/ports/{entity}.go`):**
   - Declarar la firma del método con `ctx context.Context` como primer parámetro.
   - Solo cruzan tipos primitivos de dominio y entidades; los tipos del driver nunca cruzan.
2. **Adapter de persistencia (`internal/infrastructure/driven/adapters/{entity}/mongo.go`):**
   - Iniciar un span de OpenTelemetry y el logger con el trace ID.
   - Claves de consulta `bson.M{}` estrictamente en `snake_case` (por ejemplo `"customer_id"`).
   - Documento no encontrado → retornar el centinela `errcodes.ErrNotFound`. Otros errores → loguear y retornar.
3. **Application service (`internal/application/{entity}.go`):**
   - Iniciar un span de OpenTelemetry.
   - Envolver los centinelas con `errcodes.Wrap` y Kinds de negocio específicos.
   - Recibir parámetros primitivos, value objects o entidades puras (los DTOs viven exclusivamente en `driving/http`).
4. **HTTP handler (`internal/infrastructure/driving/http/{entity}_handler.go`):**
   - Agregar el método del handler y registrar la ruta en `RegisterRoutes` (ruta en `kebab-case` plural).
   - Mantener el handler ultra delgado: parsear la entrada → llamar al application service → retornar `SendSuccess` o `return err`.
   - Error al parsear el body → retornar `errcodes.New(errcodes.KindInvalidBody, "invalid request body")`.

Verificar con:

```bash
go build ./... && go vet ./... && go test ./...
```
