<!-- markdownlint-disable-file MD041 -- only the block is synced, into a full AGENTS.md -->
<!-- >>> template:cloudflare -->
## Hosting: Cloudflare Workers

The `cloudflare` profile keeps this section and `.devtools/host/` in step with the template.
The shared Vite, Vitest, ESLint and make configs of the `vite` profile load their Cloudflare
parts from there, so the project's own config files never name the host. `wrangler.jsonc`,
`.dev.vars.example` and `worker/` are the project's. In a workspace they sit in each app's
directory (`APP_DIR`, or every entry of `APPS`), so run `wrangler` there.

- **One Worker serves the app.** Static files come from `dist/client`, and any path that is
  not a file falls back to `index.html` for the router. Only `/api/*` runs the Hono app in
  `worker/index.ts`. `make -C .devtools dev` runs it in workerd beside the client, with
  the bindings in `wrangler.jsonc` simulated locally. Every app keeps that local D1, KV and R2
  in `.dev-state/` at the repository's root, so in a workspace each app sees what another
  wrote. Give other local `wrangler` commands `--persist-to <root>/.dev-state` to reach it.
- **No Worker is fine.** An app with no `worker/` directory is static assets only, as a
  `vite-static` site is. Its `wrangler.jsonc` has no `main` and no `run_worker_first`, just
  `name`, `compatibility_date`, `assets` (`not_found_handling`: `404-page`, or
  `single-page-application` for a client router) and the environments. The plugin builds the
  site into `dist/` instead of `dist/client`, so the bundle budget reads `dist`, and `types`,
  the `worker` tsc project and the Worker tests do nothing. `deploy` and `deploy.yml` are the
  same, and `wrangler deploy --dry-run` in the app's directory, after a build, lists what would
  upload.
- **Environments.** The top level of `wrangler.jsonc` is local development. Deploys go to
  `env.development` or `env.production`, as `<name>-development` and `<name>-production`.
  Neither inherits bindings or vars from the top level, so restate them in each. A project
  with no development environment or `develop` branch sets `DEPLOY_ENVS := production` in
  `.devtools/Makefile`, and keeps only `env.production`.
- **Deploy with `make -C .devtools deploy ENV=<env>`.** The environment is fixed when the
  app is built, not when it is deployed. The target builds and deploys in one step;
  `wrangler deploy` after a plain build ships local development's bindings. It refuses to
  run from any branch but the one its environment ships from: `develop` for development,
  `main` for production.
- **`deploy.yml` runs the same target:** on a push to `develop` to development, and to
  production when `release.yml` calls it for a release. A run from Actions defaults to the
  first environment in `DEPLOY_ENVS`. It needs a repository variable,
  `CLOUDFLARE_ACCOUNT_ID`, and in each of its GitHub environments a `CLOUDFLARE_API_TOKEN`
  secret, from the "Edit Cloudflare Workers" template and limited to the account.
- **Or Workers Builds runs it**, with no Cloudflare credential in GitHub: connect the repo
  to each Worker, set its branch to the environment's, and its deploy command to
  `make -C .devtools deploy ENV=<env>`. The image has no mise, so the target uses its node
  and pnpm, and refuses to deploy unless they are the ones `mise.toml` pins: set the build
  variables `NODE_VERSION` and `PNPM_VERSION` to match. Use one of the two, never both, or
  every push deploys twice.
- **Every request is logged and traced.** `wrangler.jsonc` turns on Workers Logs (with
  invocation logs) and automatic tracing at full sampling, restated in each environment.
  `worker/log.ts` logs each `/api` request and error as one JSON line, with `cf-ray` and
  `traceparent`, so Workers Logs indexes the fields. Log through it, not `console.*`. To
  export to an external backend, create an OTLP destination in the dashboard and name it in
  `observability.traces.destinations` and `observability.logs.destinations`.
- **Secrets** are never committed. List their names in `.dev.vars.example`. Put local
  values in `.dev.vars`, and deployed ones with
  `pnpm exec wrangler secret put <NAME> --env <env>`.
- **The `Env` type** is `worker/worker-configuration.d.ts`, generated from `wrangler.jsonc`
  by `make -C .devtools types` and ignored by git. `typecheck` runs it first.
- **Worker tests** sit beside the code as `worker/**/*.test.ts`. They call
  `app.request(path, init, env)` with `env` from `getPlatformProxy()`, and run in Node, not
  workerd. Code that imports a `cloudflare:*` module is tested through its binding.
- **One schema per concept** holds across the boundary: a route validates its input with
  the feature's schema from `src/features/<name>/schema.ts`, or from a workspace's shared
  package.
<!-- <<< template:cloudflare -->
