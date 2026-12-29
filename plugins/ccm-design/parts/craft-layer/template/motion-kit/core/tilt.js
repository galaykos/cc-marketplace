import { createSpring } from './spring.js';
import { addPointerEffect } from './pointer.js';
import { adaptive, focusParity, hasKeyboardFocus, noop, preserveStyle } from './env.js';

/**
 * @typedef {object} TiltOptions
 * @property {number} [max] degrees at the edge, default 8 (keep it at 10 or under)
 * @property {number} [perspective] px, set on the parent element, default 900
 * @property {number} [scale] hover scale, default 1.02
 * @property {boolean} [glare] a soft light that follows the pointer, default false
 * @property {number} [glareOpacity] default 0.22
 * @property {import('./spring.js').SpringInput} [spring] default 'gentle'
 */

/**
 * Tilts an element toward the pointer in 3D, with an optional glare. Writes the rotate and scale
 * properties (not transform) and perspective on the parent. Off on touch and under reduced motion.
 * @param {HTMLElement} el
 * @param {TiltOptions} [options]
 * @returns {() => void}
 */
export function tilt(el, options = {}) {
  const { max = 8, perspective = 900, scale = 1.02, glare = false, glareOpacity = 0.22, spring = 'gentle' } = options;
  const stopFocus = focusParity(el, 'data-tilt');
  const stop = adaptive(({ reduced, finePointer }) => {
    if (reduced || !finePointer) return noop;
    const parent = el.parentElement;
    const restore = preserveStyle(el, ['rotate', 'scale', 'position', 'transform-style']);
    const restoreParent = parent ? preserveStyle(parent, ['perspective']) : noop;
    if (parent && getComputedStyle(parent).perspective === 'none') parent.style.setProperty('perspective', `${perspective}px`);
    el.style.setProperty('transform-style', 'preserve-3d');
    /** @type {HTMLSpanElement | null} */
    let light = null;
    if (glare) {
      if (getComputedStyle(el).position === 'static') el.style.setProperty('position', 'relative');
      light = document.createElement('span');
      light.setAttribute('aria-hidden', 'true');
      light.setAttribute('data-tilt-glare', '');
      for (const [p, v] of Object.entries({
        position: 'absolute',
        inset: '0',
        'border-radius': 'inherit',
        'pointer-events': 'none',
        opacity: '0',
        background: `radial-gradient(circle at var(--mk-glare-x, 50%) var(--mk-glare-y, 50%), rgb(255 255 255 / ${glareOpacity}), transparent 60%)`,
      })) light.style.setProperty(p, v);
      el.append(light);
    }
    const rx = createSpring(spring, { precision: 0.01 });
    const ry = createSpring(spring, { precision: 0.01 });
    const lift = createSpring(spring, { precision: 0.001 });
    let gx = 50;
    let gy = 50;
    let hover = false;
    const stopEffect = addPointerEffect({
      read(p) {
        const r = el.getBoundingClientRect();
        const nx = (p.x - r.left) / r.width;
        const ny = (p.y - r.top) / r.height;
        const inside = nx >= 0 && nx <= 1 && ny >= 0 && ny <= 1;
        if (inside !== hover) {
          hover = inside;
          if (inside) el.setAttribute('data-tilt', 'active');
          else if (!hasKeyboardFocus(el)) el.removeAttribute('data-tilt');
        }
        const now = performance.now();
        rx.retarget(inside ? (0.5 - ny) * 2 * max : 0, now);
        ry.retarget(inside ? (nx - 0.5) * 2 * max : 0, now);
        lift.retarget(inside ? 1 : 0, now);
        if (inside) {
          gx = nx * 100;
          gy = ny * 100;
        }
      },
      write(now) {
        const a = rx.sample(now);
        const b = ry.sample(now);
        const l = lift.sample(now);
        const angle = Math.hypot(a.value, b.value);
        el.style.setProperty('rotate', angle < 0.01 ? 'none' : `${a.value.toFixed(3)} ${b.value.toFixed(3)} 0 ${angle.toFixed(3)}deg`);
        el.style.setProperty('scale', String(1 + (scale - 1) * l.value));
        if (light) {
          light.style.setProperty('opacity', l.value.toFixed(3));
          light.style.setProperty('--mk-glare-x', `${gx.toFixed(1)}%`);
          light.style.setProperty('--mk-glare-y', `${gy.toFixed(1)}%`);
        }
        return !(a.done && b.done && l.done);
      },
    });
    return () => {
      stopEffect();
      light?.remove();
      restore();
      restoreParent();
      if (hover) el.removeAttribute('data-tilt');
    };
  }, true);
  return () => {
    stop();
    stopFocus();
  };
}
