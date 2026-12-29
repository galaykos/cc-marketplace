import { isBrowser, noop, prefersReducedMotion } from './env.js';

/**
 * @typedef {object} SharedElement
 * @property {string} name a view-transition-name, unique on the page while the transition runs
 * @property {Element | null} [from] the element in the current view
 * @property {() => Element | null} [to] finds its counterpart once the update has run
 */
/**
 * @typedef {object} TransitionOptions
 * @property {SharedElement[]} [shared] each gets its name just before the snapshot and loses it after
 * @property {string[]} [types] view-transition types, where the browser supports them
 */
/**
 * @typedef {object} TransitionHandle
 * @property {Promise<void>} updateCallbackDone rejects when the update throws
 * @property {Promise<void>} ready
 * @property {Promise<void>} finished
 * @property {() => void} skipTransition
 */

export function supportsViewTransitions() {
  return isBrowser && typeof document.startViewTransition === 'function';
}

/**
 * A valid view-transition-name from any parts, e.g. viewTransitionName('card', id).
 * @param {...(string | number)} parts
 */
export function viewTransitionName(...parts) {
  const name = parts.join('-').replace(/[^a-zA-Z0-9_-]+/g, '-');
  return /^(?:-?\d|--|none$|auto$)/.test(name) ? `mk-${name}` : name;
}

/**
 * Gives an element a view-transition-name and returns a function that takes it back.
 * @param {Element & ElementCSSInlineStyle} el
 * @param {string} name
 * @returns {() => void}
 */
export function nameElement(el, name) {
  const before = el.style.getPropertyValue('view-transition-name');
  el.style.setProperty('view-transition-name', name);
  return () => {
    if (before) el.style.setProperty('view-transition-name', before);
    else el.style.removeProperty('view-transition-name');
  };
}

/** @param {() => unknown} update @returns {TransitionHandle} */
function immediate(update) {
  /** @type {Promise<void>} */
  let done;
  try {
    done = Promise.resolve(update()).then(noop);
  } catch (error) {
    done = Promise.reject(error);
  }
  const settled = done.catch(noop);
  return { updateCallbackDone: done, ready: settled, finished: settled, skipTransition: noop };
}

/** @template T @returns {{ promise: Promise<T>, resolve: (v: T) => void, reject: (e: unknown) => void }} */
function deferred() {
  /** @type {(v: T) => void} */
  let resolve = noop;
  /** @type {(e: unknown) => void} */
  let reject = noop;
  const promise = new Promise((res, rej) => {
    resolve = res;
    reject = rej;
  });
  return { promise, resolve, reject };
}

/** @type {Promise<void> | null} */
let running = null;
/** @type {{ updates: (() => unknown)[], shared: SharedElement[], types: string[], handles: ReturnType<typeof deferred<TransitionHandle>>[] } | null} */
let waiting = null;

/** @param {(() => unknown)[]} updates @param {SharedElement[]} shared @param {string[]} types */
function begin(updates, shared, types) {
  /** @type {(() => void)[]} */
  const releases = [];
  // Last named, first restored: a second name on one element restores to the first, so FIFO leaves it behind.
  const releaseAll = () => {
    for (const r of releases.splice(0).reverse()) r();
  };
  for (const s of shared) if (s.from) releases.push(nameElement(/** @type {Element & ElementCSSInlineStyle} */ (s.from), s.name));
  const update = async () => {
    for (const u of updates) await u();
    releaseAll();
    for (const s of shared) {
      const to = s.to?.();
      if (to) releases.push(nameElement(/** @type {Element & ElementCSSInlineStyle} */ (to), s.name));
    }
  };
  const withTypes = types.length > 0 && typeof ViewTransition !== 'undefined' && 'types' in ViewTransition.prototype;
  const vt = withTypes
    ? document.startViewTransition(/** @type {any} */ ({ update, types }))
    : document.startViewTransition(update);
  vt.ready.catch(noop);
  vt.updateCallbackDone.catch(noop);
  const finished = vt.finished.catch(noop).then(releaseAll);
  running = finished.then(() => {
    running = null;
    const next = waiting;
    waiting = null;
    if (next) {
      const handle = begin(next.updates, next.shared, next.types);
      for (const d of next.handles) d.resolve(handle);
    }
  });
  return /** @type {TransitionHandle} */ ({
    updateCallbackDone: vt.updateCallbackDone,
    ready: vt.ready,
    finished,
    skipTransition: () => vt.skipTransition(),
  });
}

/**
 * Runs a DOM update inside a view transition. With no API, or under reduced motion, the update runs
 * at once with no animation. A call made while one runs is queued, and calls queued together share
 * one transition, so rapid updates never skip each other out of order.
 * @param {() => unknown} update
 * @param {TransitionOptions} [options]
 * @returns {TransitionHandle}
 */
export function startTransition(update, options = {}) {
  if (!supportsViewTransitions() || prefersReducedMotion()) return immediate(update);
  const shared = options.shared ?? [];
  const types = options.types ?? [];
  if (!running) return begin([update], shared, types);
  waiting ??= { updates: [], shared: [], types: [], handles: [] };
  waiting.updates.push(update);
  waiting.shared.push(...shared);
  waiting.types.push(...types.filter((t) => !waiting?.types.includes(t)));
  /** @type {ReturnType<typeof deferred<TransitionHandle>>} */
  const d = deferred();
  waiting.handles.push(d);
  const later = d.promise;
  return {
    updateCallbackDone: later.then((h) => h.updateCallbackDone),
    ready: later.then((h) => h.ready),
    finished: later.then((h) => h.finished),
    skipTransition: () => void later.then((h) => h.skipTransition()),
  };
}

/**
 * Navigates with a transition: a router function goes through startTransition; a URL names the
 * shared elements on this page and leaves, for a cross-document transition (both pages opt in with
 * `@view-transition { navigation: auto; }` and name their counterpart in CSS).
 * @param {string | (() => unknown)} to
 * @param {TransitionOptions} [options]
 * @returns {TransitionHandle | void}
 */
export function navigate(to, options = {}) {
  if (typeof to === 'function') return startTransition(to, options);
  if (!isBrowser) return;
  if (!prefersReducedMotion()) {
    for (const s of options.shared ?? []) if (s.from) nameElement(/** @type {Element & ElementCSSInlineStyle} */ (s.from), s.name);
  }
  location.assign(to);
}
