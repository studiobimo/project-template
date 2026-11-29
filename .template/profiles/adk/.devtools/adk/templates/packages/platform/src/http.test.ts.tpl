import type { Server } from 'node:http'
import type { AddressInfo } from 'node:net'

import { SpanKind, SpanStatusCode, trace } from '@opentelemetry/api'
import { InMemorySpanExporter, SimpleSpanProcessor } from '@opentelemetry/sdk-trace-base'
import { afterEach, beforeAll, beforeEach, describe, expect, it, vi, type MockInstance } from 'vitest'

import { serve, type Handler } from './http.ts'
import { LOG } from './log.ts'
import { HTTP, TELEMETRY } from './strings.ts'
import { startTelemetry } from './telemetry.ts'

const PARENT = {
  traceId: '0af7651916cd43dd8448eb211c80319c',
  spanId: 'b7ad6b7169203331',
  header: '00-0af7651916cd43dd8448eb211c80319c-b7ad6b7169203331-01'
}

const exporter = new InMemorySpanExporter()

const servers: Server[] = []

async function start(handler: Handler): Promise<string> {
  const server = serve(handler, { port: 0 })
  servers.push(server)
  await new Promise((resolve) => server.once('listening', resolve))
  return `http://127.0.0.1:${(server.address() as AddressInfo).port}`
}

const lines = (spy: MockInstance) =>
  spy.mock.calls.map(([line]) => JSON.parse(String(line)) as Record<string, unknown>)

beforeAll(() => {
  startTelemetry('test', [{ spanProcessors: [new SimpleSpanProcessor(exporter)] }])
})

beforeEach(() => {
  exporter.reset()
  vi.stubEnv(LOG.env.project, 'demo')
  vi.spyOn(process.stdout, 'write').mockReturnValue(true)
})

afterEach(() => {
  vi.restoreAllMocks()
  vi.unstubAllEnvs()
  for (const server of servers.splice(0)) server.close()
})

describe('serve', () => {
  it('hands the handler the whole body and answers with its reply', async () => {
    const url = await start(async ({ body }) => ({ status: 200, body: body.toString().toUpperCase() }))
    const response = await fetch(url, { method: 'POST', body: 'hello' })
    expect(response.status).toBe(200)
    expect(await response.text()).toBe('HELLO')
  })

  it('answers 413 past the body limit without calling the handler', async () => {
    const handler = vi.fn<Handler>(async () => ({ status: 200, body: '' }))
    const url = await start(handler)
    const response = await fetch(url, { method: 'POST', body: Buffer.alloc(HTTP.limits.bodyBytes + 1) })
    expect(response.status).toBe(HTTP.statuses.tooLarge)
    expect(handler).not.toHaveBeenCalled()
  })

  it('answers 500 when the handler fails', async () => {
    const url = await start(async () => {
      throw new Error('boom')
    })
    const stderr = vi.spyOn(process.stderr, 'write').mockReturnValue(true)
    const response = await fetch(url, { method: 'POST', body: 'x' })
    expect(response.status).toBe(HTTP.statuses.failed)
    expect(lines(stderr)[0]).toMatchObject({
      severity: LOG.severities.error,
      message: HTTP.messages.failed,
      error: { message: 'boom' }
    })
  })

  it('answers within the flush bound when the telemetry flush hangs', async () => {
    const real = trace.getTracerProvider()
    const hung = {
      getTracer: real.getTracer.bind(real),
      getDelegate: () => ({ forceFlush: () => new Promise<void>(() => undefined) })
    }
    vi.spyOn(trace, 'getTracerProvider').mockReturnValue(hung)
    const url = await start(async () => ({ status: 200, body: 'ok' }))
    const response = await fetch(url, { method: 'POST', body: 'x' })
    expect(response.status).toBe(200)
  })

  it('runs the request in a server span under the incoming traceparent', async () => {
    const url = await start(async () => ({ status: 200, body: '' }))
    await fetch(`${url}/push`, { method: 'POST', body: 'x', headers: { traceparent: PARENT.header } })
    const [span] = exporter.getFinishedSpans()
    expect(span).toMatchObject({
      name: TELEMETRY.spans.request('POST', '/push'),
      kind: SpanKind.SERVER,
      parentSpanContext: { spanId: PARENT.spanId }
    })
    expect(span?.spanContext().traceId).toBe(PARENT.traceId)
    expect(span?.attributes).toMatchObject({
      [TELEMETRY.attributes.method]: 'POST',
      [TELEMETRY.attributes.path]: '/push',
      [TELEMETRY.attributes.status]: 200
    })
  })

  it('logs one line per request with the trace id of its span', async () => {
    const stdout = vi.spyOn(process.stdout, 'write').mockReturnValue(true)
    const url = await start(async () => ({ status: 202, body: '' }))
    await fetch(`${url}/push`, { method: 'POST', body: 'x' })
    const [span] = exporter.getFinishedSpans()
    const requests = lines(stdout).filter(({ message }) => message === HTTP.messages.request)
    expect(requests).toHaveLength(1)
    expect(requests[0]).toMatchObject({
      method: 'POST',
      path: '/push',
      status: 202,
      [LOG.keys.trace]: `projects/demo/traces/${span?.spanContext().traceId}`,
      [LOG.keys.spanId]: span?.spanContext().spanId
    })
    expect(requests[0]?.durationMs).toBeGreaterThanOrEqual(0)
  })

  it('marks the span failed and logs the error with the trace id on a handler failure', async () => {
    const stderr = vi.spyOn(process.stderr, 'write').mockReturnValue(true)
    vi.spyOn(process.stdout, 'write').mockReturnValue(true)
    const url = await start(async () => {
      throw new Error('boom')
    })
    await fetch(url, { method: 'POST', body: 'x' })
    const [span] = exporter.getFinishedSpans()
    expect(span?.status.code).toBe(SpanStatusCode.ERROR)
    expect(lines(stderr)[0]).toMatchObject({
      [LOG.keys.trace]: `projects/demo/traces/${span?.spanContext().traceId}`
    })
  })

  it('marks the span failed on a 5xx reply', async () => {
    vi.spyOn(process.stdout, 'write').mockReturnValue(true)
    const url = await start(async () => ({ status: 503, body: '' }))
    await fetch(url, { method: 'POST', body: 'x' })
    expect(exporter.getFinishedSpans()[0]?.status.code).toBe(SpanStatusCode.ERROR)
  })
})
