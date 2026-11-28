import { defineComponents } from '@studiobimo/backstage'

import { Cards, DefaultLayout, Hero, SiteFooter, SiteHeader, Text } from './components.tsx'
import { registry } from './registry.ts'

export const components = defineComponents(registry, {
  blocks: {
    hero: Hero,
    text: Text,
    cards: Cards,
    'site-header': SiteHeader,
    'site-footer': SiteFooter
  },
  layouts: { default: DefaultLayout }
})
