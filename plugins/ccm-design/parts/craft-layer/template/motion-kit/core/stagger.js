import { tokens } from './tokens.js';
import { enterOnView } from './reveal.js';

/**
 * @typedef {import('./reveal.js').RevealOptions & {
 *   selector?: string,
 *   step?: number,
 *   max?: number,
 *   order?: 'start' | 'end' | 'center',
 * }} StaggerOptions
 * selector picks the items (default: the container's children); step is ms between them (default:
 * the stagger token); max caps the steps so a long list's tail does not wait.
 */

/**
 * Brings a container's items in one after another when the container enters the viewport.
 * @param {HTMLElement} container
 * @param {StaggerOptions} [options]
 * @returns {() => void}
 */
export function stagger(container, options = {}) {
  const { selector, step, max = 12, order = 'start', ...rest } = options;
  const items = () =>
    /** @type {HTMLElement[]} */ ([...(selector ? container.querySelectorAll(selector) : container.children)]);
  /** @param {number} i @param {number} n */
  const rank = (i, n) => (order === 'end' ? n - 1 - i : order === 'center' ? Math.abs(i - (n - 1) / 2) : i);
  return enterOnView(container, items, { threshold: 0.1, ...rest }, (i, n) => Math.min(rank(i, n), max) * (step ?? tokens().stagger));
}
