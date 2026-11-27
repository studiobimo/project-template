import { trace, TraceFlags } from '@opentelemetry/api'

export const LOG = {
  severities: { debug: 'DEBUG', info: 'INFO', warning: 'WARNING', error: 'ERROR' },
  keys: {
    severity: 'severity',
    message: 'message',
    time: 'time',
    trace: 'logging.googleapis.com/trace',
    spanId: 'logging.googleapis.com/spanId',
    sampled: 'logging.googleapis.com/trace_sampled'
  },
  env: { project: 'GOOGLE_CLOUD_PROJECT' }
} as const

export type Severity = keyof typeof LOG.severities
export type Fields = Record<string, unknown>

export const serializeError = (error: Error): Fields => ({
  name: error.name,
  message: error.message,
  stack: error.stack
})

const serialize = (value: unknown): unknown =>
  value instanceof Error ? serializeError(value) : value

const correlation = (project: string | undefined): Fields => {
  const context = trace.getActiveSpan()?.spanContext()
  if (!project || !context || !trace.isSpanContextValid(context)) return {}
  return {
    [LOG.keys.trace]: `projects/${project}/traces/${context.traceId}`,
    [LOG.keys.spanId]: context.spanId,
    [LOG.keys.sampled]: (context.traceFlags & TraceFlags.SAMPLED) === TraceFlags.SAMPLED
  }
}

export function entry(
  severity: Severity,
  message: string,
  fields: Fields = {},
  now: Date = new Date()
): Fields {
  return {
    ...Object.fromEntries(Object.entries(fields).map(([key, value]) => [key, serialize(value)])),
    [LOG.keys.severity]: LOG.severities[severity],
    [LOG.keys.message]: message,
    [LOG.keys.time]: now.toISOString(),
    ...correlation(process.env[LOG.env.project])
  }
}

export function log(severity: Severity, message: string, fields: Fields = {}): void {
  const stream = severity === 'error' ? process.stderr : process.stdout
  stream.write(`${JSON.stringify(entry(severity, message, fields))}\n`)
}

export const logger = {
  debug: (message: string, fields?: Fields) => log('debug', message, fields),
  info: (message: string, fields?: Fields) => log('info', message, fields),
  warning: (message: string, fields?: Fields) => log('warning', message, fields),
  error: (message: string, fields?: Fields) => log('error', message, fields)
}
