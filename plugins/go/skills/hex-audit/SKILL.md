---
name: hex-audit
description: Audita el cumplimiento de las reglas de arquitectura hexagonal (dirección de dependencias, exclusividad de codec, triple tag, mapeo de Kind de error y nomenclatura) con un script más un checklist manual. Solo aplica a repos Go con el layout hexagonal de template-ddh-go (módulo `service`, internal/domain, internal/application, internal/infrastructure/driven y driving). Úsala antes de commitear, tras generar código o al revisar cumplimiento arquitectónico.
---

# Auditoría de arquitectura hexagonal

Aplica solo a repos con el layout hexagonal de template-ddh-go: el script busca imports `service/internal/...` y rutas fijas de ese layout; en otro repo sus resultados no significan nada.

La auditoría tiene dos partes: un script automatizado para reglas sintácticas y un checklist manual para lo que un grep no puede inferir.

## 1. Ejecutar el script automatizado

Desde cualquier carpeta dentro del repo auditado (el script hace `cd` a `git rev-parse --show-toplevel`):

```bash
bash "${CLAUDE_PLUGIN_ROOT}/skills/hex-audit/check.sh"
```

`${CLAUDE_PLUGIN_ROOT}` lo sustituye Claude Code por la ruta del plugin instalado al cargar esta skill. El comentario `Usage:` dentro de `check.sh` todavía menciona `.agents/skills/hex-audit/check.sh` (la ruta original en template-ddh-go); el script es idéntico al original y funciona igual desde cualquiera de las dos ubicaciones.

- **`FAIL`:** violación de reglas arquitectónicas; se corrige antes de dar la tarea por terminada.
- **`WARN`:** advertencia que requiere justificación (por ejemplo, imports en `application` hacia clientes concretos de `driven`).
- Exit code: `0` sin FAILs, `1` con al menos un FAIL.

### Reglas que verifica el script

1. **Pureza de dominio:** cero dependencias externas fuera de `bson/primitive`.
2. **Exclusividad de codec:** `encoding/json` y `sonic` confinados a `internal/shared/codec`.
3. **Contención de frameworks:** tipos de Fiber confinados a `driving/http/` y tipos del driver de Mongo a `driven/`.
4. **Dirección de capas:** los handlers no importan ports de dominio; application no importa driving.
5. **Manejo centralizado:** los handlers no invocan `SendError` a mano; hacen `return err`.
6. **Sin `panic()`:** cero llamadas a `panic()` fuera de la inicialización de configuración en el arranque.
7. **Triple tag:** todas las entidades tienen tags `json`, `bson` y `msgpack` con nombres idénticos en `snake_case`.
8. **Nomenclatura:** inicialismos escritos como palabras (`Id`, `Sku`, `Url`, `CustomerId`).
9. **Mapeo de errores:** todos los `Kind` están mapeados en `HTTPStatus()`.
10. **Compilación e integridad:** `go build ./...` y `go vet ./...` pasan.

## 2. Checklist manual

- **Nombres:** archivos/carpetas en `snake_case` singular; colecciones en `snake_case` plural; rutas en `kebab-case` plural.
- **Orden del wiring en `main.go`:** Config/Log → conexiones DB → domain services → adapters/clientes → application services → handlers → graceful shutdown.
- **Trazabilidad:** todo método público de application o driven abre un span de OpenTelemetry (`tracer.GetTracer().Start(ctx, tracer.GenSpanName()); defer span.End()`).
- **Handlers delgados:** cero lógica de negocio, mutación de entidades o llamadas a repositories en los handlers.
- **Errores:** se preserva la cadena de causas con `errcodes.Wrap`; el detalle privado queda confinado a `.Internal()` y `.With()`.
- **Cero logs duplicados:** enriquecer el error en las capas internas para que el handler central emita la línea final.
