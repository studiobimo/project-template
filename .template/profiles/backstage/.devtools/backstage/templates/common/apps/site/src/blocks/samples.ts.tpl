import type { RichTextDoc } from '@studiobimo/backstage'
import type { z } from 'zod'

import type { cardsSchema, heroSchema, textSchema } from './schemas.ts'

const paragraph = (words: string): RichTextDoc => ({
  type: 'doc',
  content: [{ type: 'paragraph', content: [{ type: 'text', text: words }] }]
})

const INTRO = paragraph('A short introduction that says what this page is about and why it matters.')

const hero = {
  heading: { en: 'A headline that says what you do' },
  body: { en: INTRO },
  cta: { en: { href: '/contact', label: 'Get in touch' } }
} satisfies z.input<typeof heroSchema>

const text = {
  heading: { en: 'A heading for the text' },
  body: { en: INTRO }
} satisfies z.input<typeof textSchema>

const cards = {
  heading: { en: 'What we offer' },
  cards: [
    { title: { en: 'First' }, body: { en: 'One line about the first thing.' } },
    {
      title: { en: 'Second' },
      body: { en: 'One line about the second thing.' },
      link: { en: { href: '/second', label: 'Read more' } }
    }
  ]
} satisfies z.input<typeof cardsSchema>

export const PREVIEW_SAMPLES: Record<string, unknown> = { hero, text, cards }
