import type { SiteSnapshot, Snapshot } from '@studiobimo/backstage/site'
import { CONTENT_API, type ClientContent } from '@studiobimo/backstage/site/hono'
import { queryOptions, type QueryClient } from '@tanstack/react-query'

const NOT_FOUND = 404

const contentUrl = (route: string, params: Record<string, string>) =>
  `${CONTENT_API.path}${route}?${new URLSearchParams(params)}`

async function fetchContent<T>(url: string, signal: AbortSignal): Promise<T | null> {
  const response = await fetch(url, { signal })
  if (response.status === NOT_FOUND) return null
  if (!response.ok) throw new Error(`GET ${url}: ${response.status}`)
  return (await response.json()) as T
}

export const pageQueryOptions = (path: string) =>
  queryOptions({
    queryKey: ['content', 'page', path] as const,
    queryFn: async ({ signal }) => {
      const url = contentUrl(CONTENT_API.routes.page, { [CONTENT_API.query.path]: path })
      const page = await fetchContent<Snapshot>(url, signal)
      if (!page) throw new Error(`No published page at ${path}`)
      return page
    }
  })

export const siteQueryOptions = (locale: string) =>
  queryOptions({
    queryKey: ['content', 'site', locale] as const,
    queryFn: ({ signal }) =>
      fetchContent<SiteSnapshot>(
        contentUrl(CONTENT_API.routes.site, { [CONTENT_API.query.locale]: locale }),
        signal
      )
  })

export function seedContent(queryClient: QueryClient, path: string, content: ClientContent) {
  const { snapshot, site } = content
  queryClient.setQueryData(siteQueryOptions(snapshot.locale).queryKey, site)
  if ('blocks' in snapshot) queryClient.setQueryData(pageQueryOptions(path).queryKey, snapshot)
}
