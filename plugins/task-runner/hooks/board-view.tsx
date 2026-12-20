import type { Elements, RenderElement } from 'claude-code'

import { viewOf } from './board-core'
import type { Line, Tone } from './board-core'
import type { TaskBoard } from '../types'

const MARKS: Record<Tone, { mark: string; color: string }> = {
  done: { mark: '✓', color: 'success' },
  active: { mark: '▸', color: 'claude' },
  open: { mark: '·', color: 'subtle' },
  stopped: { mark: '!', color: 'warning' },
}

const EMPTY = 'No cards or milestones here yet. /taskmaster:task writes cards, /overseer:start plans milestones.'

export function boardView(ui: Pick<Elements['terminal'], 'Box' | 'Text' | 'Button'>, board: TaskBoard, fill: (text: string) => void): RenderElement {
  const { Box, Text, Button } = ui
  const { waiting, program, run, next } = viewOf(board)

  if (program === null && run === null) {
    return <Text dimColor>{EMPTY}</Text>
  }

  const section = (part: { heading: string; note: string; lines: Line[] }) => (
    <Box flexDirection="column">
      <Text bold wrap="truncate-end">
        {part.heading}
      </Text>
      <Text dimColor wrap="truncate-end">
        {part.note}
      </Text>
      {part.lines.map(line => (
        <Box flexDirection="row" gap={1}>
          <Text color={MARKS[line.tone].color}>{MARKS[line.tone].mark}</Text>
          <Box flexGrow={1} flexShrink={1}>
            <Text dimColor={line.tone === 'done'} bold={line.tone === 'active'} wrap="truncate-end">
              {line.text}
            </Text>
          </Box>
          {line.note === '' ? null : (
            <Box flexShrink={0}>
              <Text dimColor>{line.note}</Text>
            </Box>
          )}
        </Box>
      ))}
    </Box>
  )

  return (
    <Box flexDirection="column" gap={1}>
      {waiting.length === 0 ? null : (
        <Box flexDirection="column">
          <Text bold color="warning">
            Waiting on you
          </Text>
          {waiting.map((item, i) => (
            <Button key={item.key} plain {...(i < 9 && { hotkey: String(i + 1) })} onPress={() => fill(item.reply)}>
              {item.text}
            </Button>
          ))}
        </Box>
      )}
      {program === null ? null : section(program)}
      {run === null ? null : section(run)}
      {next === null ? null : (
        <Button key="next" hotkey="r" plain autoFocus onPress={() => fill(next.command)}>
          {next.label}
        </Button>
      )}
    </Box>
  )
}
