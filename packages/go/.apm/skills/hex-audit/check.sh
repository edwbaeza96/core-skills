#!/usr/bin/env bash
# hex-audit — architecture compliance checks for go-hex-template.
# Usage: bash .agents/skills/hex-audit/check.sh   (from anywhere inside the repo)
# Exit code: 0 = no FAILs, 1 = at least one FAIL.
set -u

cd "$(git rev-parse --show-toplevel 2>/dev/null || pwd)" || exit 1

FAIL=0
WARN=0

fail() {
  printf 'FAIL  %s\n' "$1"
  [ -n "${2:-}" ] && printf '%s\n' "$2" | sed 's/^/      /'
  FAIL=$((FAIL + 1))
}
warn() {
  printf 'WARN  %s\n' "$1"
  [ -n "${2:-}" ] && printf '%s\n' "$2" | sed 's/^/      /'
  WARN=$((WARN + 1))
}
ok() { printf 'ok    %s\n' "$1"; }

g() { grep -rn --include='*.go' "$@" 2>/dev/null; }

echo "== hex-audit =="

# --- 1. Domain purity -------------------------------------------------------
hits=$(g -E '"service/internal/(application|infrastructure|shared)' internal/domain)
[ -n "$hits" ] && fail "domain imports other layers" "$hits" || ok "domain: no inward layer imports"

hits=$(g -E '"(github\.com/|golang\.org/x/|google\.golang\.org/)' internal/domain)
[ -n "$hits" ] && fail "domain imports external libraries" "$hits" || ok "domain: no external libraries"

hits=$(g '"go.mongodb.org' internal/domain | grep -v 'bson/primitive"')
[ -n "$hits" ] && fail "domain imports mongo-driver beyond bson/primitive" "$hits" || ok "domain: only bson/primitive sanctioned"

# --- 2. Codec exclusivity ---------------------------------------------------
hits=$(g -E '"encoding/json"|"github.com/bytedance/sonic"' internal cmd | grep -v 'internal/shared/codec/')
[ -n "$hits" ] && fail "encoding/json or sonic imported outside shared/codec" "$hits" || ok "codec: single serialization point"

# --- 3. Framework/driver containment ---------------------------------------
hits=$(g '"github.com/gofiber' internal | grep -v 'internal/infrastructure/driving/http/')
[ -n "$hits" ] && fail "fiber imported outside driving/http" "$hits" || ok "fiber: contained in driving/http"

hits=$(g '"github.com/gofiber' cmd)
[ -n "$hits" ] && warn "fiber imported in cmd/ (health route closure — consider moving it into httpdrv)" "$hits"

hits=$(g '"go.mongodb.org/mongo-driver' internal | grep -v 'bson/primitive"' | grep -v 'internal/infrastructure/driven/')
[ -n "$hits" ] && fail "mongo driver types outside infrastructure/driven" "$hits" || ok "mongo driver: contained in driven"

# --- 4. Layer direction -----------------------------------------------------
hits=$(g '"service/internal/domain/ports"' internal/infrastructure/driving)
[ -n "$hits" ] && fail "driving imports domain/ports (handlers take concrete app services)" "$hits" || ok "driving: no port imports"

hits=$(g '"service/internal/infrastructure/driving' internal/application)
[ -n "$hits" ] && fail "application imports driving" "$hits" || ok "application: no driving imports"

hits=$(g '"service/internal/infrastructure/driven' internal/application)
[ -n "$hits" ] && warn "application imports driven — sanctioned ONLY for concrete HTTP clients / cache adapters; verify each hit" "$hits"

# --- 5. Centralized error path ----------------------------------------------
hits=$(g 'SendError(' internal/infrastructure/driving/http | grep -vE '(response|server)\.go')
[ -n "$hits" ] && fail "handler calls SendError directly (must 'return err')" "$hits" || ok "handlers: centralized error path"

# --- 6. No panic (known sanctioned debt: shared/envs startup) ----------------
hits=$(g 'panic(' internal cmd | grep -v '_test.go' | grep -v 'internal/shared/envs/')
[ -n "$hits" ] && fail "panic() found in production path" "$hits" || ok "no panic() outside sanctioned startup"

# --- 7. Entity serialization tags --------------------------------------------
hits=$(g 'bson:"' internal/domain/entities | grep -v 'msgpack:"')
[ -n "$hits" ] && fail "entity field missing msgpack tag (triple tag required)" "$hits" || ok "entities: msgpack tags present"

hits=$(g 'json:"' internal/domain/entities | grep -v 'bson:"')
[ -n "$hits" ] && fail "entity field missing bson tag (triple tag required)" "$hits" || ok "entities: bson tags present"

hits=$(g -E '(json|bson|msgpack):"[^"]*[A-Z]' internal)
[ -n "$hits" ] && fail "camelCase in serialization tag (snake_case required)" "$hits" || ok "tags: snake_case everywhere"

# --- 8. Attribute initialisms as words (Id, Sku, Url) ------------------------
hits=$(g -E '^[[:space:]]+[A-Za-z_]*(ID|SKU|URL)[[:space:]]' internal | grep -E '(json|bson|msgpack):"')
[ -n "$hits" ] && fail "struct attribute uses initialism caps (use Id/Sku/Url style)" "$hits" || ok "attributes: initialisms as words"

# --- 9. bson.M inline keys snake_case (single-line heuristic) ----------------
hits=$(g -E 'bson\.M\{[^}]*"[^"]*[A-Z][^"]*"' internal)
[ -n "$hits" ] && fail "bson.M query key contains uppercase (snake_case fields only)" "$hits" || ok "bson.M: snake_case keys"

# --- 10. Every Kind mapped in HTTPStatus -------------------------------------
EC=internal/domain/errcodes/errcodes.go
if [ -f "$EC" ]; then
  body=$(awk '/^func HTTPStatus/,/^}/' "$EC")
  miss=0
  for k in $(grep -oE 'Kind[A-Za-z]+' "$EC" | sort -u); do
    case "$k" in Kind | KindInternal) continue ;; esac
    if ! printf '%s' "$body" | grep -q "$k"; then
      fail "errcodes: $k not mapped in HTTPStatus() — will fall back to 500" ""
      miss=1
    fi
  done
  [ "$miss" -eq 0 ] && ok "errcodes: all Kinds mapped in HTTPStatus()"
else
  warn "errcodes.go not found at $EC" ""
fi

# --- 11. Error hygiene heuristics ---------------------------------------------
hits=$(g 'errcodes\.New(errcodes\.KindInternal' internal | grep -v '_test.go')
[ -n "$hits" ] && warn "errcodes.New with KindInternal — internal failures almost always have a cause; use Wrap(err, ...).Internal(...)" "$hits" || ok "errcodes: no New(KindInternal) heuristic hits"

# --- 12. Build, vet, tests ----------------------------------------------------
if out=$(go build ./... 2>&1); then ok "go build ./..."; else fail "go build ./..." "$out"; fi
if out=$(go vet ./... 2>&1); then ok "go vet ./..."; else fail "go vet ./..." "$out"; fi

tcount=$(find internal -name '*_test.go' 2>/dev/null | wc -l | tr -d ' ')
if [ "$tcount" = "0" ]; then
  warn "no _test.go files found (AGENTS.md marks application-service unit tests as Required)" ""
else
  ok "tests present ($tcount files)"
fi

# --- Summary ------------------------------------------------------------------
echo
echo "== summary: $FAIL fail, $WARN warn =="
[ "$FAIL" -eq 0 ]
