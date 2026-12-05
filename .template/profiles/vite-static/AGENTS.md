<!-- markdownlint-disable-file MD041 -- only the block is synced, into a full AGENTS.md -->
<!-- >>> template:vite-static -->
## Static site: Vite and TypeScript

The `vite-static` profile keeps this section in step with the template. A static site is HTML,
CSS and TypeScript modules that Vite builds into `dist/`: no framework, no router, no server
code. Everything it shares with other Vite apps comes from the `vite` profile (see its section:
shared configs, `APP_DIR`, narrowed CI, the make targets), which builds on `typescript`. The
profile has no make file or deploy workflow of its own: a hosting profile provides `deploy`.
With `cloudflare` the site is Workers static assets and has no Worker (see its section).

### Layout

```text
index.html           the page; %APP_NAME%, %APP_TITLE%, %APP_DESCRIPTION%, %APP_URL%,
                     %APP_OG_IMAGE%, %APP_THEME_COLOR% and %APP_LOCALE% come from src/config/site.ts
src/main.ts          the entry point, loaded by index.html
src/config/site.ts   the site's name, description and URL
public/              copied to dist/ as they are: robots.txt, _headers, _redirects, favicons
```

A module sits beside its test as `*.test.ts` (Vitest, jsdom, `globals`). Styles are plain CSS
files imported from `src/main.ts`.

### Files the project owns

Each extends a shared config in `.devtools/vite/`. `make -C .devtools typecheck` checks
`tsconfig.json`'s references, and finds a workspace package by its `src/` and `tsconfig.json`.

```ts
// vite.config.ts
import { defineConfig } from 'vite'

import { app } from './.devtools/vite/app.ts'
import { site } from './src/config/site.ts'

export default defineConfig(await app({ site }))
```

```ts
// vitest.config.ts
import { defineConfig } from 'vitest/config'

import { projects } from './.devtools/vite/vitest.base.ts'

export default defineConfig({ test: { projects: await projects() } })
```

```js
// eslint.config.js
import { defineConfig } from 'eslint/config'

import { app } from './.devtools/vite/eslint.base.js'

export default defineConfig([app])
```

```json
// tsconfig.json
{
  "files": [],
  "references": [{ "path": "./tsconfig.app.json" }, { "path": "./tsconfig.node.json" }]
}
```

```json
// tsconfig.app.json
{
  "extends": "./.devtools/vite/tsconfig.web.json",
  "compilerOptions": { "tsBuildInfoFile": "./node_modules/.tmp/tsconfig.app.tsbuildinfo" },
  "include": ["src"]
}
```

```json
// tsconfig.node.json
{
  "extends": "./.devtools/vite/tsconfig.base.json",
  "compilerOptions": {
    "tsBuildInfoFile": "./node_modules/.tmp/tsconfig.node.tsbuildinfo",
    "lib": ["ES2023"],
    "types": ["node"]
  },
  "include": ["vite.config.ts", "vitest.config.ts", ".devtools/vite/*.ts", ".devtools/host/*.ts"]
}
```

- **`package.json`:** `type: module`; devDependencies `vite`, `vitest`, `jsdom`, `typescript`,
  `@types/node`, `eslint`, `@eslint/js`, `typescript-eslint`, `globals`, `prettier` and `knip`,
  plus `@cloudflare/vite-plugin` and `wrangler` with `cloudflare`. A `format` script runs
  Prettier, which `knip` otherwise reports as unused.
- **`knip.json`:** ignore `.devtools/**`, and with `cloudflare` the dependencies only the host's
  config uses (`@cloudflare/vite-plugin`, `wrangler`).
- **`.prettierignore`:** `.devtools/` and `pnpm-lock.yaml`. The managed files are the
  template's to format.
- **`wrangler.jsonc`** (with `cloudflare`): `name`, `compatibility_date`, `assets` with
  `not_found_handling` (`404-page`, or `single-page-application` for a client router) and one
  `env` entry per `DEPLOY_ENVS` name. No `main`, so no `worker/` directory. The build lands in
  `dist/`, which the bundle budget reads.
- **Several sites in one workspace:** set `APP_DIR` or `APPS` as the `vite` section says, and
  point these paths at the repository's `.devtools/`.
<!-- <<< template:vite-static -->
