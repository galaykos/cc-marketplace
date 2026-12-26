// Starts the next milestone in a clean conversation: program.sh relay writes a note for this session, and once the session is idle this module clears the
// conversation and types /ccm-work:resume <milestone>. In a hands-off program that command and every prompt carry --hands-off, and it also asks a milestone that stops half way to go on, a few times. Anything the person types, and Esc, ends both.
// Misses: claude -p, the desktop app and an older Claude Code (program.sh relay refuses there), a fact said only in the chat, a goal the user set (cleared with the chat).
import type { EngineInterface, On, PluginOptions } from 'claude-code'

import { switchOn } from '../../task-runner/hooks/cc-kit'

// $.session.load and session.state came with 2.1.333.
const FLOOR = [2, 1, 333] as const

// How long an idle session is left alone before each ask for the same stop: it may be waiting for a command in the background.
const WAITS_MS = [0, 60_000, 300_000, 900_000, 1_800_000]

const RETRY_MS = 15_000

const MAX_TRIES = 4

// The write block looks for this word in each request, spaces around it, and /ccm-work:resume reads it: without it a session asks before it writes.
const FLAG = '--hands-off'

// A note written this soon after the person wrote into the same turn was decided without having read them.
const UNREAD_MS = 60_000

// at: when program.sh wrote it, in seconds.
type Note = { next: string; program: string; handsOff: boolean; at: number }

// milestone: the one this module started in a hands-off program, in the conversation session; seen: how far it was at the last ask, so progress buys new asks.
type Chase = { milestone: string; program: string; seen: string; asks: number }

// file: where program.sh leaves its note, there only while this session can act on one.
// isHeld: the last turn failed, and nothing is typed until another one ends well.
// known: how far each milestone was when it was last started or asked, so two that hand over to each other come to an end too.
// typedAt: when the person last wrote into a running turn.
type Own = Chase & { known: Map<string, Pick<Chase, 'seen' | 'asks'>>; typedAt: number; isOn: boolean; file: string; session: string; isActing: boolean; isHeld: boolean; isTold: boolean; tries: number; timer: { cancel: () => void } | null }

const IDLE: Chase = { milestone: '', program: '', seen: '', asks: 0 }

const isRecent = (version: string) => {
  const [major = 0, minor = 0, patch = 0] = version.split('.').map(part => Number.parseInt(part, 10) || 0)

  return major !== FLOOR[0] ? major > FLOOR[0] : minor !== FLOOR[1] ? minor > FLOOR[1] : patch >= FLOOR[2]
}

function noteOf(text: string): Note | null {
  try {
    const { next, program, hands_off: handsOff, at } = JSON.parse(text) as Record<string, unknown>

    return typeof next === 'string' && /^[\w.-]+$/.test(next) && typeof program === 'string' ? { next, program, handsOff: handsOff === true, at: Number(at) || 0 } : null
  } catch {
    return null
  }
}

// Not the whole record: setting the same status again adds a history row, and that is no progress.
function milestoneOf(text: string, id: string): { status: string; isOver: boolean; mark: string } | null {
  try {
    const found = (JSON.parse(text) as { milestones?: { id?: unknown; status?: unknown; evidence?: unknown[] }[] }).milestones?.find(one => one.id === id)
    const status = String(found?.status)

    return found === undefined ? null : { status, isOver: status === 'done' || status === 'parked', mark: `${id} ${status} ${found.evidence?.length ?? 0}` }
  } catch {
    return null
  }
}

const textAt = ($: EngineInterface, path: string) => $.fs.read(path).catch(() => '')

const tell = ($: EngineInterface, text: string) => $.ui.notify(text, { title: 'ccm-work' }).catch(() => undefined)

// Under the config folder both sides can name; '' where there is none.
async function fileOf($: EngineInterface): Promise<string> {
  const home = (await $.env.get('HOME')) || (await $.env.get('USERPROFILE'))
  const config = (await $.env.get('CLAUDE_CONFIG_DIR')) || (home ? `${home}/.claude` : '')

  return config === '' ? '' : `${config.replace(/[\\/]$/, '')}/ccm-work/relay/${await $.session.id()}`
}

