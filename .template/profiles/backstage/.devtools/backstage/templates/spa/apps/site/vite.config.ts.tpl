import { defineConfig, mergeConfig, type ViteBuilder } from 'vite'

import { app } from '__ROOT__/.devtools/vite/vite.ts'
import { CLIENT } from './src/content/client.ts'
import { site } from './src/config/site.ts'

const buildClientBeforeWorker = async (builder: ViteBuilder) => {
  await builder.build(builder.environments.client!)
}

export default defineConfig(
  mergeConfig(await app({ site }), {
    builder: { buildApp: buildClientBeforeWorker },
    environments: {
      client: { build: { manifest: true, rolldownOptions: { input: CLIENT.entry } } }
    }
  })
)
