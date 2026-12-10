import type { On } from 'claude-code'
import { describe, expect, mock, test } from 'claude-code/testing'
import type { Engine } from 'claude-code/testing'

import {
  activeRun,
  countOutcome,
  isSupported,
  liveSentinel,
  MODS_FLOOR,
  phaseFile,
  stateRoot,
  switchOn,
} from '../hooks/cc-kit'
import type { Host } from '../hooks/cc-kit'

const NOW = Date.UTC(2026, 9, 6, 12)
const MINUTE = 60_000
const SENTINEL = '/work/.cc-artifacts/cc-phase/S1.json'
const RUN = '/work/.cc-artifacts/task-runner/active-run.json'
const LEGACY_RUN = '/work/.claude/task-runner/active-run.json'
const A_MD = '/work/a.md'

const LIVE_BUILD = JSON.stringify({ phase: 'build', owner: 'task-runner:run', session_id: 'S1' })

type Repo = { toplevel: string; branch?: string; real?: string; abbrev?: string; symbolicExit?: number }

type World = {
  cwd?: string
  projectDir?: string
  repos?: readonly Repo[]
  files?: Readonly<Record<string, { text: string; mtimeMs: number }>>
}

function ran(exitCode: number, stdout: string) {
  return { exitCode, stdout, stderr: '', isStdoutTruncated: false, isStderrTruncated: false }
}

function hostIn(world: World): Host {
  const cwd = world.cwd ?? '/work'

  const fileAt = async (path: string) => {
    const file = world.files?.[path]

    if (!file) {
      throw new Error(`ENOENT: ${path}`)
    }

    return file
  }

  return {
    run: async (argv, init) => {
      const dir = init?.cwd ?? cwd

      const repo = [...(world.repos ?? [])]
        .filter(r => dir === r.toplevel || dir.startsWith(`${r.toplevel}/`))
        .sort((a, b) => b.toplevel.length - a.toplevel.length)[0]

      const depth = repo ? dir.slice(repo.toplevel.length).split('/').filter(Boolean).length : 0

      const answers: Record<string, string | undefined> = {
        'git rev-parse --show-cdup': repo && '../'.repeat(depth),
        'git rev-parse --show-toplevel': repo && (repo.real ?? repo.toplevel),
        'git symbolic-ref -q HEAD': repo?.branch && `refs/heads/${repo.branch}`,
        ...(repo?.abbrev !== undefined && { 'git rev-parse --abbrev-ref HEAD': repo.abbrev }),
      }

      const command = argv.join(' ')

      if (command === 'git symbolic-ref -q HEAD' && repo?.symbolicExit !== undefined) {
        return ran(repo.symbolicExit, '')
      }

      if (!(command in answers)) {
        throw new Error(`unexpected command: ${command}`)
      }

      const stdout = answers[command]

      return stdout === undefined ? ran(repo ? 1 : 128, '') : ran(0, `${stdout}\n`)
    },
    read: async path => (await fileAt(path)).text,
    stat: async path => {
      // A directory exists when some file sits under it, as on disk.
      if (Object.keys(world.files ?? {}).some(f => f.startsWith(`${path}/`))) {
        return { kind: 'dir', size: 0, mtimeMs: NOW, isLink: false }
      }

      return { kind: 'file', size: 0, mtimeMs: (await fileAt(path)).mtimeMs, isLink: false }
    },
    now: async () => NOW,
    sessionId: async () => 'S1',
    cwd: async () => cwd,
    projectDir: async () => world.projectDir,
  }
}

const REPO = [{ toplevel: '/work', branch: 'feat/x' }]

const sentinelAt = (body: Record<string, string>, ageMinutes = 1, root = '/work', session = 'S1', base = '.cc-artifacts') => ({
  [`${root}/${base}/cc-phase/${session}.json`]: { text: JSON.stringify(body), mtimeMs: NOW - ageMinutes * MINUTE },
})

const RUN_FILE = {
  [RUN]: {
    text: JSON.stringify({
      slug: 'ship-mods',
      base: 'e04bbbc7',
      branch: 'feat/x',
      index_path: 'taskmaster-docs/tasks/ship-mods/00-INDEX.md',
    }),
    mtimeMs: NOW,
  },
}

type Live = {
  version?: string
  suggest?: string
  shownAnswers?: readonly boolean[]
}

