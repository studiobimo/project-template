#!/usr/bin/env bash
set -euo pipefail

# `make ci` runs this file, and GNU make 4 exports -w through MAKEFLAGS when it was started
# with -C. Every make below would then print "Entering directory" around its output, which
# the cases that compare output exactly cannot allow. Run as if from a plain shell.
unset MAKEFLAGS MFLAGS MAKELEVEL

template="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# The names and placeholders the scripts use, so a test never spells one differently.
# shellcheck source=.devtools/scripts/strings.sh
. "${template}/.devtools/scripts/strings.sh"
failures=0

expect() {
    local want="$1" what="$2" got=0
    shift 2
    "$@" >"${out_file}" 2>&1 || got=$?
    if [[ "${got}" == "${want}" ]]; then
        echo "✔ ${what}"
    else
        echo "✖ ${what}: expected exit ${want}, got ${got}" >&2
        sed 's/^/    /' "${out_file}" >&2
        failures=$((failures + 1))
    fi
}

work="$(mktemp -d)"
trap 'rm -rf "${work}"' EXIT
out_file="${work}/out"

# Keep the developer's own git config and any hooks out of the fixtures.
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.com
export GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.com
unset TEMPLATE_REPO SETTINGS_REPO NAME SLUG DESC ENVS

build_template_copy() {
    mkdir -p "$1"
    (cd "${template}" && git ls-files -z --cached --others --exclude-standard) \
        | (cd "${template}" && tar --null -T - -cf -) | tar -xf - -C "$1"
    git -C "$1" init --quiet --initial-branch=main
    git -C "$1" add -A
    git -C "$1" commit --quiet -m 'chore: copy of the template'
}

template_copy="${work}/template-copy"
build_template_copy "${template_copy}"
copy() { cp -R "${template_copy}" "$1"; }

echo "template-sync"
src="${work}/src"
repo="${work}/repo"
copy "${src}"
copy "${repo}"
cd "${repo}"
sync=(.devtools/scripts/template-sync.sh --from "${src}" --ref v9.9.9)

expect 0 "a fresh copy is in step" "${sync[@]}" --check

echo "# edited locally" >>lychee.toml
expect 1 "an edited managed file is drift" "${sync[@]}" --check
expect 0 "sync restores it" "${sync[@]}"
expect 0 "and the copy is in step again" "${sync[@]}" --check
expect 0 "sync records the template version" grep -qx v9.9.9 .template-version

chmod -x .devtools/scripts/agent-guard.sh
expect 1 "a lost executable bit is drift" "${sync[@]}" --check
expect 0 "sync restores the bit" "${sync[@]}"
expect 0 "the script is executable again" test -x .devtools/scripts/agent-guard.sh

rm CLAUDE.md
expect 1 "a missing managed file is drift" "${sync[@]}" --check
expect 0 "sync recreates it" "${sync[@]}"

printf 'model_context_window = 500000\nmodel_auto_compact_token_limit = 500000\n' >.codex/config.toml
expect 1 "a file from before its block had markers is drift" "${sync[@]}" --check
expect 0 "sync wraps it in the block" "${sync[@]}"
expect 0 "without a second copy of its settings" test "$(grep -c '^model_context_window' .codex/config.toml)" = 1
expect 0 "and it is in step" "${sync[@]}" --check
printf 'model_context_window = 1\n' >.codex/config.toml
expect 0 "a file that differs gets the block appended" "${sync[@]}"
expect 0 "after the project's own line" grep -qx 'model_context_window = 1' .codex/config.toml
git checkout --quiet -- .codex/config.toml

printf '\n# Project\nbuild/\n' >>.gitignore
expect 0 "edits outside a block are the project's" "${sync[@]}" --check
sed -i.bak 's/^Thumbs\.db$/Thumbs.db.edited/' .gitignore && rm .gitignore.bak
expect 1 "an edit inside a block is drift" "${sync[@]}" --check
expect 0 "sync rewrites the block" "${sync[@]}"
expect 0 "the block is the template's again" grep -qx 'Thumbs.db' .gitignore
expect 0 "and the project's lines survived" grep -qx 'build/' .gitignore

sed -i.bak '/template:base/d' .gitattributes && rm .gitattributes.bak
expect 1 "a block without its markers is drift" "${sync[@]}" --check
expect 0 "sync appends the block" "${sync[@]}"
expect 0 "in step once the markers are back" "${sync[@]}" --check

printf '# >>> template:baseline\nours\n# <<< template:baseline\n' >>.gitignore
expect 0 "a block whose name only starts like a managed one is the project's" "${sync[@]}" --check
sed -i.bak '/<<< template:base$/d' .gitignore && rm .gitignore.bak
expect 1 "a block that lost its end marker is drift" "${sync[@]}" --check
expect 2 "which sync refuses to rewrite" "${sync[@]}"
expect 0 "so the project's lines after it survive" grep -qx 'build/' .gitignore
git checkout --quiet -- .gitignore
sed -n '/>>> template:base$/,/<<< template:base$/p' .gitignore >"${work}/block"
cat "${work}/block" >>.gitignore
expect 1 "a block that appears twice is drift" "${sync[@]}" --check
expect 2 "which sync refuses to rewrite" "${sync[@]}"
git checkout --quiet -- .gitignore

echo "# edited locally" >>lychee.toml
printf '# We check extra hosts here.\nlychee.toml\n' >.template-ignore
expect 0 ".template-ignore exempts a path" "${sync[@]}" --check
expect 0 "sync leaves an ignored path alone" "${sync[@]}"
expect 0 "the local edit is still there" grep -q 'edited locally' lychee.toml
printf 'lychee.toml  # we check extra hosts here' >.template-ignore
expect 0 "so does a path with its reason beside it, on a last line with no newline" "${sync[@]}" --check

echo "# edited locally" >>.devtools/scripts/agent-guard.sh
printf '# We check extra hosts here.\nlychee.toml\n# ours\n.devtools/scripts/agent-guard.sh\n' >.template-ignore
expect 1 "a required path in .template-ignore is drift" "${sync[@]}" --check
expect 0 "sync applies a required entry anyway" "${sync[@]}"
expect 1 "so the local edit is gone" grep -q 'edited locally' .devtools/scripts/agent-guard.sh
expect 1 "and the ignore line stays drift until it goes" "${sync[@]}" --check
printf '# We check extra hosts here.\nlychee.toml\n' >.template-ignore
expect 0 "in step once it has gone" "${sync[@]}" --check

newer="${work}/newer"
cp -R "${src}" "${newer}"
{
    sed -n '1p' "${src}/.devtools/scripts/template-sync.sh"
    printf '# padding %s\n' {1..40}
    sed '1d' "${src}/.devtools/scripts/template-sync.sh"
} >"${newer}/.devtools/scripts/template-sync.sh"
expect 0 "sync survives replacing itself" .devtools/scripts/template-sync.sh --from "${newer}" --ref v9.9.9
expect 0 "and is in step afterwards" .devtools/scripts/template-sync.sh --check --from "${newer}" --ref v9.9.9
expect 0 "back on the released script" "${sync[@]}"

# Seeds: written when the project has no such file, never touched afterwards.
rm -f .template-ignore
expect 0 "the template seeds the repo-health baseline" grep -qx 'seed  .repo-health/baseline.json' "${src}/.template/manifest"
rm .repo-health/baseline.json
expect 1 "a missing seed file is drift" "${sync[@]}" --check
expect 0 "sync seeds it" "${sync[@]}"
expect 0 "from the template's copy" cmp .repo-health/baseline.json "${src}/.repo-health/baseline.json"
echo '{"version": 1, "findings": [{"id": "ours"}]}' >.repo-health/baseline.json
expect 0 "a seed file with other content is in step" "${sync[@]}" --check
expect 0 "and sync leaves it alone" "${sync[@]}"
expect 0 "so the project's content survives" grep -q '"ours"' .repo-health/baseline.json
rm .repo-health/baseline.json
printf '# ours\n.repo-health/baseline.json\n' >.template-ignore
expect 0 "an ignored seed path is not drift" "${sync[@]}" --check
expect 0 "and sync does not seed it" "${sync[@]}"
expect 1 "so it is still missing" test -e .repo-health/baseline.json
rm .template-ignore
expect 0 "sync seeds it once ignoring ends" "${sync[@]}"
seeded="${work}/seeded"
cp -R "${src}" "${seeded}"
printf 'seed  .repo-health/baseline.json  required\n' >>"${seeded}/.template/manifest"
sed -i.bak '/^seed  \.repo-health\/baseline\.json$/d' "${seeded}/.template/manifest" && rm "${seeded}/.template/manifest.bak"
ssync=(.devtools/scripts/template-sync.sh --from "${seeded}" --ref v9.9.9)
rm .repo-health/baseline.json
printf '# ours\n.repo-health/baseline.json\n' >.template-ignore
expect 1 "a required seed cannot be ignored" "${ssync[@]}" --check
expect 0 "sync seeds it anyway" "${ssync[@]}"
expect 0 "and the file is there" test -f .repo-health/baseline.json
rm .template-ignore

# Profiles: a second manifest, read from its own directory, switched on by .template-profiles.
rm -f .template-ignore
expect 0 "back in step before the profile cases" "${sync[@]}"
prof="${work}/prof"
cp -R "${src}" "${prof}"
mkdir -p "${prof}/.template/profiles/fixture"
printf '# a profile for the tests\nfile   fixture.txt\nblock  cfg.yml  extra\n' >"${prof}/.template/manifest.fixture"
printf 'from the profile\n' >"${prof}/.template/profiles/fixture/fixture.txt"
printf '# >>> template:extra\nkey: value\n# <<< template:extra\n' >"${prof}/.template/profiles/fixture/cfg.yml"
psync=(.devtools/scripts/template-sync.sh --from "${prof}" --ref v9.9.9)

