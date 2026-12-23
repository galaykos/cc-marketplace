import type { On, PluginOptions } from 'claude-code'

import { register as taskRunner } from '../parts/task-runner/hooks/board'

export function register(on: On, options: PluginOptions) {
  taskRunner(on, options)
}
