import { siteSnapshotRecords, snapshotRecords } from '@studiobimo/backstage/site'
import { afterAll, beforeAll } from 'vitest'
import { getPlatformProxy } from 'wrangler'

import { ABOUT, SITE } from '../src/test/fixtures.ts'
import app from './index.ts'

const platform = await getPlatformProxy<Env>({ persist: false })

export const get = (path: string) => app.request(path, {}, platform.env)

export const seedPublishedSite = () => {
  beforeAll(async () => {
    const records = [...snapshotRecords([ABOUT]), ...siteSnapshotRecords([SITE])]
    await Promise.all(records.map(({ key, value }) => platform.env.SITE.put(key, value)))
  })
  afterAll(() => platform.dispose())
}