expect 0 "a profile nobody opted in to is ignored" "${psync[@]}" --check
printf '# opted in\n\nfixture\n' >.template-profiles
expect 1 "an opted-in profile's missing file is drift" "${psync[@]}" --check
expect 0 "sync brings in the profile's file and block" "${psync[@]}"
expect 0 "the file is the profile's" grep -qx 'from the profile' fixture.txt
expect 0 "the block was created" grep -qx 'key: value' cfg.yml
expect 0 "and the copy is in step" "${psync[@]}" --check

echo 'edited locally' >>fixture.txt
expect 1 "an edited profile file is drift" "${psync[@]}" --check
expect 0 "sync restores it" "${psync[@]}"
sed -i.bak 's/^key: value$/key: other/' cfg.yml && rm cfg.yml.bak
expect 1 "an edited profile block is drift" "${psync[@]}" --check
expect 0 "sync rewrites it" "${psync[@]}"
expect 0 "the block is the profile's again" grep -qx 'key: value' cfg.yml

echo 'edited locally' >>fixture.txt
printf '# ours\nfixture.txt\n' >.template-ignore
expect 0 ".template-ignore exempts a path inside a profile" "${psync[@]}" --check
rm .template-ignore
expect 0 "sync puts it right again" "${psync[@]}"

printf 'file   fixture.txt\nfile   lychee.toml\n' >"${prof}/.template/manifest.fixture"
printf 'from the profile\n' >"${prof}/.template/profiles/fixture/lychee.toml"
expect 1 "a profile's version of a path the base manages is drift until synced" "${psync[@]}" --check
expect 0 "sync applies the profile's version" "${psync[@]}"
expect 0 "so the file is the profile's, not the base's" grep -qx 'from the profile' lychee.toml
expect 0 "and the copy is in step with both manifests" "${psync[@]}" --check
printf 'file   fixture.txt\n' >"${prof}/.template/manifest.fixture"
expect 0 "without the override, sync gives the base's version back" "${psync[@]}"
expect 1 "which is no longer the profile's" grep -qx 'from the profile' lychee.toml

printf 'file   fixture.txt\nblock  cfg.yml  extra  required\n' >"${prof}/.template/manifest.fixture"
sed -i.bak 's/^key: value$/key: other/' cfg.yml && rm cfg.yml.bak
printf '# ours\ncfg.yml\n' >.template-ignore
expect 1 "a required block cannot be ignored either" "${psync[@]}" --check
expect 0 "sync rewrites it anyway" "${psync[@]}"
expect 0 "the block is the profile's again" grep -qx 'key: value' cfg.yml
rm .template-ignore
printf 'file   fixture.txt  optional\n' >"${prof}/.template/manifest.fixture"
expect 2 "an unknown flag in a manifest is an error" "${psync[@]}" --check
printf 'block  cfg.yml  required\n' >"${prof}/.template/manifest.fixture"
expect 2 "a block needs a name before its flag" "${psync[@]}" --check

echo nope >.template-profiles
expect 2 "a profile the template does not have is an error, not drift" "${psync[@]}" --check
echo '../src' >.template-profiles
expect 2 "a profile name that is not a name is an error" "${psync[@]}" --check
printf 'nope' >.template-profiles
expect 2 "even on a last line with no newline" "${psync[@]}" --check
rm .template-profiles fixture.txt cfg.yml

printf 'requires fixture-dep\nfile   fixture.txt\n' >"${prof}/.template/manifest.fixture"
printf 'file   fixture-dep.txt\n' >"${prof}/.template/manifest.fixture-dep"
mkdir -p "${prof}/.template/profiles/fixture-dep"
printf 'the dependency\n' >"${prof}/.template/profiles/fixture-dep/fixture-dep.txt"
printf 'fixture\n' >.template-profiles
expect 1 "a profile that requires one the project does not list is drift" "${psync[@]}" --check
"${psync[@]}" --check >"${work}/requires" 2>&1 || true
expect 0 "the finding names both profiles" grep -qx '✖ .template-profiles: profile fixture requires fixture-dep listed above it' "${work}/requires"
expect 0 "and --check leaves .template-profiles alone" test "$(cat .template-profiles)" = fixture
expect 0 "sync adds the missing profile instead of stopping" "${psync[@]}"
expect 0 "above the profile that requires it" test "$(cat .template-profiles)" = "$(printf 'fixture-dep\nfixture')"
expect 0 "and brings in both profiles' files" test -f fixture.txt -a -f fixture-dep.txt
expect 0 "and the copy is in step" "${psync[@]}" --check
rm -f fixture.txt fixture-dep.txt
printf '# opted in\n\nfixture # the one\nother\n' >.template-profiles
printf 'file   other.txt\n' >"${prof}/.template/manifest.other"
mkdir -p "${prof}/.template/profiles/other"
printf 'other\n' >"${prof}/.template/profiles/other/other.txt"
expect 0 "sync inserts into a file with comments and other profiles" "${psync[@]}"
expect 0 "directly above the requirer, keeping the rest" \
    test "$(cat .template-profiles)" = "$(printf '# opted in\n\nfixture-dep\nfixture # the one\nother')"
printf 'fixture\nfixture-dep\n' >.template-profiles
expect 1 "a required profile listed below the one needing it is drift" "${psync[@]}" --check
expect 0 "and --check does not move it" test "$(cat .template-profiles)" = "$(printf 'fixture\nfixture-dep')"
expect 0 "sync moves it above" "${psync[@]}"
expect 0 "without duplicating it" test "$(cat .template-profiles)" = "$(printf 'fixture-dep\nfixture')"
expect 0 "and the copy is in step" "${psync[@]}" --check
printf 'requires fixture-dep\nfile   fixture.txt\n' >"${prof}/.template/manifest.fixture"
printf 'requires fixture-chain\nfile   fixture-dep.txt\n' >"${prof}/.template/manifest.fixture-dep"
printf 'file   fixture-chain.txt\n' >"${prof}/.template/manifest.fixture-chain"
mkdir -p "${prof}/.template/profiles/fixture-chain"
printf 'chain\n' >"${prof}/.template/profiles/fixture-chain/fixture-chain.txt"
printf 'fixture\n' >.template-profiles
expect 0 "sync also inserts what an inserted profile requires" "${psync[@]}"
expect 0 "in dependency order" test "$(cat .template-profiles)" = "$(printf 'fixture-chain\nfixture-dep\nfixture')"
printf 'requires fixture\nfile   fixture-chain.txt\n' >"${prof}/.template/manifest.fixture-chain"
expect 2 "profiles that require each other are an error" "${psync[@]}"
printf 'file   fixture-chain.txt\n' >"${prof}/.template/manifest.fixture-chain"
printf 'requires fixture-dep\nfile   fixture.txt\n' >"${prof}/.template/manifest.fixture"
printf 'file   fixture-dep.txt\n' >"${prof}/.template/manifest.fixture-dep"
rm -f .template-profiles fixture.txt fixture-dep.txt fixture-chain.txt other.txt

printf 'block  order.toml  extra\nblock  order.yml  extra\nblock  plain.txt  extra\n' >"${prof}/.template/manifest.fixture"
printf '# >>> template:extra\npnpm = "1"\n# <<< template:extra\n' >"${prof}/.template/profiles/fixture/order.toml"
printf '# >>> template:extra\n- npm\n# <<< template:extra\n' >"${prof}/.template/profiles/fixture/order.yml"
printf '# >>> template:extra\nx\n# <<< template:extra\n' >"${prof}/.template/profiles/fixture/plain.txt"
printf '# >>> template:base\n[tools]\n# <<< template:base\n# >>> template:pointer\n# see extra\n# <<< template:pointer\n[env]\nX = "1"\n' >order.toml
printf '# >>> template:base\n- a\n# <<< template:base\n    target-branch: dev\n' >order.yml
printf 'mine\n' >plain.txt
printf 'fixture\n' >.template-profiles
expect 0 "sync adds a missing block to files with and without markers" "${psync[@]}"
expect 0 "a block lands right after the last template block, before the next table" \
    test "$(cat order.toml)" = "$(printf '# >>> template:base\n[tools]\n# <<< template:base\n# >>> template:pointer\n# see extra\n# <<< template:pointer\n# >>> template:extra\npnpm = "1"\n# <<< template:extra\n[env]\nX = "1"')"
expect 0 "and before a project line that follows the last block" \
    test "$(cat order.yml)" = "$(printf '# >>> template:base\n- a\n# <<< template:base\n# >>> template:extra\n- npm\n# <<< template:extra\n    target-branch: dev')"
expect 0 "a file with no markers still gets it appended" test "$(cat plain.txt)" = "$(printf 'mine\n\n# >>> template:extra\nx\n# <<< template:extra')"
expect 0 "and the copy is in step" "${psync[@]}" --check
rm -f .template-profiles order.toml order.yml plain.txt
printf 'file   fixture.txt\n' >"${prof}/.template/manifest.fixture"

# Every profile the template ships: each file it lists exists, each block has its markers.
in_repo() { (cd "$1" && shift && "$@"); }
profile_case() {
    local manifest="$1" name="${1##*/manifest.}"
    copy "${work}/profile-${name}"
    { sed -n 's/^requires[[:space:]]*//p' "${manifest}"; echo "${name}"; } >"${work}/profile-${name}/.template-profiles"
    expect 0 "the ${name} profile syncs into a project" \
        in_repo "${work}/profile-${name}" .devtools/scripts/template-sync.sh --from "${src}" --ref v9.9.9
    expect 0 "and the project is in step with it" \
        in_repo "${work}/profile-${name}" .devtools/scripts/template-sync.sh --check --from "${src}" --ref v9.9.9
}

