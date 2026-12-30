import { duration, easing } from './tokens.js';
import { toEasingFunction } from './ease.js';
import { controller, isBrowser, noop, observe, onMotionChange, once, prefersReducedMotion, visuallyHide } from './env.js';

/**
 * @typedef {object} CounterOptions
 * @property {number} [to] the final value; read from the element's text when absent (digits, '.' and '-' only)
 * @property {number} [from] default 0
 * @property {string | string[]} [locale]
 * @property {Intl.NumberFormatOptions} [format] e.g. { style: 'currency', currency: 'EUR', notation: 'compact' }
 * @property {import('./tokens.js').DurationToken | number} [duration] default 'deliberate'
 * @property {import('./tokens.js').EasingToken | string} [easing] default 'emphasized-out'
 * @property {boolean} [startOnView] default true: counts when scrolled into view, and a number already on screen at the start keeps its value; false counts at once
 */

/** @param {Element} el */
function onScreen(el) {
  const r = el.getBoundingClientRect();
  return r.width > 0 && r.bottom > 0 && r.top < innerHeight && r.right > 0 && r.left < innerWidth;
}

/** @param {CounterOptions} o @param {number} to */
function formatter(o, to) {
  const f = { ...(o.format ?? {}) };
  if (f.maximumFractionDigits === undefined && f.notation !== 'compact') {
    const decimals = (String(to).split('.')[1] ?? '').length;
    f.minimumFractionDigits ??= decimals;
    f.maximumFractionDigits = Math.max(decimals, f.minimumFractionDigits);
  }
  return new Intl.NumberFormat(o.locale, f);
}

/**
 * Counts a number up (or down) when it scrolls into view. The box is sized to the widest value, so
 * nothing reflows; screen readers get the final value only, through a polite live region.
 * @param {HTMLElement} el
 * @param {CounterOptions} [options]
 */
export function counter(el, options = {}) {
  const { from = 0, startOnView = true } = options;
  const o = { ...options, from, startOnView };
  let target = o.to ?? (Number((el.textContent ?? '').replace(/[^\d.-]/g, '')) || 0);
  let fmt = formatter(o, target);
  const text = (el.textContent ?? '').trim();
  const shownAlready = startOnView && text !== '' && text !== fmt.format(from) && onScreen(el);
  let current = o.from;
  let raf = 0;
  let reduced = prefersReducedMotion();
  const original = [...el.childNodes];

  const box = document.createElement('span');
  const ghost = document.createElement('span');
  const shown = document.createElement('span');
  const live = document.createElement('span');
  box.setAttribute('aria-hidden', 'true');
  box.style.setProperty('display', 'inline-grid');
  for (const s of [ghost, shown]) {
    s.style.setProperty('grid-area', '1 / 1');
    s.style.setProperty('font-variant-numeric', 'tabular-nums');
    s.style.setProperty('justify-self', 'end');
  }
  ghost.style.setProperty('visibility', 'hidden');
  live.setAttribute('aria-live', 'polite');
  visuallyHide(live);
  box.append(ghost, shown);
  el.replaceChildren(box, live);

  /** @param {number} a @param {number} b */
  const widest = (a, b) => [fmt.format(a), fmt.format(b)].sort((x, y) => y.length - x.length)[0];
  /** @param {number} v */
  const render = (v) => {
    shown.textContent = fmt.format(v);
  };
  const settle = () => {
    raf = 0;
    current = target;
    render(target);
    live.textContent = fmt.format(target);
  };
  /** @param {number} to */
  const run = (to) => {
    if (raf) cancelAnimationFrame(raf);
    const from = current;
    target = to;
    ghost.textContent = widest(from, to);
    if (reduced || !isBrowser || from === to) return settle();
    const ms = duration(o.duration, 'deliberate');
    const ease = toEasingFunction(easing(o.easing, 'emphasized-out'));
    let t0 = 0;
    /** @param {number} now */
    const frame = (now) => {
      t0 ||= now;
      const p = ms ? Math.min(1, (now - t0) / ms) : 1;
      current = from + (to - from) * ease(p);
      render(current);
      if (p < 1) raf = requestAnimationFrame(frame);
      else settle();
    };
    raf = requestAnimationFrame(frame);
  };

  live.textContent = fmt.format(target);
  ghost.textContent = widest(o.from, target);
  let stopView = noop;
  let started = false;
  const start = () => {
    if (started) return;
    started = true;
    stopView();
    run(target);
  };
  if (reduced || shownAlready) {
    current = target;
    render(target);
    started = true;
  } else {
    render(o.from);
    if (o.startOnView) stopView = observe(el, (visible) => visible && start(), { threshold: 0.4 });
    else start();
  }
  const stopWatching = onMotionChange((ctx) => {
    reduced = ctx.reduced;
    if (reduced && (raf || !started)) {
      if (raf) cancelAnimationFrame(raf);
      started = true;
      stopView();
      settle();
    }
  });

  const cleanup = once(() => {
    if (raf) cancelAnimationFrame(raf);
    stopView();
    stopWatching();
    el.replaceChildren(...original);
  });
  return controller(cleanup, {
    /** Counts from the shown value to a new one; the live region announces it once it lands. @param {number} value */
    set(value) {
      started = true;
      stopView();
      fmt = formatter(o, value);
      run(value);
    },
    get value() {
      return target;
    },
  });
}
