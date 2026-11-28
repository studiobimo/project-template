import { CONTENT_API } from '@studiobimo/backstage/site/hono'
import { describe, expect, it } from 'vitest'

import { ABOUT } from '../src/test/fixtures.ts'
import { get, seedPublishedSite } from './test-support.ts'

seedPublishedSite()

const embeddedOf = (html: string) => {
  const [, json] = html.match(new RegExp(`id="${CONTENT_API.embed.id}">(.*?)</script>`, 's')) ?? []
  return JSON.parse(json!)
}

describe('site worker', () => {
  it('leaves the blocks of a published page to the client, in an empty mount', async () => {
    const html = await (await get('/about')).text()
    expect(html).toContain(`<div id="${CONTENT_API.mount.defaultId}"></div>`)
    expect(html).not.toContain('<h1>')
  })

  it('embeds the page for the client to read on first load', async () => {
    const html = await (await get('/about')).text()
    expect(embeddedOf(html).snapshot.pageId).toBe(ABOUT.pageId)
  })

  it('answers the client its published page, and an unpublished one with a 404', async () => {
    const page = await get(`${CONTENT_API.path}${CONTENT_API.routes.page}?path=/about`)
    expect(((await page.json()) as { pageId: string }).pageId).toBe(ABOUT.pageId)
    const missing = await get(`${CONTENT_API.path}${CONTENT_API.routes.page}?path=/not-published`)
    expect(missing.status).toBe(404)
  })
})