profile_job() {
    local name="${1##*/}"
    failures=0
    out_file="${work}/job-${name}.expect"
    profile_case "$1"
    echo "${failures}" >"${work}/job-${name}.failures"
}

run_in_parallel() {
    local manifest name pids=() names=() i
    for manifest in "$@"; do
        name="${manifest##*/}"
        profile_job "${manifest}" >"${work}/job-${name}.out" 2>"${work}/job-${name}.err" &
        pids+=($!)
        names+=("${name}")
    done
    for i in "${!pids[@]}"; do
        wait "${pids[i]}" || true
        cat "${work}/job-${names[i]}.out"
        cat "${work}/job-${names[i]}.err" >&2
        if [[ -f "${work}/job-${names[i]}.failures" ]]; then
            failures=$((failures + $(<"${work}/job-${names[i]}.failures")))
        else
            echo "✖ ${names[i]} stopped before it finished" >&2
            failures=$((failures + 1))
        fi
    done
}
run_in_parallel "${src}"/.template/manifest.*

requirers=(gcp cloudsql)
for profile in "${requirers[@]}"; do
    printf '%s\n' "${profile}" >"${work}/profile-${profile}/.template-profiles"
    expect 1 "a project listing ${profile} without gcp-infra has drift, not an error" \
        in_repo "${work}/profile-${profile}" .devtools/scripts/template-sync.sh --check --from "${src}" --ref v9.9.9
    expect 0 "sync adds gcp-infra above ${profile}" \
        in_repo "${work}/profile-${profile}" .devtools/scripts/template-sync.sh --from "${src}" --ref v9.9.9
    expect 0 "so ${profile} follows gcp-infra in the list" \
        test "$(cat "${work}/profile-${profile}/.template-profiles")" = "$(printf 'gcp-infra\n%s' "${profile}")"
    expect 0 "and the project is in step" \
        in_repo "${work}/profile-${profile}" .devtools/scripts/template-sync.sh --check --from "${src}" --ref v9.9.9
done

echo "vite-react-tanstack generator"
vite="${work}/profile-vite-react-tanstack"
gen() { (cd "${vite}" && mise exec -- node .devtools/scripts/gen.mjs "$@"); }
routes="${vite}/src/routes"
# shellcheck disable=SC2016 # $invoiceId is the route parameter, for gen.mjs, not the shell
expect 0 "writes a route" gen route '/invoices/$invoiceId'
expect 0 "named by its id" grep -qF "createFileRoute('/invoices/\$invoiceId')" "${routes}/invoices/\$invoiceId.tsx"
expect 0 "writes an index route for a trailing slash" gen route /settings/
expect 0 "whose id keeps the slash" grep -qF "createFileRoute('/settings/')" "${routes}/settings/index.tsx"
expect 0 "writes the root index route" gen route /
expect 0 "as index.tsx" grep -qF "createFileRoute('/')" "${routes}/index.tsx"
expect 0 "writes a route in a group" gen route '/(marketing)/pricing'
expect 0 "whose id keeps the group" grep -qF "createFileRoute('/(marketing)/pricing')" "${routes}/(marketing)/pricing.tsx"
expect 1 "refuses to overwrite a route" gen route /settings/
expect 1 "refuses a path that climbs out of src/routes" gen route /a/../b
expect 1 "refuses a feature route before the feature" gen route /invoices --feature invoices
mkdir -p "${vite}/src/locales/en" "${vite}/src/locales/es"
expect 0 "writes a feature" gen feature invoices
expect 0 "with its query options" test -f "${vite}/src/features/invoices/queries.ts"
expect 0 "and its strings, in every language" \
    test -f "${vite}/src/locales/en/invoices.json" -a -f "${vite}/src/locales/es/invoices.json"
expect 0 "which its page reads through t()" \
    grep -qF "useTranslation('invoices')" "${vite}/src/features/invoices/invoices-page.tsx"
expect 0 "and then a route that loads it" gen route /invoices --feature invoices
expect 0 "through the route's loader" grep -qF 'ensureQueryData(invoicesQueryOptions())' "${routes}/invoices.tsx"
rm "${vite}/src/features/invoices/invoices-page.tsx"
expect 1 "refuses a feature when any of its files is taken" gen feature invoices
expect 1 "and writes none of them" test -f "${vite}/src/features/invoices/invoices-page.tsx"
expect 1 "refuses an unknown generator" gen nope
expect 1 "refuses host files without a hosting profile" gen host --no-install
cp -R "${work}/profile-cloudflare/.devtools/host" "${vite}/.devtools/"
printf '{ "entry": ["src/lib/utils.ts"] }\n' >"${vite}/knip.json"
expect 0 "writes the hosting profile's files" gen host --no-install
expect 0 "and the plugin only the host config imports" grep -qF '"@cloudflare/vite-plugin"' "${vite}/knip.json"
expect 0 "keeping what knip.json had" grep -qF '"src/lib/utils.ts"' "${vite}/knip.json"
expect 0 "naming the Worker after the project" \
    grep -qF '"name": "profile-vite-react-tanstack"' "${vite}/wrangler.jsonc"
expect 0 "with both environments by default" \
    grep -qF '"development": {' "${vite}/wrangler.jsonc"
expect 0 "tracing every request, at the top level and in each environment" \
    test "$(grep -cF '"traces": {' "${vite}/wrangler.jsonc")" = 3
expect 0 "and logging them from the Worker" test -f "${vite}/worker/log.ts" -a -f "${vite}/worker/log.test.ts"
rm -r "${vite}/wrangler.jsonc" "${vite}/worker" "${vite}/.dev.vars.example"
printf 'DEPLOY_ENVS := production # no develop branch\n' >>"${vite}/.devtools/Makefile"
gen_from_src() { (cd "${vite}/src" && mise exec -- node ../.devtools/scripts/gen.mjs "$@"); }
expect 0 "writes only the environments DEPLOY_ENVS lists, from any directory" gen_from_src host --no-install
expect 1 "without development" grep -qF '"development"' "${vite}/wrangler.jsonc"
expect 0 "keeping production" grep -qF '"production": {' "${vite}/wrangler.jsonc"
printf 'DEPLOY_ENVS := production # no develop branch\ninclude base.mk\ninclude vite.mk\n' >"${vite}/.devtools/production.mk"
production() { make -s -C "${vite}/.devtools" -f production.mk "$@"; }
expect 2 "and refuses to deploy to development" production deploy ENV=development
listed_envs() { [[ "$(production deploy-envs)" == production ]]; }
usage_of_deploy() { local out; out="$(production deploy ENV=development 2>&1)" || true; [[ "${out}" == *"ENV=production"$'\n'* ]]; }
expect 0 "listing production for deploy.yml" listed_envs
expect 0 "with a usage that names only production" usage_of_deploy
mkdir -p "${work}/image"
printf '#!/bin/sh\necho "$%s"\n' IMAGE_NODE >"${work}/image/node"
printf '#!/bin/sh\necho "$%s"\n' IMAGE_PNPM >"${work}/image/pnpm"
chmod +x "${work}/image/node" "${work}/image/pnpm"
# image [VAR=value ...] <make args>: make as a build image with no mise runs it.
image() {
    local vars=()
    while [[ "$1" == *=* ]]; do vars+=("$1"); shift; done
    env -u GITHUB_REF_NAME PATH="${work}/image:${PATH}" ${vars[@]+"${vars[@]}"} \
        make -s -C "${vite}/.devtools" -f production.mk MISE=no-mise "$@"
}
pinned() { sed -n "s/^$1 = \"\(.*\)\"/\1/p" "${vite}/mise.toml"; }
runs_from_path() { local out; out="$(image -n build-app)"; [[ "${out}" == *"pnpm exec vite build"* && "${out}" != *"mise"* ]]; }
expect 0 "without mise, make runs the tools on the PATH" runs_from_path
expect 2 "and will not deploy with a node other than mise.toml's" \
    image IMAGE_NODE=1.0.0 IMAGE_PNPM="$(pinned pnpm)" deploy-tools
expect 2 "or a pnpm other than its" image IMAGE_NODE="$(pinned node)" IMAGE_PNPM=1.0.0 deploy-tools
expect 0 "but deploys with the ones it pins" \
    image IMAGE_NODE="$(pinned node)" IMAGE_PNPM="$(pinned pnpm)" deploy-tools
expect 0 "with mise, the image's versions are not checked" \
    env IMAGE_NODE=1.0.0 PATH="${work}/image:${PATH}" make -s -C "${vite}/.devtools" -f production.mk deploy-tools
git -C "${vite}" checkout --quiet --detach
expect 0 "a detached Workers Builds checkout ships from the branch it names" \
    image WORKERS_CI_BRANCH=main deploy-branch ENV=production
expect 2 "and only that branch" image WORKERS_CI_BRANCH=feat/thing deploy-branch ENV=production
git -C "${vite}" checkout --quiet main
rm -r "${vite}/.devtools/host" "${vite}/.devtools/production.mk"
cp -R "${work}/profile-gcp/.devtools/host" "${vite}/.devtools/"
cp -R "${work}/profile-gcp-infra/.devtools/gcp-infra" "${vite}/.devtools/"
expect 0 "writes another hosting profile's files" gen host --no-install
expect 0 "naming the Cloud Run service after the project" \
    grep -qF '"service": "profile-vite-react-tanstack"' "${vite}/infra/project.auto.tfvars.json"
expect 0 "with an image on the Node mise.toml pins" \
    grep -q "^FROM node:$(sed -n 's/^node = "\(.*\)"/\1/p' mise.toml)-" "${vite}/Dockerfile"