function seat(on: On, live: Live = {}) {
  const answers = [...(live.shownAnswers ?? [])]
  const world = {
    session: 'S1',
    suggest: live.suggest,
    disk: new Map<string, string>(),
    proposed: [] as string[],
    io: [] as string[],
    envReads: [] as string[],
    board: [] as string[],
    store: new Map<string, unknown>(),
  }

  mock.clock(on, { now: NOW })

  on('env.get', ($, e) => {
    world.envReads.push(e.name)

    return { value: e.name === 'CC_SUGGEST' ? world.suggest : undefined }
  })

  on('store.get', ($, e) => ({ value: world.store.get(e.key) }))

  on('store.set', ($, e) => {
    if (e.key === 'board') {
      world.board.push(String(e.value))
    }

    world.store.set(e.key, e.value)

    return { value: undefined }
  })

  on('session.version', () => ({ value: { version: live.version ?? MODS_FLOOR } }))
  on('session.id', () => ({ value: world.session }))
  on('session.cwd', () => ({ value: '/work' }))

  on('process.run', ($, e) => {
    world.io.push(e.argv.join(' '))

    return e.argv.join(' ') === 'git rev-parse --show-cdup'
      ? { value: ran(0, '\n') }
      : { deny: `unexpected command: ${e.argv.join(' ')}` }
  })

  on('fs.stat', ($, e) => {
    world.io.push(`stat ${e.path}`)

    const text = world.disk.get(e.path)

    return text === undefined
      ? { deny: `ENOENT: ${e.path}` }
      : { value: { kind: 'file', size: text.length, mtimeMs: NOW - MINUTE, isLink: false } }
  })

  on('fs.read', ($, e) => {
    const text = world.disk.get(e.path)

    return text === undefined ? { deny: `ENOENT: ${e.path}` } : { value: text }
  })

  on('tool.call', ($, e) => {
    if (e.tool === 'Write') {
      world.disk.set(e.file_path, e.content)
    }

    return { result: 'written' }
  })

  on('turn.complete', ($, e) => ({ text: e.answer }))

  on('prompt.submit', ($, e) => ({ text: e.text }))

  on('prompt.suggest', ($, e) => {
    world.proposed.push(e.text)

    return { isShown: answers.shift() ?? true }
  })

  return world
}

const write = ($: Engine, path = A_MD, agentId?: string) =>
  $.tool.call({
    tool: 'Write',
    file_path: path,
    content: 'x',
    ...(agentId !== undefined && { agentId }),
  })

const typed = (text: string, kind: 'composer' | 'sdk' = 'composer') => ({ text, wait: false, origin: { kind } })

// The module counts without awaiting; a no-op count queued behind it settles once every earlier count has landed.
const countsLanded = () =>
  countOutcome({ store: { get: async () => undefined, set: async () => {} } } as unknown as Parameters<typeof countOutcome>[0], 'none')

const endTurn = ($: Engine) =>
  $.turn.complete({ answer: 'done', durationMs: 1, isAborted: false, turnId: 't1', reason: 'answer' })

