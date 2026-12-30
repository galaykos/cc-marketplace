import { springConfig } from './tokens.js';
import { controller, isBrowser, onMotionChange, once } from './env.js';

/**
 * @typedef {object} SpringRange
 * @property {number} [from]
 * @property {number} [to]
 * @property {number} [velocity] units per second at the start
 * @property {number} [precision] settled once within this distance of the target, and slower than ten times it per second
 */
/** @typedef {{ value: number, velocity: number, done: boolean }} SpringState */
/** @typedef {import('./tokens.js').SpringToken | Partial<import('./tokens.js').SpringConfig>} SpringInput */

/**
 * The closed-form motion of a damped spring: under-damped (overshoots, then rings out), critically
 * damped (the fastest approach with no overshoot) or over-damped.
 * @param {import('./tokens.js').SpringConfig & SpringRange} c
 * @returns {(t: number) => SpringState} t in seconds since release
 */
export function solveSpring(c) {
  const { stiffness: k, damping: d, mass: m = 1, from = 0, to = 1, velocity: v0 = 0, precision = 0.01 } = c;
  const w0 = Math.sqrt(k / m);
  const zeta = d / (2 * Math.sqrt(k * m));
  const x0 = from - to;
  /** @type {(t: number) => [number, number]} */
  let motion;
  if (Math.abs(zeta - 1) < 1e-6) {
    const b = v0 + w0 * x0;
    motion = (t) => {
      const e = Math.exp(-w0 * t);
      return [e * (x0 + b * t), e * (b - w0 * (x0 + b * t))];
    };
  } else if (zeta < 1) {
    const wd = w0 * Math.sqrt(1 - zeta * zeta);
    const b = (v0 + zeta * w0 * x0) / wd;
    motion = (t) => {
      const e = Math.exp(-zeta * w0 * t);
      const cos = Math.cos(wd * t);
      const sin = Math.sin(wd * t);
      const x = e * (x0 * cos + b * sin);
      return [x, -zeta * w0 * x + e * wd * (b * cos - x0 * sin)];
    };
  } else {
    const s = w0 * Math.sqrt(zeta * zeta - 1);
    const r1 = -zeta * w0 + s;
    const r2 = -zeta * w0 - s;
    const c2 = (v0 - r1 * x0) / (r2 - r1);
    const c1 = x0 - c2;
    motion = (t) => {
      const e1 = Math.exp(r1 * t);
      const e2 = Math.exp(r2 * t);
      return [c1 * e1 + c2 * e2, c1 * r1 * e1 + c2 * r2 * e2];
    };
  }
  return (t) => {
    if (t <= 0) return { value: from, velocity: v0, done: x0 === 0 && v0 === 0 };
    const [x, v] = motion(t);
    const done = Math.abs(x) <= precision && Math.abs(v) <= precision * 10;
    return done ? { value: to, velocity: 0, done } : { value: to + x, velocity: v, done };
  };
}

/**
 * Milliseconds until the spring settles from 0 to 1 at rest.
 * @param {SpringInput} spring
 */
export function settleTime(spring) {
  const solve = solveSpring({ ...springConfig(spring), from: 0, to: 1, precision: 0.001 });
  for (let t = 0; t < 20; t += 1 / 240) if (solve(t).done) return Math.round(t * 1000);
  return 20000;
}

/**
 * The spring as a CSS linear() easing plus the duration it needs, for transitions and WAAPI.
 * @param {SpringInput} spring
 * @returns {{ easing: string, duration: number }}
 */
export function springEasing(spring) {
  const duration = Math.max(1, settleTime(spring));
  const solve = solveSpring({ ...springConfig(spring), from: 0, to: 1, precision: 0.001 });
  const points = Math.min(80, Math.max(16, Math.round(duration / 16)));
  const ys = [];
  for (let i = 0; i <= points; i++) ys.push(Number(solve(((duration / 1000) * i) / points).value.toFixed(4)));
  ys[points] = 1;
  return { easing: `linear(${ys.join(', ')})`, duration };
}

/**
 * A spring that can be retargeted mid-flight and keeps its velocity across the change.
 * @param {SpringInput} [spring]
 * @param {{ from?: number, precision?: number }} [options]
 */
export function createSpring(spring, { from = 0, precision = 0.01 } = {}) {
  const config = springConfig(spring);
  /** @type {((t: number) => SpringState) | null} */
  let solve = null;
  let t0 = 0;
  let target = from;
  /** @type {SpringState} */
  let state = { value: from, velocity: 0, done: true };
  return {
    get target() {
      return target;
    },
    get value() {
      return state.value;
    },
    /** @param {number} now ms, as requestAnimationFrame and performance.now() give it */
    sample(now) {
      if (solve) {
        state = solve((now - t0) / 1000);
        if (state.done) solve = null;
      }
      return state;
    },
    /** @param {number} to @param {number} now */
    retarget(to, now) {
      if (to === target) return;
      const current = this.sample(now);
      target = to;
      t0 = now;
      solve = solveSpring({ ...config, from: current.value, to, velocity: current.velocity, precision });
      state = { ...current, done: false };
    },
    /** @param {number} value */
    jump(value) {
      target = value;
      solve = null;
      state = { value, velocity: 0, done: true };
    },
  };
}

/**
 * Drives any number with a spring: onUpdate gets every frame's value. set() retargets with the
 * current velocity kept; under reduced motion it jumps straight to the target.
 * @param {(value: number, state: SpringState) => void} onUpdate
 * @param {{ from?: number, to?: number, spring?: SpringInput, precision?: number, onRest?: (value: number) => void }} [options]
 */
export function animateSpring(onUpdate, options = {}) {
  const { from = 0, to, spring, precision, onRest } = options;
  const s = createSpring(spring, { from, precision });
  let raf = 0;
  let reduced = false;
  /** @param {number} value */
  const land = (value) => {
    s.jump(value);
    onUpdate(value, { value, velocity: 0, done: true });
    onRest?.(value);
  };
  /** @param {number} now */
  const frame = (now) => {
    raf = 0;
    const st = s.sample(now);
    onUpdate(st.value, st);
    if (st.done) onRest?.(st.value);
    else raf = requestAnimationFrame(frame);
  };
  const stopWatching = onMotionChange((ctx) => {
    reduced = ctx.reduced;
    if (reduced && raf) {
      cancelAnimationFrame(raf);
      raf = 0;
      land(s.target);
    }
  });
  /** @param {number} next */
  const set = (next) => {
    if (reduced || !isBrowser) return land(next);
    s.retarget(next, performance.now());
    if (!raf) raf = requestAnimationFrame(frame);
  };
  if (to !== undefined) set(to);
  const cleanup = once(() => {
    if (raf) cancelAnimationFrame(raf);
    raf = 0;
    stopWatching();
  });
  return controller(cleanup, {
    set,
    /** @param {number} value */
    jump(value) {
      if (raf) cancelAnimationFrame(raf);
      raf = 0;
      land(value);
    },
    get value() {
      return s.value;
    },
  });
}
