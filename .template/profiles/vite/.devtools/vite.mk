# Managed by studiobimo/project-template (profile vite); change it there.
# Include it from Makefile, after base.mk, and add the project's own targets (and their
# .PHONY) there. This profile builds on the typescript profile, so it includes typescript.mk
# first: install, eslint, knip, audit, ci, check, lock, the pnpm and cache variables and
# FULL_CI_TARGETS are typescript.mk's, and this file sets what build, typecheck, test and clean
# run through its *_CMD variables. A framework profile's .devtools/vite/framework.mk and a
# hosting profile's .devtools/host/host.mk are included at the end, when there are any: the
# first names what the build generates, the second adds deploy targets, more tsc projects and
# its own checks, and may move BUNDLE_DIR, since a host's plugin can put the client build
# somewhere else.

ifndef TYPESCRIPT_MK
include $(ROOT)/.devtools/typescript.mk
endif

# The app's directory, from the repository's root. A workspace sets APP_DIR in Makefile, above
# the line that includes this file, or lists every app in APPS when it has more than one. These
# expand when a recipe runs, so make and gen.mjs, which finds the line anywhere in Makefile,
# still agree if it ends up below.
#
# build, typecheck, budget, clean and a host's types and deploy run once per app in APP_LIST,
# each as <target>-app with APP_DIR set to that app. dev and preview take the first app.
# APP=<dir> narrows any of them to one app: make -C .devtools build APP=apps/site.
APPS ?=
APP_DIR ?= $(or $(APP),$(firstword $(APPS)),.)
APP_LIST = $(or $(APP),$(APPS),$(APP_DIR))
APP_CD = cd $(ROOT)/$(APP_DIR)
APP_PNPM = $(APP_CD) && $(MISE_EXEC) pnpm
each-app = @for app in $(APP_LIST); do $(MAKE) --no-print-directory APP_DIR="$${app}" $(1) || exit 1; done

# The bundle budget. Raise a number in the project's Makefile, in the same pull request as
# the change that needs it, so the growth is reviewed rather than discovered. One app can
# have its own: BUNDLE_DIR@apps/site := dist/worker, BUNDLE_TOTAL_KIB@apps/site := 200.
# BUNDLE_STARTUP_KIB counts only what startup loads, in place of BUNDLE_TOTAL_KIB: the HTML's
# entry, BUNDLE_STARTUP_MODULES (manifest keys the entry always loads with import()) and
# everything those import statically. It needs build.manifest in vite.config.ts.
# BUNDLE_TOTAL_KIB then only warns.
per-app = $(or $($(1)@$(APP_DIR)),$($(1)))
BUNDLE_DIR ?= dist
BUNDLE_CHUNK_KIB ?= 450
BUNDLE_TOTAL_KIB ?= 550
BUNDLE_STARTUP_KIB ?=
BUNDLE_STARTUP_MODULES ?=

# The tsc projects of an app, from APP_DIR: its tsconfig.json references the app's and the
# configs', and a hosting profile adds its own. Recursive, so a host can name one only the apps
# that have it get. Every other workspace package is found by its
# src/ and checked on its own tsconfig.json. Each config a project references is checked by
# `tsc -p <config> --noEmit --incremental`, which keeps a .tsbuildinfo under node_modules/.tmp/
# (`tsc -b` is never incremental with noEmit), so only what changed is checked again.
TSC_PROJECTS = .

# The narrowing base: scripts/affected.sh prints a git ref when CI may run only the tests a pull
# request affects, from AFFECTED_BASE (origin/<base>), and nothing when everything has to run.
# CI_FULL=false is CI saying it narrowed. Neither is set on a laptop, so `make ci` runs it all.
AFFECTED_SCRIPT := $(ROOT)/.devtools/scripts/affected.sh
AFFECTED_REF = $$($(AFFECTED_SCRIPT))

# Prettier's cache is a file, and its own default is this file in a directory of its own: a
# hook's plain `prettier --cache` reads it there, so the Makefile must not make the directory a file.
PRETTIER_CACHE := $(CACHE_DIR)/prettier/.prettier-cache

# The checks every workspace package gets, by what it has: scripts/packages.mjs runs in each
# one. They tell the apps from the other packages by ALL_APPS, which APP does not narrow.
PACKAGES = $(PNPM) --recursive exec node $(ROOT)/.devtools/scripts/packages.mjs
ALL_APPS = $(or $(APPS),$(APP_DIR))

# Prettier and ESLint run from the root, as the hooks do, so they cover a workspace's every
# package. Prettier only formats the web sources. Markdown, YAML and JSON belong to the shared
# hooks, and many of those files are managed: formatting them here would be drift.
PRETTIER_FILES := '**/*.{js,mjs,cjs,jsx,ts,tsx,css,html}'

