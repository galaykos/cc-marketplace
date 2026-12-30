import { duration, easing } from './tokens.js';
import { adaptive, ensurePrintRule, noop, observe, preserveStyle } from './env.js';

/**
 * @typedef {object} EntranceOptions
 * @property {'below' | 'above' | 'start' | 'end' | 'none'} [from] where it arrives from; start/end follow the text direction
 * @property {number} [distance] px, default 24
 * @property {number} [scale] starting scale, e.g. 0.96
 * @property {import('./tokens.js').DurationToken | number} [duration] default 'slow'
 * @property {import('./tokens.js').EasingToken | string} [easing] default 'emphasized-out'
 * @property {number} [delay] ms
 * @property {'instant' | 'fade'} [reduced] under reduced motion: appear at once (default), or fade without moving
 */
/**
 * @typedef {object} ViewOptions
 * @property {boolean} [once] default true; false hides again on leaving and replays on return
 * @property {number} [threshold] default 0.15
 * @property {string} [rootMargin] default '0px 0px -8% 0px'
 */
/** @typedef {EntranceOptions & ViewOptions} RevealOptions */

/** @type {Record<string, [number, number]>} */
const FROM = { below: [0, 1], above: [0, -1], start: [-1, 0], end: [1, 0], none: [0, 0] };

/**
 * One element's entrance: hide() parks it at the start frame, play() animates to its own resting
 * style, reset() drops every trace. Visible until hide() runs, so no-JS, print and prerender stay readable.
 * @param {HTMLElement} el
 * @param {EntranceOptions} o
 * @param {boolean} reduced
 */
export function entrance(el, o, reduced) {
  const restore = preserveStyle(el, ['opacity', 'translate', 'scale']);
  const [dx, dy] = FROM[o.from ?? 'below'] ?? FROM.below;
  const flip = dx !== 0 && getComputedStyle(el).direction === 'rtl' ? -1 : 1;
  const d = o.distance ?? 24;
  /** @type {Record<string, string>} */
  const start = reduced
    ? { opacity: '0' }
    : { opacity: '0', translate: `${dx * d * flip}px ${dy * d}px`, scale: String(o.scale ?? 1) };
  /** @type {Animation | null} */
  let anim = null;
  return {
    hide() {
      anim?.cancel();
      ensurePrintRule();
      el.setAttribute('data-mk-hidden', '');
      for (const [p, v] of Object.entries(start)) el.style.setProperty(p, v);
    },
    /** @param {number} [extraDelay] */
    play(extraDelay = 0) {
      restore();
      el.removeAttribute('data-mk-hidden');
      if (typeof el.animate !== 'function') return;
      /** @type {KeyframeAnimationOptions} */
      const timing = {
        duration: duration(o.duration, 'slow'),
        easing: easing(o.easing, 'emphasized-out'),
        delay: (o.delay ?? 0) + extraDelay,
        fill: 'backwards',
      };
      try {
        anim = el.animate([{ ...start, offset: 0 }], timing);
      } catch {
        anim = el.animate([start, reduced ? { opacity: '1' } : { opacity: '1', translate: '0px 0px', scale: '1' }], timing);
      }
    },
    reset() {
      anim?.cancel();
      anim = null;
      restore();
      el.removeAttribute('data-mk-hidden');
    },
  };
}

/**
 * Plays items' entrances when target enters the viewport; shared by reveal, stagger and split-text.
 * @param {Element} target
 * @param {() => HTMLElement[]} items
 * @param {RevealOptions} o
 * @param {(index: number, count: number) => number} delayFor ms
 * @param {() => void} [onEnter]
 * @returns {() => void}
 */
export function enterOnView(target, items, o, delayFor, onEnter) {
  const once = o.once !== false;
  let shown = false;
  return adaptive(({ reduced }) => {
    if ((reduced && o.reduced !== 'fade') || typeof IntersectionObserver !== 'function' || (once && shown)) return noop;
    const list = items();
    const entrances = list.map((el) => entrance(el, o, reduced));
    for (const e of entrances) e.hide();
    let stop = noop;
    stop = observe(
      target,
      (visible) => {
        if (visible && !shown) {
          shown = true;
          entrances.forEach((e, i) => e.play(delayFor(i, list.length)));
          onEnter?.();
          if (once) stop();
        } else if (!visible && shown && !once) {
          shown = false;
          for (const e of entrances) e.hide();
        }
      },
      { threshold: o.threshold ?? 0.15, rootMargin: o.rootMargin ?? '0px 0px -8% 0px' },
    );
    return () => {
      stop();
      for (const e of entrances) e.reset();
      if (!once) shown = false;
    };
  });
}

/**
 * Animates an element in when it scrolls into view.
 * @param {HTMLElement} el
 * @param {RevealOptions} [options]
 * @returns {() => void}
 */
export function reveal(el, options = {}) {
  return enterOnView(el, () => [el], options, () => 0);
}
