import { githubSignature } from '@scope/ingress'
import { startTelemetry, traced } from '@scope/platform'
import { ScriptedLlm } from '@scope/worker'
import { InMemorySpanExporter, SimpleSpanProcessor } from '@opentelemetry/sdk-trace-base'
import { SpanKind } from '@opentelemetry/api'
import { afterEach, beforeAll, beforeEach, describe, expect, it, vi } from 'vitest'

import { startLocal } from './local.ts'

const exporter = new InMemorySpanExporter()
const verdict = JSON.stringify({ verdict: 'approve', reason: 'documentation only' })

const signedPullRequest = (number: number) => {
  const body = Buffer.from(
    JSON.stringify({
      action: 'opened',
      number,
      pull_request: { title: 'docs: typo', body: 'Fixes a typo.' },
      repository: { full_name: 'acme/app' }
    })
  )
  return {
    method: 'POST',
    path: '/github',
    headers: {
      'x-hub-signature-256': githubSignature('gh', body),
      'x-github-event': 'pull_request',
      'x-github-delivery': `delivery-${number}`
    },
    body
  }
}

beforeAll(() => {
  startTelemetry('test', [{ spanProcessors: [new SimpleSpanProcessor(exporter)] }])
})

beforeEach(() => exporter.reset())

afterEach(() => {
  vi.restoreAllMocks()
  vi.unstubAllEnvs()
})

describe('ingress to worker, in process', () => {
  const setup = () => {
    const { ingress, bus } = startLocal(new ScriptedLlm(() => verdict), {
      githubSecret: 'gh',
      slackSecret: 'sl'
    })
    return { ingress: traced(ingress), bus }
  }

  it('carries a signed webhook through the bus to a verdict', async () => {
    const { ingress, bus } = setup()
    expect((await ingress(signedPullRequest(7))).status).toBe(200)
    await bus.idle()
    expect(bus.deliveries).toHaveLength(1)
    expect(JSON.parse(bus.deliveries[0]?.reply.body ?? '')).toMatchObject({ verdict: 'approve' })
    expect(bus.deadLetters).toHaveLength(0)
  })

  it('keeps one trace id from the ingress request to the last workflow step', async () => {
    const { ingress, bus } = setup()
    await ingress(signedPullRequest(7))
    await bus.idle()
    const spans = exporter.getFinishedSpans()
    const names = spans.map((span) => span.name)
    expect(names).toEqual(
      expect.arrayContaining([
        'POST /github',
        'pr-events publish',
        'pr-events process',
        'workflow triage',
        'step facts'
      ])
    )
    expect(names.some((name) => name.startsWith('invoke_agent'))).toBe(true)
    expect(new Set(spans.map((span) => span.spanContext().traceId)).size).toBe(1)
  })

  it('keeps the push span, the process span and a failure log in the webhook trace', async () => {
    vi.stubEnv('GOOGLE_CLOUD_PROJECT', 'demo')
    vi.spyOn(process.stdout, 'write').mockReturnValue(true)
    const stderr = vi.spyOn(process.stderr, 'write').mockReturnValue(true)
    const { ingress, bus } = startLocal(new ScriptedLlm(() => 'not json'), {
      githubSecret: 'gh',
      slackSecret: 'sl'
    })
    await traced(ingress)(signedPullRequest(7))
    await bus.idle()
    const spans = exporter.getFinishedSpans()
    const publish = spans.find((span) => span.name === 'pr-events publish')
    const push = spans.find((span) => span.kind === SpanKind.SERVER && span.name === 'POST /')
    const consumed = spans.find((span) => span.name === 'pr-events process')
    expect(push?.parentSpanContext?.spanId).toBe(publish?.spanContext().spanId)
    expect(consumed?.parentSpanContext?.spanId).toBe(push?.spanContext().spanId)
    const failures = stderr.mock.calls.map(([line]) => JSON.parse(String(line)) as Record<string, unknown>)
    expect(failures.length).toBeGreaterThan(0)
    for (const failure of failures) {
      expect(failure['logging.googleapis.com/trace']).toBe(
        `projects/demo/traces/${publish?.spanContext().traceId}`
      )
    }
  })

  it('starts a separate trace for each webhook', async () => {
    const { ingress, bus } = setup()
    await ingress(signedPullRequest(7))
    await ingress(signedPullRequest(8))
    await bus.idle()
    const traces = new Set(exporter.getFinishedSpans().map((span) => span.spanContext().traceId))
    expect(traces.size).toBe(2)
  })

  it('sends the trace context in the message attributes, not in the payload', async () => {
    const { ingress, bus } = setup()
    const seen: Array<Record<string, string>> = []
    const publish = bus.publish.bind(bus)
    bus.publish = (topic, message) => {
      seen.push(message.attributes)
      return publish(topic, message)
    }
    await ingress(signedPullRequest(7))
    await bus.idle()
    expect(seen[0]?.traceparent).toMatch(/^00-[0-9a-f]{32}-[0-9a-f]{16}-0[01]$/)
  })
})
