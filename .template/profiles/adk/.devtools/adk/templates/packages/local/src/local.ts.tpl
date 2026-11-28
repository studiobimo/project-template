import { prEvent } from '@scope/contracts'
import { createIngress } from '@scope/ingress'
import { MemoryBus, pushParent, traced } from '@scope/platform'
import { createWorker, type Judge } from '@scope/worker'

export interface LocalSecrets {
  githubSecret: string
  slackSecret: string
}

export function startLocal(judge: Judge, secrets: LocalSecrets, now?: () => number) {
  const bus = new MemoryBus()
  const worker = createWorker({ judge })
  const push = traced(worker, pushParent)
  bus.subscribe(prEvent.name, (body) =>
    push({ method: 'POST', path: '/', headers: {}, body: Buffer.from(body) })
  )
  return { bus, ingress: createIngress({ publisher: bus, ...secrets, now }) }
}
