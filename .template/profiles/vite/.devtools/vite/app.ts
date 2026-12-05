import { mergeConfig, type Plugin, type PluginOption, type UserConfig } from 'vite'

import { hosting } from './hosting.ts'

export interface Site {
  name: string
  title: string
  description: string
  url: string
  ogImage: string
  themeColor: string
  locale: string
  [key: string]: string
}

export interface AppOptions {
  site: Site
  plugins?: PluginOption[]
  vendors?: Record<string, RegExp>
}

export async function app({ site, plugins = [], vendors = {} }: AppOptions): Promise<UserConfig> {
  const shared: UserConfig = {
    plugins: [...plugins, siteMetadata(site)],
    resolve: { tsconfigPaths: true },
    build: {
      rolldownOptions: {
        output: {
          codeSplitting: {
            groups: Object.entries(vendors).map(([name, test]) => ({ name, test }))
          }
        }
      }
    }
  }
  const host = await hosting<() => UserConfig>('vite.ts')
  return host ? mergeConfig(shared, host()) : shared
}

const token = (key: string) => `%APP_${key.replace(/([a-z0-9])([A-Z])/g, '$1_$2').toUpperCase()}%`

function siteMetadata(site: Site): Plugin {
  const values: Record<string, string> = { ...site, ogImage: new URL(site.ogImage, site.url).href }
  return {
    name: 'site-metadata',
    transformIndexHtml(html) {
      const out = Object.entries(values).reduce(
        (page, [key, value]) => page.replaceAll(token(key), value),
        html
      )
      const missing = out.match(/%APP_[A-Z0-9_]+%/g)
      if (missing) {
        throw new Error(`index.html: no site metadata for ${[...new Set(missing)].join(', ')}`)
      }
      return out
    }
  }
}
