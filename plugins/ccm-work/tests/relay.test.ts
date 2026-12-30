import type { On } from 'claude-code'
import { describe, expect, mock, test } from 'claude-code/testing'

import { register } from '../parts/overseer/hooks/relay'

const DIR = '/home/u/.claude/ccm-work/relay'
const STATE = '/work/.cc-artifacts/overseer/program.json'
const GO_ON = 'ask: --hands-off program: m2 is still "building".'

type Hook = ($: unknown, e: object, next: (e: object) => object) => Promise<object>

// An engine of its own: the kit lets no test answer a cleared conversation. That the real one behaves like this was checked in a terminal.
function engine(live: { env?: Record<string, string>; version?: string; refuse?: number } = {}) {
  const hooks = new Map<string, Hook>()
  const disk = new Map<string, string>()
  const said: string[] = []
  const timers: { at: number; fn: () => void; isOff: boolean }[] = []
  const env: Record<string, string> = { HOME: '/home/u', ...live.env }
  const world = { id: 'S1', draft: '', now: 0, refuse: live.refuse ?? 0 }
  const settle = async () => {
    for (let n = 0; n < 500; n += 1) {
      await Promise.resolve()
    }
  }
  const raise = async (event: string, e: object) => {
    await hooks.get(event)?.($, e, one => one)
    await settle()
  }
  const $ = {
    env: { get: async (name: string) => env[name] },
    fs: {
      read: async (path: string) => {
        if (!disk.has(path)) {
          throw new Error('ENOENT')
        }

        return disk.get(path)
      },
      write: async (path: string, text: string) => void disk.set(path, text),
      remove: async (path: string) => void disk.delete(path),
    },
    prompt: { read: async () => ({ text: world.draft }), submit: async ({ text }: { text: string }) => void said.push(`ask: ${text}`) },
    session: {
      id: async () => world.id,
      version: async () => ({ version: live.version ?? '2.1.358' }),
      load: async () => {
        if (world.refuse > 0) {
          world.refuse -= 1
          throw new Error('a turn is running')
        }

        await hooks.get('session.end')?.($, { reason: 'clear', sessionId: world.id }, one => one)
        world.id = `S${Number(world.id.slice(1)) + 1}`
        said.push('clear')

        return { id: world.id }
      },
    },
    command: { run: async ({ command, args }: { command: string; args: string }) => void said.push(`/${command} ${args}`) },
    ui: { toast: (text: string) => void said.push(`toast: ${text}`), notify: async (text: string) => void said.push(`notify: ${text}`) },
    clock: {
      now: async () => world.now,
      after: (ms: number, fn: () => void) => {
        const timer = { at: world.now + ms, fn, isOff: false }

        timers.push(timer)

        return { cancel: () => void (timer.isOff = true) }
      },
    },
  }
  const on = (event: string, first: object | Hook, second?: Hook) => {
    hooks.set(event, second ?? (first as Hook))

    return { catch: () => undefined }
  }

  register(on as unknown as On, {})

  return Object.assign(world, {
    disk,
    said,
    raise,
    start: (isInteractive = true) => raise('session.start', { cwd: '/work', isInteractive }),
    note: (handsOff = true, next = 'm2') => void disk.set(`${DIR}/${world.id}`, JSON.stringify({ next, program: STATE, hands_off: handsOff, at: world.now / 1_000 })),
    program: (status: string, evidence = 0, history = 0) =>
      void disk.set(STATE, JSON.stringify({ milestones: [{ id: 'm1', status: 'done' }, { id: 'm3', status: 'building' }, { id: 'm2', status, evidence: Array(evidence).fill({}), history: Array(history).fill({}) }] })),
    type: (kind = 'composer', turnId?: string) => raise('prompt.submit', { text: 'x', origin: { kind }, turnId }),
    async turn(reason: 'answer' | 'aborted' | 'error' = 'answer', during?: () => void) {
      await raise('session.state', { status: 'busy' })
      during?.()
      await raise('turn.complete', { reason })
      await raise('session.state', { status: 'idle' })
    },
    async pass(ms: number) {
      const end = world.now + ms

      for (let due = timers.filter(one => !one.isOff && one.at <= end).sort((a, b) => a.at - b.at)[0]; due !== undefined; due = timers.filter(one => !one.isOff && one.at <= end).sort((a, b) => a.at - b.at)[0]) {
        world.now = due.at
        due.isOff = true
        due.fn()
        await settle()
      }

      world.now = end
    },
  })
}

const STARTED = ['clear', '/ccm-work:resume m2']
const STARTED_HANDS_OFF = ['clear', '/ccm-work:resume m2 --hands-off']

// A session in which m2 was just started from a note.
async function begun(handsOff = true) {
  const world = engine()

  await world.start()
  world.program('building')
  await world.turn('answer', () => world.note(handsOff))
  expect(world.said.splice(0)).toEqual(handsOff ? STARTED_HANDS_OFF : STARTED)

  return world
}

