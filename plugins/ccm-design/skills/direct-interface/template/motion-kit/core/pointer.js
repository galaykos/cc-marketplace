import { isBrowser } from './env.js';

/**
 * @typedef {object} PointerEffect
 * @property {(pointer: { x: number, y: number }) => void} read every effect reads (layout) before any writes
 * @property {(now: number) => boolean} write returns true while it still needs frames
 */

/** @type {Set<PointerEffect>} */
const effects = new Set();
const AWAY = -1e5;
const pointer = { x: AWAY, y: AWAY };
let raf = 0;

/** @param {number} now */
function frame(now) {
  raf = 0;
  const list = [...effects];
  for (const e of list) e.read(pointer);
  let again = false;
  for (const e of list) if (e.write(now)) again = true;
  if (again) wake();
}

export function wake() {
  if (!raf && effects.size && isBrowser) raf = requestAnimationFrame(frame);
}

/** @param {PointerEvent} e */
function onMove(e) {
  if (e.pointerType === 'touch') return;
  pointer.x = e.clientX;
  pointer.y = e.clientY;
  wake();
}

/** @param {PointerEvent} e */
function onOut(e) {
  if (e.relatedTarget) return;
  pointer.x = AWAY;
  pointer.y = AWAY;
  wake();
}

const passive = { passive: true };

function bind() {
  addEventListener('pointermove', onMove, passive);
  addEventListener('scroll', wake, passive);
  document.addEventListener('pointerout', onOut, passive);
}

function unbind() {
  removeEventListener('pointermove', onMove);
  removeEventListener('scroll', wake);
  document.removeEventListener('pointerout', onOut);
  if (raf) cancelAnimationFrame(raf);
  raf = 0;
}

/**
 * Joins the page's one pointer loop: one passive listener and one frame loop serve every effect,
 * and the loop sleeps once every effect has settled.
 * @param {PointerEffect} effect
 * @returns {() => void}
 */
export function addPointerEffect(effect) {
  if (!isBrowser) return () => {};
  if (!effects.size) bind();
  effects.add(effect);
  wake();
  return () => {
    effects.delete(effect);
    if (!effects.size) unbind();
  };
}
