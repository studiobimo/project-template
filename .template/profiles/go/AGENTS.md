<!-- markdownlint-disable-file MD041 -- only the block is synced, into a full AGENTS.md -->
<!-- >>> template:go -->
## Go module

The `go` profile keeps this section, `.devtools/go.mk`, its hooks and `ci.yml` in step with the
template. `go` and `golangci-lint` are pinned in `mise.toml` and `mise.lock` only, so the hooks,
CI and a laptop run one version of each.

- **Targets:** `build` (into `bin/`), `test` (with `-race`), `vet` and `golint`, all in `check`.
  `lock` runs `go mod tidy`. A target of the project's own goes in `.devtools/Makefile`.
- **Hooks:** `gofmt` and `golangci-lint` on commit. The linter's rules are the project's
  `.golangci.yml`.
- **Indentation:** tabs in `*.go` and `go.mod`, as gofmt writes them.
- **CI:** `ci` runs the org's baseline and validate; `go` runs the org's `ci-go`: tidy, format,
  lint, `-race` tests, `govulncheck` and a build.
<!-- <<< template:go -->