expect 0 "with a service for each environment DEPLOY_ENVS lists" \
    grep -qF 'environments = toset(["production"])' "${vite}/infra/main.tf"
expect 0 "and only those let in to deploy" \
    grep -qF "assertion.environment in ['production']" "${vite}/infra/deploy.tf"
expect 0 "with the services in a file of the hosting profile's" \
    grep -qF 'resource "google_cloud_run_v2_service" "app"' "${vite}/infra/service.tf"
expect 1 "and none in the shared infra" grep -rqF google_cloud_run_v2_service "${vite}/infra/main.tf" "${vite}/infra/deploy.tf"

echo "gcp-infra"
infra="${work}/profile-gcp-infra"
infra_make() { make -s -C "${infra}/.devtools" "$@"; }
expect 0 "a project with no other profile includes its make targets" infra_make -n infra-plan
expect 0 "and checks the formatting of infra/ in ci" infra_make -n infra-fmt-check
expect 2 "which a project without it does not have" make -s -C "${work}/profile-java-gradle/.devtools" -n infra-plan
expect 0 "writes a first infra/ without the vite profile" \
    in_repo "${infra}" mise exec -- node .devtools/gcp-infra/gen.mjs
expect 0 "naming the GCP project after the repository" \
    grep -qF '"project": "profile-gcp-infra"' "${infra}/infra/project.auto.tfvars.json"
expect 0 "with Workload Identity for the deploy workflow" \
    grep -qF 'google_iam_workload_identity_pool_provider' "${infra}/infra/deploy.tf"
expect 0 "the Vertex AI and Telemetry APIs" grep -qF 'telemetry.googleapis.com' "${infra}/infra/main.tf"
expect 1 "and no Cloud Run service" grep -rqF google_cloud_run_v2_service "${infra}/infra"
expect 0 "the collector's config, which exports traces to the Telemetry API" \
    grep -qF 'https://telemetry.googleapis.com' "${infra}/infra/collector.yaml"
expect 0 "its secret, readable by every runtime account" \
    grep -qF 'for_each  = local.runtime_accounts' "${infra}/infra/telemetry.tf"
expect 0 "every template file it ships is in the manifest" \
    test "$(find "${src}/.template/profiles/gcp-infra/.devtools/gcp-infra/templates" -type f | wc -l | tr -d ' ')" \
        = "$(grep -c '^file  \.devtools/gcp-infra/templates/' "${src}/.template/manifest.gcp-infra")"
expect 0 "and none carries a comment" \
    test -z "$(grep -rlE '^\s*(//|/\*)' "${src}/.template/profiles/gcp-infra/.devtools/gcp-infra/templates" --include='*.ts.tpl')"
expect 1 "and no members, which belong to the hosting profile" grep -qF members "${infra}/infra/project.auto.tfvars.json"
expect 1 "refuses to overwrite it" in_repo "${infra}" mise exec -- node .devtools/gcp-infra/gen.mjs

echo "adk"
agents="${work}/profile-adk"
adk_listed_after_what_it_requires() { [[ "$(<"${agents}/.template-profiles")" == $'gcp-infra\ntypescript\nadk' ]]; }
expect 0 "the adk profile is listed after gcp-infra and typescript, which it requires" adk_listed_after_what_it_requires
expect 1 "its generator needs the typescript workspace first" \
    in_repo "${agents}" mise exec -- node .devtools/adk/gen.mjs agents
expect 0 "every template file the generator copies is in the manifest" \
    test "$(find "${src}/.template/profiles/adk/.devtools/adk/templates" -type f | wc -l | tr -d ' ')" \
        = "$(grep -c '^file  \.devtools/adk/templates/' "${src}/.template/manifest.adk")"
expect 0 "and no template carries a comment" \
    test -z "$(grep -rlE '^\s*(//|/\*)' "${src}/.template/profiles/adk/.devtools/adk/templates" --include='*.ts.tpl')"

echo "cloudsql"
sql="${work}/profile-cloudsql"
expect 0 "includes its make target" make -s -C "${sql}/.devtools" -n cloudsql-gen
expect 0 "writes infra/ with gcp-infra's generator first" in_repo "${sql}" mise exec -- node .devtools/gcp-infra/gen.mjs
expect 0 "then writes an instance for each environment" in_repo "${sql}" mise exec -- node .devtools/cloudsql/gen.mjs
expect 0 "with deletion protection on production only" \
    grep -qF 'deletion_protection = each.key == "production"' "${sql}/infra/cloudsql.tf"
expect 0 "its password in Secret Manager" grep -qF 'google_secret_manager_secret_version' "${sql}/infra/cloudsql.tf"
expect 0 "and the runtime accounts let in" grep -qF 'roles/cloudsql.client' "${sql}/infra/cloudsql.tf"
expect 0 "in OpenTofu's canonical format" in_repo "${sql}" mise exec -- tofu -chdir=infra fmt -check
expect 1 "refuses to overwrite it" in_repo "${sql}" mise exec -- node .devtools/cloudsql/gen.mjs
expect 1 "keeps ADK sessions in Postgres only with the adk profile" \
    in_repo "${sql}" mise exec -- node .devtools/cloudsql/gen.mjs adk
expect 0 "every session template it copies is in the manifest" \
    test "$(find "${src}/.template/profiles/cloudsql/.devtools/cloudsql/templates" -type f | wc -l | tr -d ' ')" \
        = "$(grep -c '^file  \.devtools/cloudsql/templates/' "${src}/.template/manifest.cloudsql")"
expect 0 "and none carries a comment" \
    test -z "$(grep -rlE '^\s*(//|/\*)' "${src}/.template/profiles/cloudsql/.devtools/cloudsql/templates" --include='*.ts.tpl')"
expect 0 "the adk worker keeps its sessions in memory until it does" \
    grep -qF 'new InMemorySessionService()' "${src}/.template/profiles/adk/.devtools/adk/templates/services/worker/src/sessions.ts.tpl"

echo "phoenix"
observed="${work}/profile-phoenix"
phoenix_listed_after_what_it_requires() {
    [[ "$(<"${observed}/.template-profiles")" == $'gcp-infra\ntypescript\ncloudsql\nadk\nphoenix' ]]
}
phoenix_files="${src}/.template/profiles/phoenix/.devtools/phoenix"
expect 0 "the phoenix profile is listed after gcp-infra, typescript, cloudsql and adk" phoenix_listed_after_what_it_requires
expect 1 "its generator needs the cloudsql and adk files first" \
    in_repo "${observed}" mise exec -- node .devtools/phoenix/gen.mjs
expect 0 "every template and patch file the generator reads is in the manifest" \
    test "$(find "${phoenix_files}/templates" "${phoenix_files}/patches" -type f | wc -l | tr -d ' ')" \
        = "$(grep -c '^file  \.devtools/phoenix/\(templates\|patches\)/' "${src}/.template/manifest.phoenix")"
expect 0 "and no template carries a comment" \
    test -z "$(grep -rlE '^\s*(//|/\*)' "${phoenix_files}/templates" --include='*.ts.tpl')"
expect 0 "the collector strips prompt content before Cloud Trace" \
    grep -qF 'transform/attributes, batch]' "${phoenix_files}/patches/collector-pipelines.yaml.tpl"
expect 0 "and keeps Phoenix on a pipeline without it" \
    grep -qF 'processors: [memory_limiter, resource/phoenix, batch]' "${phoenix_files}/patches/collector-pipelines.yaml.tpl"
expect 0 "Phoenix is pinned by version and digest" \
    grep -qE 'docker\.io/arizephoenix/phoenix:[0-9.]+@sha256:[0-9a-f]{64}' "${phoenix_files}/templates/infra/phoenix.tf.tpl"

echo "backstage"
workers="${work}/profile-backstage"
backstage_listed_after_what_it_requires() {
    [[ "$(<"${workers}/.template-profiles")" == $'typescript\nvite\nvite-react-tanstack\ncloudflare\nbackstage' ]]
}
refused_flavour_is_named() {
    local refusal
    refusal="$(in_repo "${workers}" mise exec -- node .devtools/backstage/gen.mjs --site nope 2>&1 || true)"
    [[ "${refusal}" == *'choose hono or spa'* ]]
}
backstage_files="${src}/.template/profiles/backstage/.devtools/backstage"
expect 0 "the backstage profile is listed after typescript, vite, vite-react-tanstack and cloudflare" \
    backstage_listed_after_what_it_requires
expect 1 "its generator needs APPS and the hosting profile first" \
    in_repo "${workers}" mise exec -- node .devtools/backstage/gen.mjs
expect 1 "and refuses a site flavour it does not have" \
    in_repo "${workers}" mise exec -- node .devtools/backstage/gen.mjs --site nope
expect 0 "naming the flavours it has" refused_flavour_is_named
expect 0 "it has a template directory for each flavour it names" \
    test -d "${backstage_files}/templates/hono" -a -d "${backstage_files}/templates/spa"
expect 0 "every template file the generator copies is in the manifest" \
    test "$(find "${backstage_files}/templates" -type f | wc -l | tr -d ' ')" \
        = "$(grep -c '^file  \.devtools/backstage/templates/' "${src}/.template/manifest.backstage")"
expect 0 "and no template carries a comment" \
    test -z "$(grep -rlE '^\s*(//|/\*)' "${backstage_files}/templates" --include='*.ts.tpl' --include='*.tsx.tpl' --include='*.js.tpl')"
