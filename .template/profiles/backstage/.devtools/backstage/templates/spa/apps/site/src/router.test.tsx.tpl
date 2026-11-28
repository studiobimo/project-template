import { CONTENT_API } from '@studiobimo/backstage/site/hono'
import { QueryClient, QueryClientProvider } from '@tanstack/react-query'
import { createMemoryHistory, RouterProvider } from '@tanstack/react-router'
import { render, screen } from '@testing-library/react'
import { afterEach, describe, expect, it, vi } from 'vitest'

import { readEmbeddedContent } from './content/embedded'
import { seedContent } from './content/queries'
import { createAppRouter } from './router'
import { ABOUT, SITE } from './test/fixtures'

const CONTACT = {
  ...ABOUT,
  pageId: 'contact',
  slug: 'contact',
  blocks: [{ ...ABOUT.blocks[0]!, content: { heading: { en: 'Reach us' } } }]
}

const embed = (content: object) => {
  const script = document.createElement('script')
  script.type = 'application/json'
  script.id = CONTENT_API.embed.id
  script.textContent = JSON.stringify(content)
  document.body.append(script)
}

const mountAt = (path: string) => {
  const queryClient = new QueryClient()
  const embedded = readEmbeddedContent(document)
  if (embedded) seedContent(queryClient, path, embedded)
  const router = createAppRouter(queryClient, createMemoryHistory({ initialEntries: [path] }))
  render(
    <QueryClientProvider client={queryClient}>
      <RouterProvider router={router} />
    </QueryClientProvider>
  )
  return router
}

afterEach(() => {
  document.body.innerHTML = ''
})

describe('router', () => {
  it('renders the page the server embedded without fetching it', async () => {
    const fetched = vi.spyOn(globalThis, 'fetch')
    embed({ snapshot: ABOUT, translations: [], site: SITE })
    mountAt('/about')
    expect(await screen.findByRole('heading', { name: 'Who we are' })).toBeInTheDocument()
    expect(fetched).not.toHaveBeenCalled()
  })

  it('fetches the page it navigates to', async () => {
    const fetched = vi
      .spyOn(globalThis, 'fetch')
      .mockImplementation(async (input) =>
        Response.json(String(input).includes(CONTENT_API.routes.site) ? SITE : CONTACT)
      )
    embed({ snapshot: ABOUT, translations: [], site: SITE })
    const router = mountAt('/about')
    await router.navigate({ to: '/$', params: { _splat: 'contact' } })
    expect(await screen.findByRole('heading', { name: 'Reach us' })).toBeInTheDocument()
    expect(fetched).toHaveBeenCalledWith(
      `${CONTENT_API.path}${CONTENT_API.routes.page}?path=%2Fcontact`,
      expect.anything()
    )
  })
})
