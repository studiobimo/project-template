#!/usr/bin/env node
import { existsSync, rmSync, writeFileSync } from 'node:fs'
import { basename, dirname, join, relative } from 'node:path'
import { createRequire } from 'node:module'
import { fileURLToPath, pathToFileURL } from 'node:url'
import { parseArgs } from 'node:util'

import { appsOf, deployEnvsOf } from '../scripts/app-dir.mjs'
import { kebab } from '../scripts/slug.mjs'
import { toolDependencies } from '../scripts/strings.mjs'
import { die, inRoot, printNext, templateFiles } from '../typescript/scaffold.mjs'
import { GEN } from '../typescript/strings.mjs'
import { BACKSTAGE, SAY } from './strings.mjs'
import { adminWrangler, siteWrangler } from './wrangler.mjs'

const root = join(dirname(fileURLToPath(import.meta.url)), '..', '..')
const slug = kebab(basename(root))
const { dirs, tokens } = BACKSTAGE
const { read, run: runInRoot, emit, add, patch } = inRoot(root)

const FLAVOURS = {
  hono: {
    templates: ['hono'],
    ownsSite: true,
    dependencies: [],
    devDependencies: [],
    workerBudgets: [dirs.site],
    prepare: async () => {},
    steps: []
  },
  spa: {
    templates: ['spa'],
    ownsSite: false,
    dependencies: [],
    devDependencies: [],
    workerBudgets: [],
    prepare: generateSpaSite,
    steps: [writeRouteTree]
  }
}

const { values } = parseArgs({
  options: { site: { type: 'string', default: BACKSTAGE.defaultSite } }
})
const flavour = FLAVOURS[values.site] ?? die(SAY.badSite(values.site, Object.keys(FLAVOURS)))

const here = (...parts) => join(root, dirs.templates, ...parts)
const toRoot = (dir) => relative(dir, '.') || '.'

const fill = (text, replacements) =>
  Object.entries(replacements).reduce((out, [token, value]) => out.replaceAll(token, value), text)

const templates = (directory, replacements, prefix = '') =>
  Object.fromEntries(
    Object.entries(
      templateFiles(here(directory), BACKSTAGE.templateSuffix, (text) => fill(text, replacements))
    ).map(([path, contents]) => [join(prefix, path), contents])
  )

const json = (value) => `${JSON.stringify(value, null, 2)}\n`

const manifest = (name, extra = {}) => json({ name, private: true, type: 'module', ...extra })

function preflight() {
  const apps = [dirs.site, dirs.admin]
  if (
    !existsSync(join(root, BACKSTAGE.needs.vite)) ||
    !existsSync(join(root, BACKSTAGE.needs.host))
  ) {
    die(SAY.missing(BACKSTAGE.needs.host, SAY.hints.vite))
  }
  if (!apps.every((dir) => appsOf(root).includes(dir))) {
    die(SAY.missing('APPS', SAY.hints.apps(apps)))
  }
  const taken = apps.find((dir) => existsSync(join(root, dir)))
  if (taken) die(SAY.taken(taken))
}

function ensureWorkspace() {
  const text = read(BACKSTAGE.needs.workspace)
  if (/^packages:/m.test(text)) return
  const list = BACKSTAGE.workspacePackages.map((glob) => `  - ${glob}\n`).join('')
  writeFileSync(join(root, BACKSTAGE.needs.workspace), `packages:\n${list}\n${text}`)
}

