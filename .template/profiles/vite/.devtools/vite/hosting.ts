import { existsSync } from 'node:fs'

export async function hosting<T>(file: string): Promise<T | undefined> {
  const url = new URL(`../host/${file}`, import.meta.url)
  return existsSync(url) ? ((await import(url.href)) as { default: T }).default : undefined
}
