import { readFileSync } from 'node:fs'
import { dirname, join } from 'node:path'
import { fileURLToPath } from 'node:url'

const LOGGER = {
  directory: join(dirname(fileURLToPath(import.meta.url)), 'templates'),
  suffix: '.tpl',
  files: ['log.ts', 'log.test.ts']
}

export const loggerFiles = () =>
  Object.fromEntries(
    LOGGER.files.map((name) => [
      name,
      readFileSync(join(LOGGER.directory, `${name}${LOGGER.suffix}`), 'utf8')
    ])
  )
