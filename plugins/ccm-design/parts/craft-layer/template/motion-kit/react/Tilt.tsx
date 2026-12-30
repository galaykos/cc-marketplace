import type { HTMLAttributes, ReactNode } from 'react';
import { tilt } from '../core/index.js';
import type { TiltOptions } from '../core/index.js';
import { useMotion } from './useMotion';

export function useTilt<E extends HTMLElement = HTMLDivElement>(options?: TiltOptions) {
  return useMotion<E, TiltOptions>(tilt, options);
}

export interface TiltProps extends TiltOptions, Omit<HTMLAttributes<HTMLDivElement>, 'children'> {
  children: ReactNode;
}

/** A card that tilts toward the pointer; the outer div carries the perspective. */
export function Tilt({ max, perspective = 900, scale, glare, glareOpacity, spring, children, ...rest }: TiltProps) {
  const ref = useTilt<HTMLDivElement>({ max, perspective, scale, glare, glareOpacity, spring });
  return (
    <div style={{ perspective: `${perspective}px` }}>
      <div ref={ref} {...rest}>
        {children}
      </div>
    </div>
  );
}
