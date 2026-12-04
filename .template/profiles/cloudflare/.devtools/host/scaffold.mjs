import { join } from 'node:path'

export const compatibilityDate = new Date(Date.now() - 14 * 24 * 60 * 60 * 1000)
  .toISOString()
  .slice(0, 10)

export const observability = {
  enabled: true,
  logs: { enabled: true, invocation_logs: true, head_sampling_rate: 1 },
  traces: { enabled: true, head_sampling_rate: 1 }
}

const observabilityJson = (indent) =>
  JSON.stringify(observability, null, 2).replaceAll('\n', `\n${' '.repeat(indent)}`)

const workerLog = `import { createMiddleware } from 'hono/factory'
import type { ErrorHandler } from 'hono'

export const LOG = {
  level: { info: 'info', error: 'error' },
  field: { level: 'level', message: 'message', ray: 'cfRay', traceparent: 'traceparent' },
  header: { ray: 'cf-ray', traceparent: 'traceparent' },
  message: { request: 'request', unhandled: 'unhandled error' },
  response: { internal: 'Internal error' }
} as const

type Level = (typeof LOG.level)[keyof typeof LOG.level]
type Fields = Record<string, unknown>

const writers: Record<Level, (line: string) => void> = {
  [LOG.level.info]: (line) => console.log(line),
  [LOG.level.error]: (line) => console.error(line)
}

const correlation = (request: Request): Fields => ({
  [LOG.field.ray]: request.headers.get(LOG.header.ray) ?? undefined,
  [LOG.field.traceparent]: request.headers.get(LOG.header.traceparent) ?? undefined
})

export const errorFields = (error: unknown): Fields =>
  error instanceof Error
    ? { error: { name: error.name, message: error.message, stack: error.stack } }
    : { error: { message: String(error) } }

export const log = (level: Level, request: Request, message: string, fields: Fields = {}) =>
  writers[level](
    JSON.stringify({
      [LOG.field.level]: level,
      [LOG.field.message]: message,
      ...correlation(request),
      ...fields
    })
  )

export const requestLogger = createMiddleware(async (c, next) => {
  const startedAt = Date.now()
  await next()
  log(LOG.level.info, c.req.raw, LOG.message.request, {
    method: c.req.method,
    path: c.req.path,
    status: c.res.status,
    durationMs: Date.now() - startedAt
  })
})

export const errorHandler: ErrorHandler = (error, c) => {
  log(LOG.level.error, c.req.raw, LOG.message.unhandled, {
    method: c.req.method,
    path: c.req.path,
    ...errorFields(error)
  })
  return c.json({ error: LOG.response.internal }, 500)
}
`

const workerLogTest = `import { Hono } from 'hono'
import { afterEach, describe, expect, it, type MockInstance, vi } from 'vitest'

import { errorFields, errorHandler, log, LOG, requestLogger } from './log'

const lines = (spy: MockInstance<typeof console.log>) =>
  spy.mock.calls.map(([line]) => JSON.parse(String(line)))

const appWith = (path: string, handler: () => Response | never) => {
  const app = new Hono()
  app.use(requestLogger)
  app.get(path, handler)
  app.onError(errorHandler)
  return app
}

afterEach(() => vi.restoreAllMocks())

describe('requestLogger', () => {
  it('logs one JSON line per request with method, path, status and duration', async () => {
    const spy = vi.spyOn(console, 'log').mockImplementation(() => undefined)
    await appWith('/ok', () => new Response('fine')).request('/ok')
    const [entry] = lines(spy)
    expect(entry).toMatchObject({
      level: LOG.level.info,
      message: LOG.message.request,
      method: 'GET',
      path: '/ok',
      status: 200
    })
    expect(entry.durationMs).toBeGreaterThanOrEqual(0)
  })

  it('carries the cf-ray and traceparent headers', async () => {
    const spy = vi.spyOn(console, 'log').mockImplementation(() => undefined)
    const traceparent = '00-0af7651916cd43dd8448eb211c80319c-b7ad6b7169203331-01'
    await appWith('/ok', () => new Response('fine')).request('/ok', {
      headers: { 'cf-ray': 'abc123-AMS', traceparent }
    })
    expect(lines(spy)[0]).toMatchObject({ cfRay: 'abc123-AMS', traceparent })
  })
})

describe('log', () => {
  it('logs a thrown value that is not an Error, with the fields given', () => {
    const error = vi.spyOn(console, 'error').mockImplementation(() => undefined)
    log(LOG.level.error, new Request('http://localhost/'), 'failed', errorFields('nope'))
    expect(lines(error)[0]).toMatchObject({
      level: LOG.level.error,
      message: 'failed',
      error: { message: 'nope' }
    })
  })
})

describe('errorHandler', () => {
  it('logs the error with its stack and answers a JSON 500', async () => {
    const error = vi.spyOn(console, 'error').mockImplementation(() => undefined)
    vi.spyOn(console, 'log').mockImplementation(() => undefined)
    const response = await appWith('/boom', () => {
      throw new Error('boom')
    }).request('/boom')
    expect(response.status).toBe(500)
    expect(await response.json()).toEqual({ error: LOG.response.internal })
    const [entry] = lines(error)
    expect(entry).toMatchObject({
      level: LOG.level.error,
      message: LOG.message.unhandled,
      path: '/boom',
      error: { name: 'Error', message: 'boom' }
    })
    expect(entry.error.stack).toContain('boom')
  })
})
`

