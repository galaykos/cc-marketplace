import { createSpring } from './spring.js';
import { addPointerEffect } from './pointer.js';
import { adaptive, focusParity, hasKeyboardFocus, noop, preserveStyle } from './env.js';

/**
 * @typedef {object} MagneticOptions
 * @property {number} [radius] px around the element where the pull starts, default 72
 * @property {number} [strength] fraction of the pointer's offset the element follows, default 0.3
 * @property {import('./spring.js').SpringInput} [spring] default 'snappy'
 * @property {string | HTMLElement} [label] an inner element that leads the pull for depth
 */

/**
 * Pulls an element toward a nearby pointer and springs it back. Writes only the CSS translate
 * property, so the element's own transform keeps working. Off on touch and under reduced motion;
 * data-magnetic="active" marks hover and keyboard focus alike, for one shared emphasis style.
 * @param {HTMLElement} el
 * @param {MagneticOptions} [options]
 * @returns {() => void}
 */
export function magnetic(el, options = {}) {
  const { radius = 72, strength = 0.3, spring = 'snappy', label } = options;
  const stopFocus = focusParity(el, 'data-magnetic');
  const stop = adaptive(({ reduced, finePointer }) => {
    if (reduced || !finePointer) return noop;
    const inner = typeof label === 'string' ? /** @type {HTMLElement | null} */ (el.querySelector(label)) : (label ?? null);
    const restore = preserveStyle(el, ['translate']);
    const restoreInner = inner ? preserveStyle(inner, ['translate']) : noop;
    const x = createSpring(spring, { precision: 0.05 });
    const y = createSpring(spring, { precision: 0.05 });
    let near = false;
    const stopEffect = addPointerEffect({
      read(p) {
        const r = el.getBoundingClientRect();
        const cx = r.left + r.width / 2 - x.value;
        const cy = r.top + r.height / 2 - y.value;
        const dx = p.x - cx;
        const dy = p.y - cy;
        const inside = Math.abs(dx) <= r.width / 2 + radius && Math.abs(dy) <= r.height / 2 + radius;
        if (inside !== near) {
          near = inside;
          if (inside) el.setAttribute('data-magnetic', 'active');
          else if (!hasKeyboardFocus(el)) el.removeAttribute('data-magnetic');
        }
        const now = performance.now();
        x.retarget(inside ? dx * strength : 0, now);
        y.retarget(inside ? dy * strength : 0, now);
      },
      write(now) {
        const a = x.sample(now);
        const b = y.sample(now);
        el.style.setProperty('translate', `${a.value.toFixed(2)}px ${b.value.toFixed(2)}px`);
        inner?.style.setProperty('translate', `${(a.value * 0.4).toFixed(2)}px ${(b.value * 0.4).toFixed(2)}px`);
        return !(a.done && b.done);
      },
    });
    return () => {
      stopEffect();
      restore();
      restoreInner();
      if (near) el.removeAttribute('data-magnetic');
    };
  }, true);
  return () => {
    stop();
    stopFocus();
  };
}
