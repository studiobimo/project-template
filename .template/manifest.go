# The go profile: what a Go module keeps in step. Opt in with `go` in the project's
# .template-profiles. Same syntax as .template/manifest, but every path is read from
# .template/profiles/go/ rather than from the template's root.
#
# Per project, and not listed: go.mod, go.sum, the code, .golangci.yml, and any target specific
# to the project, which goes in .devtools/Makefile.
#
# The Makefile targets are go.mk's: build, test, vet and golint in check, and `go mod tidy` in
# lock. base.mk includes go.mk, so the Makefile needs no line for it. CI runs the same checks in
# the org's ci-go, which installs go and golangci-lint from mise.toml and mise.lock, so they have
# no other pin. The hooks are in .devtools/lefthook-go.yml.
#
# Adding the profile to a project: list it in .template-profiles and sync. If the project already
# has the lines the blocks below go in, wrap them in the markers first; without them sync appends
# a second copy of each block.

file  .devtools/go.mk
file  .github/workflows/ci.yml

block mise.toml       go
file  .devtools/lefthook-go.yml
block lefthook.yml    go
block .gitignore      go
block .editorconfig   go
block AGENTS.md       go
