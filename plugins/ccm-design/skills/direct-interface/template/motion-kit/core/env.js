/** @typedef {() => void} Cleanup */
/** @typedef {{ reduced: boolean, finePointer: boolean }} MotionContext */
/** @typedef {'reduce' | 'no-preference' | null} MotionPreference */

export const isBrowser = typeof window !== 'undefined' && typeof document !== 'undefined';

const REDUCE = '(prefers-reduced-motion: reduce)';
const FINE = '(hover: hover) and (pointer: fine)';

export const noop = () => {};

/** @param {Cleanup} fn @returns {Cleanup} */
export function once(fn) {
  let done = false;
  return () => {
    if (done) return;
    done = true;
    fn();
  };
}

/**
 * Attaches methods and getters to a cleanup function, so a primitive still returns one callable.
 * @template {object} M
 * @param {Cleanup} cleanup
 * @param {M} methods
 * @returns {Cleanup & M}
 */
export function controller(cleanup, methods) {
  return /** @type {Cleanup & M} */ (Object.defineProperties(cleanup, Object.getOwnPropertyDescriptors(methods)));
}

/** @param {string} q */
function media(q) {
  return isBrowser && typeof matchMedia === 'function' ? matchMedia(q) : null;
}

/** @param {string} q @param {() => void} cb @returns {Cleanup} */
function watch(q, cb) {
  const mq = media(q);
  if (!mq) return noop;
  if (typeof mq.addEventListener === 'function') {
    mq.addEventListener('change', cb);
    return () => mq.removeEventListener('change', cb);
  }
  mq.addListener(cb);
  return () => mq.removeListener(cb);
}

/** @type {MotionPreference} */
let override = null;
/** @type {Set<() => void>} */
const overrideListeners = new Set();

/**
 * Overrides the OS reduced-motion setting for every kit primitive on the page, live (a site motion
 * toggle); null hands control back to the OS. Mirrored to <html data-motion="reduce|full"> for CSS.
 * @param {MotionPreference} preference
 */
export function setMotionPreference(preference) {
  override = preference;
  if (isBrowser) {
    const root = document.documentElement;
    if (preference) root.dataset.motion = preference === 'reduce' ? 'reduce' : 'full';
    else delete root.dataset.motion;
  }
  for (const fn of [...overrideListeners]) fn();
}

/** @returns {MotionPreference} */
export function getMotionPreference() {
  return override;
}

export function prefersReducedMotion() {
  if (override) return override === 'reduce';
  return media(REDUCE)?.matches ?? false;
}

export function hasFinePointer() {
  return media(FINE)?.matches ?? false;
}

/**
 * Calls fn now and on every change of reduced motion, the site override or the pointer type.
 * @param {(ctx: MotionContext) => void} fn
 * @returns {Cleanup}
 */
export function onMotionChange(fn) {
  const run = () => fn({ reduced: prefersReducedMotion(), finePointer: hasFinePointer() });
  const stopReduce = watch(REDUCE, run);
  const stopPointer = watch(FINE, run);
  overrideListeners.add(run);
  run();
  return () => {
    stopReduce();
    stopPointer();
    overrideListeners.delete(run);
  };
}

/**
 * Runs setup for the current motion context and, after its own teardown, again whenever reduced
 * motion (and, with usesPointer, the pointer type) flips. The returned cleanup ends the last run.
 * @param {(ctx: MotionContext) => (Cleanup | void)} setup
 * @param {boolean} [usesPointer]
 * @returns {Cleanup}
 */
export function adaptive(setup, usesPointer = false) {
  /** @type {Cleanup} */
  let teardown = noop;
  let key = '';
  let live = true;
  const stop = onMotionChange((ctx) => {
    const next = usesPointer ? `${ctx.reduced}|${ctx.finePointer}` : String(ctx.reduced);
    if (!live || next === key) return;
    key = next;
    teardown();
    teardown = setup(ctx) || noop;
  });
  return once(() => {
    live = false;
    stop();
    teardown();
  });
}

/**
 * @param {Element} el
 * @param {(visible: boolean) => void} cb
 * @param {IntersectionObserverInit} [options]
 * @returns {Cleanup}
 */
