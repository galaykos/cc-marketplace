import { useEffect, useRef } from 'react';
import type { HTMLAttributes, ReactNode } from 'react';
import { marquee } from '../core/index.js';
import type { MarqueeOptions } from '../core/index.js';

export interface MarqueeProps extends Omit<MarqueeOptions, 'control'>, Omit<HTMLAttributes<HTMLDivElement>, 'children'> {
  children: ReactNode;
  /** the visible pause button's text; null renders none (then stop it within five seconds yourself) */
  pauseLabel?: string | null;
  controlClassName?: string;
}

/** Give it a new key when the items change: the copies are made once. */
export function Marquee({ speed, direction, pauseOnHover, pauseLabel = 'Pause motion', controlClassName, children, ...rest }: MarqueeProps) {
  const viewport = useRef<HTMLDivElement>(null);
  const button = useRef<HTMLButtonElement>(null);
  useEffect(() => {
    if (!viewport.current) return;
    return marquee(viewport.current, { speed, direction, pauseOnHover, control: button.current });
  }, [speed, direction, pauseOnHover]);
  return (
    <div data-mk-marquee="">
      <div ref={viewport} {...rest}>
        <div style={{ display: 'flex', gap: 'inherit' }}>{children}</div>
      </div>
      {pauseLabel !== null && (
        <button ref={button} type="button" className={controlClassName}>
          {pauseLabel}
        </button>
      )}
    </div>
  );
}
