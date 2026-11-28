import type { SitePreview } from '@studiobimo/backstage/site/hono'

import { PREVIEW_SAMPLES } from '../src/blocks/samples.ts'
import { PREVIEW_THUMBNAILS } from '../src/blocks/thumbnails.ts'

export const preview: SitePreview = {
  samples: PREVIEW_SAMPLES,
  media: {},
  thumbnails: PREVIEW_THUMBNAILS
}
