import { getCurrentScope, onScopeDispose, ref, toValue, watch } from 'vue';
import type { MaybeRefOrGetter, Ref } from 'vue';
import { animateSpring } from '../core/index.js';
import type { SpringInput } from '../core/index.js';

/** A ref that springs toward target (a ref, getter or number). */
export function useSpring(target: MaybeRefOrGetter<number>, options: { spring?: SpringInput; precision?: number; from?: number } = {}): Ref<number> {
  const value = ref(options.from ?? toValue(target));
  const controller = animateSpring(
    (v) => {
      value.value = v;
    },
    { from: value.value, spring: options.spring, precision: options.precision },
  );
  watch(() => toValue(target), (to) => controller.set(to), { immediate: true });
  if (getCurrentScope()) onScopeDispose(controller);
  return value;
}
