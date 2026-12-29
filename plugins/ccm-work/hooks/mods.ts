import type { On, PluginOptions } from 'claude-code'

import { register as relay } from '../parts/overseer/hooks/relay'
import { register as taskRunner } from '../parts/task-runner/hooks/board'

export function register(on: On, options: PluginOptions) {
  taskRunner(on, options)
  relay(on, options)
}
