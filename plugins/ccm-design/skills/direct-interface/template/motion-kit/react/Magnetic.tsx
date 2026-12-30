import type { HTMLAttributes, ReactNode } from 'react';
import { magnetic } from '../core/index.js';
import type { MagneticOptions } from '../core/index.js';
import { useMotion } from './useMotion';

export function useMagnetic<E extends HTMLElement = HTMLButtonElement>(options?: MagneticOptions) {
  return useMotion<E, MagneticOptions>(magnetic, options);
}

export interface MagneticProps extends MagneticOptions, Omit<HTMLAttributes<HTMLSpanElement>, 'children'> {
  children: ReactNode;
}

/** Wraps its child in an inline-block span that the pointer pulls; style [data-magnetic="active"] for hover and focus alike. */
export function Magnetic({ radius, strength, spring, label, children, style, ...rest }: MagneticProps) {
  const ref = useMagnetic<HTMLSpanElement>({ radius, strength, spring, label });
  return (
    <span ref={ref} style={{ display: 'inline-block', ...style }} {...rest}>
      {children}
    </span>
  );
}
