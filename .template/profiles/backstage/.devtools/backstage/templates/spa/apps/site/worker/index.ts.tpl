import { createSite } from '@studiobimo/backstage/site/hono'

import { components } from '../src/blocks/component-map.ts'
import stylesheet from '../src/site.css?inline'
import { clientAssets } from './manifest.ts'
import { preview } from './preview.ts'

const DEV_STYLE_SOURCES = import.meta.env.DEV ? ["'unsafe-inline'"] : []

export default createSite({
  components,
  stylesheet,
  preview,
  client: clientAssets(),
  contentSecurityPolicy: { connectSrc: ["'self'"], styleSrc: DEV_STYLE_SOURCES }
})
