const THUMBNAIL = { width: 160, height: 100 } as const

const svg = (shapes: string) =>
  `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${THUMBNAIL.width} ${THUMBNAIL.height}" fill="none"><rect width="${THUMBNAIL.width}" height="${THUMBNAIL.height}" fill="#fff"/>${shapes}</svg>`

const bar = (x: number, y: number, width: number, fill = '#cbd5e1') =>
  `<rect x="${x}" y="${y}" width="${width}" height="8" rx="2" fill="${fill}"/>`

const card = (x: number) => `<rect x="${x}" y="40" width="40" height="44" rx="3" fill="#e2e8f0"/>`

export const PREVIEW_THUMBNAILS: Record<string, string> = {
  hero: svg(`${bar(20, 28, 120, '#475569')}${bar(20, 46, 90)}${bar(20, 60, 100)}${bar(20, 78, 40, '#64748b')}`),
  text: svg(`${bar(20, 20, 70, '#475569')}${bar(20, 40, 120)}${bar(20, 54, 120)}${bar(20, 68, 100)}`),
  cards: svg(`${bar(20, 18, 70, '#475569')}${card(20)}${card(64)}${card(108)}`)
}
