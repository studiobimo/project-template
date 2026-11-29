export const TELEMETRY = {
  tracer: 'platform',
  attributes: {
    topic: 'messaging.destination.name',
    orderingKey: 'messaging.gcp_pubsub.message.ordering_key',
    messageId: 'messaging.message.id',
    system: 'messaging.system',
    method: 'http.request.method',
    path: 'url.path',
    status: 'http.response.status_code'
  },
  values: { system: 'gcp_pubsub' },
  spans: {
    publish: (topic: string) => `${topic} publish`,
    process: (topic: string) => `${topic} process`,
    request: (method: string, path: string) => `${method} ${path}`
  }
}

export const BUS = {
  maxAttempts: 5
}

export const HTTP = {
  defaultPort: 8080,
  limits: { bodyBytes: 1024 * 1024, flushMs: 2000 },
  statuses: { tooLarge: 413, failed: 500, firstServerError: 500 },
  exitCodes: { crashed: 1 },
  messages: {
    listening: (port: number) => `listening on ${port}`,
    failed: 'unhandled error',
    request: 'request',
    flushFailed: 'telemetry flush failed',
    uncaughtException: 'uncaught exception',
    unhandledRejection: 'unhandled rejection'
  }
}
