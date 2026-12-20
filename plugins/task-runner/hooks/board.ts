// The /task-board pane: milestones, cards and what waits on the person, re-read from the files task-runner and overseer already write.
// Misses: a run registered in another checkout, a park whose text names no question, and up to 5 s of change while the pane is open.
// Why, limits, history: rationale/derivations/plugin-task-runner.md § plugins/task-runner/hooks/board.ts
import type { EngineInterface, On, PluginOptions } from 'claude-code'

import { cardsOf, programOf, runOf } from './board-core'
import { boardView } from './board-view'
import { countOutcome, hostOf, isSupported, stateRoot, switchOn } from './cc-kit'
import type { Host } from './cc-kit'
import type { BoardProgram, BoardRun, TaskBoard } from '../types'

const BOARD = { plugin: 'task-runner', key: 'liveBoard' } as const

const PANE = { id: 'task-board', title: 'Task board' } as const

const EMPTY: TaskBoard = { run: null, program: null }

const TICK_MS = 5_000

const SCRIPT_TIMEOUT_MS = 5_000

const TASKS = '.cc-artifacts/taskmaster/tasks'

const PROGRAM = '.cc-artifacts/overseer/program.json'

const DECISIONS = '.cc-artifacts/overseer/decisions.md'

const ACTIVE_RUN = '.cc-artifacts/task-runner/active-run.json'

// registered: active-run.json's mtime at the last refresh, all a tick looks at while the pane is closed.
// openedFor: the run the pane was last opened for unasked, so a pane the person closed stays closed.
type Held = { latest: number; isTicking: boolean; root: string; seen: string; registered: number | null; openedFor: string }

const mtime = (host: Host, path: string) => host.stat(path).then(stat => stat.mtimeMs, () => null)

const textAt = (host: Host, path: string) => host.read(path).catch(() => '')

const printed = (host: Host, argv: string[]) =>
  host.run(['bash', ...argv], { timeoutMs: SCRIPT_TIMEOUT_MS }).then(ran => (ran.exitCode === 0 ? ran.stdout : ''), () => '')

async function isOn($: EngineInterface, options: PluginOptions): Promise<boolean> {
  return isSupported((await $.session.version()).version) && switchOn(await $.env.get('CC_TASK_BOARD'), options.cc_task_board !== false)
}

const paneOf = ($: EngineInterface) => $.ui.panes().then(panes => panes.find(pane => pane.id === PANE.id), () => undefined)

async function newestIndex($: EngineInterface, host: Host, root: string): Promise<{ slug: string; path: string } | null> {
  const sets = await $.fs.list(`${root}/${TASKS}`).catch(() => [])
  const stamped = await Promise.all(
    sets.map(async ({ name }) => {
      const path = `${root}/${TASKS}/${name}/00-INDEX.md`

      return { slug: name, path, at: await mtime(host, path) }
    }),
  )

  return stamped.filter(set => set.at !== null).sort((a, b) => (b.at ?? 0) - (a.at ?? 0))[0] ?? null
}

async function readRun($: EngineInterface, host: Host, root: string): Promise<BoardRun | null> {
  const scripts = `${$.plugin.root}/scripts`
  const registered = runOf(await printed(host, [`${scripts}/run-state.sh`, 'status', '--cwd', root, '--session', await host.sessionId()]))

  if (registered !== null && registered.index === '') {
    return { slug: registered.slug, indexPath: '', isLive: registered.isLive, cards: [] }
  }

  const found =
    registered === null
      ? await newestIndex($, host, root)
      : { slug: registered.slug, path: registered.index.startsWith('/') ? registered.index : `${root}/${registered.index}` }

  if (found === null) {
    return null
  }

  const listed = await printed(host, [`${scripts}/card-status.sh`, '--index', found.path, '--list', '--words'])

  return { slug: found.slug, indexPath: found.path, isLive: registered?.isLive ?? false, cards: cardsOf(await textAt(host, found.path), listed) }
}

async function readProgram(host: Host, root: string): Promise<BoardProgram | null> {
  const json = await textAt(host, `${root}/${PROGRAM}`)

  return json === '' ? null : programOf(json, await textAt(host, `${root}/${DECISIONS}`))
}

