import type { On, PluginOptions } from 'claude-code'

import { register as secretScanning } from '../parts/secret-scanning/hooks/redact'
import { register as skillRouter } from '../parts/skill-router/hooks/mods'
import { register as sessionHud } from '../parts/session-hud/hooks/hud'

export function register(on: On, options: PluginOptions) {
  secretScanning(on, options)
  skillRouter(on, options)
  sessionHud(on, options)
}
