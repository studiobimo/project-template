import { existsSync } from 'node:fs'

import { defineConfig } from 'eslint/config'
import globals from 'globals'

import { base as typescript } from '../typescript/eslint.js'

const hostConfig = new URL('../host/eslint.js', import.meta.url)
export const host = existsSync(hostConfig) ? (await import(hostConfig.href)).default : []

export const base = defineConfig([
  typescript,
  {
    files: ['*.config.ts', '.devtools/**/*.ts'],
    languageOptions: { globals: globals.node }
  }
])

export const web = defineConfig([
  base,
  {
    files: ['**/*.ts'],
    languageOptions: { globals: globals.browser }
  }
])

export const app = defineConfig([web, ...host])
