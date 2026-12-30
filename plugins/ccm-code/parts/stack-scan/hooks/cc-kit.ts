import type {
  Args,
  EngineInterface,
  FsStat,
  On,
  ProcessRunInit,
  ProcessRunResult,
  ResultOf,
} from 'claude-code'

export type Host = {
  run: (argv: readonly string[], init?: ProcessRunInit) => Promise<ProcessRunResult>
  read: (path: string) => Promise<string>
  stat: (path: string) => Promise<FsStat>
  now: () => Promise<number>
  sessionId: () => Promise<string>
  cwd: () => Promise<string>
  projectDir: () => Promise<string | undefined>
}

export const MODS_FLOOR = '2.1.291'

const PHASE_TTL_MS = 120 * 60 * 1000

const GIT_TIMEOUT_MS = 2000

export function hostOf($: EngineInterface): Host {
  return {
    run: (argv, init) => $.process.run(argv, init),
    read: path => $.fs.read(path),
    stat: path => $.fs.stat(path),
    now: () => $.clock.now(),
    sessionId: () => $.session.id(),
    cwd: () => $.session.cwd(),
    projectDir: () => $.env.get('CLAUDE_PROJECT_DIR'),
  }
}

function partsOf(version: string): [number, number, number] | null {
  const match = /^(\d+)\.(\d+)\.(\d+)/.exec(version)

  return match ? [Number(match[1]), Number(match[2]), Number(match[3])] : null
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === 'object' && value !== null && !Array.isArray(value)
}

function parsed(text: string): unknown {
  try {
    return JSON.parse(text)
  } catch {
    return null
  }
}

// Folds `..` without resolving symlinks, as `cd -- "$1/$up" && pwd` does in cc_state_root.
function joined(dir: string, relative: string): string {
  const parts = dir.split('/').filter(part => part !== '')

  for (const part of relative.split('/')) {
    if (part === '..') {
      parts.pop()
    } else if (part !== '' && part !== '.') {
      parts.push(part)
    }
  }

  return `/${parts.join('/')}`
}

export function isSupported(version: string): boolean {
  const seen = partsOf(version)
  const floor = partsOf(MODS_FLOOR)

  if (!seen || !floor) {
    return false
  }

  const [major, minor, patch] = seen
  const [floorMajor, floorMinor, floorPatch] = floor

  if (major !== floorMajor) {
    return major > floorMajor
  }

  return minor !== floorMinor ? minor > floorMinor : patch >= floorPatch
}

export function switchOn(value: string | undefined, option?: boolean): boolean {
  if (value === undefined || value === '') {
    return option ?? true
  }

  return !/^\s*(off|0|false|no)\s*$/i.test(value)
}

export async function gitLine(host: Host, args: string[]): Promise<string | null> {
  const ran = await host
    .run(['git', ...args], { cwd: await host.cwd(), timeoutMs: GIT_TIMEOUT_MS })
    .catch(() => null)

  return ran?.exitCode === 0 ? ran.stdout.trim() : null
}

// Per host, and a hook builds one host per call: the calls of one hook share one git run, the next hook runs its own.
const roots = new WeakMap<Host, Promise<string>>()

export function stateRoot(host: Host): Promise<string> {
  const held = roots.get(host)

  if (held !== undefined) {
    return held
  }

  const root = rootOf(host)

  roots.set(host, root)

  return root
}

async function rootOf(host: Host): Promise<string> {
  const cwd = await host.cwd()
  const up = await gitLine(host, ['rev-parse', '--show-cdup'])

  if (up !== null) {
    return up === '' ? cwd : joined(cwd, up)
  }

  const projectDir = ((await host.projectDir()) ?? '').replace(/\/$/, '')

  return projectDir !== '' && `${cwd}/`.startsWith(`${projectDir}/`) ? projectDir : cwd
}

// Plugins wrote these under .claude/ before 2026-11-14: read there when the new path holds nothing, never write there.
const ARTIFACTS_DIR = '.cc-artifacts'
const LEGACY_DIR = '.claude'

// This session's own sentinel, as templates/blocks/phase-file.md names it: another session's phase never counts here.
export function phaseFile(root: string, sessionId: string, base: string = ARTIFACTS_DIR): string | null {
  const key = sessionId.replace(/[^A-Za-z0-9_-]/g, '')

  return key === '' ? null : `${root}/${base}/cc-phase/${key}.json`
}

async function statted(host: Host, path: string): Promise<{ path: string; stat: FsStat } | null> {
  const stat = await host.stat(path).catch(() => null)

  return stat === null ? null : { path, stat }
}

export async function liveSentinel(host: Host, root?: string): Promise<{ phase: string } | null> {
  const at = root ?? (await stateRoot(host))
  const sessionId = await host.sessionId()
  const path = phaseFile(at, sessionId)
  const legacy = phaseFile(at, sessionId, LEGACY_DIR)

  if (path === null || legacy === null) {
    return null
  }

  const found = (await statted(host, path)) ?? (await statted(host, legacy))
  const text = found ? await host.read(found.path).catch(() => null) : null

  if (!found || text === null || (await host.now()) - found.stat.mtimeMs > PHASE_TTL_MS) {
    return null
  }

  const data = parsed(text)

  if (!isRecord(data) || typeof data.phase !== 'string' || data.phase === '') {
    return null
  }

  return { phase: data.phase }
}

