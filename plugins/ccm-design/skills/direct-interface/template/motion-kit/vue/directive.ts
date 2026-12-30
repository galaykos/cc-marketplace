import type { Directive } from 'vue';

function keyOf(value: unknown): string {
  return JSON.stringify(value ?? null, (_k, v) => (typeof v === 'function' || (typeof Node !== 'undefined' && v instanceof Node) ? undefined : v));
}

/** A directive that runs a kit primitive on mount, re-runs it when the bound options change by value, and cleans up on unmount. */
export function motionDirective<O>(primitive: (el: HTMLElement, options?: O) => () => void): Directive<HTMLElement, O | undefined> {
  const running = new WeakMap<HTMLElement, { stop: () => void; key: string }>();
  return {
    mounted(el, binding) {
      running.set(el, { stop: primitive(el, binding.value), key: keyOf(binding.value) });
    },
    updated(el, binding) {
      const key = keyOf(binding.value);
      const current = running.get(el);
      if (current?.key === key) return;
      current?.stop();
      running.set(el, { stop: primitive(el, binding.value), key });
    },
    beforeUnmount(el) {
      running.get(el)?.stop();
      running.delete(el);
    },
    getSSRProps: () => ({}),
  };
}
