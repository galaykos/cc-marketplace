import { useCallback } from 'react';
import { flushSync } from 'react-dom';
import { startTransition as startViewTransition } from '../core/index.js';
import type { TransitionOptions } from '../core/index.js';

/**
 * Returns start(update, options): the state update commits synchronously inside the transition,
 * so the snapshot sees the new DOM. On React 19.3+ the built-in <ViewTransition> is the first pick.
 */
export function useViewTransition() {
  return useCallback(
    (update: () => void, options?: TransitionOptions) => startViewTransition(() => flushSync(update), options),
    [],
  );
}
