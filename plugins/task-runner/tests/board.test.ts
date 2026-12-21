import type { On } from 'claude-code'
import { describe, expect, mock, test } from 'claude-code/testing'
import type { Engine } from 'claude-code/testing'

const NOW = Date.UTC(2026, 11, 20, 12)
const TASKS = '/work/.cc-artifacts/taskmaster/tasks'
const INDEX = `${TASKS}/clients-export/00-INDEX.md`
const RUN = '/work/.cc-artifacts/task-runner/active-run.json'
const PROGRAM = '/work/.cc-artifacts/overseer/program.json'
const DECISIONS = '/work/.cc-artifacts/overseer/decisions.md'

const HEAD = ['# Clients export', '', '| Card | Title | Depends on | Agent | Parallel group | Status |', '|---|---|---|---|---|---|']
const index = (...rows: [string, string, string, string][]) =>
  [...HEAD, ...rows.map(([id, title, after, status]) => `| ${id} | ${title} | ${after} | generic | A | ${status} |`), ''].join('\n')

const CARDS = index(
  ['01', '[Filter scope](01-filter-scope.md)', 'none', 'done — (a1b2c3d)'],
  ['02', 'Filter the export', '01', 'in_progress'],
  ['03', 'Queue big exports', '02', 'pending'],
  ['04', 'Charge the account', 'none', 'parked (needs-user: which Stripe account?)'],
)

const CRM = JSON.stringify({
  goal: 'A CRM for clients',
  milestones: [
    { id: 'm1', title: 'Clients list', status: 'done', reason: '' },
    { id: 'm2', title: 'CSV export', status: 'building', reason: '' },
    { id: 'm3', title: 'Reminders', status: 'queued', reason: '' },
    { id: 'm4', title: 'Payments', status: 'parked', reason: 'no Stripe key' },
  ],
})

const PANE = { title: 'Task board', isFocused: true, bodyColumns: 60, placement: 'dock', scroll: { offset: 0, bodyRows: 30 }, view: {} } as const
const COMMAND = { command: 'task-board', args: '', origin: { kind: 'composer' }, presentation: { isFullscreen: true, columns: 160 } } as const

// What scripts/card-status.sh --list --words prints for an index; its own harness holds the script to this shape.
const listed = (md: string) =>
  [...md.matchAll(/^\| (\d+) \|.*\| ([a-z_]+)([^|]*) \|$/gm)].map(([, id, word, rest]) => `${id}\t${word}\t${word}${rest}\n`).join('')

