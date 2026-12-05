import react from '@vitejs/plugin-react'
import type { TestProjectInlineConfiguration } from 'vitest/config'

import { base as web, client as webClient, projects as webProjects } from './vitest.base.ts'

export const base: TestProjectInlineConfiguration = web([react()])

export const client = () => webClient([react()])

export const projects = () => webProjects([react()])
