import { createAdminEntrypoint } from '@studiobimo/backstage/admin/entrypoint'
import { registry } from '__SITE_PACKAGE__/registry'

export { default } from './index.ts'
export const AdminEntrypoint = createAdminEntrypoint(registry)
