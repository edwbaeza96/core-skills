# Deterministic gate: .github/workflows/ci.yaml runs exactly `make verify`.
# Tool versions are pinned here; `go run pkg@version` does not touch go.mod.
GOLANGCI_LINT_VERSION := v2.16.0
ACTIONLINT_VERSION    := v1.7.12
GITLEAKS_VERSION      := v8.30.1
GOVULNCHECK_VERSION   := v1.1.4

# Lint reports only issues introduced after BASE_REF and gitleaks scans only
# BASE_REF..HEAD; CI passes the PR base (or the previous head on push).
BASE_REF ?= origin/HEAD

.PHONY: verify fmt-check tidy-check build vet lint test harness vuln
verify: fmt-check tidy-check build vet lint test harness ## Full gate: the same command CI runs

fmt-check: ## gofmt of the go.mod toolchain (not the one on PATH) must report no files
	@files="$$("$$(go env GOROOT)/bin/gofmt" -l $$(git ls-files '*.go'))"; \
	if [ -n "$$files" ]; then echo "gofmt needed in:"; echo "$$files"; exit 1; fi

tidy-check: ## go.mod and go.sum must already be tidy
	go mod tidy -diff

build:
	go build ./...

vet:
	go vet ./...

lint: ## golangci-lint, only issues new since BASE_REF
	go run github.com/golangci/golangci-lint/v2/cmd/golangci-lint@$(GOLANGCI_LINT_VERSION) run --new-from-merge-base=$(BASE_REF) ./...

test: ## Race detector on, test cache off
	go test -race -count=1 ./... -coverprofile=coverage.out

harness: ## AGENTS.md standard, workflow lint and secrets in BASE_REF..HEAD
	bash scripts/check-agents-md.sh .
	go run github.com/rhysd/actionlint/cmd/actionlint@$(ACTIONLINT_VERSION)
	go run github.com/zricethezav/gitleaks/v8@$(GITLEAKS_VERSION) git --no-banner --redact --log-opts="$(BASE_REF)..HEAD" .

vuln: ## Not part of verify: the result depends on the vulnerability database, not only on the code
	go run golang.org/x/vuln/cmd/govulncheck@$(GOVULNCHECK_VERSION) ./...
