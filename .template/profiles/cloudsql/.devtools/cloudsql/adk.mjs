import { writeFileSync } from 'node:fs'
import { basename, join } from 'node:path'

import { kebab } from '../scripts/slug.mjs'
import { die, inRoot, missingAnchor, printNext } from '../typescript/scaffold.mjs'
import { SCAFFOLD } from '../typescript/strings.mjs'
import { SAY, SESSIONS } from './adk-strings.mjs'

export function sessionsOnPostgres(root) {
  const { read, run, emit, need, patch } = inRoot(root)
  need(SESSIONS.files.cloudsql, SAY.hints.cloudsql)
  need(SESSIONS.files.sessions, SAY.hints.worker)
  if (read(SESSIONS.files.sessions).includes(SESSIONS.databaseMarker)) {
    die(SAY.already(SESSIONS.files.sessions))
  }

  const editsByPath = Object.entries(Object.groupBy(SESSIONS.edits, ({ path }) => path))
  for (const [path, edits] of editsByPath) {
    const anchor = missingAnchor(read(path), edits)
    if (anchor !== undefined) die(SCAFFOLD.missing(path, anchor.trim()))
  }
  for (const [path, edits] of editsByPath) patch(path, edits)
  writeFileSync(join(root, SESSIONS.files.sessions), read(SESSIONS.templates.sessions))
  console.log(SCAFFOLD.patched(SESSIONS.files.sessions))

  const scope = `@${kebab(basename(root))}/`
  emit({
    [SESSIONS.files.sessionsTest]: read(SESSIONS.templates.sessionsTest).replaceAll(
      SESSIONS.scopeToken,
      scope
    )
  })

  const directory = `./${SESSIONS.worker}`
  run('pnpm', ['--filter', directory, 'add', ...SESSIONS.dependencies])
  run('pnpm', ['--filter', directory, 'add', '--save-dev', ...SESSIONS.devDependencies])
  printNext(...SAY.next)
}