export async function activeRun(
  host: Host,
): Promise<{ slug: string; branch: string; index_path?: string; root: string } | null> {
  const root = await stateRoot(host)
  // task-runner copies its old dir in and leaves it, so the legacy file counts only while the new dir is absent.
  const text =
    (await host.read(`${root}/${ARTIFACTS_DIR}/task-runner/active-run.json`).catch(() => null)) ??
    ((await host.stat(`${root}/${ARTIFACTS_DIR}/task-runner`).catch(() => null)) === null
      ? await host.read(`${root}/${LEGACY_DIR}/task-runner/active-run.json`).catch(() => null)
      : null)
  const data = text === null ? null : parsed(text)

  if (!isRecord(data) || typeof data.slug !== 'string') {
    return null
  }

  const branch = typeof data.branch === 'string' ? data.branch : ''
  const ref = await host
    .run(['git', 'symbolic-ref', '-q', 'HEAD'], { cwd: await host.cwd(), timeoutMs: GIT_TIMEOUT_MS })
    .catch(() => null)
  // Exit 1 is a detached head, as the bash readers name it; any other failure leaves the branch unknown, which never hides a run.
  const current =
    ref?.exitCode === 0 ? ref.stdout.trim().replace(/^refs\/heads\//, '') : ref?.exitCode === 1 ? 'HEAD' : null

  if (branch !== '' && current !== null && current !== branch) {
    return null
  }

  return {
    slug: data.slug,
    branch,
    ...(typeof data.index_path === 'string' && { index_path: data.index_path }),
    root,
  }
}

let counting: Promise<void> = Promise.resolve()

// Counts only, never text, in this plugin's own $.store under `outcomes`; one write at a time, so no count is lost.
export function countOutcome($: Pick<EngineInterface, 'store'>, name: string): Promise<void> {
  counting = counting.then(async () => {
    try {
      const held = await $.store.get('outcomes')
      const counts = isRecord(held) ? held : {}
      const seen = counts[name]

      await $.store.set('outcomes', { ...counts, [name]: (typeof seen === 'number' ? seen : 0) + 1 })
    } catch {
      // A count that cannot be kept changes nothing the person sees.
    }
  })

  return counting
}

const firstWord = (text: string) => text.trim().split(/\s/, 1)[0] ?? ''

export function registerSuggestion(
  on: On,
  spec: {
    transition: string
    tools?: string
    onToolCall?: (
      host: Host,
      e: Args<'tool.call'>,
      r: ResultOf['tool.call'],
    ) => Promise<string | null>
    atTurnEnd?: (host: Host) => Promise<string | null>
    stillDue?: (host: Host, key: string) => Promise<boolean>
    text: (key: string) => string
  },
): void {
  let armed: { session: string; keys: string[] } = { session: '', keys: [] }
  const shown = new Set<string>()
  let offered: { session: string; text: string } | null = null

  const armedIn = (session: string) => (armed.session === session ? armed.keys : [])

  const onToolCall = spec.onToolCall
  const tools = new RegExp(`^(?:${spec.tools ?? '.*'})$`)

  if (onToolCall) {
    on('tool.call', { tool: tools }, async ($, e, next) => {
      const r = await next(e)

      if (e.agentId !== undefined) {
        return r
      }

      const isOn =
        switchOn(await $.env.get('CC_SUGGEST')) &&
        isSupported((await $.session.version()).version)

      if (!isOn) {
        return r
      }

      const host = hostOf($)
      const key = await onToolCall(host, e, r)

      if (key === null || (await liveSentinel(host)) !== null) {
        return r
      }

      const session = await host.sessionId()

      armed = { session, keys: [...armedIn(session), key] }

      return r
    }).catch(($, e, next) => next(e))
  }

  on('turn.complete', async ($, e, next) => {
    const r = await next(e)

    if (e.agentId !== undefined) {
      return r
    }

    const host = hostOf($)
    const session = await host.sessionId()
    const candidates = armedIn(session)
    const isIdle = candidates.length === 0 && !spec.atTurnEnd

    if (isIdle || !isSupported((await $.session.version()).version)) {
      return r
    }

    armed = { session, keys: [] }

    if (!switchOn(await $.env.get('CC_SUGGEST')) || (await liveSentinel(host)) !== null) {
      return r
    }

    const atEnd = spec.atTurnEnd ? await spec.atTurnEnd(host) : null
    const dedupeOf = (key: string) => `${session}|${spec.transition}|${key}`

    const key = [...candidates, ...(atEnd === null ? [] : [atEnd])]
      .filter(candidate => !shown.has(dedupeOf(candidate)))
      .at(-1)

    if (key === undefined || (spec.stillDue && !(await spec.stillDue(host, key)))) {
      return r
    }

    const text = spec.text(key)
    const { isShown } = await $.prompt.suggest({ text })

    if (isShown) {
      shown.add(dedupeOf(key))
      offered = { session, text }
      void countOutcome($, `suggest.${spec.transition}.shown`)
    } else {
      armed = { session, keys: [key, ...armedIn(session)] }
    }

    return r
  }).catch(($, e, next) => next(e))

  // The person's next prompt settles an offer: the suggested command sent (Tab, edited or not) or something else.
  on('prompt.submit', async ($, e, next) => {
    const pending = offered

    if (pending !== null && e.origin.kind === 'composer' && pending.session === (await $.session.id())) {
      offered = null

      const outcome = firstWord(e.text) === firstWord(pending.text) ? 'accepted' : 'passed'

      void countOutcome($, `suggest.${spec.transition}.${outcome}`)
    }

    return next(e)
  }).catch(($, e, next) => next(e))
}
