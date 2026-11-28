import { readdirSync, readFileSync } from 'node:fs'
import { join } from 'node:path'

import { afterAll, beforeAll, describe, expect, it } from 'vitest'
import { getPlatformProxy } from 'wrangler'

import app from './index.ts'

const MIGRATIONS = join(import.meta.dirname, '..', '__MIGRATIONS__')
const STATEMENT_BREAK = '--> statement-breakpoint'

const statements = readdirSync(MIGRATIONS)
  .filter((file) => file.endsWith('.sql'))
  .sort()
  .flatMap((file) => readFileSync(join(MIGRATIONS, file), 'utf8').split(STATEMENT_BREAK))
  .map((statement) => statement.trim())
  .filter(Boolean)

const platform = await getPlatformProxy<Env>({ persist: false })
const env = { ...platform.env, DEV_AUTH: 'true' }

beforeAll(async () => {
  await platform.env.DB.batch(statements.map((statement) => platform.env.DB.prepare(statement)))
})
afterAll(() => platform.dispose())

describe('admin worker', () => {
  it('answers /api/health', async () => {
    const response = await app.request('/api/health', {}, env)
    expect(response.status).toBe(200)
    expect(await response.json()).toEqual({ ok: true })
  })

  it('serves the blocks of the site registry', async () => {
    const response = await app.request('/api/v1/blocks', {}, env)
    expect(response.status).toBe(200)
    const { blocks } = (await response.json()) as { blocks: { name: string }[] }
    expect(blocks.map(({ name }) => name)).toEqual(['hero', 'text', 'cards'])
  })
})