backstage_wranglers() {
    in_repo "${workers}" mise exec -- node --input-type=module -e "
        import { observability, compatibilityDate } from './.devtools/host/scaffold.mjs'
        import { adminWrangler, siteWrangler } from './.devtools/backstage/wrangler.mjs'
        const project = { slug: 'acme', envs: ['staging', 'production'], compatibilityDate, observability, repo: '.' }
        const assets = { binding: 'ASSETS', directory: 'dist', notFoundHandling: 'none', runWorkerFirst: true }
        process.stdout.write(siteWrangler(project) + adminWrangler(project, assets))
    "
}
wrangler_traces() { [[ "$(backstage_wranglers | grep -cF '"traces": {')" == 6 ]]; }
wrangler_logs() { [[ "$(backstage_wranglers | grep -cF '"invocation_logs": true')" == 6 ]]; }
expect 0 "both Workers trace every request, at the top level and in each environment" wrangler_traces
expect 0 "and log every invocation the same way" wrangler_logs
expect 0 "the scope maps to GitHub Packages with no credential in .npmrc" \
    test "$(grep -v '^#' "${workers}/.npmrc")" = '@studiobimo:registry=https://npm.pkg.github.com'
expect 0 "the package is exempt from the release cooldown" \
    grep -qF "'@studiobimo/*'" "${workers}/pnpm-workspace.yaml"

echo "vite-react-tanstack bundle budget"
budget() { (cd "${vite}" && mise exec -- node .devtools/scripts/bundle-budget.mjs "$@"); }
expect 1 "fails before anything is built" budget --dir nothing-here
mkdir -p "${vite}/dist/assets" && echo 'console.log(1)' >"${vite}/dist/assets/app.js"
expect 0 "passes a bundle within its budget" budget
expect 1 "fails a chunk over its budget" budget --chunk-kib 0
expect 1 "needs a manifest to budget startup" budget --startup-kib 1
mkdir -p "${vite}/dist/.vite"
printf '%s' '{"index.html":{"file":"assets/app.js","isEntry":true,"imports":["_shared.js"],"dynamicImports":["src/start.ts","src/later.ts"]},"_shared.js":{"file":"assets/shared.js"},"src/start.ts":{"file":"assets/start.js","css":["assets/start.css"]},"src/later.ts":{"file":"assets/later.js"}}' \
    >"${vite}/dist/.vite/manifest.json"
for file in shared.js start.js start.css; do head -c 1024 /dev/urandom >"${vite}/dist/assets/${file}"; done
head -c 8192 /dev/urandom >"${vite}/dist/assets/later.js"
startup_loads() { budget "${@:2}" | grep -q "startup loads $1"; }
expect 1 "counts what loads later against the total" budget --total-kib 5
expect 0 "but not against startup, which replaces the total" budget --total-kib 0 --startup-kib 5
expect 1 "fails startup over its budget" budget --startup-kib 0
warns_of_whole_bundle() { budget "$@" 2>&1 | grep -q 'whole bundle is 11\..*: a warning'; }
reports_whole_bundle() { budget "$@" | grep -q 'whole bundle is 11\..* of 100 KiB'; }
expect 0 "warns when the whole bundle passes the total" warns_of_whole_bundle --total-kib 5 --startup-kib 5
expect 0 "and only reports it within the total" reports_whole_bundle --total-kib 100 --startup-kib 5
expect 0 "counting the entry and its static imports" startup_loads '1\.' --startup-kib 5
expect 0 "and a startup module, with its styles" \
    startup_loads '3\.' --startup-kib 5 --startup-module src/start.ts
expect 1 "fails when a startup module takes it over" budget --startup-kib 5 --startup-module src/later.ts
expect 1 "refuses a startup module the manifest lacks" budget --startup-kib 5 --startup-module src/gone.ts
expect 1 "still holds a chunk loaded later to the chunk budget" budget --startup-kib 5 --chunk-kib 4
rm -rf "${vite}"/dist/.vite "${vite}"/dist/assets/{shared,start,later}.js "${vite}/dist/assets/start.css"

echo "vite-react-tanstack in an app directory"
generated() {
    local hosting="${2:-cloudflare}"
    local variant="${work}/generated-${hosting//$'\n'/-}"
    if [[ ! -d "${variant}" ]]; then
        copy "${variant}"
        printf 'typescript\nvite\nvite-react-tanstack\n%s\n' "${hosting}" >"${variant}/.template-profiles"
        in_repo "${variant}" .devtools/scripts/template-sync.sh --from "${src}" --ref v9.9.9 >/dev/null
    fi
    cp -R "${variant}" "$1"
}
gen_in() { (cd "$1" && shift && mise exec -- node .devtools/scripts/gen.mjs "$@"); }
shop="${work}/acme-shop"
generated "${shop}"
printf 'APP_DIR := apps/web\n' >>"${shop}/.devtools/Makefile"
printf '# Acme Shop\n\nSells things.\n' >"${shop}/README.md"
expect 1 "refuses an app the workspace does not list" gen_in "${shop}" app --no-install
expect 1 "and writes nothing" test -e "${shop}/eslint.config.js"
cp "${shop}/pnpm-workspace.yaml" "${work}/no-packages"
{ printf 'packages:\n  - packages/*\n\n'; cat "${work}/no-packages"; } >"${shop}/pnpm-workspace.yaml"
expect 1 "or one that lists only other packages" gen_in "${shop}" app --no-install
{ printf 'packages:\n  - apps/*\n  - "!apps/web"\n\n'; cat "${work}/no-packages"; } >"${shop}/pnpm-workspace.yaml"
expect 1 "or leaves it out by name" gen_in "${shop}" app --no-install
{ printf 'packages:\n  - apps/*\n\n'; cat "${work}/no-packages"; } >"${work}/workspace"
cp "${work}/workspace" "${shop}/pnpm-workspace.yaml"
expect 0 "a packages: key above the blocks is in step" \
    in_repo "${shop}" .devtools/scripts/template-sync.sh --check --from "${src}" --ref v9.9.9
expect 0 "writes the app into APP_DIR" gen_in "${shop}" app --no-install
expect 0 "with the host's files beside it" test -f "${shop}/apps/web/worker/index.ts"
expect 0 "and the host's plugin known to knip" grep -qF '"@cloudflare/vite-plugin"' "${shop}/knip.json"
expect 0 "and the test setup, which Vitest finds only from the app" grep -qF '"src/test/setup.ts"' "${shop}/knip.json"
expect 0 "and the root's tailwindcss, which only the app imports" \
    jq -e '.workspaces["."].ignoreDependencies == ["tailwindcss"]' "${shop}/knip.json"
expect 0 "naming the Worker after the repository, not the app" \
    grep -qF '"name": "acme-shop"' "${shop}/apps/web/wrangler.jsonc"
expect 0 "and the app's package after both" \
    grep -qF '"name": "acme-shop-web"' "${shop}/apps/web/package.json"
expect 0 "reading the description from the repository's README" \
    grep -qF "description: 'Sells things.'" "${shop}/apps/web/src/config/site.ts"
expect 0 "reaching the shared Vite config from there" \
    grep -qF "'../../.devtools/vite/vite.ts'" "${shop}/apps/web/vite.config.ts"
expect 0 "and the shared tsconfig" \
    grep -qF '"../../.devtools/vite/tsconfig.base.json"' "${shop}/apps/web/tsconfig.app.json"
expect 0 "from the Worker's too" \
    grep -qF '"../../../.devtools/vite/tsconfig.base.json"' "${shop}/apps/web/worker/tsconfig.json"
expect 0 "and the shared ESLint rules" \
    grep -qF "{ app } from '../../.devtools/vite/eslint.js'" "${shop}/apps/web/eslint.config.js"
expect 0 "keeps a config at the root for what no package covers" \
    grep -qF "{ base } from './.devtools/vite/eslint.js'" "${shop}/eslint.config.js"
expect 0 "and Prettier's ignores" grep -qx 'apps/web/src/routeTree.gen.ts' "${shop}/.prettierignore"
expect 0 "and the launch config" test -f "${shop}/.claude/launch.json"
expect 0 "writes later files into APP_DIR too" gen_in "${shop}" feature invoices
expect 0 "beside the catalogs it found there" test -f "${shop}/apps/web/src/locales/en/invoices.json"
expect 0 "and routes that load them" gen_in "${shop}" route /invoices --feature invoices
expect 0 "at the app's own path" test -f "${shop}/apps/web/src/routes/invoices.tsx"

# make reads APP_DIR on either side of the include, as gen.mjs does. `types-app` is the host's.
runs_in_app() { make -n --no-print-directory -C "${shop}/.devtools" -f "$1" "$2" | grep -q 'cd .*/apps/web'; }
printf 'APP_DIR := apps/web\ninclude base.mk\ninclude vite.mk\n' >"${shop}/.devtools/above.mk"
printf 'include base.mk\ninclude vite.mk\nAPP_DIR := apps/web\n' >"${shop}/.devtools/below.mk"
expect 0 "make runs in APP_DIR when it is set above the include" runs_in_app above.mk dev
expect 0 "and when it is set below" runs_in_app below.mk dev
expect 0 "the host's recipes too" runs_in_app below.mk types-app
rm "${shop}/.devtools/above.mk" "${shop}/.devtools/below.mk"

# APPS lists several apps: the app-level targets run once for each, APP narrows them to one,
# and a budget can be set for a single app.
printf 'APPS := apps/web apps/site\nBUNDLE_TOTAL_KIB@apps/site := 200\ninclude base.mk\ninclude vite.mk\n' \
    >"${shop}/.devtools/many.mk"
many() { make -n --no-print-directory -C "${shop}/.devtools" -f many.mk "$@"; }
many_has() { many "${@:2}" | grep -q -- "$1"; }
for target in build typecheck budget types clean; do
    expect 0 "${target} runs for every app in APPS" many_has 'for app in apps/web apps/site' "${target}"
