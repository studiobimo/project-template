import tailwindcss from '@tailwindcss/vite'
import { tanstackRouter } from '@tanstack/router-plugin/vite'
import react from '@vitejs/plugin-react'
import type { UserConfig } from 'vite'

import { app as web, type AppOptions } from './app.ts'

export { hosting } from './hosting.ts'
export type { AppOptions, Site } from './app.ts'

const vendors: Record<string, RegExp> = {
  react: /[\\/]node_modules[\\/](react|react-dom|scheduler)[\\/]/,
  tanstack: /[\\/]node_modules[\\/]@tanstack[\\/]/,
  i18n: /[\\/]node_modules[\\/](i18next|react-i18next|i18next-browser-languagedetector)[\\/]/,
  radix: /[\\/]node_modules[\\/](radix-ui|@radix-ui[\\/][^\\/]+)[\\/]/
}

export const app = ({
  site,
  vendors: extra = {}
}: Omit<AppOptions, 'plugins'>): Promise<UserConfig> =>
  web({
    site,
    plugins: [
      tanstackRouter({
        target: 'react',
        autoCodeSplitting: true,
        quoteStyle: 'single',
        semicolons: false,
        routeTreeFileHeader: []
      }),
      react(),
      tailwindcss()
    ],
    vendors: { ...vendors, ...extra }
  })
