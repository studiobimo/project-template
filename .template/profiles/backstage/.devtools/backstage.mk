# Managed by studiobimo/project-template (profile backstage); change it there.
# Include it from Makefile after vite.mk, with APPS := apps/site apps/admin above that include.
# The package's own make target, migrate, comes from node_modules once the admin has installed it.

SITE ?= hono

.PHONY: backstage-gen

backstage-gen: ## Once: the admin and site Workers, the starter registry and the site flavour (SITE=hono|spa)
	$(MISE_EXEC) node $(ROOT)/.devtools/backstage/gen.mjs --site $(SITE)

-include $(ROOT)/apps/admin/node_modules/@studiobimo/backstage/backstage.mk
