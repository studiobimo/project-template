import { labeled, link, localized, richText } from '@studiobimo/backstage'
import { z } from 'zod'

const FIELD = { heading: 120, line: 240, text: 300, cards: 6, links: 8 } as const

const line = (max: number) => localized(z.string().trim().max(max))
const menuLink = () => localized(link({ requireLabel: true }))

export const heroSchema = z.object({
  heading: localized(z.string().trim().min(1).max(FIELD.heading)),
  body: localized(richText()).optional(),
  cta: localized(link()).optional()
})

export const textSchema = z.object({
  heading: line(FIELD.heading).optional(),
  body: localized(richText())
})

export const cardsSchema = z.object({
  heading: line(FIELD.heading).optional(),
  cards: z
    .array(
      z.object({
        title: localized(z.string().trim().min(1).max(FIELD.heading)),
        body: line(FIELD.line),
        link: menuLink().optional()
      })
    )
    .min(1)
    .max(FIELD.cards)
})

export const siteHeaderSchema = z.object({
  navigation: z.array(menuLink()).max(FIELD.links),
  cta: menuLink().optional()
})

export const siteFooterSchema = z.object({
  text: line(FIELD.text).optional(),
  links: z.array(menuLink()).max(FIELD.links)
})

export const siteSettingsSchema = z.object({
  contact: labeled(
    z.object({
      email: labeled(z.email().optional(), { en: { title: 'Email' } }),
      phone: labeled(z.string().trim().max(40).optional(), { en: { title: 'Phone' } })
    }),
    { en: { title: 'Contact' } }
  )
})