done
expect 0 "deploy does too" many_has 'for app in apps/web apps/site' deploy ENV=development
expect 0 "APP narrows a target to one app" many_has 'for app in apps/site;' build APP=apps/site
expect 0 "dev takes the first app" many_has 'cd .*/apps/web' dev
expect 0 "dev takes the app APP names" many_has 'cd .*/apps/site' dev APP=apps/site
expect 0 "one app's budget can differ" many_has '--total-kib 200' budget-app APP_DIR=apps/site
expect 0 "while the others keep the default" many_has '--total-kib 550' budget-app APP_DIR=apps/web
expect 0 "one app can budget its startup" \
    many_has '--startup-kib 300' budget-app APP_DIR=apps/web BUNDLE_STARTUP_KIB@apps/web=300
expect 1 "and the others do not" \
    many_has '--startup-kib' budget-app APP_DIR=apps/site BUNDLE_STARTUP_KIB@apps/web=300
expect 0 "naming the modules it starts with" \
    many_has '--startup-module src/a.ts --startup-module src/b.ts' budget-app BUNDLE_STARTUP_MODULES='src/a.ts src/b.ts'
expect 0 "tests every package, not a list of them" many_has 'packages.mjs test' test
expect 0 "type-checks the packages that are not apps" \
    many_has 'packages.mjs typecheck apps/web apps/site' typecheck
expect 0 "and finds an app missing from APPS when it budgets" \
    many_has 'packages.mjs apps apps/web apps/site' budget
rm "${shop}/.devtools/many.mk"

# packages.mjs runs in a package and picks what to run from what the package has. vitest and
# tsc are stand-ins that record how they were called.
stubs="${work}/stubs"
mkdir -p "${stubs}"
for tool in vitest tsc; do
    cat >"${stubs}/${tool}" <<'EOF'
#!/bin/sh
echo "${0##*/}" "$@" >>"$CALLS"
case "$*" in
    "--showConfig -p tsconfig.json") echo '{"references":[{"path":"./tsconfig.app.json"},{"path":"./worker"}]}' ;;
    --showConfig*) echo '{}' ;;
esac
EOF
    chmod +x "${stubs}/${tool}"
done
export CALLS="${work}/calls"
check() { # <directory> <task> [app...]
    local dir="${shop}/$1"
    shift
    : >"${CALLS}"
    (cd "${dir}" && PATH="${stubs}:${PATH}" mise exec -- node "${shop}/.devtools/scripts/packages.mjs" "$@")
}
ran() { grep -q -- "$1" "${CALLS}"; }
not_ran() { ! grep -q -- "$1" "${CALLS}"; }
narrowed() { AFFECTED_REF=origin/develop "$@"; }
ran_nothing() { ! [[ -s "${CALLS}" ]]; }
mkdir -p "${shop}/packages/ui/src" "${shop}/packages/data/src" "${shop}/packages/docs"
touch "${shop}/packages/data/vitest.config.ts" "${shop}/packages/data/tsconfig.json" \
    "${shop}/packages/ui/tsconfig.json"

expect 0 "a package with a src/ and no config is tested" check packages/ui test
expect 0 "on the shared default" ran 'vitest run --config .*/.devtools/vite/vitest.default.ts'
expect 0 "even when it has no tests yet" ran '--passWithNoTests'
expect 0 "a package with a config is tested on it" check packages/data test
expect 0 "alone" ran '^vitest run$'
expect 0 "a package with no src/ is left alone" check packages/docs test
expect 0 "and runs nothing" ran_nothing
expect 0 "a package with a tsconfig.json is type-checked" check packages/ui typecheck apps/web
expect 0 "by an incremental tsc on its own config" ran '^tsc -p tsconfig.json --noEmit --incremental$'
expect 0 "a package's tests run in full without a base" check packages/data test
expect 0 "and are not narrowed" not_ran --changed
expect 0 "a package's tests are narrowed to the base affected.sh printed" narrowed check packages/data test
expect 0 "on its own config, passing when no test is related" \
    ran '^vitest run --changed origin/develop --passWithNoTests$'
expect 0 "and on the shared default" narrowed check packages/ui test
expect 0 "with the same flags" ran 'vitest run --config .* --passWithNoTests --changed origin/develop$'
expect 0 "an app's tsc projects expand to the configs they reference, each once" \
    check apps/web tsc . worker
expect 0 "incrementally" ran '^tsc -p tsconfig.app.json --noEmit --incremental$'
expect 0 "even when two projects reach the same config" test "$(grep -c '^tsc -p worker/tsconfig.json' "${CALLS}")" = 1
expect 0 "and the Worker's own" ran '^tsc -p worker/tsconfig.json --noEmit --incremental$'
rm "${shop}/packages/ui/tsconfig.json"
expect 1 "a package with a src/ and no tsconfig.json fails" check packages/ui typecheck apps/web
expect 0 "an app is left to typecheck-app" check apps/web typecheck apps/web
expect 0 "and runs nothing" ran_nothing
expect 0 "a package without a src/ is not type-checked" check packages/docs typecheck apps/web
expect 1 "an app missing from the list fails" check apps/web apps packages/ui
expect 0 "an app in it passes" check apps/web apps apps/web
expect 0 "so does a package with no vite.config.ts" check packages/ui apps apps/web
expect 1 "an unknown task fails" check packages/ui lint

flat="${work}/flat-shop"
generated "${flat}"
printf '# Flat Shop\n\n[![Lint](https://example.com/b.svg)](https://example.com)\n![Logo](logo.png)\n\nSells flat things.\n' \
    >"${flat}/README.md"
expect 0 "without APP_DIR the app stays at the root" gen_in "${flat}" app --no-install
expect 0 "past the README's badges for the description" \
    grep -qF "description: 'Sells flat things.'" "${flat}/src/config/site.ts"
expect 0 "with one package.json" grep -qF '"gen": "node .devtools/scripts/gen.mjs"' "${flat}/package.json"
expect 0 "the configs as they were" grep -qF 'defineConfig([app])' "${flat}/eslint.config.js"
expect 0 "and the paths" grep -qF "'./.devtools/vite/vite.ts'" "${flat}/vite.config.ts"
expect 0 "Worker's included" grep -qF '"../.devtools/vite/tsconfig.base.json"' "${flat}/worker/tsconfig.json"

echo "vite-react-tanstack narrowed CI"
aff="${work}/affected"
affected_script="${shop}/.devtools/scripts/affected.sh"
git init --quiet --initial-branch=main "${aff}"
mkdir -p "${aff}/src/features"
echo 'export const a = 1' >"${aff}/src/features/a.ts"
git -C "${aff}" add -A
git -C "${aff}" commit --quiet -m 'chore: base'
git -C "${aff}" switch --quiet -c feat/change
echo 'export const a = 2' >"${aff}/src/features/a.ts"
git -C "${aff}" commit --quiet -am 'feat: change a source file'
affected() { (cd "${aff}" && env AFFECTED_BASE="$1" sh "${affected_script}") }
prints() { local want="$1" got; shift; got="$("$@")" && [[ "${got}" == "${want}" ]]; }
expect 0 "affected.sh is executable" test -x "${affected_script}"
expect 0 "prints the base for a change to source alone" prints main affected main
expect 0 "prints nothing without a base, so everything runs" prints '' affected ''
expect 0 "or when the base is no commit" prints '' affected origin/nope
expect 0 "or outside a git checkout" prints '' env -C "${work}" AFFECTED_BASE=main sh "${affected_script}"
for changed in pnpm-lock.yaml package.json packages/ui/package.json pnpm-workspace.yaml mise.toml mise.lock \
    .devtools/Makefile tsconfig.json apps/web/tsconfig.app.json vite.config.ts vitest.config.ts \
    vitest.workspace.ts eslint.config.js knip.json .jscpd.json wrangler.jsonc src/test/setup.ts \
    apps/web/src/test/setup.tsx; do
    mkdir -p "$(dirname "${aff}/${changed}")"
    echo "// ${changed}" >"${aff}/${changed}"
    git -C "${aff}" add -A
    git -C "${aff}" commit --quiet -m "chore: touch ${changed}"
    expect 0 "prints nothing once ${changed} changed" prints '' affected main
    git -C "${aff}" reset --quiet --hard HEAD~1
done
expect 0 "prints the base again once those are gone" prints main affected main
echo '{}' >"${aff}/package.json"
expect 0 "an uncommitted change to a tracked file is read as well" prints main affected main
git -C "${aff}" add package.json
git -C "${aff}" commit --quiet -m 'chore: add package.json'
git -C "${aff}" reset --quiet --hard HEAD~1
echo '// edit' >>"${aff}/src/features/a.ts"
git -C "${aff}" checkout --quiet -- .

full_ci() { env -u CI_FULL -u AFFECTED_BASE make -n --no-print-directory -C "${shop}/.devtools" -f "$1" ci "${@:2}"; }
printf 'include base.mk\ninclude vite.mk\nFULL_CI_TARGETS += e2e budget-memory\ne2e budget-memory:\n\t@echo $@\n' \
    >"${shop}/.devtools/full.mk"
