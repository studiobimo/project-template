import { viteAssets } from '@studiobimo/backstage/site'
import { createSite } from '@studiobimo/backstage/site/hono'

import { components } from '../src/blocks/component-map.ts'
import { CLIENT } from '../src/content/client.ts'
import stylesheet from '../src/site.css?inline'
import { clientManifest } from './manifest.ts'
import { preview } from './preview.ts'

const DEV_STYLE_SOURCES = import.meta.env.DEV ? ["'unsafe-inline'"] : []

export default createSite({
  components,
  stylesheet,
  preview,
  client: viteAssets(clientManifest(), CLIENT.entry),
  contentSecurityPolicy: { connectSrc: ["'self'"], styleSrc: DEV_STYLE_SOURCES }
})
