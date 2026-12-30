import { useEffect, useRef, useState } from 'react';
import { animateSpring } from '../core/index.js';
import type { SpringController, SpringInput } from '../core/index.js';

/** Springs a number toward target and re-renders with every frame's value. */
export function useSpring(target: number, options: { spring?: SpringInput; precision?: number; from?: number } = {}) {
  const [value, setValue] = useState(options.from ?? target);
  const controller = useRef<SpringController | null>(null);
  const setup = JSON.stringify([options.spring, options.precision]);
  useEffect(() => {
    const c = animateSpring(setValue, { from: controller.current?.value ?? options.from ?? target, spring: options.spring, precision: options.precision });
    controller.current = c;
    c.set(target);
    return c;
    // eslint-disable-next-line react-hooks/exhaustive-deps -- a new target goes through set() below
  }, [setup]);
  useEffect(() => {
    controller.current?.set(target);
  }, [target]);
  return value;
}
