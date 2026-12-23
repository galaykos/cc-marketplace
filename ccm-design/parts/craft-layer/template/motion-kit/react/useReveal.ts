import { reveal } from '../core/index.js';
import type { RevealOptions } from '../core/index.js';
import { useMotion } from './useMotion';

export function useReveal<E extends HTMLElement = HTMLDivElement>(options?: RevealOptions) {
  return useMotion<E, RevealOptions>(reveal, options);
}
