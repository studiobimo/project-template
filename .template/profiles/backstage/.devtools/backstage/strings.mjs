import { basename } from 'node:path'

import { GEN } from '../typescript/strings.mjs'

const DEVTOOLS = GEN.commands.devtools

export const BACKSTAGE = {
  dirs: {
    admin: 'apps/admin',
    site: 'apps/site',
    templates: '.devtools/backstage/templates',
    package: 'node_modules/@studiobimo/backstage',
    migrations: 'node_modules/@studiobimo/backstage/migrations'
  },
  templateSuffix: '.tpl',
  package: '@studiobimo/backstage',
  version: '^0.13.1',
  needs: {
    vite: '.devtools/vite.mk',
    host: '.devtools/host/scaffold.mjs',
    makefile: '.devtools/Makefile',
    workspace: 'pnpm-workspace.yaml'
  },
  defaultSite: 'hono',
  spa: {
    generator: '.devtools/scripts/gen.mjs',
    entry: 'src/main.tsx',
    unusedDependencies: ['hono'],
    replacedAtRoot: ['knip.json', '.prettierignore'],
    replaced: [
      'index.html',
      'vite.config.ts',
      'wrangler.jsonc',
      '.dev.vars.example',
      'worker/tsconfig.json',
      'worker/index.ts',
      'worker/index.test.ts',
      'src/main.tsx',
      'src/router.test.tsx',
      'src/routes/index.tsx',
      'src/locales/en/common.json'
    ]
  },
  tokens: {
    sitePackage: '__SITE_PACKAGE__',
    root: '__ROOT__',
    options: '__OPTIONS__',
    imports: '__IMPORTS__',
    entry: '__CLIENT_ENTRY__'
  },
  ports: { site: 5173, admin: 5174 },
  workspacePackages: ['apps/*', 'packages/*'],
  rootScripts: {
    lint: 'eslint --max-warnings=0 .',
    format: "prettier --write '**/*.{js,mjs,cjs,jsx,ts,tsx,css,html}'"
  },
  appScripts: { dev: 'vite', build: 'vite build', preview: 'vite preview', test: 'vitest' },
  siteExports: { './registry': './src/blocks/registry.ts' },
  dependencies: {
    site: ['@studiobimo/backstage', 'react', 'react-dom', 'zod'],
    siteDev: ['@types/react', '@types/react-dom'],
    admin: ['@studiobimo/backstage', 'react', 'react-dom']
  },
  placeholders: {
    id: '0'.repeat(32),
    databaseId: '00000000-0000-0000-0000-000000000000',
    host: (slug, env) => `${env === 'production' ? '' : `${env}.`}${slug}.example.com`
  },
  local: { siteUrl: 'http://localhost:5173', adminOrigin: 'http://localhost:5174' },
  dev: { health: '/api/health', attempts: 120, intervalMs: 500 },
  workerDir: (slug, dir) => `dist/${`${slug}-${basename(dir)}`.replaceAll('-', '_')}`,
  workerChunkKib: 1024,
  rateLimit: { firstNamespace: 1001, limit: 5, period: 60 },
  formatted: /\.(js|mjs|ts|tsx|css)$/
}

export const SAY = {
  badSite: (site, sites) => `no site flavour ${JSON.stringify(site)}: choose ${sites.join(' or ')}`,
  missing: (what, hint) => `${what} is missing: ${hint}`,
  hints: {
    vite: `list vite-react-tanstack and cloudflare in .template-profiles, then ${DEVTOOLS} sync`,
    apps: (dirs) => `set APPS := ${dirs.join(' ')} in .devtools/Makefile, above include vite.mk`,
    packages: (globs) =>
      `list ${globs.join(' and ')} under packages: at the top of pnpm-workspace.yaml`
  },
  notReady: (url) => `the admin did not answer ${url}: the site was not started`,
  running: ({ siteUrl, adminOrigin }) => `site ${siteUrl}  admin ${adminOrigin}`,
  taken: (dir) => `${dir} exists already: this generator writes a project once`,
  next: (devtools) => [
    `pnpm exec wrangler d1 create <name>      # then database_id in apps/admin/wrangler.jsonc, each env`,
    `pnpm exec wrangler kv namespace create SITE   # the id in both wrangler.jsonc files, each env`,
    `pnpm exec wrangler r2 bucket create <name>-media`,
    `${devtools} check`,
    `${devtools} backstage-dev               # local migrations, the admin, then the site`
  ]
}