const workerIndex = `import { Hono } from 'hono'
import { secureHeaders } from 'hono/secure-headers'

import { errorHandler, requestLogger } from './log'

const app = new Hono<{ Bindings: Env }>().basePath('/api')

app.use(requestLogger)
app.use(secureHeaders())

app.get('/health', (c) => c.json({ ok: true }))

app.notFound((c) => c.json({ error: 'Not found' }, 404))
app.onError(errorHandler)

export default app
`

const workerIndexTest = `import { afterAll, describe, expect, it } from 'vitest'
import { getPlatformProxy } from 'wrangler'

import app from './index'

const platform = await getPlatformProxy<Env>()
afterAll(() => platform.dispose())

describe('worker', () => {
  it('answers /api/health', async () => {
    const response = await app.request('/api/health', {}, platform.env)
    expect(response.status).toBe(200)
    expect(await response.json()).toEqual({ ok: true })
  })

  it('answers an unknown /api path with a JSON 404', async () => {
    const response = await app.request('/api/nothing-here', {}, platform.env)
    expect(response.status).toBe(404)
    expect(await response.json()).toEqual({ error: 'Not found' })
  })
})
`

export default ({ slug, repo, deployEnvs }) => ({
  dependencies: ['hono'],
  devDependencies: ['@cloudflare/vite-plugin', 'wrangler'],
  ignoreDependencies: ['@cloudflare/vite-plugin'],
  next: [
    'pnpm exec wrangler login                 # once, to deploy from this machine',
    `make -C .devtools deploy ENV=${deployEnvs[0]} # <name>-${deployEnvs[0]}, from wrangler.jsonc`
  ],
  files: {
    'wrangler.jsonc': `{
  "$schema": "${join(repo, 'node_modules/wrangler/config-schema.json')}",
  "name": "${slug}",
  "main": "worker/index.ts",
  "compatibility_date": "${compatibilityDate}",
  "compatibility_flags": ["nodejs_compat"],
  "assets": {
    // Only /api/* reaches the Worker. Every other path is a file from dist/client or, for a
    // client route, index.html.
    "not_found_handling": "single-page-application",
    "run_worker_first": ["/api/*"]
  },
  "observability": ${observabilityJson(2)},
  "upload_source_maps": true,
  // The top level is local development. A deploy goes to one of these environments, named
  // <name>-<environment>, chosen at build time: make -C .devtools deploy ENV=<environment>.
  // Neither inherits bindings or vars from the top level, so each restates them, observability
  // included.
  "env": {
${deployEnvs.map((name) => `    "${name}": {\n      "observability": ${observabilityJson(6)}\n    }`).join(',\n')}
  }
}
`,
    '.dev.vars.example': `# The Worker's secrets, by name: copy this to .dev.vars, which git ignores, and fill it in
# for vite dev and the tests. make -C .devtools types reads the names from here for the Env
# type. A deployed environment's values: pnpm exec wrangler secret put <NAME> --env <env>.
`,
    'worker/tsconfig.json': `{
  "extends": "${join('..', repo, '.devtools/vite/tsconfig.base.json')}",
  "compilerOptions": {
    "tsBuildInfoFile": "../node_modules/.tmp/tsconfig.worker.tsbuildinfo",
    "lib": ["ES2024"],
    "types": ["node"],
    "paths": { "@/*": ["../src/*"] }
  },
  "include": ["."]
}
`,
    'worker/index.ts': workerIndex,
    'worker/log.ts': workerLog,
    'worker/log.test.ts': workerLogTest,
    'worker/index.test.ts': workerIndexTest
  }
})
