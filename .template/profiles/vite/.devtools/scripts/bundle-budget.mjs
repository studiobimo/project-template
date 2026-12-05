#!/usr/bin/env node
import { readdirSync, readFileSync } from 'node:fs'
import { join, relative } from 'node:path'
import { parseArgs } from 'node:util'
import { gzipSync } from 'node:zlib'

import { budgetMessages as say, glyph } from './strings.mjs'

const { values } = parseArgs({
  options: {
    dir: { type: 'string', default: 'dist' },
    'chunk-kib': { type: 'string', default: '450' },
    'total-kib': { type: 'string', default: '550' },
    'startup-kib': { type: 'string' },
    'startup-module': { type: 'string', multiple: true, default: [] }
  }
})
const KiB = 1024
const kib = (bytes) => (bytes / KiB).toFixed(1)
const chunkLimit = Number(values['chunk-kib'])
const startupOnly = values['startup-kib'] !== undefined
const totalLimit = Number(startupOnly ? values['startup-kib'] : values['total-kib'])
const budget = startupOnly ? say.startup : say.total
const manifestPath = join(values.dir, '.vite', 'manifest.json')

function fail(message) {
  console.error(`${glyph.fail} ${message}`)
  process.exit(1)
}

function readManifest() {
  try {
    return JSON.parse(readFileSync(manifestPath, 'utf8'))
  } catch {
    return fail(say.noManifest(manifestPath))
  }
}

function startupFiles(modules) {
  const manifest = readManifest()
  const unknown = modules.filter((key) => !Object.hasOwn(manifest, key))
  if (unknown.length > 0) fail(say.unknownModules(unknown, manifestPath))
  const entries = Object.keys(manifest).filter((key) => manifest[key].isEntry)
  const keys = new Set([...entries, ...modules])
  for (const key of keys) {
    for (const imported of manifest[key].imports ?? []) keys.add(imported)
  }
  const files = [...keys].flatMap((key) => [manifest[key].file, ...(manifest[key].css ?? [])])
  return new Set(files.map((file) => join(values.dir, file)))
}

function reportWholeBundle(bytes) {
  const limit = Number(values['total-kib'])
  if (bytes > limit * KiB) console.warn(`${glyph.warn} ${say.whole.over(kib(bytes), limit)}`)
  else console.log(`${glyph.ok} ${say.whole.within(kib(bytes), limit)}`)
}

let files
try {
  files = readdirSync(values.dir, { recursive: true, withFileTypes: true })
    .filter((entry) => entry.isFile() && /\.(js|css)$/.test(entry.name))
    .map((entry) => join(entry.parentPath, entry.name))
} catch {
  fail(say.nothingBuilt(values.dir))
}
if (files.length === 0) fail(say.noFiles(values.dir))

const startup = startupOnly ? startupFiles(values['startup-module']) : undefined

let whole = 0
let total = 0
const problems = []
for (const file of files) {
  const bytes = readFileSync(file)
  const gzipped = gzipSync(bytes).length
  whole += gzipped
  if (!startup || startup.has(file)) total += gzipped
  if (file.endsWith('.js') && bytes.length > chunkLimit * KiB) {
    problems.push(say.chunkOver(relative(values.dir, file), kib(bytes.length), chunkLimit))
  }
}
if (startup) reportWholeBundle(whole)
if (total > totalLimit * KiB) {
  problems.push(budget.over(kib(total), totalLimit))
}

if (problems.length > 0) {
  for (const problem of problems) console.error(`${glyph.fail} ${problem}`)
  process.exit(1)
}
console.log(`${glyph.ok} ${budget.within(kib(total), totalLimit, chunkLimit)}`)
