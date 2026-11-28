import { validateBlockContent } from '@studiobimo/backstage'
import { describe, expect, it } from 'vitest'

import { registry } from '../src/blocks/registry.ts'
import { PREVIEW_SAMPLES } from '../src/blocks/samples.ts'
import { PREVIEW_THUMBNAILS } from '../src/blocks/thumbnails.ts'

const pickable = [...registry.blocks.keys()].filter((name) => !registry.isSlotBlock(name))

describe('the registry', () => {
  it('has a sample and a thumbnail for every block an editor can pick', () => {
    expect(Object.keys(PREVIEW_SAMPLES).sort()).toEqual([...pickable].sort())
    expect(Object.keys(PREVIEW_THUMBNAILS).sort()).toEqual([...pickable].sort())
  })

  it.each(pickable)('accepts the sample of %s', (name) => {
    const block = registry.get(name)!
    expect(validateBlockContent(block, block.version, PREVIEW_SAMPLES[name]).ok).toBe(true)
  })
})
