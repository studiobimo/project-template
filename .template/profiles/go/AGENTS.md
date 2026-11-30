<!-- markdownlint-disable-file MD041 -- only the block is synced, into a full AGENTS.md -->
<!-- >>> template:go -->
## Go module

The `go` profile keeps this section, `.devtools/go.mk`, its hooks and `ci.yml` in step with the
template. `go` and `golangci-lint` are pinned in `mise.toml`, so the hooks, CI and a laptop run
one version of each.

- **One linter pin:** `mise.toml` and `.golangci-lint-version`, which `ci-go` reads. `make ci`
  fails when they differ, so bump both together.
- **Targets:** `build` (into `bin/`), `test`, `vet` and `golint`. `check` and `ci` run all four,
  and `lock` runs `go mod tidy`. A target of the project's own goes in `.devtools/Makefile`.
- **Hooks:** `gofmt` and `golangci-lint` on commit. The linter's rules are the project's
  `.golangci.yml`.
- **Indentation:** tabs in `*.go` and `go.mod`, as gofmt writes them.
- **CI:** `ci / validate` runs `make -C .devtools ci`, with the Go module and build caches
  restored. A `check` job runs the org's `ci-go`: tidy, format, lint, `-race` tests,
  `govulncheck` and a build.
<!-- <<< template:go -->