const nodeMajor = read('mise.toml').match(/^node = "(\d+)/m)?.[1] ?? '24'
const envs = deployEnvsOf(root)

const viteOptions = (port, extra = '') =>
  `{ server: ${JSON.stringify({ port, strictPort: true })}, ${extra} }`

const adminOptions = viteOptions(BACKSTAGE.ports.admin, 'publicDir: adminClientDirectory()')

const adminImport = `import { adminClientDirectory } from '${BACKSTAGE.package}/admin'`

const appFiles = (dir, options, imports = '') =>
  templates(
    'app',
    { [tokens.root]: toRoot(dir), [tokens.options]: options, [tokens.imports]: imports },
    dir
  )

const pinned = (name) => (name === BACKSTAGE.package ? `${name}@${BACKSTAGE.version}` : name)

const workerConfig = (dir) =>
  templates('worker', { [tokens.root]: toRoot(dir) }, join(dir, 'worker'))

const siteManifests = () => ({
  [join(dirs.site, 'package.json')]: manifest(`${slug}-site`, {
    exports: BACKSTAGE.siteExports,
    scripts: BACKSTAGE.appScripts
  }),
  'package.json': manifest(slug, { scripts: BACKSTAGE.rootScripts })
})

const manifests = () => ({
  [join(dirs.admin, 'package.json')]: manifest(`${slug}-admin`, { scripts: BACKSTAGE.appScripts }),
  ...(flavour.ownsSite ? siteManifests() : {})
})

const siteConfig = () =>
  flavour.ownsSite ? appFiles(dirs.site, viteOptions(BACKSTAGE.ports.site)) : {}

const sourceFiles = () => ({
  ...templates('common', { [tokens.sitePackage]: `${slug}-site` }),
  ...siteConfig(),
  ...appFiles(dirs.admin, adminOptions, adminImport),
  ...workerConfig(dirs.site),
  ...workerConfig(dirs.admin),
  ...Object.assign(
    {},
    ...flavour.templates.map((name) =>
      templates(name, { [tokens.root]: toRoot(dirs.site), [tokens.entry]: BACKSTAGE.spa.entry })
    )
  )
})

const hostScaffold = () => import(pathToFileURL(join(root, BACKSTAGE.needs.host)).href)

async function installTools() {
  const { default: scaffold } = await hostScaffold()
  const host = scaffold({ slug, repo: '.', deployEnvs: envs })
  runInRoot('pnpm', [
    'add',
    '--save-dev',
    '--workspace-root',
    ...toolDependencies(nodeMajor),
    ...host.devDependencies
  ])
}

async function install() {
  if (flavour.ownsSite) await installTools()
  add(dirs.site, [...BACKSTAGE.dependencies.site, ...flavour.dependencies].map(pinned))
  add(dirs.site, [...BACKSTAGE.dependencies.siteDev, ...flavour.devDependencies], ['--save-dev'])
  add(dirs.admin, [...BACKSTAGE.dependencies.admin.map(pinned), `${slug}-site@workspace:*`])
}

async function installedAssets() {
  const require = createRequire(join(root, dirs.admin, 'package.json'))
  const admin = await import(pathToFileURL(require.resolve(`${BACKSTAGE.package}/admin`)).href)
  return admin.ADMIN_ASSETS
}

async function sources() {
  const { compatibilityDate, observability } = await hostScaffold()
  const assets = await installedAssets()
  const project = (dir) => ({ slug, envs, compatibilityDate, observability, repo: toRoot(dir) })
  return emit({
    ...sourceFiles(),
    [join(dirs.site, 'wrangler.jsonc')]: siteWrangler(project(dirs.site)),
    [join(dirs.admin, 'wrangler.jsonc')]: adminWrangler(project(dirs.admin), assets)
  })
}

function budgetWorkers() {
  const [apps] = read(BACKSTAGE.needs.makefile).match(/^APPS\s*[:?]?=.*$/m)
  const lines = [dirs.admin, ...flavour.workerBudgets].flatMap((dir) => [
    `BUNDLE_DIR@${dir} := ${BACKSTAGE.workerDir(slug, dir)}`,
    `BUNDLE_CHUNK_KIB@${dir} := ${BACKSTAGE.workerChunkKib}`
  ])
  patch(BACKSTAGE.needs.makefile, [{ from: apps, to: `${apps}\n${lines.join('\n')}` }])
}

function exportRegistry() {
  const path = join(dirs.site, 'package.json')
  const current = JSON.parse(read(path))
  writeFileSync(join(root, path), json({ ...current, exports: BACKSTAGE.siteExports }))
}

function writeRouteTree() {
  runInRoot('pnpm', ['--filter', `./${dirs.site}`, 'exec', 'vite', 'build'])
}

async function generateSpaSite() {
  runInRoot('node', [BACKSTAGE.spa.generator, 'app'])
  const stale = [
    ...BACKSTAGE.spa.replaced.map((path) => join(dirs.site, path)),
    ...BACKSTAGE.spa.replacedAtRoot
  ]
  for (const path of stale) rmSync(join(root, path), { force: true })
  runInRoot('pnpm', ['--filter', `./${dirs.site}`, 'remove', ...BACKSTAGE.spa.unusedDependencies])
  exportRegistry()
}

preflight()
ensureWorkspace()
await flavour.prepare()
emit(manifests())
await install()
const written = await sources()
budgetWorkers()
runInRoot('pnpm', [
  'exec',
  'prettier',
  '--write',
  '--log-level=warn',
  ...written.filter((path) => BACKSTAGE.formatted.test(path))
])
for (const step of flavour.steps) await step()
printNext(...SAY.next(GEN.commands.devtools))
