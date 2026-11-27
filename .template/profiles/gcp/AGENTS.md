<!-- markdownlint-disable-file MD041 -- only the block is synced, into a full AGENTS.md -->
<!-- >>> template:gcp -->
## Hosting: Google Cloud Run

The `gcp` profile keeps this section, `.devtools/host/` and `deploy.yml` in step with the
template, on top of the `gcp-infra` profile, which has to be listed before it. The shared
Vite, Vitest, ESLint and make configs load their Cloud Run parts from there, so the project's
own config files never name the host. `Dockerfile`, `.gcloudignore`, `server/` and `infra/`
are the project's. In a workspace `server/` sits in `APP_DIR` and the others stay at the root,
where the `Dockerfile` copies `<APP_DIR>/dist` into the image.

- **One service serves the app.** `server/site.ts` answers `/api/*` with the Hono app in
  `server/app.ts` and serves the client from `dist/client`; any other path gets
  `index.html` for the router. `make -C .devtools dev` runs the API inside the Vite dev
  server, and `make -C .devtools start` runs the production build as Cloud Run does.
- **The build is what ships.** `make -C .devtools build` bundles the server, Hono included,
  into `dist/server/index.mjs`. The image is Node and `dist/`, nothing else: Cloud Build
  receives only the `Dockerfile` and `dist/` (`.gcloudignore`). The client is the same
  build in every environment, so a setting that differs per environment belongs on the
  server, read from `process.env`.
- **Node is one version everywhere.** The `Dockerfile` copies Node from the official
  image's exact tag onto distroless, and `make -C .devtools check` fails unless that tag
  is the `node` in `mise.toml`. Bump them in one commit: a Dependabot PR for the image
  needs the `mise.toml` bump and `make -C .devtools lock` pushed onto it.
- **The services are in `infra/service.tf`:** `<service>-development` and
  `<service>-production`, each running as its runtime account from `gcp-infra`. Requests time
  out after 60 seconds, production runs at most 3 instances and development 2, and a new
  revision gets traffic only once `/api/health` answers.
- **Public unless `members` is set.** Apps are public and development sends
  `X-Robots-Tag: noindex`. For an admin tool, list who may open it as `members` in
  `infra/project.auto.tfvars.json`: Identity-Aware Proxy then signs people in with Google
  and lets only them through, on both services. Change it with
  `make -C .devtools infra-plan` and `infra-apply`.
- **Deploys.** `make -C .devtools deploy ENV=development|production` builds, then has Cloud
  Build make the image and Cloud Run roll it out. It refuses to run from any branch but the
  one its environment ships from: `develop` for development, `main` for production.
  `deploy.yml` runs the same target: on a push to `develop` to development, and to
  production when `release.yml` calls it for a release. A run from Actions defaults to the
  first environment in `DEPLOY_ENVS`. It signs in with the Workload Identity Federation that
  `gcp-infra` sets up.
- **Observability.** Each service runs `gcp-infra`'s OpenTelemetry Collector as a sidecar.
  `server/telemetry.ts` starts the Node SDK when `OTEL_EXPORTER_OTLP_ENDPOINT` is set (on
  Cloud Run, not in dev or tests), and its `observe()` traces every request with `@hono/otel`. The bundle cannot use module-hook instrumentation, so add spans by hand.
  Spans flush before each response, since an idle instance gets no CPU; metrics at most every
  10 seconds. SIGTERM flushes and shuts down.
- **Log with `server/log.ts`,** never `console`: `logger.info(message, fields)` writes Cloud
  Logging JSON carrying the request's trace id, so a log line links to its trace. The request
  line (method, path, status, duration) and unhandled errors are logged for you.
- **Server tests** sit beside the code as `server/**/*.test.ts` and call
  `app.request(path)` in Node.
- **One schema per concept** holds across the boundary: a route validates its input with
  the feature's schema from `src/features/<name>/schema.ts`, or from a workspace's shared
  package.
<!-- <<< template:gcp -->
