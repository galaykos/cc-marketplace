import { stagger } from '../core/index.js';
import type { StaggerOptions } from '../core/index.js';
import { useMotion } from './useMotion';

export function useStagger<E extends HTMLElement = HTMLDivElement>(options?: StaggerOptions) {
  return useMotion<E, StaggerOptions>(stagger, options);
}
