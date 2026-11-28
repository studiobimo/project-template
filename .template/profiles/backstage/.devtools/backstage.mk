# Managed by studiobimo/project-template (profile backstage); change it there.
# Include it from Makefile after vite.mk, with APPS := apps/site apps/admin above that include.
# The package's own make target, migrate, comes from node_modules once the admin has installed it.

SITE ?= hono

.PHONY: backstage-gen backstage-dev

backstage-gen: ## Once: the admin and site Workers, the starter registry and the site flavour (SITE=hono|spa)
	$(MISE_EXEC) node $(ROOT)/.devtools/backstage/gen.mjs --site $(SITE)

# The admin starts first and the site once it answers: two dev servers opening the shared
# .dev-state at the same moment fail on SQLite's lock.
backstage-dev: migrate ## Apply the local migrations, then run the admin and, once it answers, the site
	$(MISE_EXEC) node $(ROOT)/.devtools/backstage/dev.mjs

-include $(ROOT)/apps/admin/node_modules/@studiobimo/backstage/backstage.mk
