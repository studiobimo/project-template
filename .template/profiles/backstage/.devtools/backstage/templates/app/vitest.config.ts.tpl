import { defineConfig, type TestProjectInlineConfiguration } from 'vitest/config'

import { hosting } from '__ROOT__/.devtools/vite/vite.ts'

const projects = await hosting<TestProjectInlineConfiguration[]>('vitest.ts')

export default defineConfig({ test: { projects } })
