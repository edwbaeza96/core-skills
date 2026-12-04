---
name: app-tests
description: Escribe tests unitarios table-driven de application services con mocks de testify para los ports de dominio. Solo aplica a repos Go con el layout hexagonal de template-ddh-go (internal/application, internal/domain/ports). Úsala al probar use cases, agregar cobertura o crear un Mock{Entity}Port.
---

# Tests unitarios de application services

Aplica solo a repos con el layout hexagonal de template-ddh-go. Si el repo no tiene `internal/application/` ni `internal/domain/ports/`, esta skill no aplica.

Convenciones: archivo `internal/application/{entity}_test.go` junto al código fuente, paquete `application_test`, `testify/assert` y `testify/mock`, mock con nombre `Mock{Entity}Port`, contextos con `context.Background()`, casos table-driven.

## Patrón de mock

```go
type MockProductPort struct{ mock.Mock }

func (m *MockProductPort) Save(ctx context.Context, p *entities.Product) error {
    args := m.Called(ctx, p)
    return args.Error(0)
}

func (m *MockProductPort) FindByID(ctx context.Context, id string) (*entities.Product, error) {
    args := m.Called(ctx, id)
    if args.Get(0) == nil {
        return nil, args.Error(1)
    }
    return args.Get(0).(*entities.Product), args.Error(1)
}
// Implement ALL port methods to satisfy the interface.
```

### Casos a cubrir por método

1. **Éxito:** retorna la entidad limpia o nil.
2. **Error centinela mapeado a un Kind de dominio:** validar con `errors.As(err, &domainErr)` y `domainErr.Kind()`.
3. **Falla de infraestructura del port propagada:** se maneja y se preserva la causa.
4. **Verificación final:** invocar siempre `mockPort.AssertExpectations(t)`.

## Clientes HTTP y cache directos

Los application services que reciben clientes HTTP (`*payment.PaymentClient`, etc.) o cache adapters directos no usan interfaces de port (regla de inyección directa). Estrategia de test:

- **Clientes HTTP:** probar contra un servidor simulado con `httptest.NewServer`, pasando su URL al cliente.
- **Cache Redis:** probar en tests de integración con una instancia real o un mock de red, o aislar la lógica del use case.

**Prohibido:** crear interfaces ficticias para clientes HTTP o application services con el único propósito de mockearlos; viola las reglas de arquitectura del repo.

## Comandos

```bash
make test      # Run all tests without cache
make coverage  # Generate HTML coverage report
```
