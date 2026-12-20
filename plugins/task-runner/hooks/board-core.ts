import type { BoardCard, BoardMilestone, BoardProgram, BoardRun, TaskBoard } from '../types'

// As scripts/card-status.sh reads a table: cells split at every pipe, trimmed of spaces, backticks and asterisks.
const cellsOf = (row: string) => row.split('|').map(cell => cell.replace(/^[\s`*]+|[\s`*]+$/g, ''))

const unlinked = (title: string) => title.replace(/\[([^\]]*)\]\([^)]*\)/g, '$1')

const keyOf = (id: string) => id.replace(/^0+(?=\d)/, '')

// `listed` is card-status.sh --list --words: id, status word (- for none) and status cell, tab-separated. It decides which
// rows are cards and what their status is; the index itself is read only for the title and the cards each one waits for.
export function cardsOf(md: string, listed: string): BoardCard[] {
  const rows = md.split(/\r?\n/).filter(line => line.startsWith('|')).map(cellsOf)
  const header = rows.map(cells => cells.map(cell => cell.toLowerCase())).find(cells => cells.includes('status') && cells.some(cell => cell === 'card' || cell === '#'))
  const at = (names: string[]) => header?.findIndex(cell => names.includes(cell)) ?? -1
  const idAt = at(['card', '#'])
  const titleAt = at(['title'])
  const afterAt = at(['depends on', 'depends-on'])
  const rowOf = new Map(rows.filter(cells => /^\d+$/.test(cells[idAt] ?? '')).reverse().map(cells => [cells[idAt] ?? '', cells]))

  return listed.split('\n').flatMap(line => {
    const [id = '', word = '', ...cell] = line.split('\t')

    if (!/^\d+$/.test(id)) {
      return []
    }

    const cells = rowOf.get(id) ?? []

    return [{ id, title: unlinked(cells[titleAt] ?? ''), after: (cells[afterAt] ?? '').match(/\d+/g) ?? [], status: word, detail: cell.join('\t') }]
  })
}

const OWNERS: Record<string, BoardRun['owner']> = { live: 'this-session', 'other-session': 'another-session', idle: 'none', 'closed-cards': 'none' }

// scripts/run-state.sh status; null where no run is registered, or one of another branch: the script tests the session
// before the branch, so a run that differs in both reads other-session, and no command on this branch can take it over.
export function runOf(printed: string, branch: string | null): { slug: string; index: string; owner: BoardRun['owner'] } | null {
  const of = (key: string) => new RegExp(`^${key}=(.*)$`, 'm').exec(printed)?.[1] ?? ''
  const owner = OWNERS[of('run')]

  return owner === undefined || (branch !== null && of('branch') !== '' && of('branch') !== branch) ? null : { slug: of('slug'), index: of('index'), owner }
}

export function programOf(json: string, decisions: string): BoardProgram | null {
  let program: unknown

  try {
    program = JSON.parse(json)
  } catch {
    return null
  }

  const { goal, milestones } = (program ?? {}) as { goal?: unknown; milestones?: unknown }

  if (!Array.isArray(milestones) || milestones.length === 0) {
    return null
  }

  const text = (value: unknown) => (typeof value === 'string' ? value : '')

  return {
    goal: text(goal),
    assumed: decisions.match(/^\| [^|]* \| ASSUMED: /gm)?.length ?? 0,
    milestones: milestones.map((m: Record<string, unknown> | null): BoardMilestone => ({
      id: text(m?.id),
      title: text(m?.title),
      status: text(m?.status),
      reason: text(m?.reason),
    })),
  }
}

export type Tone = 'done' | 'active' | 'open' | 'stopped'

export type Line = { key: string; tone: Tone; text: string; note: string }

export type Waiting = { key: string; text: string; reply: string }

export type View = {
  waiting: Waiting[]
  program: { heading: string; note: string; lines: Line[] } | null
  run: { heading: string; note: string; lines: Line[] } | null
  next: { label: string; command: string } | null
}

