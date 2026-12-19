import { adaptive, controller, observe, onPageHidden, once, preserveStyle } from './env.js';

/**
 * @typedef {object} MarqueeOptions
 * @property {number} [speed] px per second, default 48
 * @property {'start' | 'end'} [direction] which way the row travels; default 'start' (leftward in LTR, rightward in RTL)
 * @property {boolean} [pauseOnHover] default true (mouse and pen only)
 * @property {HTMLButtonElement | null} [control] a visible pause button the marquee wires up (aria-pressed); WCAG 2.2.2 asks for one when it runs past five seconds
 */

/**
 * A seamless loop of the element's children: copies fill the row, hidden from assistive tech and
 * from Tab. Pauses on hover, on focus inside, offscreen, in a hidden tab and on its control. Under
 * reduced motion it stands still and scrolls sideways, so every item stays reachable.
 * @param {HTMLElement} el
 * @param {MarqueeOptions} [options]
 */
export function marquee(el, options = {}) {
  const { speed = 48, direction = 'start', pauseOnHover = true, control = null } = options;
  const original = [...el.childNodes];
  const state = { user: false, hover: false, focus: false, offscreen: false, hidden: false };
  /** @type {Animation | null} */
  let anim = null;
  const sync = () => {
    if (!anim) return;
    const paused = state.user || state.hover || state.focus || state.offscreen || state.hidden;
    if (paused && anim.playState === 'running') anim.pause();
    else if (!paused && anim.playState === 'paused') anim.play();
  };
  const toggle = () => {
    state.user = !state.user;
    control?.setAttribute('aria-pressed', String(state.user));
    sync();
  };
  const controlPressed = control?.getAttribute('aria-pressed') ?? null;
  control?.setAttribute('aria-pressed', 'false');
  control?.addEventListener('click', toggle);

  const stop = adaptive(({ reduced }) => {
    const restoreStyle = preserveStyle(el, ['overflow', 'overflow-x']);
    if (reduced) {
      el.style.setProperty('overflow-x', 'auto');
      const wasHidden = control?.hidden ?? false;
      if (control) control.hidden = true;
      return () => {
        restoreStyle();
        if (control) control.hidden = wasHidden;
      };
    }
    const gap = Number.parseFloat(getComputedStyle(el).columnGap) || 0;
    const rtl = getComputedStyle(el).direction === 'rtl';
    const track = document.createElement('div');
    const group = document.createElement('div');
    for (const node of [track, group]) {
      node.style.setProperty('display', 'flex');
      node.style.setProperty('gap', `${gap}px`);
      node.style.setProperty('flex-shrink', '0');
    }
    track.style.setProperty('width', 'max-content');
    group.append(...original);
    track.append(group);
    el.replaceChildren(track);
    el.style.setProperty('overflow', 'hidden');
    /** @type {HTMLElement[]} */
    const copies = [];
    let width = 0;
    const build = () => {
      const w = group.getBoundingClientRect().width;
      if (!w) return;
      const needed = Math.ceil(el.clientWidth / (w + gap)) + 1;
      while (copies.length < needed) {
        const copy = /** @type {HTMLElement} */ (group.cloneNode(true));
        copy.setAttribute('aria-hidden', 'true');
        copy.setAttribute('inert', '');
        for (const n of copy.querySelectorAll('[id]')) n.removeAttribute('id');
        copies.push(copy);
        track.append(copy);
      }
      while (copies.length > needed) copies.pop()?.remove();
      if (w === width && anim) return;
      width = w;
      const shift = w + gap;
      const ms = (shift / speed) * 1000;
      const prev = anim ? Number(anim.effect?.getTiming().duration) : 0;
      const progress = anim && prev && anim.currentTime !== null ? (Number(anim.currentTime) % prev) / prev : 0;
      anim?.cancel();
      const leftward = (direction === 'start') !== rtl;
      const frames = [{ translate: '0px 0px' }, { translate: `${-shift}px 0px` }];
      anim = track.animate(leftward ? frames : frames.reverse(), { duration: ms, iterations: Infinity, easing: 'linear' });
      anim.currentTime = progress * ms;
      sync();
    };
    /** @param {PointerEvent} e */
    const enter = (e) => {
      if (pauseOnHover && e.pointerType !== 'touch') state.hover = true;
      sync();
    };
    const leave = () => {
      state.hover = false;
      sync();
    };
    const focusIn = () => {
      state.focus = true;
      sync();
    };
    /** @param {FocusEvent} e */
    const focusOut = (e) => {
      if (!el.contains(/** @type {Node | null} */ (e.relatedTarget))) state.focus = false;
      sync();
    };
    el.addEventListener('pointerenter', enter);
    el.addEventListener('pointerleave', leave);
    el.addEventListener('focusin', focusIn);
    el.addEventListener('focusout', focusOut);
    const stopView = observe(el, (visible) => {
      state.offscreen = !visible;
      sync();
    });
    const stopHidden = onPageHidden((hidden) => {
      state.hidden = hidden;
      sync();
    });
    const ro = typeof ResizeObserver === 'function' ? new ResizeObserver(() => build()) : null;
    ro?.observe(el);
    ro?.observe(group);
    build();
    return () => {
      ro?.disconnect();
      stopView();
      stopHidden();
      el.removeEventListener('pointerenter', enter);
      el.removeEventListener('pointerleave', leave);
      el.removeEventListener('focusin', focusIn);
      el.removeEventListener('focusout', focusOut);
      anim?.cancel();
      anim = null;
      el.replaceChildren(...original);
      restoreStyle();
    };
  });

  const cleanup = once(() => {
    stop();
    control?.removeEventListener('click', toggle);
    if (controlPressed === null) control?.removeAttribute('aria-pressed');
    else control?.setAttribute('aria-pressed', controlPressed);
  });
  return controller(cleanup, {
    pause() {
      if (!state.user) toggle();
    },
    play() {
      if (state.user) toggle();
    },
    get paused() {
      return state.user;
    },
  });
}

