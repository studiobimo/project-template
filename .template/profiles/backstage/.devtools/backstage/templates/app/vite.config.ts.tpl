__IMPORTS__
import { defineConfig, mergeConfig, type UserConfig } from 'vite'

import { hosting } from '__ROOT__/.devtools/vite/vite.ts'

const host = await hosting<() => UserConfig>('vite.ts')

export default defineConfig(mergeConfig(__OPTIONS__, host?.() ?? {}))
