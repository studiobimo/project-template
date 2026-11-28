import type { SiteSnapshot, Snapshot } from '@studiobimo/backstage/site'
import { Blocks, RenderProvider } from '@studiobimo/backstage/render'

import { components } from '@/blocks/component-map'

interface PageContentProps {
  page: Snapshot
  site: SiteSnapshot | null
}

export function PageContent({ page, site }: PageContentProps) {
  const context = {
    locale: page.locale,
    defaultLocale: components.registry.defaultLocale ?? page.locale,
    media: page.media,
    settings: site?.settings
  }
  return (
    <RenderProvider value={context}>
      <Blocks components={components} snapshot={page} />
    </RenderProvider>
  )
}
