# Managed by studiobimo/project-template (profile cloudflare); change it there.
# vite.mk includes it. Cloudflare's own targets, and its part of the shared ones.

WRANGLER = $(APP_PNPM) exec wrangler

# An app has a Worker when it has a worker/ directory. Without one it is static assets only:
# wrangler.jsonc has no `main`, and there is nothing to type or to test but the site.
WORKER_DIR = $(wildcard $(ROOT)/$(APP_DIR)/worker)

# With a Worker, the plugin builds the client into dist/client and the Worker beside it. Only
# the client is downloaded by browsers, so only it has a budget. Without one it builds the
# site into dist/ itself.
BUNDLE_DIR = $(if $(WORKER_DIR),dist/client,dist)
TSC_PROJECTS += $(if $(WORKER_DIR),worker)

.PHONY: types types-app deploy deploy-app deploy-tools

MSG_TOOL_MISMATCH = $(GLYPH_FAIL) this build image runs node $(1) and pnpm $(2), and mise.toml pins \
	node $(call pinned-version,node) and pnpm $(call pinned-version,pnpm): set the build variables \
	NODE_VERSION and PNPM_VERSION to those

# The Env type is generated, not committed. Secret names come from .dev.vars.example, so CI,
# which has no .dev.vars, types the same Env as a laptop does.
types: ## Generate each Worker's Env type, worker/worker-configuration.d.ts, from wrangler.jsonc
	$(call each-app,types-app)

types-app:
	$(if $(WORKER_DIR),$(WRANGLER) types worker/worker-configuration.d.ts --env-file .dev.vars.example,@:)

typecheck-app: types-app

# The plugin writes the chosen environment's config into dist/ at build time, and wrangler
# deploys what dist/ says. Building and deploying in one target is what keeps a development
# build from going out under the production name. An app that fails stops the rest.
deploy: deploy-branch deploy-tools ## Build every app for ENV (development or production) and deploy it
	$(call each-app,deploy-app)

# Without mise, as on Workers Builds, node and pnpm are whatever the image provides, and a
# deploy built with other versions than CI tested must not ship.
deploy-tools:
	@[ -n "$(HAS_MISE)" ] || { node="$$(node -p process.versions.node)"; pnpm="$$(pnpm --version)"; \
		[ "$${node}" = "$(call pinned-version,node)" ] && [ "$${pnpm}" = "$(call pinned-version,pnpm)" ] || { \
		echo "$(call MSG_TOOL_MISMATCH,$${node},$${pnpm})" >&2; exit 1; }; }

deploy-app:
	CLOUDFLARE_ENV=$(ENV) $(MAKE) --no-print-directory build-app
	$(WRANGLER) deploy