# A hosting profile deploys to these environments, and each ships from one branch, so a laptop
# cannot put a feature branch on production. Its deploy target takes ENV=<one of them>; the
# recipe line stops it unless it was given one. A project that has no development environment
# or develop branch sets DEPLOY_ENVS := production in Makefile; the first one listed is the
# default of deploy.yml's manual run.
DEPLOY_ENVS ?= development production
DEPLOY_BRANCH_development := develop
DEPLOY_BRANCH_production := main
space := $(subst ,, )
deploy-env-pattern = $(subst $(space),|,$(strip $(DEPLOY_ENVS)))
require-deploy-env = @case "$(ENV)" in $(deploy-env-pattern)) ;; \
	*) echo "$(MSG_DEPLOY_USAGE)" >&2; exit 1 ;; esac

GENERATED_FILES ?=
MSG_GENERATED_STALE = $(GLYPH_FAIL) $(strip $(GENERATED_FILES)) was stale and the build rewrote it: commit it
MSG_DEPLOY_USAGE = $(GLYPH_FAIL) usage: $(DEVTOOLS) deploy ENV=$(deploy-env-pattern)

deploy-envs:
	@echo $(DEPLOY_ENVS)

# A checkout of a push is detached, so git names no branch there. A run from Actions has the
# branch it started on in GITHUB_REF_NAME, and one from Workers Builds in WORKERS_CI_BRANCH.
deploy-branch:
	$(require-deploy-env)
	@branch=$${GITHUB_REF_NAME:-$${WORKERS_CI_BRANCH:-$$(git branch --show-current)}}; \
	[ "$$branch" = "$(DEPLOY_BRANCH_$(ENV))" ] || { \
		echo "$(GLYPH_FAIL) $(ENV) ships from $(DEPLOY_BRANCH_$(ENV)), not $$branch" >&2; \
		exit 1; }

.PHONY: deploy-envs dev build-app preview typecheck-app fmt fmt-check budget budget-app playwright-install clean-app deploy-branch

# What the typescript profile's build, typecheck, test, clean and lock targets run here: once
# per app, and through scripts/packages.mjs for the packages. Build comes before typecheck: a
# route added without running the dev server only exists in the route tree once the build has
# written it. Vite builds, so no package needs scripts for them, and the tests narrow to what a
# pull request changed through scripts/affected.sh, not through Turborepo.
BUILD_CMD = $(call each-app,build-app)
TYPECHECK_CMD = $(call each-app,typecheck-app) && $(PACKAGES) typecheck $(ALL_APPS)
TEST_CMD = @export AFFECTED_REF="$(AFFECTED_REF)"; $(PACKAGES) test
CLEAN_CMD = $(call each-app,clean-app)

dev: ## Vite dev server
	$(APP_PNPM) exec vite

# A framework's plugin may regenerate a committed file on every build, and the framework
# profile lists it in GENERATED_FILES. If the build changed it, the one in git was stale: fail,
# so the new one gets committed.
generated-hash = git hash-object $(GENERATED_FILES) 2>/dev/null || true

build-app:
	@$(APP_CD) && before="$$($(generated-hash))" \
		&& $(MISE_EXEC) pnpm exec vite build \
		&& after="$$($(generated-hash))" \
		&& if [ "$${before}" != "$${after}" ]; then \
			echo "$(MSG_GENERATED_STALE)" >&2; exit 1; \
		fi

preview: build-app ## Serve the production build locally
	$(APP_PNPM) exec vite preview

typecheck-app:
	$(APP_PNPM) exec node $(ROOT)/.devtools/scripts/packages.mjs tsc $(TSC_PROJECTS)

fmt: ## Format the web sources with Prettier
	$(PNPM) exec prettier --write --cache --cache-strategy content --cache-location $(PRETTIER_CACHE) \
		--log-level=warn $(PRETTIER_FILES)

fmt-check: ## Fail on web sources Prettier would change
	$(PNPM) exec prettier --check --cache --cache-strategy content --cache-location $(PRETTIER_CACHE) \
		--log-level=warn $(PRETTIER_FILES)

budget: ## Fail if a client chunk or the whole bundle of any app outgrows its budget (after build)
	$(PACKAGES) apps $(ALL_APPS)
	$(call each-app,budget-app)

budget-app:
	$(APP_CD) && $(MISE_EXEC) node $(ROOT)/.devtools/scripts/bundle-budget.mjs \
		--dir $(call per-app,BUNDLE_DIR) --chunk-kib $(call per-app,BUNDLE_CHUNK_KIB) \
		--total-kib $(call per-app,BUNDLE_TOTAL_KIB) \
		$(addprefix --startup-kib ,$(call per-app,BUNDLE_STARTUP_KIB)) \
		$(addprefix --startup-module ,$(call per-app,BUNDLE_STARTUP_MODULES))

# For a project that runs Playwright. GitHub's runners set CI, and lack the browser's system
# libraries. The tests run headless, so CI skips the full Chrome that `chromium` also downloads.
PLAYWRIGHT_BROWSER ?= chromium

playwright-install: ## Install the browser Playwright drives
	$(APP_PNPM) exec playwright install $(if $(CI),--with-deps --only-shell) $(PLAYWRIGHT_BROWSER)

CI_STEPS += fmt-check budget

clean-app:
	$(APP_CD) && rm -rf dist coverage node_modules/.tmp node_modules/.vite

-include $(ROOT)/.devtools/vite/framework.mk
-include $(ROOT)/.devtools/host/host.mk
