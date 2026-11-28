import { useSuspenseQuery } from '@tanstack/react-query'
import { createFileRoute, useLocation } from '@tanstack/react-router'
import { useTranslation } from 'react-i18next'

import { PageContent } from '@/content/page-content'
import { pageQueryOptions, siteQueryOptions } from '@/content/queries'

export const Route = createFileRoute('/$')({
  loader: async ({ context: { queryClient }, location }) => {
    const page = await queryClient.ensureQueryData(pageQueryOptions(location.pathname))
    await queryClient.ensureQueryData(siteQueryOptions(page.locale))
  },
  component: ContentRoute,
  errorComponent: NotFound
})

function ContentRoute() {
  const { pathname } = useLocation()
  const { data: page } = useSuspenseQuery(pageQueryOptions(pathname))
  const { data: site } = useSuspenseQuery(siteQueryOptions(page.locale))
  return <PageContent page={page} site={site} />
}

function NotFound() {
  const { t } = useTranslation()
  return <p>{t('notFound')}</p>
}
