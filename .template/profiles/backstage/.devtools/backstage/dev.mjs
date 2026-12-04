#!/usr/bin/env node
import { spawn } from 'node:child_process'
import { dirname, join } from 'node:path'
import { setTimeout as sleep } from 'node:timers/promises'
import { fileURLToPath } from 'node:url'

import { GLYPH } from '../typescript/strings.mjs'
import { BACKSTAGE, SAY } from './strings.mjs'

const root = join(dirname(fileURLToPath(import.meta.url)), '..', '..')
const { dev, dirs, local } = BACKSTAGE
const children = []
let stopping = false

function stop(code) {
  if (stopping) return
  stopping = true
  for (const child of children) child.kill()
  process.exit(code)
}

function start(name, dir) {
  const child = spawn('pnpm', ['exec', 'vite'], {
    cwd: join(root, dir),
    stdio: ['ignore', 'pipe', 'pipe']
  })
  const label = (chunk) => chunk.toString().replace(/^(?=.)/gm, `[${name}] `)
  child.stdout.on('data', (chunk) => process.stdout.write(label(chunk)))
  child.stderr.on('data', (chunk) => process.stderr.write(label(chunk)))
  child.on('exit', (code) => stop(code ?? 1))
  children.push(child)
}

async function waitFor(url) {
  for (let attempt = 0; attempt < dev.attempts; attempt += 1) {
    if (
      await fetch(url).then(
        ({ ok }) => ok,
        () => false
      )
    )
      return
    await sleep(dev.intervalMs)
  }
  console.error(`${GLYPH.fail} ${SAY.notReady(url)}`)
  stop(1)
}

process.on('SIGINT', () => stop(0))
process.on('SIGTERM', () => stop(0))

start('admin', dirs.admin)
await waitFor(`${local.adminOrigin}${dev.health}`)
start('site', dirs.site)
console.log(SAY.running(local))