// One empty file per live session; /clear and /resume change the id. A note already there is kept, for a plugin reload runs this again.
async function announce($: EngineInterface, own: Own): Promise<void> {
  const file = await fileOf($)

  if (file !== own.file) {
    await withdraw($, own)

    if (file !== '' && noteOf(await textAt($, file)) === null) {
      await $.fs.write(file, '')
    }

    own.file = file
  }
}

async function withdraw($: EngineInterface, own: Own): Promise<void> {
  const { file } = own

  own.file = ''

  if (file !== '') {
    await $.fs.remove(file).catch(() => undefined)
  }
}

function forget(own: Own): void {
  Object.assign(own, IDLE)
  own.known.clear()
}

// The person wrote or pressed Esc: what happens next is theirs to say.
async function handBack($: EngineInterface, own: Own): Promise<void> {
  forget(own)

  const note = own.file === '' ? null : noteOf(await textAt($, own.file))

  if (note !== null) {
    await $.fs.write(own.file, '')
    $.ui.toast(`${note.next} does not start by itself now. Type /ccm-work:resume ${note.next} to go on.`)
  }
}

function rest(own: Own): void {
  own.timer?.cancel()
  own.timer = null
}

function wake($: EngineInterface, own: Own, ms: number, isDue: boolean): void {
  rest(own)
  own.timer = $.clock.after(ms, () => {
    own.timer = null
    void act($, own, isDue).catch(() => undefined)
  })
}

async function startNext($: EngineInterface, own: Own, note: Note): Promise<void> {
  const program = await textAt($, note.program)
  const before = own.known.get(note.next)
  const { ask, tell: stuck, wait, ...now } = chase({ ...IDLE, ...before, milestone: note.next, program: note.program }, program)

  // Closed by now, or started again and again without getting further.
  if (now.milestone === '' || milestoneOf(program, note.next)?.isOver || ask === undefined) {
    await $.fs.write(own.file, '')

    if (stuck !== undefined) {
      forget(own)
      await tell($, stuck)
    }

    return
  }

  const args = note.handsOff ? `${note.next} ${FLAG}` : note.next
  const byHand = `Type /ccm-work:resume ${args} to go on.`
  const refused = await $.session.load({ messages: [] }).then(({ skip }) => skip, error => (error instanceof Error ? error.message : String(error)))

  if (refused !== undefined) {
    own.tries += 1

    if (own.tries < MAX_TRIES) {
      wake($, own, RETRY_MS, false)

      return
    }

    own.tries = 0
    await $.fs.write(own.file, '')
    $.ui.toast(`The conversation was not cleared (${refused}). ${byHand}`)
    await tell($, `${note.next} did not start by itself. ${byHand}`)

    return
  }

  await announce($, own)
  Object.assign(own, { ...IDLE, isTold: false, tries: 0, session: await $.session.id() })

  const asks = before === undefined ? 0 : now.asks

  own.known.set(note.next, { seen: now.seen, asks })

  // Set before the command, whose turn may end before the call does.
  if (note.handsOff) {
    Object.assign(own, now, { asks })
  }

  void $.command.run({ command: 'ccm-work:resume', args }).catch(() => tell($, `${note.next} did not start by itself. ${byHand}`))
}

// What an idle hands-off session owes the milestone it started: a prompt (ask) after a while (wait), a notification (tell) or nothing.
export function chase({ milestone, program, seen, asks }: Chase, text: string): Chase & { ask?: string; tell?: string; wait: number } {
  const found = milestoneOf(text, milestone)

  // The program was closed and archived.
  if (found === null) {
    return { ...IDLE, wait: 0 }
  }

  const most = found.isOver ? 1 : WAITS_MS.length
  const now = { milestone, program, seen: found.mark, asks: found.mark === seen ? asks + 1 : 1 }

  if (now.asks > most) {
    return { ...now, wait: 0, ...(now.asks === most + 1 ? { tell: `${milestone} is "${found.status}" and does not move. The program waits for you.` } : {}) }
  }

  return {
    ...now,
    wait: WAITS_MS[now.asks - 1] ?? 0,
    ask: found.isOver
      ? `${FLAG} program: ${milestone} is ${found.status}. Run program.sh next, then program.sh relay for the milestone it names, or close the program when it names none.`
      : `${FLAG} program: ${milestone} is still "${found.status}". Go on until program.sh accept closes it, or park it with the reason. If you wait for a running command, say so and end the turn.`,
  }
}

