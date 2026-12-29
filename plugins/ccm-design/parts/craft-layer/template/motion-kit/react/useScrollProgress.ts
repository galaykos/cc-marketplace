import { scrollProgress } from '../core/index.js';
import type { ScrollProgressOptions } from '../core/index.js';
import { useMotion } from './useMotion';

export function useScrollProgress<E extends HTMLElement = HTMLDivElement>(options?: ScrollProgressOptions) {
  return useMotion<E, ScrollProgressOptions>(scrollProgress, options);
}
