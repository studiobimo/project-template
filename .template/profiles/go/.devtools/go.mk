# Managed by studiobimo/project-template (profile go); change it there. Include it from
# Makefile, after base.mk, and add the project's own targets (and their .PHONY) there.
# CI runs these checks in ci-go, so they are in check, for a developer, and not in ci.

GO := cd $(ROOT) && $(MISE_EXEC) go
GOLANGCI_LINT := cd $(ROOT) && $(MISE_EXEC) golangci-lint

.PHONY: build test vet golint go-tidy

check: test vet golint build
lock: go-tidy

build: ## Compile every package into bin/
	$(GO) build -o bin/ ./...

test: ## Unit tests, with the race detector as in CI
	$(GO) test -race ./...

vet: ## go vet
	$(GO) vet ./...

golint: ## golangci-lint
	$(GOLANGCI_LINT) run ./...

go-tidy:
	$(GO) mod tidy
