# The go profile: what a Go module keeps in step. Opt in with `go` in the project's
# .template-profiles. Same syntax as .template/manifest, but every path is read from
# .template/profiles/go/ rather than from the template's root.
#
# Per project, and not listed: go.mod, go.sum, the code, .golangci.yml, and any target specific
# to the project, which goes in .devtools/Makefile below `include go.mk`.
#
# The Makefile targets are go.mk's: build, test, vet, golint, and `go mod tidy` in lock; each
# but lock is part of check and ci, with a check that .golangci-lint-version, which ci-go reads,
# is the version mise.toml pins: bump both together. go.mod names the Go version ci-go uses, so
# keep it at the `go` mise.toml pins. The hooks are in .devtools/lefthook-go.yml.
#
# Adding the profile to a project: `include go.mk` from .devtools/Makefile, after base.mk. If
# the project already has the lines the blocks below go in, wrap them in the markers first;
# without them sync appends a second copy of each block.

file  .devtools/go.mk
file  .golangci-lint-version
file  .github/workflows/ci.yml

block mise.toml       go
file  .devtools/lefthook-go.yml
block lefthook.yml    go
block .gitignore      go
block .editorconfig   go
block AGENTS.md       go
