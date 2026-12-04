import { existsSync } from 'node:fs'

import type { PluginOption } from 'vite'
import type { TestProjectInlineConfiguration } from 'vitest/config'

import { test } from '../typescript/vitest.ts'
import { hosting } from './hosting.ts'

const setup = './src/test/setup.ts'

export function base(plugins: PluginOption[] = []): TestProjectInlineConfiguration {
  return {
    resolve: { tsconfigPaths: true },
    plugins,
    test: {
      ...test,
      environment: 'jsdom',
      globals: true,
      setupFiles: existsSync(setup) ? [setup] : [],
      css: true
    }
  }
}

export function client(plugins: PluginOption[] = []): TestProjectInlineConfiguration {
  const config = base(plugins)
  return { ...config, test: { ...config.test, name: 'client' } }
}

export async function projects(
  plugins: PluginOption[] = []
): Promise<TestProjectInlineConfiguration[]> {
  return [
    client(plugins),
    ...((await hosting<TestProjectInlineConfiguration[]>('vitest.ts')) ?? [])
  ]
}
