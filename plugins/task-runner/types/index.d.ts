// A contract imports nothing, so these types are the ones hooks/board-core.ts builds on.

export type BoardCard = { id: string; title: string; after: string[]; status: string; detail: string }

/** `indexPath` is absolute. `owner` is the session the run is registered to; `none` also covers a run gone idle and, with no run, the newest card index on disk. */
export type BoardRun = { slug: string; indexPath: string; owner: 'this-session' | 'another-session' | 'none'; cards: BoardCard[] }

export type BoardMilestone = { id: string; title: string; status: string; reason: string }

/** `assumed` counts the choices the program made for the user, the ASSUMED rows of decisions.md. */
export type BoardProgram = { goal: string; assumed: number; milestones: BoardMilestone[] }

/** What the /task-board pane draws, rewritten by hooks/board.ts whenever a file it reads changed. */
export type TaskBoard = { run: BoardRun | null; program: BoardProgram | null }

declare module 'claude-code' {
  interface PluginState {
    'task-runner': { liveBoard: TaskBoard }
  }
}
