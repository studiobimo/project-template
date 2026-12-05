import { GLYPH } from '../typescript/strings.mjs'

export const glyph = GLYPH
export const devtools = 'make -C .devtools'

export const packageMessages = {
  usage: (tasks) => `usage: packages.mjs <${tasks.join('|')}> [app-dir...]`,
  noTsconfig: (name) =>
    `${name} has a src/ and no tsconfig.json: add one that extends a tsconfig from .devtools/vite/`,
  unlistedApp: (name) =>
    `${name} has a vite.config.ts but is not in APPS, so it has no build and no budget: list it in .devtools/Makefile`
}

export const budgetMessages = {
  nothingBuilt: (dir) => `bundle budget: nothing built in ${dir}/. Build first.`,
  noFiles: (dir) => `bundle budget: no .js or .css files in ${dir}/`,
  chunkOver: (file, kib, limit) =>
    `${file} is ${kib} KiB, over ${limit} KiB: split it with a lazy route, lazy(), or a vendor chunk`,
  noManifest: (path) =>
    `bundle budget: no ${path}: set build.manifest in vite.config.ts and rebuild`,
  unknownModules: (modules, path) =>
    `bundle budget: ${modules.join(', ')} not in ${path}: BUNDLE_STARTUP_MODULES takes its keys`,
  whole: {
    over: (kib, limit) =>
      `bundle budget: the whole bundle is ${kib} KiB gzipped, over ${limit} KiB: a warning, as only startup is enforced`,
    within: (kib, limit) => `bundle budget: the whole bundle is ${kib} of ${limit} KiB gzipped`
  },
  total: {
    over: (kib, limit) => `the bundle is ${kib} KiB gzipped, over ${limit} KiB`,
    within: (kib, limit, chunk) =>
      `bundle budget: ${kib} of ${limit} KiB gzipped, every chunk under ${chunk} KiB`
  },
  startup: {
    over: (kib, limit) =>
      `startup loads ${kib} KiB gzipped, over ${limit} KiB: lazy() what it can do without`,
    within: (kib, limit, chunk) =>
      `bundle budget: startup loads ${kib} of ${limit} KiB gzipped, every chunk under ${chunk} KiB`
  }
}
