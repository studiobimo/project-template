import { CONTENT_API, type ClientContent } from '@studiobimo/backstage/site/hono'

export function readEmbeddedContent(document: Document): ClientContent | null {
  const text = document.getElementById(CONTENT_API.embed.id)?.textContent
  return text ? (JSON.parse(text) as ClientContent) : null
}
