import type { On, PluginOptions } from 'claude-code'

import { register as stackScan } from '../parts/stack-scan/hooks/pins'

export function register(on: On, options: PluginOptions) {
  stackScan(on, options)
}
