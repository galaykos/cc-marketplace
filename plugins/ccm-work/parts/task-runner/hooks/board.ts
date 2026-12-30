// The /task-board pane: milestones, cards and what waits on the person, re-read from the files task-runner and overseer already write.
// Misses: a run registered in another checkout, a park whose text names no question, and up to 5 s of change while the pane is open.
// Why, limits, history: rationale/derivations/plugin-task-runner.md § plugins/task-runner/hooks/board.ts
import type { EngineInterface, On, PluginOptions } from 'claude-code'

import { cardsOf, programOf, runOf, viewOf } from './board-core'
import { boardView } from './board-view'
import { countOutcome, hostOf, isSupported, stateRoot, switchOn } from './cc-kit'
import type { Host } from './cc-kit'
import type { BoardProgram, BoardRun, TaskBoard } from '../types'

const BOARD = { plugin: 'ccm-work', key: 'liveBoard' } as const

const PANE = { id: 'task-board', title: 'Task board' } as const

const EMPTY: TaskBoard = { run: null, program: null }

const TICK_MS = 5_000

const SCRIPT_TIMEOUT_MS = 5_000

const GIT_TIMEOUT_MS = 2_000

const TASKS = '.cc-artifacts/taskmaster/tasks'

const PROGRAM = '.cc-artifacts/overseer/program.json'

const DECISIONS = '.cc-artifacts/overseer/decisions.md'

const ACTIVE_RUN = '.cc-artifacts/task-runner/active-run.json'

const MAX_RETRIES = 3

// reading: the read under way; queued: the one read after it, shared by every caller arriving meanwhile, so no caller
// gets a read begun before it asked and no two run at once.
// registered: active-run.json as last read, all a tick looks at while the pane is closed; null asks for a read. Its text,
// not its mtime: a resume in a new session rewrites the owner and puts the old mtime back.
// openedFor: the run the pane was last opened for unasked, so a pane the person closed stays closed.
// asked: the cards' questions as of the last read; null before the first, whose questions are old news.
type Own = { reading: Promise<void> | null; queued: Promise<void> | null; isTicking: boolean; root: string; seen: string; registered: string | null; openedFor: string; failures: number; asked: Set<string> | null }

const mtime = (host: Host, path: string) => host.stat(path).then(stat => stat.mtimeMs, () => null)

const textAt = (host: Host, path: string) => host.read(path).catch(() => '')

const printed = (host: Host, argv: string[]) =>
  host.run(['bash', ...argv], { timeoutMs: SCRIPT_TIMEOUT_MS }).then(ran => (ran.exitCode === 0 ? ran.stdout : null), () => null)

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

