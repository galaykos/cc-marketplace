import type { On } from 'claude-code'
import { describe, expect, mock, test } from 'claude-code/testing'
import type { Engine } from 'claude-code/testing'

const INDEX = '/work/.cc-artifacts/taskmaster/tasks/export/00-INDEX.md'
const RUN = '/work/.cc-artifacts/task-runner/active-run.json'

const index = (status: string) => ['| Card | Title | Depends on | Status |', '|---|---|---|---|', `| 01 | Charge | none | ${status} |`, '| 02 | Export | none | in_progress |', ''].join('\n')

function seat(on: On, owner: 'S1' | 'S0' = 'S1') {
  const world = { text: index('pending'), mtimeMs: 1, hasPane: false, told: [] as string[], clock: mock.clock(on, { now: 1 }) }
  const files = () => new Map([[INDEX, world.text], [RUN, JSON.stringify({ session_id: owner })]])

  mock.env(on, { CC_RELAY: 'off' })
  on('session.version', () => ({ value: { version: '2.1.358' } }))
  on('session.id', () => ({ value: 'S1' }))
  on('session.cwd', () => ({ value: '/work' }))
  on('session.start', ($, e) => ({ cwd: e.cwd }))
  on('command.register', ($, e) => ({ value: { command: e.name } }))
  on('process.run', ($, e) => {
    const said = (stdout: string) => ({ value: { exitCode: 0, stdout, stderr: '', isStdoutTruncated: false, isStderrTruncated: false } })
    const script = e.argv[1] ?? ''

    if (script.endsWith('/run-state.sh')) {
      return said(`run=${owner === 'S1' ? 'live' : 'other-session'}\nslug=export\nbranch=b\nowner=${owner}\nstart_sha=a\nindex=${INDEX.slice('/work/'.length)}\n`)
    }

    if (script.endsWith('/card-status.sh')) {
      return said([...world.text.matchAll(/^\| (\d+) \|.*\| ([a-z_]+)([^|]*) \|$/gm)].map(([, id, word, rest]) => `${id}\t${word}\t${word}${rest}\n`).join(''))
    }

    return said(e.argv.includes('symbolic-ref') ? 'refs/heads/b\n' : '\n')
  })
  on('fs.stat', ($, e) => (files().has(e.path) ? { value: { kind: 'file', size: 1, mtimeMs: world.mtimeMs, isLink: false } } : { deny: 'ENOENT' }))
  on('fs.read', ($, e) => (files().has(e.path) ? { value: files().get(e.path) ?? '' } : { deny: 'ENOENT' }))
  on('fs.list', () => ({ value: [{ name: 'export', kind: 'dir' as const, size: 0, mtimeMs: 0, isLink: false }] }))
  on('ui.panes', () => ({ value: [] }))
  on('ui.open', () => ({ value: { isPlaced: true } }))
  on('ui.notify', ($, e) => {
    world.told.push(e.text)

    return { value: { isSent: false, reason: 'disabled' } }
  })

  return Object.assign(world, {
    async park(status: string) {
      world.text = index(status)
      world.mtimeMs += 1
      await world.clock.advance(5_000)
    },
  })
}

const start = ($: Engine) => $.session.start({ cwd: '/work', surface: 'terminal', isInteractive: true })

describe('questions', () => {
  test('a question that parks a card is told once, with the board closed', async ($, on) => {
    const world = seat(on)

    await start($)
    await world.park('parked (needs-user: which account?)')
    await world.park('parked (needs-user: which account?)')
    expect(world.told).toEqual(['Waits on you: card 01: which account?'])
  })

  test('another reason, a question already there and one of another session say nothing', async ($, on) => {
    const world = seat(on)

    world.text = index('parked (needs-user: which account?)')
    await start($)
    await world.park('parked (evidence: 3 cycles)')
    expect(world.told).toEqual([])
  })

  test("another session's run is that session's to tell", async ($, on) => {
    const world = seat(on, 'S0')

    await start($)
    await world.park('parked (needs-user: which account?)')
    expect(world.told).toEqual([])
  })
})