printf 'include base.mk\ninclude vite.mk\n' >"${shop}/.devtools/plain.mk"
full_ci_ran_browser_suites() { full_ci full.mk "$@" | grep -qE 'make --no-print-directory +e2e budget-memory'; }
full_ci_skipped_them() { full_ci full.mk "$@" | grep -q 'skipped e2e budget-memory'; }
nothing_to_skip() { ! full_ci plain.mk "$@" | grep -qE 'skipped|--no-print-directory +e2e'; }
expect 0 "make ci runs the browser suites when neither variable is set" full_ci_ran_browser_suites
expect 0 "and when CI_FULL=true" full_ci_ran_browser_suites CI_FULL=true
expect 0 "and skips them, saying so, when CI_FULL=false" full_ci_skipped_them CI_FULL=false
expect 1 "without running them" bash -c "$(declare -f full_ci full_ci_ran_browser_suites); shop='${shop}'; full_ci_ran_browser_suites CI_FULL=false"
expect 0 "a project with none has nothing to skip" nothing_to_skip CI_FULL=false
prettier_cache_at_its_default() {
    [[ "$(make -n --no-print-directory -C "${shop}/.devtools" -f plain.mk fmt fmt-check | grep -c -- '--cache-location node_modules/\.cache/prettier/\.prettier-cache')" == 2 ]]
}
expect 0 "prettier's cache is the file its own default names, inside its own directory" prettier_cache_at_its_default
mkdir -p "${work}/mise-bin"
printf '#!/bin/sh\nexit 0\n' >"${work}/mise-bin/mise"
chmod +x "${work}/mise-bin/mise"
with_mise_on_path() { PATH="${work}/mise-bin:${PATH}" make -n --no-print-directory -C "${shop}/.devtools" -f plain.mk "$@"; }
with_mise_runs_tools_through_it() { with_mise_on_path fmt-check | grep -qF 'mise exec -- pnpm exec prettier --check'; }
expect 0 "with mise on PATH, make runs the tools through mise exec" with_mise_runs_tools_through_it
rm "${shop}/.devtools/plain.mk"
rm "${shop}/.devtools/full.mk"

echo "vite-react-tanstack shadcn MCP server"
mkdir -p "${stubs}/pnpm-bin"
cat >"${stubs}/pnpm-bin/pnpm" <<'STUB'
#!/bin/sh
echo "$(pwd -P) $*" >>"$CALLS"
STUB
chmod +x "${stubs}/pnpm-bin/pnpm"
launch() { (cd "$1" && PATH="${stubs}/pnpm-bin:${PATH}" mise exec -- node .devtools/scripts/shadcn-mcp.mjs); }
shadcn_mcp_ran_in() {
    : >"${CALLS}"
    launch "$1" && grep -qxF "$(cd "$2" && pwd -P) exec shadcn mcp" "${CALLS}"
}
expect 0 "Claude Code runs the launcher" grep -qF '".devtools/scripts/shadcn-mcp.mjs"' "${shop}/.mcp.json"
expect 0 "and Codex runs the same one" grep -qF 'args = [".devtools/scripts/shadcn-mcp.mjs"]' "${shop}/.codex/config.toml"
expect 0 "beside the settings the base template keeps there" grep -qx 'model_context_window = 500000' "${shop}/.codex/config.toml"
expect 0 "a workspace's server starts in APP_DIR" shadcn_mcp_ran_in "${shop}" "${shop}/apps/web"
expect 0 "and a single app's at the root" shadcn_mcp_ran_in "${flat}" "${flat}"
printf 'APPS := apps/web apps/site\n' >>"${flat}/.devtools/Makefile"
mkdir -p "${flat}/apps/web"
expect 0 "with APPS it starts in the first app" shadcn_mcp_ran_in "${flat}" "${flat}/apps/web"
expect 1 "a project without the profile gets no .mcp.json" test -e "${work}/profile-cloudflare/.mcp.json"
expect 1 "and no MCP server in its Codex config" grep -q 'mcp_servers' "${work}/profile-cloudflare/.codex/config.toml"

echo "vite-static with cloudflare, assets only"
static="${work}/static-site"
copy "${static}"
printf 'vite-static\ncloudflare\n' >"${static}/.template-profiles"
in_repo "${static}" .devtools/scripts/template-sync.sh --from "${src}" --ref v9.9.9 >/dev/null
printf 'include base.mk\ninclude vite.mk\n' >"${static}/.devtools/static.mk"
static_make() { make -n --no-print-directory -C "${static}/.devtools" -f static.mk "$@"; }
static_has() { static_make "${@:2}" | grep -qF -- "$1"; }
host_projects() {
    in_repo "${static}" mise exec -- node --input-type=module -e \
        "import projects from './.devtools/host/vitest.ts'; console.log(projects.length)"
}
expect 0 "the profiles are listed in dependency order" \
    test "$(cat "${static}/.template-profiles")" = "$(printf 'typescript\nvite\nvite-static\ncloudflare')"
expect 1 "a site without the React profile has none of its Vite config" test -e "${static}/.devtools/vite/vite.ts"
expect 0 "without a worker/ it types no Worker" static_make types-app
expect 1 "and runs no wrangler types" static_has 'wrangler types' types-app
expect 1 "and checks no worker tsc project" static_has 'tsc . worker' typecheck-app
expect 0 "and budgets what the plugin builds into dist/" static_has '--dir dist --chunk-kib' budget-app
expect 0 "and has no Worker tests" test "$(host_projects | tail -1)" = 0
expect 1 "and its build checks no generated file" static_has routeTree.gen.ts build-app
mkdir "${static}/worker"
expect 0 "with a worker/ it types the Worker" static_has 'wrangler types worker/worker-configuration.d.ts' types-app
expect 0 "checks its tsc project" static_has 'tsc . worker' typecheck-app
expect 0 "budgets the client build beside it" static_has '--dir dist/client --chunk-kib' budget-app
expect 0 "and tests it" test "$(host_projects | tail -1)" = 1
printf 'include base.mk\ninclude vite.mk\n' >"${shop}/.devtools/routes.mk"
routes_checked() { make -n --no-print-directory -C "${shop}/.devtools" -f routes.mk build-app | grep -qF 'src/routeTree.gen.ts 2>'; }
expect 0 "the React profile's build checks the route tree it regenerates" routes_checked
rm "${shop}/.devtools/routes.mk"

run="${work}/run-shop"
generated "${run}" $'gcp-infra\ngcp'
printf 'APP_DIR := apps/web\n' >>"${run}/.devtools/Makefile"
cp "${work}/workspace" "${run}/pnpm-workspace.yaml"
expect 0 "writes the Cloud Run server into APP_DIR" gen_in "${run}" app --no-install
expect 0 "reaching the shared tsconfig from there" \
    grep -qF '"../../../.devtools/vite/tsconfig.base.json"' "${run}/apps/web/server/tsconfig.json"
expect 0 "and keeps what deploys it at the root" test -f "${run}/infra/main.tf"
expect 0 "with both environments by default" \
    grep -qF 'environments = toset(["development", "production"])' "${run}/infra/main.tf"
expect 0 "with an image of the app's build" grep -qx 'COPY apps/web/dist ./dist' "${run}/Dockerfile"
expect 0 "and that build let back in, parent by parent" \
    grep -qx '!/apps/web/dist/' "${run}/.gcloudignore"
expect 0 "from the first of them" grep -qx '/apps/\*' "${run}/.gcloudignore"
expect 0 "and knip starts from the server's entry, in that app's workspace" \
    grep -qF '"server/index.ts"' "${run}/knip.json"
expect 0 "with the logger from gcp-infra, not a copy" \
    cmp "${run}/apps/web/server/log.ts" "${src}/.template/profiles/gcp-infra/.devtools/gcp-infra/templates/log.ts.tpl"
expect 0 "and telemetry that starts only with an OTLP endpoint" \
    grep -qF 'OTEL_EXPORTER_OTLP_ENDPOINT' "${run}/apps/web/server/telemetry.ts"
expect 1 "with no console call in the server" grep -rqE 'console\.' "${run}/apps/web/server"
expect 1 "and no comment in it" grep -rqE '^\s*(//|/\*)' "${run}/apps/web/server" --include='*.ts'
expect 0 "each service runs the collector as a sidecar the app waits for" \
    grep -qF 'depends_on = ["collector"]' "${run}/infra/service.tf"
expect 0 "pointing the app at it" \
    grep -qF 'http://localhost:4318' "${run}/infra/service.tf"
expect 0 "once its secret and the runtime accounts' access to it exist" \
    grep -qF 'google_secret_manager_secret_iam_member.collector' "${run}/infra/service.tf"
flat_run="${work}/flat-run"
generated "${flat_run}" $'gcp-infra\ngcp'
printf '# Flat Run\n\n[![Lint](https://example.com/b.svg)](https://example.com)\n' >"${flat_run}/README.md"
expect 0 "and without APP_DIR the server stays at the root" gen_in "${flat_run}" app --no-install
expect 0 "with the image as it was" grep -qx 'COPY dist ./dist' "${flat_run}/Dockerfile"
expect 0 "and the upload" grep -qx '!/dist/' "${flat_run}/.gcloudignore"
expect 0 "and knip starts from the server's entry" grep -qF '"server/index.ts"' "${flat_run}/knip.json"
expect 0 "a README of only badges falls back to the name" \
    grep -qF "description: 'Flat Run'" "${flat_run}/src/config/site.ts"

# A pnpm that records what gen.mjs installs. It goes first on the PATH mise exec builds.
mkdir -p "${work}/recording"
cat >"${work}/recording/pnpm" <<'PNPM'
#!/usr/bin/env bash
echo "$*" >>"${PNPM_LOG}"
PNPM
chmod +x "${work}/recording/pnpm"
export PNPM_LOG="${work}/pnpm.log"
installed="${work}/installed-shop"
generated "${installed}"
printf 'APP_DIR := apps/web\n' >>"${installed}/.devtools/Makefile"
cp "${work}/workspace" "${installed}/pnpm-workspace.yaml"
gen_recording() {
    # shellcheck disable=SC2016 # $1 and PATH are for the inner shell, after mise has set PATH
    (cd "${installed}" && mise exec -- bash -c 'PATH="$1:${PATH}" node .devtools/scripts/gen.mjs app' _ "${work}/recording")
}
expect 0 "installs a workspace's app" gen_recording
expect 0 "with tailwindcss in the app's package, where shadcn looks" \
    grep -qE '^add --save-dev [^-].* tailwindcss( |$)' "${PNPM_LOG}"