describe('cc-kit', () => {
  test('isSupported is false below the floor', () => {
    expect(isSupported('2.1.290')).toBe(false)
  })

  test('isSupported is true at the floor', () => {
    expect(isSupported(MODS_FLOOR)).toBe(true)
  })

  test('isSupported compares numeric parts above the floor', () => {
    expect(isSupported('2.1.1000')).toBe(true)
    expect(isSupported('10.0.0')).toBe(true)
  })

  test('isSupported is false for an unparseable version', () => {
    expect(isSupported('dev')).toBe(false)
    expect(isSupported('')).toBe(false)
  })

  test('switchOn reads off, 0, false and no in any case as off, as cc_option does', () => {
    for (const value of ['off', 'OFF', '0', 'false', 'False', 'no', 'NO', ' no ', 'off ']) {
      expect(switchOn(value, true), value).toBe(false)
    }
  })

  test('switchOn reads any other non-empty value as on', () => {
    for (const value of ['on', '1', 'yes', 'nope', '00']) {
      expect(switchOn(value, false), value).toBe(true)
    }
  })

  test('switchOn falls back to the option when unset or empty, else on', () => {
    expect(switchOn(undefined, true)).toBe(true)
    expect(switchOn(undefined, false)).toBe(false)
    expect(switchOn('', false)).toBe(false)
    expect(switchOn(undefined)).toBe(true)
  })

  test('stateRoot is the git toplevel above the cwd', async () => {
    const host = hostIn({ cwd: '/work/app/Models', repos: REPO, projectDir: '/elsewhere' })

    expect(await stateRoot(host)).toBe('/work')
  })

  test('stateRoot inside a git worktree is the worktree toplevel', async () => {
    const host = hostIn({
      cwd: '/work/.claude/worktrees/feat/src',
      projectDir: '/work',
      repos: [...REPO, { toplevel: '/work/.claude/worktrees/feat', branch: 'feat' }],
    })

    expect(await stateRoot(host)).toBe('/work/.claude/worktrees/feat')
  })

  test('stateRoot keeps the symlinked spelling git --show-toplevel would resolve', async () => {
    const host = hostIn({
      cwd: '/link/r/sub',
      repos: [{ toplevel: '/link/r', real: '/real/r', branch: 'main' }],
    })

    expect(await stateRoot(host)).toBe('/link/r')
  })

  test('stateRoot outside git falls back to CLAUDE_PROJECT_DIR when the cwd is under it', async () => {
    expect(await stateRoot(hostIn({ cwd: '/proj/sub', projectDir: '/proj/' }))).toBe('/proj')
  })

  test('stateRoot outside git and the project dir falls back to the cwd', async () => {
    expect(await stateRoot(hostIn({ cwd: '/project-two/x', projectDir: '/proj' }))).toBe('/project-two/x')
  })

  test('stateRoot runs git once per host, and again for a new host', async () => {
    const runs: string[] = []
    const world = { cwd: '/work/app', repos: REPO }
    const counted = (host: Host): Host => ({ ...host, run: (argv, init) => (runs.push(argv.join(' ')), host.run(argv, init)) })
    const host = counted(hostIn(world))

    expect([await stateRoot(host), await stateRoot(host)]).toEqual(['/work', '/work'])
    expect(runs).toEqual(['git rev-parse --show-cdup'])

    await stateRoot(counted(hostIn(world)))

    expect(runs).toHaveLength(2)
  })

  test('countOutcome adds one per call and loses none when calls overlap', async () => {
    const held = new Map<string, unknown>([['outcomes', { kept: 4 }]])
    const store = {
      get: async (key: string) => held.get(key),
      set: async (key: string, value: unknown) => void held.set(key, value),
    }
    const $ = { store } as unknown as Parameters<typeof countOutcome>[0]

    await Promise.all([countOutcome($, 'a'), countOutcome($, 'a'), countOutcome($, 'b')])

    expect(held.get('outcomes')).toEqual({ kept: 4, a: 2, b: 1 })
  })

  test('countOutcome swallows a store that refuses', async () => {
    const store = { get: async () => undefined, set: async () => Promise.reject(new Error('over 4 MiB')) }

    await countOutcome({ store } as unknown as Parameters<typeof countOutcome>[0], 'a')
  })

  test('liveSentinel reads an unexpired sentinel of this session', async () => {
    const files = sentinelAt({ phase: 'build', owner: 'task-runner:run', session_id: 'S1' }, 119)

    expect(await liveSentinel(hostIn({ repos: REPO, files }))).toEqual({ phase: 'build' })
  })

  test('liveSentinel reads the sentinel under a root it is given', async () => {
    const files = sentinelAt({ phase: 'plan', session_id: 'S1' }, 1, '/elsewhere')

    expect(await liveSentinel(hostIn({ repos: REPO, files }), '/elsewhere')).toEqual({ phase: 'plan' })
  })

  test('liveSentinel ignores a sentinel past the 120-minute TTL', async () => {
    const files = sentinelAt({ phase: 'build', owner: 'task-runner:run', session_id: 'S1' }, 121)

    expect(await liveSentinel(hostIn({ repos: REPO, files }))).toBe(null)
  })

  test("liveSentinel reads only this session's file: another session's never counts", async () => {
    const other = sentinelAt({ phase: 'build', owner: 'task-runner:run', session_id: 'S2' }, 1, '/work', 'S2')
    const both = { ...other, ...sentinelAt({ phase: 'ship', owner: 'git-workflow:finish', session_id: 'S1' }) }

    expect(await liveSentinel(hostIn({ repos: REPO, files: other }))).toBe(null)
    expect(await liveSentinel(hostIn({ repos: REPO, files: both }))).toEqual({ phase: 'ship' })
  })

  test('liveSentinel ignores a legacy repo-wide sentinel, whoever it names', async () => {
    const legacy = (body: Record<string, string>) => ({
      '/work/.claude/cc-phase.json': { text: JSON.stringify(body), mtimeMs: NOW - MINUTE },
    })

    expect(await liveSentinel(hostIn({ repos: REPO, files: legacy({ phase: 'build' }) }))).toBe(null)
    expect(await liveSentinel(hostIn({ repos: REPO, files: legacy({ phase: 'build', session_id: 'S1' }) }))).toBe(null)
  })

  test('liveSentinel falls back to a sentinel an older plugin wrote under .claude/, and the new path wins', async () => {
    const old = sentinelAt({ phase: 'build', owner: 'task-runner:run', session_id: 'S1' }, 1, '/work', 'S1', '.claude')
    const both = { ...old, ...sentinelAt({ phase: 'ship', owner: 'git-workflow:finish', session_id: 'S1' }) }

    expect(await liveSentinel(hostIn({ repos: REPO, files: old }))).toEqual({ phase: 'build' })
    expect(await liveSentinel(hostIn({ repos: REPO, files: both }))).toEqual({ phase: 'ship' })
  })

  test('phaseFile keys the path by the session id, dropping path bytes, and refuses an empty key', () => {
    expect(phaseFile('/work', 'a1b2-C3_d')).toBe('/work/.cc-artifacts/cc-phase/a1b2-C3_d.json')
    expect(phaseFile('/work', '../x/S9')).toBe('/work/.cc-artifacts/cc-phase/xS9.json')
    expect(phaseFile('/work', 'S9', '.claude')).toBe('/work/.claude/cc-phase/S9.json')
    expect(phaseFile('/work', '/../')).toBe(null)
  })

  test('liveSentinel reads a malformed sentinel as none', async () => {
    const files = { [SENTINEL]: { text: '{"phase":', mtimeMs: NOW - MINUTE } }

    expect(await liveSentinel(hostIn({ repos: REPO, files }))).toBe(null)
  })

  test('activeRun returns the run registered on the current branch, with its root', async () => {
    expect(await activeRun(hostIn({ repos: REPO, files: RUN_FILE }))).toEqual({
      slug: 'ship-mods',
      branch: 'feat/x',
      index_path: 'taskmaster-docs/tasks/ship-mods/00-INDEX.md',
      root: '/work',
    })
  })

  test('activeRun falls back to a run an older task-runner registered under .claude/', async () => {
    const files = { [LEGACY_RUN]: RUN_FILE[RUN] }

    expect(await activeRun(hostIn({ repos: REPO, files }))).toMatchObject({ slug: 'ship-mods', branch: 'feat/x' })
  })

  test('activeRun ignores the legacy run once task-runner has its new dir, so a run closed after the copy stays closed', async () => {
    const files = {
      [LEGACY_RUN]: RUN_FILE[RUN],
      '/work/.cc-artifacts/task-runner/closed-run.json': { text: '{}', mtimeMs: NOW },
    }

    expect(await activeRun(hostIn({ repos: REPO, files }))).toBe(null)
  })

  test('activeRun ignores a run on another branch', async () => {
    const repos = [{ toplevel: '/work', branch: 'master' }]

    expect(await activeRun(hostIn({ repos, files: RUN_FILE }))).toBe(null)
  })

  test('activeRun reads the full ref, so a tag named like the branch does not hide the run', async () => {
    const repos = [{ toplevel: '/work', branch: 'feat/x', abbrev: 'heads/feat/x' }]

    expect(await activeRun(hostIn({ repos, files: RUN_FILE }))).toMatchObject({ branch: 'feat/x' })
  })

  test('activeRun is null on a detached head', async () => {
    const repos = [{ toplevel: '/work' }]

    expect(await activeRun(hostIn({ repos, files: RUN_FILE }))).toBe(null)
  })

  test('activeRun matches a run registered on a detached head while the head is detached', async () => {
    const files = { [RUN]: { text: JSON.stringify({ slug: 'ship-mods', branch: 'HEAD' }), mtimeMs: NOW } }

    expect(await activeRun(hostIn({ repos: [{ toplevel: '/work' }], files }))).toMatchObject({ branch: 'HEAD' })
  })

  test('activeRun keeps the run when symbolic-ref fails with an exit other than 1', async () => {
    const repos = [{ toplevel: '/work', symbolicExit: 128 }]

    expect(await activeRun(hostIn({ repos, files: RUN_FILE }))).toMatchObject({ slug: 'ship-mods' })
  })

  test('activeRun matches a run whose sentinel names no branch', async () => {
    const files = { [RUN]: { text: JSON.stringify({ slug: 'ship-mods' }), mtimeMs: NOW } }

    expect(await activeRun(hostIn({ repos: REPO, files }))).toMatchObject({ slug: 'ship-mods', branch: '' })
  })

  test('activeRun is null without a run file', async () => {
    expect(await activeRun(hostIn({ repos: REPO }))).toBe(null)
  })

  test('registerSuggestion shows a suggestion after the turn ends', async ($, on) => {
    const world = seat(on)

    await write($)

    expect(world.proposed, 'nothing while the turn runs').toEqual([])

    await endTurn($)

    expect(world.proposed).toEqual(['/probe /work/a.md'])

    await write($)
    await endTurn($)

    expect(world.proposed, 'recorded once shown').toEqual(['/probe /work/a.md'])
  })

  test('registerSuggestion counts a shown suggestion, then the sent command as accepted', async ($, on) => {
    const world = seat(on)

    await write($)
    await endTurn($)
    await $.prompt.submit(typed('/probe /work/a.md'))
    await $.prompt.submit(typed('/probe again'))

    expect(world.store.get('outcomes')).toEqual({ 'suggest.probe.shown': 1, 'suggest.probe.accepted': 1 })
  })

  test('registerSuggestion counts another prompt after a shown suggestion as passed', async ($, on) => {
    const world = seat(on)

    await write($)
    await endTurn($)
    await $.prompt.submit(typed('/probes are not the probe'))
    await countsLanded()

    expect(world.store.get('outcomes')).toEqual({ 'suggest.probe.shown': 1, 'suggest.probe.passed': 1 })
  })

  test('registerSuggestion settles an offer only on a composer prompt, and counts nothing not shown', async ($, on) => {
    const world = seat(on, { shownAnswers: [false] })

    await write($)
    await endTurn($)
    await $.prompt.submit(typed('/probe /work/a.md'))

    expect(world.store.get('outcomes'), 'a not-shown answer is no offer').toBeUndefined()

    await endTurn($)
    await $.prompt.submit(typed('/probe /work/a.md', 'sdk'))

    expect(world.store.get('outcomes')).toEqual({ 'suggest.probe.shown': 1 })

    await $.prompt.submit(typed('/probe /work/a.md'))

    expect(world.store.get('outcomes')).toEqual({ 'suggest.probe.shown': 1, 'suggest.probe.accepted': 1 })
  })

  test('registerSuggestion re-proposes after a not-shown answer', async ($, on) => {
    const world = seat(on, { shownAnswers: [false, true] })

    await write($)
    await endTurn($)
    await endTurn($)
    await endTurn($)

    expect(world.proposed).toEqual(['/probe /work/a.md', '/probe /work/a.md'])
  })

  test('registerSuggestion is silent under a live sentinel, and after it lifts', async ($, on) => {
    const world = seat(on)

    world.disk.set(SENTINEL, LIVE_BUILD)
    await write($)
    await endTurn($)
    world.disk.delete(SENTINEL)
    await endTurn($)

    expect(world.proposed).toEqual([])
  })

  test("registerSuggestion is not silenced by another session's live sentinel", async ($, on) => {
    const world = seat(on)

    world.disk.set('/work/.cc-artifacts/cc-phase/S2.json', JSON.stringify({ phase: 'build', owner: 'task-runner:run', session_id: 'S2' }))
    await write($)
    await endTurn($)

    expect(world.proposed).toEqual(['/probe /work/a.md'])
  })

  test('registerSuggestion drops a key when a sentinel is live at delivery', async ($, on) => {
    const world = seat(on)

    await write($)
    world.disk.set(SENTINEL, LIVE_BUILD)
    await endTurn($)
    world.disk.delete(SENTINEL)
    await endTurn($)

    expect(world.proposed).toEqual([])
  })

  test('registerSuggestion arms nothing while a sentinel is live', async ($, on) => {
    const world = seat(on)

    world.disk.set(SENTINEL, LIVE_BUILD)
    await write($)
    world.disk.delete(SENTINEL)
    await endTurn($)

    expect(world.proposed).toEqual([])
  })

  test('registerSuggestion arms nothing while CC_SUGGEST is off', async ($, on) => {
    const world = seat(on, { suggest: 'off' })

    await write($)
    world.suggest = undefined
    await endTurn($)

    expect(world.proposed).toEqual([])
  })

  test('registerSuggestion is silent under CC_SUGGEST=off', async ($, on) => {
    const world = seat(on, { suggest: 'off' })

    await write($)
    await endTurn($)

    expect(world.proposed).toEqual([])
  })

  test('registerSuggestion ignores subagent tool calls', async ($, on) => {
    const world = seat(on)

    await write($, A_MD, 'a-explorer')
    await endTurn($)

    expect(world.proposed).toEqual([])
  })

  test('registerSuggestion is silent below the floor', async ($, on) => {
    const world = seat(on, { version: '2.1.290' })

    await write($)
    await endTurn($)

    expect(world.proposed).toEqual([])
  })

  test('registerSuggestion proposes only the most recent key of a turn', async ($, on) => {
    const world = seat(on)

    await write($, '/work/a.md')
    await write($, '/work/b.md')
    await endTurn($)
    await endTurn($)

    expect(world.proposed).toEqual(['/probe /work/b.md'])
  })

  test('registerSuggestion forgets keys armed in another session', async ($, on) => {
    const world = seat(on)

    await write($)
    world.session = 'S2'
    await endTurn($)

    expect(world.proposed).toEqual([])
  })

  test('registerSuggestion drops a key no longer due at delivery', async ($, on) => {
    const world = seat(on)

    await write($)
    world.disk.delete(A_MD)
    await endTurn($)
    world.disk.set(A_MD, 'x')
    await endTurn($)

    expect(world.proposed).toEqual([])
  })

  test('registerSuggestion proposes the key atTurnEnd returns', { options: { probe_turn_end: true } }, async ($, on) => {
    const world = seat(on)

    world.disk.set('/work/PROBE.md', 'x')
    await endTurn($)

    expect(world.proposed).toEqual(['/probe /work/PROBE.md'])
  })

  test('registerSuggestion runs no git or stat for a tool call that arms nothing', async ($, on) => {
    const world = seat(on)

    await write($, '/work/a.ts')

    expect(world.io).toEqual([])
  })

  test('registerSuggestion runs no git or stat at a turn end with nothing armed and no atTurnEnd', async ($, on) => {
    const world = seat(on)

    await endTurn($)

    expect(world.io).toEqual([])
  })

  test('registerSuggestion never passes a non-Write tool call to onToolCall', async ($, on) => {
    const world = seat(on)

    world.disk.set('/work/r.md', 'x')
    await $.tool.call({ tool: 'Read', file_path: '/work/r.md' })
    await endTurn($)

    expect(world.proposed).toEqual([])
  })

  test("registerSuggestion coexists with the module's own unmatched tool.call hook", { options: { probe_board: true } }, async ($, on) => {
    const world = seat(on)

    await write($)
    await $.tool.call({ tool: 'Read', file_path: A_MD })
    await endTurn($)

    expect(world.board, 'the own hook saw every call').toEqual(['Write', 'Read'])
    expect(world.proposed, 'the matched hook armed the Write').toEqual(['/probe /work/a.md'])
  })

  test('registerSuggestion without onToolCall registers no tool.call hook', { options: { probe_board: true, probe_tool_key: false, probe_turn_end: true } }, async ($, on) => {
    const world = seat(on)

    await write($)

    expect(world.board, 'the module loaded beside its own hook').toEqual(['Write'])
    expect(world.envReads, 'no suggestion hook ran on the call').toEqual([])

    world.disk.set('/work/PROBE.md', 'x')
    await endTurn($)

    expect(world.proposed).toEqual(['/probe /work/PROBE.md'])
  })
})
