import { viteAssets, viteDevAssets, type ViteManifest } from '@studiobimo/backstage/site'

import { CLIENT } from '../src/content/client.ts'

const BUILT_MANIFESTS = import.meta.glob<ViteManifest>('../dist/client/.vite/manifest.json', {
  eager: true,
  import: 'default'
})

export function clientAssets() {
  if (import.meta.env.DEV) return viteDevAssets(CLIENT.entry)
  const [built] = Object.values(BUILT_MANIFESTS)
  if (built) return viteAssets(built, CLIENT.entry)
  throw new Error(`No client manifest: build the site before serving ${CLIENT.entry}`)
}
