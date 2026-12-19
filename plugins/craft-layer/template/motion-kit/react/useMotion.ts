import { useEffect, useRef } from 'react';
import type { DependencyList, RefObject } from 'react';

function keyOf(value: unknown): string {
  return JSON.stringify(value ?? null, (_k, v) => (typeof v === 'function' || (typeof Node !== 'undefined' && v instanceof Node) ? undefined : v));
}

function same(a: DependencyList, b: DependencyList): boolean {
  return a.length === b.length && a.every((v, i) => Object.is(v, b[i]));
}

/**
 * Starts a kit primitive once the ref holds an element, restarts it when the ref moves to another element or when
 * `deps` change (omitted: when the options change by value, functions and elements skipped), and cleans up on unmount.
 * The primitive, options and onStart are read at each start, never compared, so inline ones restart nothing.
 */
export function useMotion<E extends HTMLElement, O, C extends () => void = () => void>(
  primitive: (el: E, options?: O) => C,
  options?: O,
  deps?: DependencyList,
  onStart?: (controller: C) => void,
): RefObject<E | null> {
  const ref = useRef<E | null>(null);
  const live = useRef<{ el: E | null; deps: DependencyList | null; stop: (() => void) | null }>({ el: null, deps: null, stop: null });
  const trigger = deps ?? [keyOf(options)];
  // No dependency list: a ref attached to a new element changes no dependency, so each commit compares.
  useEffect(() => {
    const run = live.current;
    const el = ref.current;
    if (el === run.el && run.deps && same(run.deps, trigger)) return;
    run.stop?.();
    run.el = el;
    run.deps = trigger;
    run.stop = null;
    if (!el) return;
    const controller = primitive(el, options);
    run.stop = controller;
    onStart?.(controller);
  });
  useEffect(() => {
    const run = live.current;
    return () => {
      run.stop?.();
      run.el = null;
      run.deps = null;
      run.stop = null;
    };
  }, []);
  return ref;
}
