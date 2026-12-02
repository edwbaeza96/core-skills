---
name: go-gen-tests
description: Generate table-driven Go tests with mockery mocks and testify. Supports standard Go packages and Hexagonal Architecture (Ports & Adapters) projects. Use when the user asks to generate, create, or add unit tests for a Go file.
---

# Go Test Generator

Generate comprehensive unit tests for the Go file specified in $ARGUMENTS (or the currently open/discussed file if no argument is given).

---

## Step 0 — Detect architecture

Before writing any test, determine the project's architecture by running:

```
Glob: internal/domain/ports/**/*.go
Glob: internal/implementation/**/*.go
Glob: internal/infrastructure/adapters/**/*.go
```

**If those paths exist → Hexagonal Architecture is in use.** Follow the Hexagonal Architecture sections at the bottom of this skill in addition to the general steps.

**If not → Standard mode.** Follow only the general steps.

---

## Step 1 — Read the target file

Read the file and extract:
- Package name and file path (determines which hexagonal layer it belongs to)
- Struct name(s) and their fields
- Constructor function(s) (e.g. `New*`)
- All exported methods with their signatures
- Imported dependencies (interfaces vs concrete types)

---

## Step 2 — Discover interfaces dynamically

For each dependency injected via the constructor:
1. Check if it is an interface (look for `interface{` in its declaration) or a concrete type.
2. Search the project for the interface definition: `Grep` for the type name across `**/*.go`.
3. In hexagonal projects, interfaces (ports) live under `internal/domain/ports/` — verify this but do not hardcode it.

---

## Step 3 — Find existing mocks

Search the project for pre-generated mocks:
- `Glob` for `mocks/**/*.go`, `mock_*/**/*.go`, `**/mock_*.go`
- `Grep` for `//go:generate mockery` in source files to understand which mocks exist

If mocks exist, use them directly. If not, note which interfaces need mocking and instruct the user to run `mockery` before the tests will compile.

---

## Step 4 — Read existing tests for conventions

If `*_test.go` files exist in the same package:
- Read one representative file
- Replicate: import aliases, helper function names, error message style, struct field ordering in test cases

If no existing tests exist, use the canonical pattern below.

---

## Step 5 — Generate the test file

**File name:** `<source_file>_test.go` in the same directory.

**Canonical table-driven pattern:**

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

**Universal rules:**
- Use `require` (not `assert`) — fail fast on first error.
- Use `mock.Anything` for `context.Context` arguments.
- Call `.Once()` on every mock expectation.
- Capture the loop variable with `tt := tt` before the subtest closure.
- Call `t.Parallel()` in both the top-level test and each subtest.
- Use `mocks.NewXxx(t)` constructor (mockery v2) — auto-asserts expectations on cleanup.
- For dependencies without an interface (value objects, plain configs): pass zero values or real instances; do not mock them.

---

## Step 6 — Test scenarios to cover

For each exported method generate at minimum:
1. **Happy path** — all dependencies succeed, returns expected value.
2. **Each dependency failure** — one case per injected dependency that can return an error.
3. **Edge cases** — empty inputs, nil pointers where applicable, boundary values.
4. **Logic branches** — each `if`/`switch` branch that changes behavior or return value.

---

## Step 7 — Verify compilation

After writing the file, run:

```bash
go vet ./...
```

If `go vet` reports errors, fix them before finishing.

**Graceful degradation:** If you cannot execute shell commands, write the test file and instruct the user:
> "Run `go vet ./...` to verify the file compiles. If mockery mocks are missing, run `go generate ./...` or the specific `mockery` command from the `//go:generate` directive."

---

## Hexagonal Architecture Mode

Apply this section **only when Step 0 confirms Hexagonal Architecture**. Identify which layer the target file belongs to by its path, then follow the corresponding sub-section.

### Layer identification

| Path pattern | Layer | What to test |
|---|---|---|
| `internal/implementation/*` | **Service** | Business logic, orchestration of ports |
| `internal/infrastructure/adapters/repository/*` | **Repository adapter** | Data access (integration or unit with driver mock) |
| `internal/infrastructure/driver/rest/*` | **REST handler** | HTTP routing, request parsing, status codes |
| `internal/infrastructure/driver/grpc/*` | **gRPC handler** | RPC routing, proto marshalling, status codes |
| `internal/domain/entities/*` | **Entity** | Rarely needs tests; only if it has methods with logic |

---

### H1 — Service layer (`internal/implementation/*`)

**Dependencies** are port interfaces from `internal/domain/ports/`. Mock every port.

**Global infrastructure — do NOT mock:**
- `tracer.GetTracer()` — OpenTelemetry global tracer. It is a no-op in tests by default. Do not inject or mock it.
- `dbg.GetLogger()` — Zap global logger. It is safe to call in tests. Do not inject or mock it.

**Pattern for a service test:**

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

**Additional rules for service tests:**
- Span lifecycle (`tracer.GetTracer().Start` / `defer span.End()`) is covered by the real tracer — no assertion needed.
- Log calls (`dbg.GetLogger().Errorw(...)`) execute against the real logger — no assertion needed unless the test is specifically about log output.
- If the service calls multiple ports, add one failure case per port.

---

### H2 — Repository adapter (`internal/infrastructure/adapters/repository/*`)

Repository adapters talk directly to MongoDB/Redis. They have two valid testing strategies:

**Option A — Integration test (preferred when a real DB is available):**
- Spin up a real MongoDB instance (local or `testcontainers-go`).
- Test actual queries, index behavior, and error conditions.
- Mark with `t.Skip("integration")` or a build tag so CI can isolate them:

```go
//go:build integration

package mongo_test
```

**Option B — Unit test with driver mock (when integration infra is not available):**
- Mock the `mongo.Collection` / `mongo.Client` interfaces if the project has them, or wrap them behind a thin interface and mock that.
- This is fragile — avoid unless the project already has driver abstractions.

**Always include in repository tests:**
- Tracing: verify `ctx` is passed through (use `mock.MatchedBy` on context if needed).
- Error wrapping: ensure DB errors are propagated (not swallowed).
- `defer span.End()` correctness: the span must end even on error paths — verify by inspecting if both error and success paths reach the deferred call.

**If the user asks only for unit tests** and no mongo abstraction exists, inform them:
> "This repository adapter hits MongoDB directly. I can generate an integration test skeleton (requires a real Mongo instance) or a unit test that mocks `*mongo.Collection` — which do you prefer?"

---

### H3 — REST handler (`internal/infrastructure/driver/rest/*`)

Use Fiber's built-in test helper. The service dependency is a port interface — mock it.

**Pattern:**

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

**Rules for handler tests:**
- Use `app.Test(req, -1)` — the `-1` disables the default timeout.
- One test function per handler method.
- Cover: success status code, malformed body (400), service error (500), missing required fields.
- Assert `resp.StatusCode` with `require.Equal`. Decode and assert the response body only when the response shape matters for the contract.
- Do NOT start a real server; use `fiber.New()` + `app.Test()` inline.

---

### H4 — Hexagonal mocks location convention

When generating mockery commands or mock imports, follow this convention (verify against the project first):

```
internal/implementation/<name>/mocks/       ← mocks for ports used by the service
internal/infrastructure/driver/rest/mocks/  ← mocks for service interfaces used by handlers
```

If the project uses a single top-level `mocks/` directory, use that instead — always confirm with `Glob mocks/**/*.go`.
