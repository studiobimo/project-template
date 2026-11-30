# Managed by studiobimo/project-template (profile go); change it there. Include it from
# Makefile, after base.mk, and add the project's own targets (and their .PHONY) there.

GO := cd $(ROOT) && $(MISE_EXEC) go
GOLANGCI_LINT := cd $(ROOT) && $(MISE_EXEC) golangci-lint
GOLANGCI_LINT_PIN_FILE := $(ROOT)/.golangci-lint-version

MSG_GOLANGCI_LINT_PIN = $(GLYPH_FAIL) .golangci-lint-version is $${have}, but mise.toml pins v$(call pinned-version,golangci-lint): change them together

.PHONY: build test vet golint go-tidy golangci-lint-pin-check

check: test vet golint build golangci-lint-pin-check
ci: test vet golint build golangci-lint-pin-check
lock: go-tidy

build: ## Compile every package into bin/
	$(GO) build -o bin/ ./...

test: ## Unit tests
	$(GO) test ./...

vet: ## go vet
	$(GO) vet ./...

golint: ## golangci-lint
	$(GOLANGCI_LINT) run ./...

go-tidy:
	$(GO) mod tidy

golangci-lint-pin-check: ## Fail when .golangci-lint-version, which ci-go reads, differs from mise.toml's pin
	@have="$$(tr -d '[:space:]' < $(GOLANGCI_LINT_PIN_FILE))"; \
		[ "$${have}" = "v$(call pinned-version,golangci-lint)" ] || { echo "$(MSG_GOLANGCI_LINT_PIN)" >&2; exit 1; }
