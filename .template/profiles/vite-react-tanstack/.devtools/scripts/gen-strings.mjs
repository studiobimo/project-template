import { TOOLCHAIN } from '../typescript/strings.mjs'
import { devtools } from './strings.mjs'

export const gen = 'node .devtools/scripts/gen.mjs'

const pnpmIn = (appDir) => (appDir === '.' ? 'pnpm' : `pnpm --dir ${appDir}`)

export const genMessages = {
  usage: (kinds) => `usage: gen.mjs <${kinds.join('|')}> ...`,
  usageRoute: 'usage: gen.mjs route <path> [--feature <name>]',
  usageFeature: 'usage: gen.mjs feature <name>',
  usageComponent: 'usage: gen.mjs component <name>',
  usageHook: 'usage: gen.mjs hook <name>',
  routeNoSlash: (path) => `a route path starts with /: ${path}`,
  routeBadSegment: (segment, path) => `not a route path segment: '${segment}' in ${path}`,
  noFeature: (name) => `no feature ${name}: run gen.mjs feature ${name} first`,
  noHost: `no hosting profile: list one in .template-profiles, then ${devtools} sync`,
  noWorkspace: (appDir) =>
    `APP_DIR is ${appDir}: list it under packages: at the top of pnpm-workspace.yaml first`
}

export const genNext = {
  route: 'the router plugin adds it to src/routeTree.gen.ts on the next dev or build run',
  feature: (name) => `route it: ${gen} route /${name} --feature ${name}`,
  hostNoInstall: 'install the packages .devtools/host/scaffold.mjs lists',
  appNoInstall: (appDir) =>
    `install the packages listed in .devtools/scripts/gen.mjs (app), then: ${pnpmIn(appDir)} exec vite build`,
  check: `${devtools} check`,
  shadcn: (appDir) =>
    `${pnpmIn(appDir)} exec shadcn init          # the design tokens and components.json, for shadcn/ui`,
  commit: 'git add -A                     # src/routeTree.gen.ts and pnpm-lock.yaml included'
}

export const toolDependencies = (nodeMajor) => [
  'vite',
  '@vitejs/plugin-react',
  '@tanstack/router-plugin',
  'tailwindcss',
  '@tailwindcss/vite',
  TOOLCHAIN.packages.typescript,
  TOOLCHAIN.nodeTypes(nodeMajor),
  ...TOOLCHAIN.packages.test,
  'jsdom',
  ...TOOLCHAIN.packages.lint,
  'eslint-plugin-react-hooks',
  'eslint-plugin-react-refresh',
  'eslint-plugin-jsx-a11y',
  '@tanstack/eslint-plugin-query',
  '@tanstack/eslint-plugin-router',
  'eslint-plugin-i18next',
  'prettier',
  TOOLCHAIN.packages.knip
]