async function goOn($: EngineInterface, own: Own, isDue: boolean): Promise<void> {
  const { ask, tell: stuck, wait, ...now } = chase(own, await textAt($, own.program))

  if (ask !== undefined && wait > 0 && !isDue) {
    wake($, own, wait, true)

    return
  }

  Object.assign(own, now)
  own.known.set(now.milestone, { seen: now.seen, asks: now.asks })

  if (ask !== undefined) {
    await $.prompt.submit({ text: ask })
  } else if (stuck !== undefined) {
    await tell($, stuck)
  }
}

async function act($: EngineInterface, own: Own, isDue: boolean): Promise<void> {
  if (own.file === '' || own.isActing || own.isHeld) {
    return
  }

  own.isActing = true

  try {
    const note = noteOf(await textAt($, own.file))

    if (note === null && own.milestone === '') {
      return
    }

    if (note !== null && own.typedAt > 0 && note.at * 1_000 - own.typedAt < UNREAD_MS) {
      own.typedAt = 0
      await handBack($, own)

      return
    }

    // Nothing is typed over a draft, and an emptied box raises no event.
    if ((await $.prompt.read()).text.trim() !== '') {
      if (note !== null && !own.isTold) {
        own.isTold = true
        $.ui.toast(`${note.next} starts in a clean conversation once the prompt box is empty. Send your draft to stay in this one.`)
      }

      wake($, own, RETRY_MS, isDue)
    } else if (note !== null) {
      await startNext($, own, note)
    } else {
      await goOn($, own, isDue)
    }
  } finally {
    own.isActing = false
  }
}

export function register(on: On, options: PluginOptions) {
  const own: Own = { ...IDLE, known: new Map(), typedAt: 0, isOn: false, file: '', session: '', isActing: false, isHeld: false, isTold: false, tries: 0, timer: null }

  // The board holds this plugin's one hook without a matcher on session.start and on turn.complete, so both have one here that always matches.
  on('session.start', { cwd: /^/ }, async ($, e, next) => {
    const r = await next(e)

    if (e.isInteractive && isRecent((await $.session.version()).version) && switchOn(await $.env.get('CC_RELAY'), options.cc_relay !== false)) {
      own.isOn = true
      await announce($, own)
    } else {
      // A killed terminal leaves its file, and this session, resumed, will not act on a note.
      await $.fs.remove(await fileOf($)).catch(() => undefined)
    }

    return r
  }).catch(($, e, next) => next(e))

  on('session.end', async ($, e, next) => {
    rest(own)
    await withdraw($, own)

    // The swap itself ends a session too, the one before.
    if (!own.isActing && e.sessionId === own.session) {
      forget(own)
    }

    return next(e)
  }).catch(($, e, next) => next(e))

  on('prompt.submit', async ($, e, next) => {
    if (own.isOn && (e.origin?.kind === 'composer' || e.origin?.kind === 'bridge')) {
      await handBack($, own)
      own.typedAt = e.turnId === undefined ? 0 : await $.clock.now()
    }

    return next(e)
  }).catch(($, e, next) => next(e))

  on('turn.complete', { reason: /^/ }, async ($, e, next) => {
    if (own.isOn && e.agentId === undefined) {
      own.isHeld = e.reason !== 'answer'

      if (e.reason === 'aborted') {
        await handBack($, own)
      } else if (own.isHeld && own.milestone !== '') {
        await tell($, `${own.milestone} stopped on an error. Type "go on ${FLAG}" when it can.`)
      }
    }

    return next(e)
  }).catch(($, e, next) => next(e))

  on('session.state', async ($, e, next) => {
    if (own.isOn) {
      await announce($, own)

      if (e.status !== 'idle') {
        rest(own)
      } else {
        // Not awaited: the swap waits for the state this hook is part of.
        void act($, own, false).catch(() => undefined)
      }
    }

    return next(e)
  }).catch(($, e, next) => next(e))
}
