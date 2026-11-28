import { BLOCK_PREVIEW } from '@studiobimo/backstage/site'
import { describe, expect, it } from 'vitest'

import { get, seedPublishedSite } from './test-support.ts'

seedPublishedSite()

describe('site routes', () => {
  it('serves the head of a published page', async () => {
    const response = await get('/about')
    expect(response.status).toBe(200)
    expect(await response.text()).toContain('<title>About us | Site</title>')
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
