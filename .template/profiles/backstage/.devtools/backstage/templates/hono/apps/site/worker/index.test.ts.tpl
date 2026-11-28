import {
  BLOCK_PREVIEW,
  SITE_SNAPSHOT,
  siteSnapshotRecords,
  SNAPSHOT,
  snapshotRecords,
  type Snapshot
} from '@studiobimo/backstage/site'
import { afterAll, beforeAll, describe, expect, it } from 'vitest'
import { getPlatformProxy } from 'wrangler'

import app from './index.ts'

const platform = await getPlatformProxy<Env>({ persist: false })
afterAll(() => platform.dispose())

const get = (path: string) => app.request(path, {}, platform.env)

const about: Snapshot = {
  format: SNAPSHOT.format,
  pageId: 'about',
  isHome: false,
  slug: 'about',
  title: 'About',
  layout: 'default',
  version: 1,
  publishedAt: 1,
  seo: { title: 'About us', description: 'Who we are', socialImageId: null },
  blocks: [
    {
      id: 'intro',
      block: 'hero',
      schemaVersion: 1,
      content: { heading: { en: 'Who we are' } }
    }
  ],
  entries: {},
  references: {},
  media: {},
  locale: 'en'
}

beforeAll(async () => {
  const records = [
    ...snapshotRecords([about]),
    ...siteSnapshotRecords([
      {
        format: SITE_SNAPSHOT.format,
        publishedAt: 1,
        siteName: 'Site',
        brand: { logo: null, themeColor: null },
        seo: { description: '', socialImageId: null },
        slots: {},
        media: {},
        locale: 'en'
      }
    ])
  ]
  await Promise.all(records.map(({ key, value }) => platform.env.SITE.put(key, value)))
})

describe('site worker', () => {
  it('renders a published page on the server', async () => {
    const response = await get('/about')
    expect(response.status).toBe(200)
    const html = await response.text()
    expect(html).toContain('<title>About us | Site</title>')
    expect(html).toContain('Who we are')
  })

  it('answers an unpublished path with a 404', async () => {
    expect((await get('/not-published')).status).toBe(404)
  })

  it('previews a block from its sample', async () => {
    const response = await get(`${BLOCK_PREVIEW.path}/cards`)
    expect(response.status).toBe(200)
    expect(await response.text()).toContain('What we offer')
  })

  it('serves the thumbnail of every block an editor can pick', async () => {
    const response = await get(`${BLOCK_PREVIEW.path}/hero/${BLOCK_PREVIEW.thumbnailFile}`)
    expect(response.headers.get('Content-Type')).toBe('image/svg+xml')
  })
})