const held = ($: EngineInterface) => $.state.get(BOARD).then(({ value }) => value ?? EMPTY)

// The files behind the board; a new card set moves the mtime of the folder that holds them.
async function stampOf(host: Host, root: string, indexPath: string): Promise<string> {
  const paths = [ACTIVE_RUN, TASKS, PROGRAM, DECISIONS].map(path => `${root}/${path}`)

  return (await Promise.all([...paths, ...(indexPath === '' ? [] : [indexPath])].map(path => mtime(host, path)))).join()
}

// Only the newest of overlapping refreshes writes: an older one finishing last would bring an ended run back.
async function refresh($: EngineInterface, own: Held): Promise<void> {
  const mine = ++own.latest
  const host = hostOf($)
  const root = await stateRoot(host)
  // Stamped before the reads, so a file that changes during them is read again at the next tick.
  const registered = await mtime(host, `${root}/${ACTIVE_RUN}`)
  const seen = await stampOf(host, root, (await held($)).run?.indexPath ?? '')
  const board: TaskBoard = { run: await readRun($, host, root), program: await readProgram(host, root) }

  if (mine !== own.latest) {
    return
  }

  Object.assign(own, { root, registered, seen })

  if (JSON.stringify(await held($)) !== JSON.stringify(board)) {
    await $.state.set(BOARD, board)
  }

  if (board.run?.isLive === true && own.openedFor !== board.run.slug) {
    own.openedFor = board.run.slug
    await openUnasked($)
  }
}

// A pane opened unasked in a narrow terminal waits undrawn; withdrawn, it does not jump in when the window is widened later.
async function openUnasked($: EngineInterface): Promise<void> {
  if ((await paneOf($)) !== undefined) {
    return
  }

  const opened = await $.ui.open(PANE).catch(() => null)

  if (opened?.isPlaced === false) {
    await $.ui.close({ id: PANE.id }).catch(() => undefined)
  }
}

async function tick($: EngineInterface, own: Held): Promise<void> {
  const host = hostOf($)
  const hasRunMoved = (await mtime(host, `${own.root}/${ACTIVE_RUN}`)) !== own.registered

  if (hasRunMoved || ((await paneOf($)) !== undefined && (await stampOf(host, own.root, (await held($)).run?.indexPath ?? '')) !== own.seen)) {
    await refresh($, own)
  }
}

// A timer, not a tool-call hook: cards change inside long turns, and Code Mode on CLI 2.1.323 to 2.1.326 refuses a mod that hooks tool calls.
async function start($: EngineInterface, own: Held): Promise<void> {
  await refresh($, own)

  if (!own.isTicking) {
    own.isTicking = true
    $.clock.every(TICK_MS, () => tick($, own).catch(() => undefined))
  }
}

export function register(on: On, options: PluginOptions) {
  const own: Held = { latest: 0, isTicking: false, root: '', seen: '', registered: null, openedFor: '' }

  on('session.start', async ($, e, next) => {
    const r = await next(e)

    if (await isOn($, options)) {
      await $.command.register({ name: 'task-board', description: 'Show or hide the pane with milestones, cards and what waits on you' })
      await start($, own)
    }

    return r
  }).catch(($, e, next) => next(e))

  on('turn.complete', async ($, e, next) => {
    const r = await next(e)

    if (e.agentId === undefined && (await isOn($, options))) {
      await start($, own)
    }

    return r
  }).catch(($, e, next) => next(e))

  on('command.run', { command: 'task-board' }, async ($, e, next) => {
    if (!(await isOn($, options))) {
      return next(e)
    }

    if ((await paneOf($))?.isPlaced === true) {
      await $.ui.close({ id: PANE.id })
    } else {
      await start($, own)
      await $.ui.open(PANE)
      void countOutcome($, 'board.opened')
    }

    return {}
  }).catch(($, e, next) => next(e))

  on('ui.render', { component: 'Pane', requestId: 'task-board' }, async ($, e) => {
    const fill = (text: string) => {
      void $.prompt.fill({ text, mode: 'replace' }).catch(() => undefined)
      void countOutcome($, 'board.pressed')
    }

    return boardView($.ui.resolve(e), await held($), fill)
  }).catch(($, e, next) => next(e))
}