expect 0 "and at the root, beside its Vite plugin" \
    grep -qE '^add --save-dev --workspace-root .* tailwindcss( |$)' "${PNPM_LOG}"

expect 2 "a directory that is not the template is an error, not drift" \
    .devtools/scripts/template-sync.sh --check --from "${work}"
expect 2 "an unknown flag is an error" .devtools/scripts/template-sync.sh --nope
expect 2 "and so is a flag without its value" .devtools/scripts/template-sync.sh --from
expect 0 "--help prints the usage" .devtools/scripts/template-sync.sh --help
cp "${work}/out" "${work}/help.out"
expect 0 "from the script's header" grep -q '^Usage: template-sync.sh' "${work}/help.out"

echo "github-setup"
# A gh that answers from GH_REPO_JSON and records every call that would change something.
mkdir -p "${work}/bin" "${work}/settings/.devtools"
cat >"${work}/bin/gh" <<'GH'
#!/usr/bin/env bash
case "$1 $2" in
    "repo view") [[ -n "${GH_REPO_JSON:-}" ]] && echo "${GH_REPO_JSON}" || exit 1 ;;
    "api repos/acme/widget/environments/"*) exit 1 ;;
    "label list") printf '%s' "${GH_LABELS:-}" ;;
    *) echo "$*" >>"${GH_LOG}" ;;
esac
GH
chmod +x "${work}/bin/gh"
# Stands in for studiobimo/.github's script, which needs the real API.
cat >"${work}/settings/.devtools/repo-settings.sh" <<'SHARED'
echo "shared ORG=${ORG} $*" >>"${GH_LOG}"
SHARED
export PATH="${work}/bin:${PATH}" GH_LOG="${work}/gh.log"
export GH_REPO_JSON='{"nameWithOwner":"acme/widget","description":"","viewerCanAdminister":true}'
setup=(.devtools/scripts/github-setup.sh --from "${work}/settings")
called() { grep -qxF -- "$1" "${GH_LOG}"; }

: >"${GH_LOG}"
expect 1 "--check reports what is missing" env DESC="A widget." ENVS=development "${setup[@]}" --check
expect 0 "and asks the shared script only to compare" called "shared ORG=acme --check widget"
expect 1 "and changes nothing" grep -qv '^shared ' "${GH_LOG}"

: >"${GH_LOG}"
expect 0 "applies the setup" env DESC="A widget." ENVS=development "${setup[@]}"
expect 0 "runs the shared settings for this repository" called "shared ORG=acme widget"
expect 0 "sets the description" called "repo edit acme/widget --description A widget."
expect 0 "creates the environment" called "api -X PUT repos/acme/widget/environments/development"
expect 0 "creates the label ci-project reads" \
    called "label create ci:full --repo acme/widget --description Run the full CI now, with full test suites"
expect 0 "and the label repo-health reads" \
    called "label create repo-health-config-change --repo acme/widget --description A reviewer allows this pull request to change an analyser config"

: >"${GH_LOG}"
both_labels=$'ci:full\nrepo-health-config-change'
expect 0 "leaves the description alone unless asked" env GH_LABELS="${both_labels}" "${setup[@]}"
expect 1 "so nothing but the shared script ran" grep -qv '^shared ' "${GH_LOG}"

: >"${GH_LOG}"
expect 0 "creates only the label that is missing" env GH_LABELS=ci:full "${setup[@]}"
expect 0 "the repo-health label, when ci:full is already there" \
    called "label create repo-health-config-change --repo acme/widget --description A reviewer allows this pull request to change an analyser config"
expect 1 "and not ci:full again" grep -qF 'label create ci:full' "${GH_LOG}"
expect 2 "refuses an environment name that is not one" env ENVS='a/b' "${setup[@]}"
expect 2 "refuses without admin rights" \
    env GH_REPO_JSON='{"nameWithOwner":"acme/widget","description":"","viewerCanAdminister":false}' "${setup[@]}"
expect 2 "refuses a repository that is not on GitHub" env GH_REPO_JSON= "${setup[@]}"
expect 2 "an unknown flag is an error" .devtools/scripts/github-setup.sh --nope
expect 2 "and so is a flag without its value" .devtools/scripts/github-setup.sh --ref

echo "agent-guard"
# A mise that answers `mise exec -- lefthook ...` as the org's jobs would, and logs each job.
mkdir -p "${work}/guard"
cat >"${work}/guard/mise" <<'MISE'
#!/usr/bin/env bash
[[ "$1 $2 $3" == "exec -- lefthook" ]] || exit 127
case "$4" in
    version) [[ -z "${GUARD_NOT_SET_UP:-}" ]] ;;
    run)
        job="$7"
        echo "${job} BRANCH_NAME=${BRANCH_NAME:-} PR_BASE=${PR_BASE:-}" >>"${GUARD_LOG}"
        if [[ "${job}" == branch-name && ! "${BRANCH_NAME}" =~ ^[a-z]+/[a-z0-9*-]+$ ]] \
            || [[ "${job}" == pr-size && -n "${GUARD_TOO_BIG:-}" ]]; then
            echo "🥊 ${job}"
            exit 1
        fi
        ;;
esac
MISE
chmod +x "${work}/guard/mise"
export GUARD_LOG="${work}/guard.log"
# guard [VAR=value ...] <command>: the call as Claude Code hands it to the hook.
guard() {
    local vars=()
    while [[ $# -gt 1 ]]; do vars+=("$1"); shift; done
    jq -n --arg command "$1" '{tool_input: {command: $command}}' \
        | env PATH="${work}/guard:${PATH}" ${vars[@]+"${vars[@]}"} .devtools/scripts/agent-guard.sh
}
guarded() { grep -qxF -- "$1" "${GUARD_LOG}"; }

expect 0 "lets a Conventional Branch through" guard 'git switch -c feat/new-thing'
expect 2 "blocks git switch -c with any other name" guard 'git switch -c New_Thing'
expect 2 "and git checkout -b, after other flags" guard 'git checkout -q -b New_Thing main'
expect 2 "and git worktree add -b" guard 'git worktree add ../elsewhere -b New_Thing'
expect 2 "and git branch <name>" guard 'git branch New_Thing'
expect 0 "but not git branch -d" guard 'git branch -d New_Thing'
expect 2 "and a rename to a bad name" guard 'git branch -m feat/old New_Thing'
expect 0 "judging the new name, not the old" guard 'git branch -m Old_Thing feat/new-thing'
expect 2 "and every layer gh stack adds" guard 'gh stack add feat/fine New_Thing'
: >"${GUARD_LOG}"
expect 0 "reads a * as a name, never a glob" guard 'gh stack add feat/*'
expect 0 "so it checks that one name" guarded 'branch-name BRANCH_NAME=feat/* PR_BASE='
expect 0 "lets a push through when the size check passes" guard 'git push -u origin HEAD'
expect 2 "blocks it when it does not" guard GUARD_TOO_BIG=1 'git push'
expect 2 "and gh pr create, after another command" guard GUARD_TOO_BIG=1 'cd here && gh pr create --fill'
: >"${GUARD_LOG}"
expect 0 "measures a pull request against the base it names" guard 'gh pr create --fill --base feat/lower'
expect 0 "by passing that base to the job" guarded 'pr-size BRANCH_NAME= PR_BASE=feat/lower'
expect 0 "lets --help through" guard GUARD_TOO_BIG=1 'git push --help'
expect 0 "reads only the first line" guard GUARD_TOO_BIG=1 $'cat <<EOF\ngit push\nEOF'
expect 0 "lets everything through before setup" guard GUARD_NOT_SET_UP=1 'git switch -c New_Thing'

echo "init"
proj="${work}/proj"
copy "${proj}"
cd "${proj}"
# No repository on GitHub from here on, so init has to finish without one.
export GH_REPO_JSON=
expect 1 "refuses without a name" env SLUG=my-project DESC=x .devtools/scripts/init.sh
expect 1 "refuses a slug that is not kebab-case" \
    env NAME=x SLUG=My_Project DESC=x .devtools/scripts/init.sh
expect 0 "initialises a project" \
    env NAME="My Project" SLUG=my-project DESC="Does one thing & does it well." .devtools/scripts/init.sh
cp "${work}/out" "${work}/init.out"
expect 0 "says so when GitHub could not be set up" grep -q 'GitHub is not set up' "${work}/init.out"
expect 0 "names the project" grep -qx '# My Project' README.md
expect 0 "keeps punctuation in the description" grep -qxF 'Does one thing & does it well.' README.md
expect 1 "leaves no placeholder behind" \
    grep -rIlF --exclude-dir=.git -e "${PLACEHOLDER_NAME}" -e "${PLACEHOLDER_SLUG}" -e "${PLACEHOLDER_DESC}" .
expect 1 "leaves no init region behind" grep -rIl --exclude-dir=.git "template:${INIT_BLOCK}" .
expect 1 "removes .template/" test -e .template
expect 1 "removes itself" test -e .devtools/scripts/init.sh
expect 0 "keeps the GitHub setup for later runs" test -x .devtools/scripts/github-setup.sh
expect 1 "removes the template-only make targets" grep -q '^init:\|^test:' .devtools/Makefile
expect 1 "refuses to run twice" env NAME=x SLUG=x DESC=x "${template}/.devtools/scripts/init.sh"
expect 0 "is born in step with the template" \
    .devtools/scripts/template-sync.sh --check --from "${src}" --ref v9.9.9

if ((failures > 0)); then
    echo "${failures} failed" >&2
    exit 1
fi
echo "All passed"
