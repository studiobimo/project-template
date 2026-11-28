import {
  SITE_SNAPSHOT,
  SNAPSHOT,
  type SiteSnapshot,
  type Snapshot
} from '@studiobimo/backstage/site'

export const ABOUT: Snapshot = {
  format: SNAPSHOT.format,
  pageId: 'about',
  isHome: false,
  slug: 'about',
  title: 'About',
  layout: 'default',
  version: 1,
  publishedAt: 1,
  seo: { title: 'About us', description: 'Who we are', socialImageId: null },
  blocks: [
    {
      id: 'intro',
      block: 'hero',
      schemaVersion: 1,
      content: { heading: { en: 'Who we are' } }
    }
  ],
  entries: {},
  references: {},
  media: {},
  locale: 'en'
}

export const SITE: SiteSnapshot = {
  format: SITE_SNAPSHOT.format,
  publishedAt: 1,
  siteName: 'Site',
  brand: { logo: null, themeColor: null },
  seo: { description: '', socialImageId: null },
  slots: {},
  media: {},
  locale: 'en'
}