// A longer card list folds its finished cards into one line, so what is left stays in sight.
const FOLD_ABOVE = 12

const MILESTONE_NOTES: Record<string, [Tone, string]> = {
  done: ['done', ''],
  briefed: ['active', 'briefed'],
  building: ['active', 'building'],
  accepting: ['active', 'checking'],
  parked: ['stopped', 'parked'],
}

function cardLine(card: BoardCard, done: Set<string>): Line {
  const line = (tone: Tone, note: string): Line => ({ key: `card-${card.id}`, tone, text: `${card.id} ${card.title}`, note })
  const [first, ...rest] = card.after.filter(id => !done.has(keyOf(id)))

  switch (card.status) {
    case 'done':
      return line('done', '')
    case 'in_progress':
      return line('active', 'building')
    case 'skipped':
      return line('done', 'skipped')
    case 'parked':
    case 'blocked':
      return line('stopped', card.status)
    case 'pending':
      return line('open', first === undefined ? '' : `after ${first}${rest.length > 0 ? ` +${rest.length}` : ''}`)
    default:
      return line('stopped', 'status unreadable')
  }
}

// Only a park that names a question waits on a person; the other reasons are the run's to retry.
const questionOf = (card: BoardCard) => (card.status === 'parked' ? (/^parked\s*\(needs-user:?\s*(.+?)\)?$/i.exec(card.detail)?.[1] ?? null) : null)

const OWNER_NOTES: Record<BoardRun['owner'], string> = { 'this-session': '', 'another-session': ' · registered by another session', none: ' · not running' }

const summaryOf = (done: number, total: number, stopped: number) => `${done}/${total} done${stopped > 0 ? ` · ${stopped} parked` : ''}`

export function viewOf({ run, program }: TaskBoard): View {
  const cards = run?.cards ?? []
  const milestones = program?.milestones ?? []
  const count = (of: { status: string }[], status: string) => of.filter(one => one.status === status).length
  const done = new Set(cards.filter(card => card.status === 'done').map(card => keyOf(card.id)))
  const isFolded = cards.length > FOLD_ABOVE && done.size > 0
  const shown = isFolded ? cards.filter(card => card.status !== 'done') : cards
  const isOpen = cards.some(card => !['done', 'parked', 'skipped'].includes(card.status))

  return {
    waiting: [
      ...milestones
        .filter(m => m.status === 'parked')
        .map(m => ({ key: m.id, text: `${m.id}: ${m.reason || m.title}`, reply: `Milestone ${m.id} is parked (${m.reason || m.title}). ` })),
      ...cards.flatMap(card => {
        const question = questionOf(card)

        return question === null ? [] : [{ key: `card ${card.id}`, text: `card ${card.id}: ${question}`, reply: `Card ${card.id} is waiting on me: ${question}\nAnswer: ` }]
      }),
    ],
    program: program && {
      heading: program.goal,
      note: [summaryOf(count(milestones, 'done'), milestones.length, count(milestones, 'parked')), program.assumed > 0 ? `${program.assumed} assumed` : ''].filter(Boolean).join(' · '),
      lines: milestones.map(m => {
        const [tone, note] = MILESTONE_NOTES[m.status] ?? ['open', '']

        return { key: m.id, tone, text: `${m.id} ${m.title}`, note }
      }),
    },
    run: run && {
      heading: run.slug,
      note: cards.length === 0 ? 'no readable card table' : `${summaryOf(done.size, cards.length, count(cards, 'parked'))}${OWNER_NOTES[run.owner]}`,
      lines: [...(isFolded ? [{ key: 'finished', tone: 'done' as const, text: `${done.size} finished`, note: '' }] : []), ...shown.map(card => cardLine(card, done))],
    },
    next: isOpen && run
      ? { label: run.owner === 'another-session' ? 'Take the run over' : 'Run the cards', command: `/task-runner:run ${run.indexPath}` }
      : milestones.some(m => m.status !== 'done' && m.status !== 'parked')
        ? { label: 'Resume the program', command: '/overseer:resume' }
        : null,
  }
}
