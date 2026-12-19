import { adaptive, isBrowser, noop } from './env.js';

/**
 * @typedef {object} ScrollProgressOptions
 * @property {Keyframe[]} [keyframes] default: a bar filling along its width (scale 0 1 → 1 1)
 * @property {'scroll' | 'view'} [timeline] 'scroll' (default) follows a scroller from top to bottom; 'view' follows the element crossing the viewport
 * @property {Element | null} [source] the scroller for 'scroll'; default the page
 * @property {'block' | 'inline'} [axis] default 'block'
 * @property {[string, string]} [range] a 'view' range, e.g. ['entry 0%', 'exit 100%']; the fallback reads only the full crossing
 * @property {(progress: number) => void} [onProgress] 0..1 on every scroll frame
 * @property {'final' | 'keep'} [reduced] 'final' (default) drops the effect under reduced motion; 'keep' keeps an indicator the user's own scroll drives, such as a reading bar
 */

/** @param {HTMLElement} el @param {ScrollProgressOptions} o */
function nativeTimeline(el, o) {
  const g = /** @type {any} */ (globalThis);
  if (o.timeline === 'view') {
    return typeof g.ViewTimeline === 'function' ? new g.ViewTimeline({ subject: el, axis: o.axis ?? 'block' }) : null;
  }
  return typeof g.ScrollTimeline === 'function'
    ? new g.ScrollTimeline({ source: o.source ?? document.documentElement, axis: o.axis ?? 'block' })
    : null;
}

/**
 * Ties an animation to scroll: native scroll-driven animation where the browser has it, a passive
 * scroll listener writing the animation's time on the next frame where it does not. It only reads
 * scroll; it never moves it.
 * @param {HTMLElement} el
 * @param {ScrollProgressOptions} [options]
 * @returns {() => void}
 */
export function scrollProgress(el, options = {}) {
  const o = { timeline: /** @type {const} */ ('scroll'), ...options };
  const keyframes = o.keyframes ?? [{ scale: '0 1' }, { scale: '1 1' }];
  const inline = o.axis === 'inline';
  const progress = () => {
    if (o.timeline === 'view') {
      const r = el.getBoundingClientRect();
      const size = inline ? innerWidth : innerHeight;
      const start = inline ? r.left : r.top;
      const extent = inline ? r.width : r.height;
      return Math.min(1, Math.max(0, (size - start) / (size + extent)));
    }
    const s = o.source ?? document.scrollingElement ?? document.documentElement;
    const max = inline ? s.scrollWidth - s.clientWidth : s.scrollHeight - s.clientHeight;
    const pos = Math.abs(inline ? s.scrollLeft : s.scrollTop);
    return max > 0 ? Math.min(1, pos / max) : 0;
  };
  return adaptive(({ reduced }) => {
    if (!isBrowser || (reduced && o.reduced !== 'keep') || typeof el.animate !== 'function') return noop;
    const timeline = nativeTimeline(el, o);
    /** @type {Animation} */
    let anim;
    if (timeline) {
      /** @type {any} */
      const timing = { timeline, fill: 'both', easing: 'linear' };
      if (o.timeline === 'view' && o.range) [timing.rangeStart, timing.rangeEnd] = o.range;
      anim = el.animate(keyframes, timing);
    } else {
      anim = el.animate(keyframes, { duration: 1000, fill: 'both', easing: 'linear' });
      anim.pause();
    }
    let raf = 0;
    const frame = () => {
      raf = 0;
      const p = progress();
      if (!timeline) anim.currentTime = p * 1000;
      o.onProgress?.(p);
    };
    const schedule = () => {
      if (!raf) raf = requestAnimationFrame(frame);
    };
    const listens = !timeline || Boolean(o.onProgress);
    const target = o.source && o.timeline !== 'view' ? o.source : window;
    if (listens) {
      target.addEventListener('scroll', schedule, { passive: true });
      addEventListener('resize', schedule, { passive: true });
      frame();
    }
    return () => {
      if (raf) cancelAnimationFrame(raf);
      if (listens) {
        target.removeEventListener('scroll', schedule);
        removeEventListener('resize', schedule);
      }
      anim.cancel();
    };
  });
}
