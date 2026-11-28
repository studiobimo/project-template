import type { ViteManifest } from '@studiobimo/backstage/site'

import { CLIENT } from '../src/content/client.ts'

const BUILT_MANIFESTS = import.meta.glob<ViteManifest>('../dist/client/.vite/manifest.json', {
  eager: true,
  import: 'default'
})

const SERVED_BY_DEV_SERVER: ViteManifest = { [CLIENT.entry]: { file: CLIENT.entry } }

export function clientManifest(): ViteManifest {
  if (import.meta.env.DEV) return SERVED_BY_DEV_SERVER
  const [built] = Object.values(BUILT_MANIFESTS)
  if (built) return built
  throw new Error(`No client manifest: build the site before serving ${CLIENT.entry}`)
}