// Not --short, which prints heads/<branch> beside a same-named tag; exit 1 is a detached head, as register-run.sh
// records it, and an unknown branch never hides a run.
async function branchOf(host: Host, root: string): Promise<string | null> {
  const ref = await host.run(['git', '-C', root, 'symbolic-ref', '-q', 'HEAD'], { timeoutMs: GIT_TIMEOUT_MS }).catch(() => null)

  return ref?.exitCode === 0 ? ref.stdout.trim().replace(/^refs\/heads\//, '') : ref?.exitCode === 1 ? 'HEAD' : null
}

async function readRun($: EngineInterface, host: Host, root: string, state: string): Promise<BoardRun | null> {
  const registered = runOf(state, await branchOf(host, root))

  if (registered !== null && registered.index === '') {
    return { slug: registered.slug, indexPath: '', owner: registered.owner, cards: [] }
  }

  const found =
    registered === null
      ? await newestIndex($, host, root)
      : { slug: registered.slug, path: registered.index.startsWith('/') ? registered.index : `${root}/${registered.index}` }

  if (found === null) {
    return null
  }

  const listed = await printed(host, [`${$.plugin.root}/parts/task-runner/scripts/card-status.sh`, '--index', found.path, '--list', '--words'])

  return { slug: found.slug, indexPath: found.path, owner: registered?.owner ?? 'none', cards: cardsOf(await textAt(host, found.path), listed ?? '') }
}

async function readProgram(host: Host, root: string): Promise<BoardProgram | null> {
  const json = await textAt(host, `${root}/${PROGRAM}`)

  return json === '' ? null : programOf(json, await textAt(host, `${root}/${DECISIONS}`))
}

const held = ($: EngineInterface) => $.state.get(BOARD).then(({ value }) => value ?? EMPTY)

// The files behind the board; a new card set moves the mtime of the folder that holds them.
async function stampOf(host: Host, root: string, indexPath: string): Promise<string> {
  const paths = [TASKS, PROGRAM, DECISIONS].map(path => `${root}/${path}`)

  return (await Promise.all([...paths, ...(indexPath === '' ? [] : [indexPath])].map(path => mtime(host, path)))).join()
}

function refresh($: EngineInterface, own: Own): Promise<void> {
  if (own.reading !== null) {
    own.queued ??= own.reading
      .catch(() => undefined)
      .then(() => {
        own.queued = null

        return refresh($, own)
      })

    return own.queued
  }

  own.reading = read($, own).finally(() => {
    own.reading = null
  })

  return own.reading
}

async function read($: EngineInterface, own: Own): Promise<void> {
  const host = hostOf($)
  const before = await held($)
  const root = await stateRoot(host)
  // Stamped before the reads, so a file that changes during them is read again at the next tick.
  const registered = await textAt(host, `${root}/${ACTIVE_RUN}`)
  const seen = await stampOf(host, root, before.run?.indexPath ?? '')
  const state = await printed(host, [`${$.plugin.root}/parts/task-runner/scripts/run-state.sh`, 'status', '--cwd', root, '--session', await host.sessionId()])

  own.failures = state === null ? own.failures + 1 : 0

  // A busy machine can time the script out: the run last shown stays, and the next tick asks again, a few times.
  const isRetried = state === null && own.failures <= MAX_RETRIES
  const run = isRetried && before.run !== null ? before.run : await readRun($, host, root, state ?? '')
  const board: TaskBoard = { run, program: await readProgram(host, root) }

  Object.assign(own, { root, seen, registered: isRetried ? null : registered })

  if (JSON.stringify(before) !== JSON.stringify(board)) {
    await $.state.set(BOARD, board)
  }

  await tellQuestions($, own, board)

  if (board.run?.owner === 'this-session' && own.openedFor !== board.run.slug) {
    own.openedFor = board.run.slug
    await openUnasked($)
  }
}

// The run goes on past a question, so the person hears of it once, wherever they are.
async function tellQuestions($: EngineInterface, own: Own, board: TaskBoard): Promise<void> {
  // A card list that could not be read is no answer to what was asked.
  if (board.run?.cards.length === 0) {
    return
  }

  const questions = viewOf(board).waiting.filter(one => one.key.startsWith('card ')).map(one => one.text)
  const known = own.asked

  own.asked = new Set(questions)

  if (known !== null && board.run?.owner === 'this-session') {
    for (const text of questions.filter(one => !known.has(one))) {
      await $.ui.notify(`Waits on you: ${text}`, { title: 'ccm-work' }).catch(() => undefined)
    }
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

async function tick($: EngineInterface, own: Own): Promise<void> {
  const host = hostOf($)
  const hasRunMoved = (await textAt(host, `${own.root}/${ACTIVE_RUN}`)) !== own.registered
  const { run } = await held($)
  const isWatched = run?.owner === 'this-session' || (await paneOf($)) !== undefined

  if (hasRunMoved || (isWatched && (await stampOf(host, own.root, run?.indexPath ?? '')) !== own.seen)) {
    await refresh($, own)
  }
}

// A timer, not a tool-call hook: cards change inside long turns, and Code Mode on CLI 2.1.323 to 2.1.326 refuses a mod that hooks tool calls.
async function start($: EngineInterface, own: Own): Promise<void> {
  await refresh($, own)

  if (!own.isTicking) {
    own.isTicking = true
    $.clock.every(TICK_MS, () => tick($, own).catch(() => undefined))
  }
}

// Never over a draft: an answer goes under it, and a command, which must open the message, waits for an empty box.
async function fillPrompt($: EngineInterface, text: string): Promise<void> {
  const { text: draft } = await $.prompt.read()

  if (draft.trim() === '') {
    await $.prompt.fill({ text, mode: 'replace' })
  } else if (text.startsWith('/')) {
    $.ui.toast('The prompt box holds a draft. Send or clear it, then press r again.')
  } else {
    await $.prompt.fill({ text: `\n${text}`, mode: 'append' })
  }
}

export function register(on: On, options: PluginOptions) {
  const own: Own = { reading: null, queued: null, isTicking: false, root: '', seen: '', registered: null, openedFor: '', failures: 0, asked: null }

  on('session.start', async ($, e, next) => {
    const r = await next(e)

    if (e.isInteractive && (await isOn($, options))) {
      await $.command.register({ name: 'task-board', description: 'Show or hide the pane with milestones, cards and what waits on you', immediate: true })
      await start($, own)
    }

    return r
  }).catch(($, e, next) => next(e))

  on('turn.complete', async ($, e, next) => {
    const r = await next(e)

    // No watched file shows a switch of branch or worktree, or an idle run taken up again. Not awaited: the turn need not wait.
    if (e.agentId === undefined && own.isTicking) {
      void refresh($, own).catch(() => undefined)
    }

    return r
  }).catch(($, e, next) => next(e))

  on('command.run', { command: 'task-board' }, async ($, e, next) => {
    if (!(await isOn($, options))) {
      return next(e)
    }

    const pane = await paneOf($)

    if (pane?.isShown && pane.isPlaced) {
      await $.ui.close({ id: PANE.id })
    } else {
      await start($, own)

      // Opening an id that is already open only retitles it, so a pane behind another is closed first.
      if (pane !== undefined) {
        await $.ui.close({ id: PANE.id })
      }

      await $.ui.open(PANE)
      void countOutcome($, 'board.opened')
    }

    return {}
  }).catch(($, e, next) => next(e))

  on('ui.render', { component: 'Pane', requestId: 'task-board' }, async ($, e) => {
    const fill = (text: string) => {
      void fillPrompt($, text).catch(() => undefined)
      void countOutcome($, 'board.pressed')
    }

    return boardView($.ui.resolve(e), await held($), fill)
  }).catch(($, e, next) => next(e))
}