export function observe(el, cb, options) {
  if (typeof IntersectionObserver !== 'function') {
    cb(true);
    return noop;
  }
  const io = new IntersectionObserver((entries) => {
    for (const entry of entries) cb(entry.isIntersecting);
  }, options);
  io.observe(el);
  return () => io.disconnect();
}

/** @param {(hidden: boolean) => void} cb @returns {Cleanup} */
export function onPageHidden(cb) {
  if (!isBrowser) return noop;
  const handler = () => cb(document.visibilityState === 'hidden');
  document.addEventListener('visibilitychange', handler);
  return () => document.removeEventListener('visibilitychange', handler);
}

/**
 * Records the inline value of each property and returns a function that puts them back.
 * @param {ElementCSSInlineStyle} el
 * @param {string[]} props
 * @returns {Cleanup}
 */
export function preserveStyle(el, props) {
  const saved = props.map((p) => [p, el.style.getPropertyValue(p), el.style.getPropertyPriority(p)]);
  return () => {
    for (const [p, v, priority] of saved) {
      if (v) el.style.setProperty(p, v, priority);
      else el.style.removeProperty(p);
    }
  };
}

/**
 * @param {Element} el
 * @param {string[]} names
 * @returns {Cleanup}
 */
export function preserveAttributes(el, names) {
  const saved = names.map((n) => /** @type {const} */ ([n, el.getAttribute(n)]));
  return () => {
    for (const [n, v] of saved) {
      if (v === null) el.removeAttribute(n);
      else el.setAttribute(n, v);
    }
  };
}

/**
 * True while the element, or a control inside it, holds keyboard focus.
 * @param {HTMLElement} el
 */
export function hasKeyboardFocus(el) {
  try {
    return el.matches(':focus-visible') || el.querySelector(':focus-visible') !== null;
  } catch {
    // :focus-visible unsupported: treat every focus as keyboard focus
    return el.contains(document.activeElement);
  }
}

/**
 * Marks keyboard focus, on the element or a control inside it, with the same attribute hover sets,
 * so one CSS rule styles both.
 * @param {HTMLElement} el
 * @param {string} attr
 * @returns {() => void}
 */
export function focusParity(el, attr) {
  const on = () => {
    if (hasKeyboardFocus(el)) el.setAttribute(attr, 'active');
  };
  /** @param {FocusEvent} e */
  const off = (e) => {
    if (!el.contains(/** @type {Node | null} */ (e.relatedTarget))) el.removeAttribute(attr);
  };
  el.addEventListener('focusin', on);
  el.addEventListener('focusout', off);
  return () => {
    el.removeEventListener('focusin', on);
    el.removeEventListener('focusout', off);
    el.removeAttribute(attr);
  };
}

const VISUALLY_HIDDEN = {
  position: 'absolute',
  width: '1px',
  height: '1px',
  margin: '-1px',
  padding: '0',
  overflow: 'hidden',
  'clip-path': 'inset(50%)',
  'white-space': 'nowrap',
  border: '0',
};

/** Hides an element visually and keeps it for assistive tech; inline, so no stylesheet or CSP nonce is needed. @param {ElementCSSInlineStyle} el */
export function visuallyHide(el) {
  for (const [p, v] of Object.entries(VISUALLY_HIDDEN)) el.style.setProperty(p, v);
}

const PRINT_SHEET = '@media print{[data-mk-hidden]{opacity:1!important;translate:none!important;scale:none!important}}';
let printRule = false;

/** Content an entrance hid still prints. A constructed sheet, so a strict style-src CSP allows it. */
export function ensurePrintRule() {
  if (printRule || !isBrowser) return;
  printRule = true;
  try {
    if (typeof CSSStyleSheet === 'function' && 'adoptedStyleSheets' in document) {
      const sheet = new CSSStyleSheet();
      sheet.replaceSync(PRINT_SHEET);
      document.adoptedStyleSheets = [...document.adoptedStyleSheets, sheet];
      return;
    }
  } catch {
    // constructed sheets unsupported: fall through to a <style> element
  }
  const style = document.createElement('style');
  style.setAttribute('data-motion-kit', '');
  style.textContent = PRINT_SHEET;
  document.head?.append(style);
}
