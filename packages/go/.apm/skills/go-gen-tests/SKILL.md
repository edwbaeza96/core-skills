---
name: go-gen-tests
description: Genera tests de Go table-driven con mocks de mockery y testify. Soporta paquetes Go estándar y proyectos con arquitectura hexagonal (Ports & Adapters). Úsala cuando el usuario pida generar, crear o agregar tests unitarios para un archivo Go.
---

# Generador de tests de Go

Genera tests unitarios completos para el archivo Go que indique el usuario (o el archivo abierto o en discusión si no indica ninguno).

---

## Step 0 — Detectar la arquitectura

Antes de escribir cualquier test, determina la arquitectura del proyecto buscando archivos que coincidan con estos patrones:

```
internal/domain/ports/**/*.go
internal/implementation/**/*.go
internal/infrastructure/adapters/**/*.go
```

**Si esas rutas existen → el proyecto usa arquitectura hexagonal.** Lee [references/hexagonal.md](references/hexagonal.md) (ruta relativa a la carpeta de esta skill) y aplica la sub-sección de la capa del archivo objetivo (H1–H4), además de los pasos generales de este archivo.

**Si no existen → modo estándar.** Sigue solo los pasos generales; no leas la referencia hexagonal.

---

## Step 1 — Leer el archivo objetivo

Lee el archivo y extrae:
- Nombre del paquete y ruta del archivo (determina a qué capa hexagonal pertenece)
- Nombre de los structs y sus campos
- Funciones constructoras (por ejemplo `New*`)
- Todos los métodos exportados con sus firmas
- Dependencias importadas (interfaces vs tipos concretos)

---

## Step 2 — Descubrir las interfaces dinámicamente

Para cada dependencia inyectada por el constructor:
1. Verifica si es una interfaz (busca `interface{` en su declaración) o un tipo concreto.
2. Busca la definición de la interfaz en el proyecto: busca el nombre del tipo en el contenido de `**/*.go`.
3. En proyectos hexagonales las interfaces (ports) viven en `internal/domain/ports/`; verifícalo, pero no lo des por hecho.

---

## Step 3 — Encontrar los mocks existentes

Busca mocks ya generados en el proyecto:
- Archivos que coincidan con `mocks/**/*.go`, `mock_*/**/*.go` o `**/mock_*.go`.
- El texto `//go:generate mockery` en los archivos fuente, para saber qué mocks existen.

Si los mocks existen, úsalos directamente. Si no, anota qué interfaces necesitan mock e indica al usuario que ejecute `mockery` antes de que los tests compilen.

---

## Step 4 — Leer los tests existentes para tomar las convenciones

Si hay archivos `*_test.go` en el mismo paquete:
- Lee un archivo representativo
- Replica: alias de imports, nombres de funciones helper, estilo de los mensajes de error, orden de los campos del struct en los casos de test

Si no hay tests existentes, usa el patrón canónico de abajo.

---

## Step 5 — Generar el archivo de test

**Nombre del archivo:** `<source_file>_test.go` en el mismo directorio.

**Patrón canónico table-driven:**

```go
package <package>_test  // use external test package

import (
    "context"
    "testing"

    "github.com/stretchr/testify/require"
    // import mocks and the package under test
)

func TestMyStruct_MethodName(t *testing.T) {
    t.Parallel()

    type fields struct {
        dep1 *mocks.Dep1Interface
        dep2 *mocks.Dep2Interface
    }

    tests := []struct {
        name    string
        setup   func(f *fields)
        args    /* method arguments */
        want    /* expected return values */
        wantErr bool
    }{
        {
            name: "success",
            setup: func(f *fields) {
                f.dep1.On("SomeMethod", mock.Anything, expectedArg).Return(result, nil).Once()
            },
            args:    /* happy path args */,
            want:    /* expected result */,
            wantErr: false,
        },
        {
            name: "dep1 returns error",
            setup: func(f *fields) {
                f.dep1.On("SomeMethod", mock.Anything, expectedArg).Return(nil, errors.New("db error")).Once()
            },
            args:    /* same args */,
            wantErr: true,
        },
        // one case per dependency failure, plus edge cases and logic branches
    }

    for _, tt := range tests {
        tt := tt
        t.Run(tt.name, func(t *testing.T) {
            t.Parallel()

            f := &fields{
                dep1: mocks.NewDep1Interface(t),
                dep2: mocks.NewDep2Interface(t),
            }
            tt.setup(f)

            sut := NewMyStruct(f.dep1, f.dep2)
            got, err := sut.MethodName(context.Background(), tt.args)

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

**Reglas universales:**
- Usa `require` (no `assert`): falla rápido en el primer error.
- Usa `mock.Anything` para los argumentos `context.Context`.
- Llama `.Once()` en cada expectativa de mock.
- Captura la variable del loop con `tt := tt` antes del closure del subtest.
- Llama `t.Parallel()` tanto en el test de nivel superior como en cada subtest.
- Usa el constructor `mocks.NewXxx(t)` (mockery v2): verifica las expectativas automáticamente en el cleanup.
- Para dependencias sin interfaz (value objects, configs planas): pasa valores cero o instancias reales; no las mockees.

---

## Step 6 — Escenarios de test a cubrir

Para cada método exportado genera como mínimo:
1. **Happy path** — todas las dependencias responden bien y retorna el valor esperado.
2. **Fallo de cada dependencia** — un caso por cada dependencia inyectada que pueda retornar error.
3. **Casos borde** — entradas vacías, punteros nil donde aplique, valores límite.
4. **Ramas de lógica** — cada rama de `if`/`switch` que cambie el comportamiento o el valor de retorno.

---

## Step 7 — Verificar la compilación

Después de escribir el archivo, ejecuta:

```bash
go vet ./...
```

Si `go vet` reporta errores, corrígelos antes de terminar.

**Degradación controlada:** si no puedes ejecutar comandos de shell, escribe el archivo de test e indica al usuario:
> "Ejecuta `go vet ./...` para verificar que el archivo compila. Si faltan mocks de mockery, ejecuta `go generate ./...` o el comando `mockery` específico de la directiva `//go:generate`."

---

## Recursos adicionales

- [references/hexagonal.md](references/hexagonal.md) — modo arquitectura hexagonal: identificación de capa, H1 (service), H2 (repository adapter), H3 (REST handler) y H4 (ubicación de mocks). Léelo solo cuando el Step 0 confirme arquitectura hexagonal.
