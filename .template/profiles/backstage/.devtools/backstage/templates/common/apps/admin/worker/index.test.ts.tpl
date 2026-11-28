import { migrationStatements } from '@studiobimo/backstage/testing'
import { afterAll, beforeAll, describe, expect, it } from 'vitest'
import { getPlatformProxy } from 'wrangler'

import app from './index.ts'

const statements = migrationStatements()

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