function seat(on: On, live: { env?: Record<string, string>; isNarrow?: boolean } = {}) {
  const world = {
    disk: new Map<string, { text: string; mtimeMs: number }>(),
    panes: new Set<string>(),
    isHidden: false,
    branch: 'feat/x',
    hasTag: false,
    draft: '',
    toasts: 0,
    state: 'live',
    failures: 0,
    hold: null as Promise<void> | null,
    opened: 0,
    fills: [] as string[],
    commands: [] as unknown[],
    clock: mock.clock(on, { now: NOW }),
    put(path: string, text: string) {
      this.disk.set(path, { text, mtimeMs: (this.disk.get(path)?.mtimeMs ?? NOW) + 1_000 })
    },
    register(owner = 'S1') {
      this.put(RUN, JSON.stringify({ session_id: owner }))
    },
  }

  mock.env(on, live.env ?? {})

  on('session.version', () => ({ value: { version: '2.1.353' } }))
  on('session.id', () => ({ value: 'S1' }))
  on('session.cwd', () => ({ value: '/work' }))
  on('session.start', ($, e) => ({ cwd: e.cwd }))
  on('turn.complete', ($, e) => ({ text: e.answer }))

  on('process.run', ($, e) => {
    const said = (stdout: string) => ({ value: { exitCode: 0, stdout, stderr: '', isStdoutTruncated: false, isStderrTruncated: false } })
    const [, script = ''] = e.argv

    if (script.endsWith('/scripts/run-state.sh')) {
      if (world.failures > 0) {
        world.failures -= 1

        return { deny: 'timed out' }
      }

      const out = said(world.disk.has(RUN) ? `run=${world.state}\nslug=clients-export\nbranch=feat/x\nowner=S1\nstart_sha=a1b2c3d\nindex=${INDEX.slice('/work/'.length)}\n` : 'run=none\n')
      const hold = world.hold

      world.hold = null

      return hold === null ? out : hold.then(() => out)
    }

    if (script.endsWith('/scripts/card-status.sh')) {
      return said(listed(world.disk.get(e.argv[3] ?? '')?.text ?? ''))
    }

    // As git: beside a tag named like the branch, --short prints heads/<branch>.
    if (e.argv.includes('symbolic-ref')) {
      return said(e.argv.includes('--short') ? `${world.hasTag ? 'heads/' : ''}${world.branch}\n` : `refs/heads/${world.branch}\n`)
    }

    return e.argv[0] === 'git' ? said('\n') : { deny: `unexpected command: ${e.argv.join(' ')}` }
  })

  on('fs.stat', ($, e) => {
    const file = world.disk.get(e.path)

    return file === undefined ? { deny: `ENOENT: ${e.path}` } : { value: { kind: 'file', size: file.text.length, mtimeMs: file.mtimeMs, isLink: false } }
  })

  on('fs.read', ($, e) => {
    const file = world.disk.get(e.path)

    return file === undefined ? { deny: `ENOENT: ${e.path}` } : { value: file.text }
  })

  on('fs.list', ($, e) => {
    const names = new Set([...world.disk.keys()].filter(path => path.startsWith(`${e.path}/`)).map(path => path.slice(e.path.length + 1).split('/')[0] ?? ''))

    return { value: [...names].map(name => ({ name, kind: 'dir' as const, size: 0, mtimeMs: 0, isLink: false })) }
  })

  on('ui.panes', () => ({ value: [...world.panes].map(id => ({ id, title: 'Task board', isShown: !world.isHidden, isFocused: false, isPlaced: true })) }))

  // As the host: opening an id that is open retitles it and leaves it where it is.
  on('ui.open', ($, e) => {
    world.opened += 1
    world.isHidden = world.isHidden && world.panes.has(e.id)
    world.panes.add(e.id)

    return { value: live.isNarrow === true ? { isPlaced: false, reason: 'narrow' } : { isPlaced: true } }
  })

  on('ui.close', ($, e) => {
    world.panes.delete(e.id)

    return { value: undefined }
  })

  on('prompt.read', () => ({ value: { text: world.draft, cursor: world.draft.length } }))

  on('ui.toast', () => {
    world.toasts += 1

    return { value: undefined }
  })

  on('prompt.fill', ($, e) => {
    world.fills.push(`${e.mode}: ${e.text}`)

    return { isFilled: true }
  })

  on('command.register', ($, e) => {
    world.commands.push([e.name, e.immediate])

    return { value: { command: e.name } }
  })

  on('command.run', ($, e) => ({ text: `Unknown command: /${e.command}` }))

  return world
}

const start = ($: Engine) => $.session.start({ cwd: '/work', surface: 'terminal', isInteractive: true })

const mount = ($: Engine) => $.ui.mount({ plugin: 'task-runner', surface: 'terminal', component: 'Pane', requestId: 'task-board', props: PANE })

const endTurn = ($: Engine) => $.turn.complete({ answer: 'done', durationMs: 1, isAborted: false, turnId: 't1', reason: 'answer' })

const texts = async ($: Engine) => (await (await mount($)).findAll({ type: 'Text' })).map(text => text.text)

