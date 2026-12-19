import { useEffect, useRef, useState } from 'react';
import type { HTMLAttributes } from 'react';
import { counter } from '../core/index.js';
import type { CounterController, CounterOptions } from '../core/index.js';

export interface CounterProps extends CounterOptions, Omit<HTMLAttributes<HTMLSpanElement>, 'children'> {
  to: number;
}

/** Renders the final value on the server and without JS; counts to it once in view, and to every new `to` after. */
export function Counter({ to, from, locale, format, duration, easing, startOnView, ...rest }: CounterProps) {
  const ref = useRef<HTMLSpanElement>(null);
  // Rendered once: React rewrites a changed text child with textContent, which would wipe the counter's own nodes.
  const [initial] = useState(() => new Intl.NumberFormat(locale, format).format(to));
  const controller = useRef<CounterController | null>(null);
  const setup = JSON.stringify([from, locale, format, duration, easing, startOnView]);
  useEffect(() => {
    if (!ref.current) return;
    const c = counter(ref.current, { to, from, locale, format, duration, easing, startOnView });
    controller.current = c;
    return () => {
      c();
      controller.current = null;
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps -- a new `to` goes through set() below
  }, [setup]);
  useEffect(() => {
    if (controller.current && controller.current.value !== to) controller.current.set(to);
  }, [to]);
  return (
    <span ref={ref} {...rest}>
      {initial}
    </span>
  );
}
