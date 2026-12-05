<!-- markdownlint-disable-file MD041 -- only the block is synced, into a full AGENTS.md -->
<!-- >>> template:vite -->
## Web app: Vite

The `vite` profile keeps this section, the shared configs in `.devtools/vite/` and the scripts
beside them in step with the template. A framework profile (`vite-react-tanstack`,
`vite-static`) is listed after it and adds only what is its own. The project's own `vite.config.ts`,
`vitest.config.ts`, `eslint.config.js` and `tsconfig*.json` import or extend those configs and
add only what is particular to it. It builds on the `typescript` profile, which keeps what any
workspace shares: pnpm and its pin, the strict tsconfig flags, the ESLint and Vitest bases these
configs extend, `ci.yml` and the `install`, `eslint`, `knip`, `audit` and `ci` targets.

### Shared configs

- **Vite:** `app({ site, plugins, vendors })` in `.devtools/vite/app.ts` is the whole Vite
  config: tsconfig paths, vendor chunks, the app's plugins, and `%APP_NAME%`-style tokens in
  `index.html` filled from the `site` object. The host's plugin is merged in last.
- **Vitest:** `base(plugins)` in `.devtools/vite/vitest.base.ts` is jsdom with `globals`, tsconfig
  paths and `src/test/setup.ts` when there is one. `projects(plugins)` is that as the `client`
  project, plus the host's.
- **ESLint:** `.devtools/vite/eslint.base.js` exports `base` (the typescript profile's, plus Node
  globals for the config files), `web` (browser globals on top) and `app` (`web` plus the host's
  rules).
- **tsc:** `tsconfig.base.json` adds what a bundler needs to the typescript profile's strict
  flags, and `tsconfig.web.json` is what a browser package extends.
- **Hosting** is another profile's job. Nothing in `src/` should know where the app runs. A
  hosting profile writes `.devtools/host/`, and `hosting()` in `.devtools/vite/hosting.ts` loads
  its Vite plugin, Vitest projects, ESLint rules and make targets from there when it exists.
- **A framework profile** may add `.devtools/vite/framework.mk`, which names the committed files
  a build regenerates in `GENERATED_FILES` (the build fails when it rewrote one), and
  `.devtools/vite/vitest.default.ts`, the config a package without a `vitest.config.ts` is
  tested on.

### Layout

In a workspace the app sits in `APP_DIR`, which `.devtools/Makefile` sets, and its sources are
inside it. Its `package.json` lists what the app imports. The root's lists the tools that
`.devtools/` imports, since those resolve from the root. `.prettierignore` stays at the root.

With more than one app, list them in `APPS` instead (`APPS := apps/admin apps/site`). `build`,
`typecheck`, `budget`, `clean` and the host's `types` and `deploy` then run once per app and stop
at the first that fails; `dev` and `preview` take the first. `APP=apps/site` narrows any of them
to one app. Give an app its own budget with `BUNDLE_DIR@apps/site`, `BUNDLE_CHUNK_KIB@apps/site`
or `BUNDLE_TOTAL_KIB@apps/site`.

`BUNDLE_TOTAL_KIB` counts every `.js` and `.css` file, so splitting a chunk does not lower it. An
app that wants `lazy()` to make room sets `BUNDLE_STARTUP_KIB` (or `BUNDLE_STARTUP_KIB@<app>`),
which replaces the total with what startup loads: the HTML's entry and everything it imports
statically. The whole bundle is still reported, with a warning that never fails the build when it
passes `BUNDLE_TOTAL_KIB`. List in `BUNDLE_STARTUP_MODULES` any module the entry always loads with `import()`,
by its key in the build manifest, such as `src/start-app.tsx`. A startup budget needs
`build: { manifest: true }` in the app's `vite.config.ts`. The chunk limit still covers every
file. A host that uploads the build folder serves the manifest too: on Cloudflare, list `.vite` in
the app's `public/.assetsignore`.

Every other package extends the same presets as the app, so it gets every shared check without
opting in to each. ESLint uses the nearest config to each file, and `make -C .devtools` finds a
package by its `src/`, not from a list:

- **ESLint:** a package's `eslint.config.js` extends one of `.devtools/vite/eslint.base.js`'s
  configs, or the framework profile's.
- **Vitest:** `make test` runs a package with no `vitest.config.ts` on the framework profile's
  `vitest.default.ts`, or on Vitest's own defaults when there is none.
- **tsc:** `make typecheck` runs `tsc -p tsconfig.json --noEmit --incremental` in a package that
  has a `src/`, and fails when it has no `tsconfig.json`. No list to edit. An app's `TSC_PROJECTS`
  are expanded to the configs their `references` name and each one is checked the same way, so a
  rerun only rechecks what changed (`tsc -b` is never incremental with `noEmit`).
- **Apps:** a package with a `vite.config.ts` that is not in `APPS` (or `APP_DIR`) fails
  `make budget`, so an app cannot go without a build and a budget.

### Narrowed CI and the full-only targets

CI can narrow a pull request's checks to what it changes. `ci / validate`, which a draft and the
middle of a stack defer, runs `make -C .devtools ci` with two variables, and a laptop sets neither, so a local `make ci` runs
everything:

| Variable | Meaning |
| --- | --- |
| `AFFECTED_BASE` | `origin/<base>` to narrow tests to what the pull request changed; empty for the full suite |
| `CI_FULL` | `false` when the run was narrowed; anything else, or unset, is a full run |

- **Tests.** `scripts/affected.sh` prints `AFFECTED_BASE` when it is a commit and the diff
  `AFFECTED_BASE...HEAD` (plus uncommitted changes) touches no file that can change every test:
  lockfiles and workspace files, any `package.json`, `mise.toml`, `mise.lock`, `.devtools/`, any
  `tsconfig*.json`, Vite, Vitest, ESLint, knip and jscpd configs, `wrangler.jsonc` and
  `src/test/setup.*`. Then `make test` runs `vitest run --changed <base> --passWithNoTests` in
  each package, which runs the files importing something that changed. Otherwise it prints
  nothing and the whole suite runs. Add a file to its list when a change to it must not be
  narrowed.
- **ESLint, Prettier and tsc** are never narrowed. They keep content caches under
  `node_modules/.cache/` and `.tsbuildinfo` files under `node_modules/.tmp/`, so a rerun is fast
  and a cold CI run costs what it did.
- **End-to-end and other browser suites** (Playwright, memory, first-load and worker budgets)
  run only in a full run. List them in `FULL_CI_TARGETS` instead of as prerequisites of `ci`,
  after the `include`, in `.devtools/Makefile` or a host's `host.mk`:

  ```make
  # before: ci: e2e budget-memory
  FULL_CI_TARGETS += playwright-install e2e budget-memory
  ```

  `ci` runs them, in that order, after its own checks unless `CI_FULL=false`, and says what it
  skipped. Give a target the prerequisites it needs (`e2e: build playwright-install`) rather
  than relying on the order. Pull requests into `main`, pushes and the `ci:full` label are full
  runs; pull requests into `develop` are narrowed. Adding `ci:full` runs the full suites at once.

### Commands

```sh
make -C .devtools install   # the packages pnpm-lock.yaml pins
make -C .devtools dev       # Vite dev server on http://localhost:5173
make -C .devtools ci        # build, types, ESLint, knip, jscpd, Prettier, tests, budget, audit, FULL_CI_TARGETS
make -C .devtools fmt       # Prettier over the web sources
```
<!-- <<< template:vite -->
