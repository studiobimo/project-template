import { BACKSTAGE } from './strings.mjs'

const { placeholders, local, rateLimit } = BACKSTAGE

const json = (value) => `${JSON.stringify(value, null, 2)}\n`

const scopeOf = (slug, env, index) => {
  const suffix = env ? `-${env}` : ''
  const host = env === undefined ? undefined : placeholders.host(slug, env)
  return {
    env,
    suffix,
    siteUrl: host ? `https://${host}` : local.siteUrl,
    adminOrigin: host ? `https://admin.${host}` : local.adminOrigin,
    kv: [{ binding: 'SITE', id: String(index).padStart(placeholders.id.length, '0') }],
    media: [{ binding: 'MEDIA', bucket_name: `${slug}-media${suffix}` }],
    namespace: String(rateLimit.firstNamespace + index)
  }
}

const scopes = ({ slug, envs }) => [
  scopeOf(slug, undefined, 0),
  ...envs.map((env, index) => scopeOf(slug, env, index + 1))
]

const withEnvironments = (project, base, bindings) => {
  const [top, ...deployed] = scopes(project)
  const { observability } = project
  return json({
    ...base,
    ...bindings(top),
    env: Object.fromEntries(
      deployed.map((scope) => [scope.env, { observability, ...bindings(scope) }])
    )
  })
}

const baseOf = ({ compatibilityDate, observability, repo }, name, main) => ({
  $schema: `${repo}/node_modules/wrangler/config-schema.json`,
  name,
  main,
  compatibility_date: compatibilityDate,
  compatibility_flags: ['nodejs_compat'],
  observability,
  upload_source_maps: true
})

export const siteWrangler = (project) =>
  withEnvironments(
    project,
    baseOf(project, `${project.slug}-site`, 'worker/index.ts'),
    (scope) => ({
      assets: { binding: 'ASSETS' },
      kv_namespaces: scope.kv,
      r2_buckets: scope.media,
      services: [
        {
          binding: 'ADMIN',
          service: `${project.slug}-admin${scope.suffix}`,
          entrypoint: 'AdminEntrypoint'
        }
      ],
      ratelimits: [
        {
          name: 'FORM_LIMITER',
          namespace_id: scope.namespace,
          simple: { limit: rateLimit.limit, period: rateLimit.period }
        }
      ],
      vars: { ADMIN_ORIGIN: scope.adminOrigin, SITE_URL: scope.siteUrl }
    })
  )

export const adminWrangler = (project, assets) =>
  withEnvironments(
    project,
    baseOf(project, `${project.slug}-admin`, 'worker/entry.ts'),
    (scope) => ({
      assets: {
        binding: assets.binding,
        directory: `${BACKSTAGE.dirs.package}/${assets.directory}`,
        not_found_handling: assets.notFoundHandling,
        run_worker_first: assets.runWorkerFirst
      },
      vars: { SITE_ORIGIN: scope.siteUrl },
      d1_databases: [
        {
          binding: 'DB',
          database_name: `${project.slug}${scope.suffix}`,
          database_id: placeholders.databaseId,
          migrations_dir: BACKSTAGE.dirs.migrations
        }
      ],
      kv_namespaces: scope.kv,
      r2_buckets: scope.media
    })
  )
