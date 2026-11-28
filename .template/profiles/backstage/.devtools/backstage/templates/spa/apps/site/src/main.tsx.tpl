import '@vitejs/plugin-react/preamble'
import { CONTENT_API } from '@studiobimo/backstage/site/hono'
import { QueryClient, QueryClientProvider } from '@tanstack/react-query'
import { RouterProvider } from '@tanstack/react-router'
import { StrictMode } from 'react'
import { createRoot } from 'react-dom/client'

import { readEmbeddedContent } from './content/embedded'
import { seedContent } from './content/queries'
import './i18n/config'
import { createAppRouter } from './router'
import './index.css'

const queryClient = new QueryClient()
const embedded = readEmbeddedContent(document)
if (embedded) seedContent(queryClient, window.location.pathname, embedded)
const router = createAppRouter(queryClient)

createRoot(document.getElementById(CONTENT_API.mount.defaultId)!).render(
  <StrictMode>
    <QueryClientProvider client={queryClient}>
      <RouterProvider router={router} />
    </QueryClientProvider>
  </StrictMode>
)
