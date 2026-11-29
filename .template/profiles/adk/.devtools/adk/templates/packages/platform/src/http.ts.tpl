import { createServer, type Server } from 'node:http'

import { SpanKind, SpanStatusCode, type Context, type Span } from '@opentelemetry/api'

import { logger } from './log.ts'
import { HTTP, TELEMETRY } from './strings.ts'
import { extractTraceContext, flushTelemetry, inSpan } from './telemetry.ts'

export interface HttpRequest {
  method: string
  path: string
  headers: Record<string, string | undefined>
  body: Buffer
}

export interface Reply {
  status: number
  body: string
}

export type Handler = (request: HttpRequest) => Promise<Reply>

export type ParentOf = (request: HttpRequest) => Context

export interface ServeOptions {
  port?: number
  parent?: ParentOf
}

const headerParent: ParentOf = ({ headers }) => extractTraceContext(headers)

const flatten = (headers: Record<string, string | string[] | undefined>) =>
  Object.fromEntries(Object.entries(headers).map(([name, value]) => [name, [value].flat().join(',')]))

const flushQuietly = () =>
  flushTelemetry(HTTP.limits.flushMs).catch((error: unknown) =>
    logger.error(HTTP.messages.flushFailed, { error })
  )

function record(span: Span, { method, path }: HttpRequest, status: number, startedAt: number) {
  span.setAttribute(TELEMETRY.attributes.status, status)
  if (status >= HTTP.statuses.firstServerError) span.setStatus({ code: SpanStatusCode.ERROR })
  logger.info(HTTP.messages.request, { method, path, status, durationMs: Date.now() - startedAt })
}

export const traced =
  (handler: Handler, parent: ParentOf = headerParent): Handler =>
  (request) =>
    inSpan(
      TELEMETRY.spans.request(request.method, request.path),
      async (span) => {
        const startedAt = Date.now()
        span.setAttributes({
          [TELEMETRY.attributes.method]: request.method,
          [TELEMETRY.attributes.path]: request.path
        })
        const reply = await handler(request).catch((error: unknown) => {
          logger.error(HTTP.messages.failed, { error })
          span.recordException(error instanceof Error ? error : String(error))
          return { status: HTTP.statuses.failed, body: '' }
        })
        record(span, request, reply.status, startedAt)
        return reply
      },
      { kind: SpanKind.SERVER },
      parent(request)
    )

let guarded = false

function guardProcess() {
  if (guarded) return
  guarded = true
  process.on('uncaughtException', (error) => {
    logger.error(HTTP.messages.uncaughtException, { error })
    process.exit(HTTP.exitCodes.crashed)
  })
  process.on('unhandledRejection', (reason) => {
    logger.error(HTTP.messages.unhandledRejection, { error: reason })
  })
}

export function serve(
  handler: Handler,
  { port = Number(process.env.PORT ?? HTTP.defaultPort), parent }: ServeOptions = {}
): Server {
  guardProcess()
  const handle = traced(handler, parent)
  const server = createServer((request, response) => {
    const chunks: Buffer[] = []
    let size = 0
    let tooLarge = false
    request.on('data', (chunk: Buffer) => {
      if (tooLarge) return
      size += chunk.length
      if (size <= HTTP.limits.bodyBytes) {
        chunks.push(chunk)
        return
      }
      tooLarge = true
      chunks.length = 0
      response
        .writeHead(HTTP.statuses.tooLarge, { connection: 'close' })
        .end(() => request.destroy())
    })
    request.on('error', (error: Error) => {
      logger.error(HTTP.messages.failed, { error })
      response.destroy()
    })
    request.on('end', () => {
      if (tooLarge) return
      handle({
        method: request.method ?? 'GET',
        path: new URL(request.url ?? '/', 'http://localhost').pathname,
        headers: flatten(request.headers),
        body: Buffer.concat(chunks)
      })
        .then(async (reply) => {
          await flushQuietly()
          return reply
        })
        .then(({ status, body }) => response.writeHead(status).end(body))
        .catch((error: unknown) => {
          logger.error(HTTP.messages.failed, { error })
          response.writeHead(HTTP.statuses.failed).end()
        })
    })
  })
  server.listen(port, () => logger.info(HTTP.messages.listening(port)))
  process.on('SIGTERM', () => server.close(() => process.exit(0)))
  return server
}
