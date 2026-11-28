<!-- markdownlint-disable-file MD041 -- only the block is synced, into a full AGENTS.md -->
<!-- >>> template:backstage -->
## Content: Backstage

The `backstage` profile keeps this section, `.devtools/backstage.mk` and `.devtools/backstage/`
in step with the template, on top of `typescript`, `vite-react-tanstack` and `cloudflare`, listed
in that order before it. Set `APPS := apps/site apps/admin` in `.devtools/Makefile` above
`include vite.mk`, add `include backstage.mk` after it, and run
`make -C .devtools backstage-gen SITE=hono|spa` once; from then on `apps/` is the project's.

- **Two Workers.** `apps/site` is the public site, `apps/admin` the editors' app: the package's
  own build, so the admin has no client source here. Its `vite.config.ts` sets `publicDir` to
  `node_modules/@studiobimo/backstage/dist/client`, which the Cloudflare plugin ships as the
  admin's assets, and its `wrangler.jsonc` assets block comes from the package's `ADMIN_ASSETS`.
- **One registry.** The admin imports `apps/site/src/blocks/registry.ts` through the site's
  `./registry` export: blocks, layouts, slots, settings and locales are defined there and nowhere
  else. Keep it free of components and CSS, because the admin bundles it. A block an editor can
  pick needs its schema in `schemas.ts`, a `defineBlock`, a component in `component-map.ts`, a
  sample in `samples.ts` and a thumbnail in `thumbnails.ts`; `worker/registry.test.ts` fails
  without them.
- **Publishing goes through KV.** Editors publish in the admin, the site reads `SITE`, and calls
  the admin through the `ADMIN` service binding (`AdminEntrypoint`), `<name>-admin-<env>` in
  each environment. Both share the `SITE` and `MEDIA` bindings. The ids in `wrangler.jsonc` are
  placeholders: create the D1 database, KV namespace and R2 bucket per environment and put them
  in.
- **Observability.** Both `wrangler.jsonc` files take the `cloudflare` profile's logs and traces, restated in each environment.
- **Migrations come from the package.** `make -C .devtools migrate` applies them locally,
  `REMOTE=1` to the deployed database, `ENV=<env>` for an environment. Run it after every
  package upgrade.
- **Local dev.** `make -C .devtools backstage-dev` applies the migrations, starts the admin
  (5174) and, once `/api/health` answers, the site (5173). Both keep D1, KV and R2 in the shared
  `.dev-state`, and two runtimes opening it at the same moment fail with `SQLITE_BUSY`, so never
  start them together by hand.
- **Two site flavours.** `hono` renders every page on the server. `spa` is the usual Vite, React
  and TanStack app whose Worker is still `createSite`, with `client` set: the server renders the
  head, layout and slots around an empty mount, and embeds the page as `#backstage-content`. The
  client (`src/main.tsx`) seeds TanStack Query from it, so the first load makes no request, and
  `src/routes/$.tsx` fetches `/api/content/*` on navigation and renders with `Blocks`. The site's
  `wrangler.jsonc` keeps plain `assets`, with no SPA fallback and no `run_worker_first`, so every
  content path reaches the Worker. `vite.config.ts` builds the client first, with a manifest, and
  `worker/manifest.ts` reads it. The block components are shared by both sides: keep them free of
  Worker and DOM-only code.
- **The bundle budget** measures the Worker, `dist/<name>_<app>`, where the client is the
  package's (the admin) or absent (`hono`), and `dist/client` for the `spa` site. The
  `BUNDLE_*@apps/...` lines in `.devtools/Makefile` set it.
- **The package is private.** `.npmrc` maps `@studiobimo` to GitHub Packages and holds no
  credential; the cooldown excludes `@studiobimo/*`. Install with
  `pnpm_config__auth='{"https://npm.pkg.github.com/":{"@":{"authToken":"<read:packages>"}}}'`
  in the environment, never in a file.
<!-- <<< template:backstage -->
