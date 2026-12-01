# Contributing

Thanks for helping! This project follows a few strict conventions, and tooling enforces them.

## Setup

1. Install **[mise](https://mise.jdx.dev/getting-started.html)** (`brew install mise`). It
   installs every other tool, at the version `mise.toml` pins.
2. Run `make -C .devtools setup`. This installs the pinned tools and the `pre-commit`, `commit-msg`
   and `pre-push` hooks, which [lefthook](https://lefthook.dev/) runs.
3. Run `make -C .devtools check` to confirm everything passes.

`make -C .devtools help` lists all targets.

## Project layout

| Path | Purpose |
| --- | --- |
| `.devtools/` | Makefile, the shared hooks (`lefthook-base.yml`), guard and sync scripts |
| `mise.toml`, `mise.lock` | Every tool the hooks and CI run, pinned with checksums |
| `lefthook.yml` | This project's own hooks, on top of the shared ones |
| `.github/` | Workflows (thin wrappers over `studiobimo/.github`), issue and PR templates |

<!-- >>> template:workflow -->
## Workflow

### Branches: [Conventional Branch](https://conventionalbranch.org/)

`<type>/<description>`, lowercase, with single hyphens. Types: `feature`/`feat`, `bugfix`/`fix`,
`hotfix`, `release`, `chore`, plus `claude`/`codex`/`ai` for agent-authored work.
Examples: `feat/short-description`, `fix/what-was-broken`.

### Commits: [Conventional Commits 1.0.0](https://www.conventionalcommits.org/en/v1.0.0/)

`<type>(<scope>): <summary>`. Types: `feat`, `fix`, `docs`, `style`, `refactor`, `perf`,
`test`, `build`, `ci`, `chore`, `revert`. Breaking changes use `!` or a `BREAKING CHANGE:` footer.
The scopes this project uses are listed in `AGENTS.md` and enforced from `.commitlintrc.yaml`:
a scope is optional, but one that is not listed is rejected. The rest is
[commitlint's conventional config](https://github.com/conventional-changelog/commitlint/tree/master/%40commitlint/config-conventional):
a lowercase subject with no full stop, and at most 100 characters in the header and in each
body line.

PRs are **squash-merged**, so the **PR title** must also be a Conventional Commit.
It becomes the commit the project's release tooling reads.

### Issues: titled like the commit that closes them

An issue's title follows the same format: `fix: the export drops the last row`,
`feat(api): paginate the search results`, `docs: explain the release flow`. Every issue starts
from a form (bug report, feature request or task), and each form starts the title with its type.
The `issue-title` workflow lints the finished title with the same commitlint rules; while it
fails, the issue carries the `needs-conventional-title` label and one comment saying what to
change, and both go once the title is fixed.

### Pull requests: at most 20 files

Keep every PR to **20 changed files or fewer**. Split larger work into a **stack**:

```sh
gh extension install github/gh-stack   # once
gh stack init feat/first-slice         # start a stack from main
# ...commit...
gh stack add feat/second-slice         # next layer on top
gh stack submit                        # push all layers and open linked PRs
gh stack sync                          # after a lower layer merges
```

Each layer is measured against the layer below it. The limit is enforced in the `pre-push` hook,
in CI, and for AI agents through a PreToolUse hook (`.devtools/scripts/agent-guard.sh`).

### CI: baseline and validate

Every pull request gets two required checks. `ci / baseline` runs on every push, drafts
included: the pre-commit hooks over every file, and the title, branch, size and commits.
`ci / validate` runs `make -C .devtools ci`, and is deferred while the pull request is a draft or
the middle of a stack; it runs, as a passing check, once the pull request is ready. Into `develop`
it narrows the tests to what changed, into `main` it runs them all, and the `ci:full` label runs
them all at once (a target that only a full run executes goes in `FULL_CI_TARGETS`). Editing the
title re-checks it. A manual run of the CI workflow takes a `full` input.

**Private repos on the Free plan** have no rulesets, so no check is required, and Actions
minutes are scarce. There the shared workflows skip pull-request CI except for release PRs,
Dependabot PRs, PRs labelled `ci:full` and manual runs, and the checks run in the `pre-push`
hook instead. To run the same `ci` target there, add a job to your own `pre-push:` in
`lefthook.yml`, outside the template markers (a profile's jobs live in
`.devtools/lefthook-<profile>.yml`, so the two never collide):

```yaml
pre-push:
  jobs:
    - name: ci
      run: make -C .devtools ci CI_FULL=false AFFECTED_BASE=origin/main
```

Set `AFFECTED_BASE` to the integration branch (`origin/develop` if the repo has one). The
job is opt-in: public repos keep CI on every pull request and need not add it.

### Files the template manages

Some files, and the regions of others between `>>> template:<name>` and `<<< template:<name>`
markers, are kept in step with `studiobimo/project-template`. Change them there, not here; then
`make -C .devtools sync` brings the change in. `make -C .devtools drift` shows what differs, and a
weekly workflow opens an issue when something does. A deliberate difference goes in
`.template-ignore`, with a comment saying why. Entries the manifest marks `required` cannot be
ignored, and a change to `.template-ignore` or `.template-profiles` needs the fleet's owners to
review it.

Projects only receive a change at a release, and a release is cut only for `fix`, `feat` and
breaking commits. A change to a managed file titled `chore`, `docs` or `ci` merges but never reaches
`sync`, so title it `fix` or `feat`.
<!-- <<< template:workflow -->

## Releases

[release-please](https://github.com/googleapis/release-please) maintains a release PR from the
Conventional Commits on `main`. Merging it tags a SemVer release and cuts the GitHub Release.
Never edit a version by hand. Until 1.0.0, breaking changes bump the minor version.

## Repository settings (maintainers)

Where GitHub offers them, rulesets protect `main`: PRs required, squash-only, linear history, and
required checks `ci / baseline` and `ci / validate`. A private repository on the Free plan gets none of that, so
`main` takes direct pushes and only the local hooks and the agent guard hold these rules.
The rulesets and the other repository settings are defined in `studiobimo/.github`.
`make -C .devtools github` applies them to this repository and needs `gh` signed in as an admin;
`make -C .devtools github CHECK=1` only shows what differs, and what the plan does not offer.
