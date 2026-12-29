import { nextTick } from 'vue';
import { startTransition } from '../core/index.js';
import type { TransitionOptions } from '../core/index.js';

/** Returns start(update, options): the snapshot waits for Vue to patch the DOM after your update. */
export function useViewTransition() {
  return (update: () => unknown, options?: TransitionOptions) =>
    startTransition(async () => {
      await update();
      await nextTick();
    }, options);
}