describe('relay', () => {
  test('the plugin loads it, with the kit in place of the engine below', async ($, on) => {
    const written: string[] = []

    mock.env(on, { HOME: '/home/u', CC_TASK_BOARD: 'off' })
    on('session.version', () => ({ value: { version: '2.1.358' } }))
    on('session.id', () => ({ value: 'S1' }))
    on('session.start', (_, e) => ({ cwd: e.cwd }))
    on('fs.read', () => ({ deny: 'ENOENT' }))
    on('fs.write', (_, e) => {
      written.push(e.path)

      return { value: undefined }
    })
    await $.session.start({ cwd: '/work', surface: 'terminal', isInteractive: true })

    expect(written).toEqual([`${DIR}/S1`])
  })

  test('a note starts its milestone in a cleared conversation, once', async () => {
    const world = engine()

    await world.start()
    expect([...world.disk]).toEqual([[`${DIR}/S1`, '']])

    world.program('queued')
    await world.turn('answer', () => world.note(false))
    await world.turn()
    await world.pass(7_200_000)

    expect(world.said).toEqual(STARTED)
    expect([...world.disk.keys()]).toEqual([STATE, `${DIR}/S2`])
    expect(world.disk.get(`${DIR}/S2`)).toBe('')
  })

  test('a draft holds the start, and sending it calls the start off', async () => {
    const world = engine()

    await world.start()
    world.program('queued')
    world.draft = 'half a thought'
    await world.turn('answer', () => world.note())
    await world.pass(60_000)
    expect(world.said.splice(0)).toEqual(['toast: m2 starts in a clean conversation once the prompt box is empty. Send your draft to stay in this one.'])

    world.draft = ''
    await world.type()
    await world.turn()
    await world.pass(60_000)
    expect(world.said).toEqual(['toast: m2 does not start by itself now. Type /ccm-work:resume m2 to go on.'])
  })

  test('an emptied box lets it start', async () => {
    const world = engine()

    await world.start()
    world.program('queued')
    world.draft = 'x'
    await world.turn('answer', () => world.note())
    world.draft = ''
    await world.pass(15_000)
    expect(world.said.slice(1)).toEqual(STARTED_HANDS_OFF)
  })

  test('Esc calls the start off, also for the next good turn', async () => {
    const world = engine()

    await world.start()
    world.program('queued')
    await world.turn('aborted', () => world.note(false))
    await world.turn()
    expect(world.said).toEqual(['toast: m2 does not start by itself now. Type /ccm-work:resume m2 to go on.'])
  })

  test('a hands-off milestone that stops is asked on, slower each time, then the person is told once', async () => {
    const world = await begun()
    const at: number[] = []

    await world.turn()

    for (let n = 0; n < 12; n += 1) {
      if (world.said.splice(0).some(one => one.startsWith(GO_ON))) {
        at.push(world.now)
        world.program('building', 0, n + 1)
        await world.turn()
      }

      await world.pass(1_800_000)
    }

    expect(at.length).toBe(5)
    expect(at[1]).toBeGreaterThan(59_999)
  })

  test('says so when it gives up, and evidence buys new asks', async () => {
    const world = await begun()

    for (let n = 0; n < 6; n += 1) {
      await world.turn()
      await world.pass(1_800_000)
    }

    expect(world.said.at(-1)).toBe('notify: m2 is "building" and does not move. The program waits for you.')
    world.program('building', 1)
    await world.turn()
    expect(world.said.at(-1)).toContain(GO_ON)
  })

  test('a turn that starts by itself ends the wait for the next ask', async () => {
    const world = await begun()

    await world.turn()
    await world.turn()
    await world.raise('session.state', { status: 'busy' })
    await world.pass(1_800_000)
    expect(world.said.length).toBe(1)
  })

  test('what the person types, Esc, /clear and an interactive program end the asks', async () => {
    for (const stop of ['type', 'esc', 'clear', 'interactive']) {
      const world = await begun(stop !== 'interactive')

      if (stop === 'type') {
        await world.type()
      } else if (stop === 'esc') {
        await world.turn('aborted')
      } else if (stop === 'clear') {
        await world.raise('session.end', { reason: 'clear', sessionId: world.id })
        world.id = 'S9'
      }

      await world.turn()
      await world.pass(7_200_000)
      expect([stop, ...world.said]).toEqual([stop])
    }
  })

  test('everything it types in a hands-off program carries the flag the write block looks for', async () => {
    const world = await begun()

    await world.turn()
    world.program('parked')
    await world.turn()
    expect(world.said.map(one => /(^|\s)--hands-off(\s|$)/.test(one))).toEqual([true, true])
  })

  test("the module's own prompt does not end them", async () => {
    const world = await begun()

    await world.type('plugin')
    await world.turn()
    expect(world.said.length).toBe(1)
  })

  test('a closed milestone nobody handed over from is asked about once', async () => {
    const world = await begun()

    world.program('parked')
    await world.turn()
    await world.turn()
    await world.turn()
    await world.pass(7_200_000)
    expect(world.said.map(one => one.slice(0, 40))).toEqual(['ask: --hands-off program: m2 is parked. ', 'notify: m2 is "parked" and does not move'])
  })

  test('a note for a closed milestone, and an archived program, do nothing', async () => {
    const world = await begun()

    world.program('done')
    world.note()
    await world.turn()
    world.disk.delete(STATE)
    await world.turn()
    await world.pass(7_200_000)
    expect(world.said).toEqual([])
  })

  test('a milestone that hands over to itself without getting further is stopped', async () => {
    const world = await begun()

    for (let n = 0; n < 10; n += 1) {
      await world.turn('answer', () => (world.said.includes('notify: m2 is "building" and does not move. The program waits for you.') ? undefined : world.note()))
    }

    expect(world.said.filter(one => one === 'clear').length).toBe(5)
  })

  test('two milestones that hand over to each other come to an end', async () => {
    const world = await begun()

    for (let n = 0; n < 40; n += 1) {
      await world.turn('answer', () => (world.said.some(one => one.startsWith('notify: ')) ? undefined : world.note(true, n % 2 === 0 ? 'm3' : 'm2')))
    }

    expect(world.said.filter(one => one === 'clear').length).toBeLessThan(13)
    expect(world.said.at(-1)).toContain('does not move')
  })

  test('a note written right after the person wrote into the same turn is held, a later one is not', async () => {
    for (const [wait, isHeld] of [[5_000, true], [600_000, false]] as const) {
      const world = engine()

      await world.start()
      world.program('queued')
      world.now = 1_000_000
      await world.raise('session.state', { status: 'busy' })
      await world.type('composer', 't1')
      await world.pass(wait)
      world.note()
      await world.raise('turn.complete', { reason: 'answer' })
      await world.raise('session.state', { status: 'idle' })
      expect(world.said).toEqual(isHeld ? ['toast: m2 does not start by itself now. Type /ccm-work:resume m2 to go on.'] : STARTED_HANDS_OFF)
    }
  })

  test('a refused swap is tried again, then the person is told what to type', async () => {
    const world = engine({ refuse: 1 })

    await world.start()
    world.program('queued')
    await world.turn('answer', () => world.note())
    await world.pass(15_000)
    expect(world.said.splice(0)).toEqual(STARTED_HANDS_OFF)

    world.refuse = 9
    world.note()
    await world.turn()
    await world.pass(600_000)
    expect(world.said.map(one => one.slice(0, 36))).toEqual(['toast: The conversation was not clea', 'notify: m2 did not start by itself. '])
    expect(world.said.at(-1)).toContain('Type /ccm-work:resume m2 --hands-off to go on.')
    expect(world.disk.get(`${DIR}/S2`)).toBe('')
  })

  test('an error holds everything until a turn ends well, and is told', async () => {
    const world = await begun()

    await world.turn('error')
    await world.pass(7_200_000)
    expect(world.said).toEqual(['notify: m2 stopped on an error. Type "go on --hands-off" when it can.'])
    await world.turn()
    expect(world.said.length).toBe(2)
  })

  test('listens only where it can act', async () => {
    for (const [name, live, isInteractive] of [['off', { env: { CC_RELAY: 'off' } }, true], ['old', { version: '2.1.332' }, true], ['-p', {}, false], ['homeless', { env: { HOME: '' } }, true]] as const) {
      const world = engine(live)

      await world.start(isInteractive)
      await world.turn()
      expect([name, ...world.disk.keys()]).toEqual([name])
    }
  })

  test('a resumed session that is switched off or too old takes away what a killed one left', async () => {
    for (const live of [{ env: { CC_RELAY: 'off' } }, { version: '2.1.332' }]) {
      const left = engine(live)

      left.note()
      await left.start()
      expect(left.disk.size).toBe(0)
    }
  })

  test('claude -p takes away what a killed terminal left, a reload keeps a waiting note, an exit takes the file along', async () => {
    const left = engine()

    left.note()
    await left.start(false)
    expect(left.disk.size).toBe(0)

    const reloaded = engine()

    reloaded.program('queued')
    reloaded.note()
    await reloaded.start()
    await reloaded.raise('session.state', { status: 'idle' })
    expect(reloaded.said).toEqual(STARTED_HANDS_OFF)

    await reloaded.raise('session.end', { reason: 'prompt_input_exit', sessionId: reloaded.id })
    expect([...reloaded.disk.keys()]).toEqual([STATE])
  })
})
