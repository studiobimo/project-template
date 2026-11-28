import {
  isBlank,
  type LayoutProps,
  type ResolvedLink,
  type RichTextDoc,
  SLOT
} from '@studiobimo/backstage'
import { RichText, useLocalized } from '@studiobimo/backstage/render'
import type { z } from 'zod'

import type {
  cardsSchema,
  heroSchema,
  siteFooterSchema,
  siteHeaderSchema,
  textSchema
} from './schemas.ts'

type Translated<T> = Partial<Record<string, T>> | undefined
type Content<S extends z.ZodType> = z.output<S>

function Words({ value }: { value: Translated<string> }) {
  return <>{useLocalized(value)}</>
}

function Link({ value }: { value: Translated<ResolvedLink> }) {
  const target = useLocalized(value)
  return target?.href ? <a href={target.href}>{target.label || target.href}</a> : null
}

function LinkList({ links }: { links: Translated<ResolvedLink>[] }) {
  return (
    <ul>
      {links.map((value, index) => (
        <li key={index}>
          <Link value={value} />
        </li>
      ))}
    </ul>
  )
}

function Heading({ value }: { value: Translated<string> }) {
  const heading = useLocalized(value)
  return heading ? <h2>{heading}</h2> : null
}

function Body({ value }: { value: Translated<RichTextDoc> }) {
  const doc = useLocalized(value)
  return doc && !isBlank(doc) ? <RichText doc={doc} /> : null
}

export function Hero({ heading, body, cta }: Content<typeof heroSchema>) {
  return (
    <section data-block="hero">
      <h1>
        <Words value={heading} />
      </h1>
      <Body value={body} />
      <Link value={cta} />
    </section>
  )
}

export function Text({ heading, body }: Content<typeof textSchema>) {
  return (
    <section data-block="text">
      <Heading value={heading} />
      <Body value={body} />
    </section>
  )
}

export function Cards({ heading, cards }: Content<typeof cardsSchema>) {
  return (
    <section data-block="cards">
      <Heading value={heading} />
      <ul>
        {cards.map((card, index) => (
          <li key={index}>
            <h3>
              <Words value={card.title} />
            </h3>
            <p>
              <Words value={card.body} />
            </p>
            <Link value={card.link} />
          </li>
        ))}
      </ul>
    </section>
  )
}

export function SiteHeader({ navigation, cta }: Content<typeof siteHeaderSchema>) {
  return (
    <header>
      <nav>
        <LinkList links={navigation} />
      </nav>
      <Link value={cta} />
    </header>
  )
}

export function SiteFooter({ text, links }: Content<typeof siteFooterSchema>) {
  return (
    <footer>
      <p>
        <Words value={text} />
      </p>
      <LinkList links={links} />
    </footer>
  )
}

export function DefaultLayout({ slots, children }: LayoutProps) {
  return (
    <>
      {slots[SLOT.header]}
      <main>{children}</main>
      {slots[SLOT.footer]}
    </>
  )
}
