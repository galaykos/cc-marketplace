import { tokens } from './tokens.js';
import { enterOnView, reveal } from './reveal.js';
import { adaptive, noop, preserveAttributes, visuallyHide } from './env.js';

/**
 * @typedef {import('./reveal.js').RevealOptions & {
 *   by?: 'word' | 'char',
 *   trigger?: 'view' | 'manual',
 *   step?: number,
 *   max?: number,
 * }} SplitTextOptions
 * by: pieces to animate (default 'word'). trigger 'manual' splits and leaves the pieces at rest
 * for your own animation (read them from data-mk-piece). step: ms between pieces (default: the
 * stagger token). max: cap on the step count.
 */

const FOCUSABLE = 'a[href], button, input, select, textarea, [tabindex], [contenteditable]';

/** @param {string} text @returns {string[]} */
function graphemes(text) {
  if (typeof Intl !== 'undefined' && 'Segmenter' in Intl) {
    return [...new Intl.Segmenter(undefined, { granularity: 'grapheme' }).segment(text)].map((s) => s.segment);
  }
  return Array.from(text);
}

/** @param {string} text @param {'word' | 'char'} by @param {HTMLElement[]} pieces */
function splitNode(text, by, pieces) {
  const frag = document.createDocumentFragment();
  for (const part of text.split(/(\s+)/)) {
    if (!part) continue;
    if (/^\s+$/.test(part)) {
      frag.append(document.createTextNode(part));
      continue;
    }
    const word = document.createElement('span');
    word.style.setProperty('display', 'inline-block');
    word.setAttribute('data-mk-piece', 'word');
    if (by === 'char') {
      word.style.setProperty('white-space', 'nowrap');
      for (const ch of graphemes(part)) {
        const c = document.createElement('span');
        c.style.setProperty('display', 'inline-block');
        c.setAttribute('data-mk-piece', 'char');
        c.textContent = ch;
        word.append(c);
        pieces.push(c);
      }
    } else {
      word.textContent = part;
      pieces.push(word);
    }
    frag.append(word);
  }
  return frag;
}

/** @param {Node} root @param {'word' | 'char'} by @param {HTMLElement[]} pieces */
function splitTree(root, by, pieces) {
  for (const node of [...root.childNodes]) {
    if (node.nodeType === 3) node.parentNode?.replaceChild(splitNode(node.textContent ?? '', by, pieces), node);
    else if (node.nodeType === 1) splitTree(node, by, pieces);
  }
}

/**
 * Splits text into word or character pieces and staggers them in. A heading of plain text keeps
 * its whole text as aria-label with every piece aria-hidden; any other element, or one holding
 * inline markup, keeps a visually hidden copy instead (aria-label is not allowed on a generic
 * element and would flatten the markup). Text holding a link or control, and gradient text
 * (background-clip: text), is revealed whole instead. Under reduced motion nothing is split.
 * @param {HTMLElement} el
 * @param {SplitTextOptions} [options]
 * @returns {() => void}
 */
export function splitText(el, options = {}) {
  const { by = 'word', trigger = 'view', step, max = 24, ...entrance } = options;
  const o = { distance: 16, duration: /** @type {const} */ ('slow'), ...entrance };
  /** @param {Element} n */
  const clips = (n) => {
    const style = getComputedStyle(n);
    return [style.backgroundClip, style.getPropertyValue('-webkit-background-clip')].includes('text');
  };
  const clipped = clips(el) || [...el.querySelectorAll('*')].some(clips);
  if (el.querySelector(FOCUSABLE) || clipped) return trigger === 'manual' ? noop : reveal(el, o);
  const once = o.once !== false;
  let played = false;
  return adaptive(({ reduced }) => {
    if (reduced) return o.reduced === 'fade' && !played && trigger !== 'manual' ? reveal(el, o) : noop;
    if (played && once) return noop;
    const original = [...el.childNodes];
    const restoreAttrs = preserveAttributes(el, ['aria-label']);
    /** @type {HTMLElement[]} */
    const pieces = [];
    const plainHeading = /^H[1-6]$/.test(el.tagName) && original.every((n) => n.nodeType === 3);
    if (plainHeading) {
      el.setAttribute('aria-label', (el.textContent ?? '').replace(/\s+/g, ' ').trim());
      splitTree(el, by, pieces);
      for (const p of pieces) {
        const word = p.getAttribute('data-mk-piece') === 'char' ? p.parentElement : p;
        word?.setAttribute('aria-hidden', 'true');
      }
    } else {
      const copy = document.createElement('span');
      visuallyHide(copy);
      const shown = document.createElement('span');
      shown.setAttribute('aria-hidden', 'true');
      for (const n of original) shown.append(n.cloneNode(true));
      splitTree(shown, by, pieces);
      copy.append(...original);
      el.replaceChildren(copy, shown);
    }
    const gap = step ?? tokens().stagger / (by === 'char' ? 2 : 1);
    const stopEnter =
      trigger === 'manual'
        ? noop
        : enterOnView(el, () => pieces, o, (i) => Math.min(i, max) * gap, () => {
            played = true;
          });
    return () => {
      stopEnter();
      el.replaceChildren(...original);
      restoreAttrs();
    };
  });
}
