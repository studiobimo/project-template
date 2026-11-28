import { describe, expect, it } from 'vitest'

import { get, seedPublishedSite } from './test-support.ts'

seedPublishedSite()

describe('site worker', () => {
  it('renders the blocks of a published page on the server', async () => {
    expect(await (await get('/about')).text()).toContain('Who we are')
  })
})
