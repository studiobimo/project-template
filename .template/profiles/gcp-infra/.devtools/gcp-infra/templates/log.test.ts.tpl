import { trace, TraceFlags } from '@opentelemetry/api'
import { afterEach, describe, expect, it, vi } from 'vitest'

import { entry, LOG, logger } from './log.ts'

const SPAN = {
  traceId: '0af7651916cd43dd8448eb211c80319c',
  spanId: 'b7ad6b7169203331',
  traceFlags: TraceFlags.SAMPLED
}

const inSpan = () =>
  vi.spyOn(trace, 'getActiveSpan').mockReturnValue(trace.wrapSpanContext(SPAN))

const written = (spy: ReturnType<typeof vi.spyOn>) =>
  JSON.parse(String(spy.mock.calls[0]?.[0])) as Record<string, unknown>

afterEach(() => {
  vi.restoreAllMocks()
  vi.unstubAllEnvs()
})

describe('entry', () => {
  it('carries severity, message, time and the extra fields', () => {
    const line = entry('info', 'hello', { count: 2 }, new Date(0))
    expect(line).toEqual({
      [LOG.keys.severity]: 'INFO',
      [LOG.keys.message]: 'hello',
      [LOG.keys.time]: '1970-01-01T00:00:00.000Z',
      count: 2
    })
  })

  it('keeps its own keys when a field has the same name', () => {
    expect(entry('info', 'hello', { severity: 'x', message: 'y' })).toMatchObject({
      severity: 'INFO',
      message: 'hello'
    })
  })

  it('serializes errors with name, message and stack', () => {
    const line = entry('error', 'failed', { error: new RangeError('out') })
    expect(line.error).toMatchObject({ name: 'RangeError', message: 'out' })
    expect((line.error as { stack: string }).stack).toContain('RangeError')
  })

  it('correlates with the active span under the project', () => {
    vi.stubEnv(LOG.env.project, 'demo')
    inSpan()
    expect(entry('info', 'hello')).toMatchObject({
      [LOG.keys.trace]: `projects/demo/traces/${SPAN.traceId}`,
      [LOG.keys.spanId]: SPAN.spanId,
      [LOG.keys.sampled]: true
    })
  })

  it('has no correlation outside a span', () => {
    vi.stubEnv(LOG.env.project, 'demo')
    expect(entry('info', 'hello')).not.toHaveProperty([LOG.keys.trace])
  })

  it('has no correlation without a project', () => {
    vi.stubEnv(LOG.env.project, '')
    inSpan()
    expect(entry('info', 'hello')).not.toHaveProperty([LOG.keys.trace])
  })
})

describe('logger', () => {
  it('writes one JSON line to stdout', () => {
    const out = vi.spyOn(process.stdout, 'write').mockReturnValue(true)
    logger.warning('careful', { id: 7 })
    expect(out.mock.calls[0]?.[0]).toMatch(/\n$/)
    expect(written(out)).toMatchObject({ severity: 'WARNING', message: 'careful', id: 7 })
  })

  it('writes errors to stderr', () => {
    const out = vi.spyOn(process.stdout, 'write').mockReturnValue(true)
    const err = vi.spyOn(process.stderr, 'write').mockReturnValue(true)
    logger.error('failed')
    expect(out).not.toHaveBeenCalled()
    expect(written(err)).toMatchObject({ severity: 'ERROR', message: 'failed' })
  })
})