describe('task board', () => {
  test('draws the program, the cards and what waits on the person', async ($, on) => {
    const world = seat(on)

    world.put(PROGRAM, CRM)
    world.put(DECISIONS, '| when | decision |\n| 2026-12-20 | ASSUMED: soft delete | hard delete | guess |\n')
    world.put(INDEX, CARDS)
    world.register()
    await start($)

    expect(await texts($)).toEqual([
      'Waiting on you',
      'A CRM for clients', '1/4 done · 1 parked · 1 assumed',
      '✓', 'm1 Clients list',
      '▸', 'm2 CSV export', 'building',
      '·', 'm3 Reminders',
      '!', 'm4 Payments', 'parked',
      'clients-export', '1/4 done · 1 parked',
      '✓', '01 Filter scope',
      '▸', '02 Filter the export', 'building',
      '·', '03 Queue big exports', 'after 02',
      '!', '04 Charge the account', 'parked',
    ])
  })

  test('a waiting row fills an answer to write, the last button the command that goes on', async ($, on) => {
    const world = seat(on)

    world.put(PROGRAM, CRM)
    world.put(INDEX, CARDS)
    world.register()
    await start($)

    const pane = await mount($)

    await pane.press({ key: 'm4' })
    await pane.press({ key: 'card 04' })
    await pane.press({ key: 'next' })

    expect(world.fills).toEqual([
      'replace: Milestone m4 is parked (no Stripe key). ',
      'replace: Card 04 is waiting on me: which Stripe account?\nAnswer: ',
      `replace: /task-runner:run ${INDEX}`,
    ])
  })

  test('keeps a draft: an answer goes under it, a command is not written over it', async ($, on) => {
    const world = seat(on)

    world.put(INDEX, CARDS)
    world.register()
    world.draft = 'half a thought'
    await start($)

    const pane = await mount($)

    await pane.press({ key: 'card 04' })
    await pane.press({ key: 'next' })

    expect([world.fills, world.toasts]).toEqual([['append: \nCard 04 is waiting on me: which Stripe account?\nAnswer: '], 1])
  })

  test('opens once when a run is registered inside a turn, and stays closed after that', async ($, on) => {
    const world = seat(on)

    world.put(INDEX, CARDS)
    await start($)
    expect(world.opened).toBe(0)

    world.register()
    await world.clock.advance(5_000)
    expect(world.opened).toBe(1)

    world.panes.clear()
    world.register()
    await world.clock.advance(5_000)
    expect(world.opened).toBe(1)
  })

  test('opens when this session takes over a run whose file keeps its old time', async ($, on) => {
    const world = seat(on)

    world.put(INDEX, CARDS)
    world.register('S0')
    world.state = 'other-session'
    await start($)

    const pane = await mount($)

    expect((await pane.findAll({ type: 'Text' })).map(text => text.text)).toContain('1/4 done · 1 parked · registered by another session')
    expect((await pane.findAll({ type: 'Button' })).at(-1)?.text).toContain('Take the run over')
    expect(world.opened).toBe(0)

    world.disk.set(RUN, { text: JSON.stringify({ session_id: 'S1' }), mtimeMs: world.disk.get(RUN)?.mtimeMs ?? 0 })
    world.state = 'live'
    await world.clock.advance(5_000)
    expect(world.opened).toBe(1)
  })

  test("another branch's run in another session is not offered for taking over", async ($, on) => {
    const world = seat(on)

    world.put(INDEX, CARDS)
    world.register('S0')
    world.state = 'other-session'
    world.branch = 'feat/y'
    await start($)

    expect(await texts($)).toContain('1/4 done · 1 parked · not running')
  })

  test('opens at a turn end when an idle run is taken up with its file untouched', async ($, on) => {
    const world = seat(on)

    world.put(INDEX, CARDS)
    world.register()
    world.state = 'idle'
    await start($)
    world.state = 'live'
    await endTurn($)
    await world.clock.advance(1)

    expect(world.opened).toBe(1)
  })

  test('a turn end during a read reads again after it, so a run taken up meanwhile opens', async ($, on) => {
    const world = seat(on)
    let release = () => {}

    world.put(INDEX, CARDS)
    world.register()
    world.state = 'idle'
    await start($)
    world.hold = new Promise<void>(resolve => {
      release = resolve
    })

    const first = endTurn($)

    await world.clock.advance(1)
    expect(world.hold).toBeNull()
    world.state = 'live'

    const second = endTurn($)

    release()
    await Promise.all([first, second])
    await world.clock.advance(1)

    expect(world.opened).toBe(1)
  })

  test("a tag named like the branch does not hide this session's live run", async ($, on) => {
    const world = seat(on)

    world.put(INDEX, CARDS)
    world.register()
    world.hasTag = true
    await start($)

    expect(world.opened).toBe(1)
    expect(await texts($)).toContain('1/4 done · 1 parked')
  })

  test('a failing run script keeps the run shown and is asked again, but not for ever', async ($, on) => {
    const world = seat(on)

    world.put(INDEX, CARDS)
    world.register()
    await start($)
    world.failures = 2
    await endTurn($)
    await world.clock.advance(1)
    expect(await texts($)).toContain('1/4 done · 1 parked')

    await world.clock.advance(10_000)
    expect(world.failures).toBe(0)

    world.failures = 99
    await endTurn($)
    await world.clock.advance(60_000)
    expect(world.failures).toBe(95)
  })

  test('/task-board brings a board hidden behind another pane to the front, then closes it', async ($, on) => {
    const world = seat(on)

    world.put(INDEX, CARDS)
    world.register()
    await start($)
    world.isHidden = true
    await $.command.run(COMMAND)
    expect([world.isHidden, world.panes.size]).toEqual([false, 1])

    await $.command.run(COMMAND)
    expect(world.panes.size).toBe(0)
  })

  test('withdraws a pane the terminal is too narrow to draw', async ($, on) => {
    const world = seat(on, { isNarrow: true })

    world.put(INDEX, CARDS)
    world.register()
    await start($)

    expect([world.opened, world.panes.size]).toEqual([1, 0])
  })

  test('follows a card that finishes while the pane is open, with no turn ending', async ($, on) => {
    const world = seat(on)

    world.put(INDEX, CARDS)
    await start($)
    await $.command.run(COMMAND)
    world.put(INDEX, CARDS.replace('in_progress', 'done'))
    await world.clock.advance(5_000)

    expect(world.commands).toEqual([['task-board', true]])
    expect(await texts($)).toContain('2/4 done · 1 parked · not running')
  })

  test('with no run shows the newest card set', async ($, on) => {
    const world = seat(on)

    world.put(`${TASKS}/older/00-INDEX.md`, CARDS)
    world.put(INDEX, CARDS)
    world.put(INDEX, CARDS)
    await start($)

    expect(await texts($)).toContain('clients-export')
  })

  test('folds the finished cards of a long set', async ($, on) => {
    const world = seat(on)
    const rows = Array.from({ length: 13 }, (_, i): [string, string, string, string] => [String(i + 1).padStart(2, '0'), `Step ${i + 1}`, 'none', i < 11 ? 'done' : 'pending'])

    world.put(INDEX, index(...rows))
    await start($)

    expect((await texts($)).slice(2)).toEqual(['✓', '11 finished', '·', '12 Step 12', '·', '13 Step 13'])
  })

  test('says where cards come from when there are none', async ($, on) => {
    seat(on)
    await start($)

    expect((await texts($))[0]).toContain('/taskmaster:task')
  })

  test('CC_TASK_BOARD=off adds no command and opens nothing', async ($, on) => {
    const world = seat(on, { env: { CC_TASK_BOARD: 'off' } })

    world.put(INDEX, CARDS)
    world.register()
    await start($)

    expect([world.commands, world.opened]).toEqual([[], 0])
    expect(await $.command.run(COMMAND)).toEqual({ text: 'Unknown command: /task-board' })
  })
})
