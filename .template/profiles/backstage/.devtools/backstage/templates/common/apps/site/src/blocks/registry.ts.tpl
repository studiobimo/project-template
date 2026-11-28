import { defineBlock, defineLayout, defineRegistry, SLOT } from '@studiobimo/backstage'

import {
  cardsSchema,
  heroSchema,
  siteFooterSchema,
  siteHeaderSchema,
  siteSettingsSchema,
  textSchema
} from './schemas.ts'

const hero = defineBlock({
  name: 'hero',
  schema: heroSchema,
  title: { en: 'Hero' },
  description: { en: 'A headline with a short introduction and a call to action.' }
})

const text = defineBlock({
  name: 'text',
  schema: textSchema,
  title: { en: 'Text' },
  description: { en: 'A heading and a column of text.' }
})

const cards = defineBlock({
  name: 'cards',
  schema: cardsSchema,
  title: { en: 'Cards' },
  description: { en: 'A row of cards, each with a title, a line of text and a link.' }
})

const siteHeader = defineBlock({ name: 'site-header', schema: siteHeaderSchema })
const siteFooter = defineBlock({ name: 'site-footer', schema: siteFooterSchema })

export const registry = defineRegistry([hero, text, cards, siteHeader, siteFooter], {
  locales: ['en'],
  defaultLocale: 'en',
  slots: { [SLOT.header]: [siteHeader.name], [SLOT.footer]: [siteFooter.name] },
  layouts: [defineLayout({ name: 'default' })],
  settings: siteSettingsSchema
})
