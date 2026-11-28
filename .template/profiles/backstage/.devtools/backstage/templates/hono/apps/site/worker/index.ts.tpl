import { createSite } from '@studiobimo/backstage/site/hono'

import { components } from '../src/blocks/component-map.ts'
import stylesheet from '../src/site.css?inline'
import { preview } from './preview.ts'

export default createSite({ components, stylesheet, preview })
