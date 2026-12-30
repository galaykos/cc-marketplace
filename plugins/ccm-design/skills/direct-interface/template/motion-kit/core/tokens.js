import { isBrowser } from './env.js';

/** @typedef {'instant' | 'fast' | 'base' | 'slow' | 'deliberate'} DurationToken */
/** @typedef {'standard' | 'emphasized-in' | 'emphasized-out' | 'linear'} EasingToken */
/** @typedef {'gentle' | 'snappy' | 'bouncy'} SpringToken */
/** @typedef {{ stiffness: number, damping: number, mass: number }} SpringConfig */
/**
 * @typedef {object} MotionTokens
 * @property {Record<DurationToken, number>} durations milliseconds
 * @property {Record<EasingToken, string>} easings CSS easing functions
 * @property {Record<SpringToken, SpringConfig>} springs
 * @property {number} stagger milliseconds between staggered items
 */
/** @typedef {{ getPropertyValue(name: string): string }} StyleSource */

/** @type {Readonly<Record<DurationToken, number>>} */
export const durations = Object.freeze({ instant: 0, fast: 150, base: 240, slow: 400, deliberate: 640 });

/** @type {Readonly<Record<EasingToken, string>>} */
export const easings = Object.freeze({
  standard: 'cubic-bezier(0.2, 0, 0, 1)',
  'emphasized-in': 'cubic-bezier(0.3, 0, 0.8, 0.15)',
  'emphasized-out': 'cubic-bezier(0.05, 0.7, 0.1, 1)',
  linear: 'linear',
});

/** @type {Readonly<Record<SpringToken, Readonly<SpringConfig>>>} */
export const springs = Object.freeze({
  gentle: Object.freeze({ stiffness: 120, damping: 20, mass: 1 }),
  snappy: Object.freeze({ stiffness: 400, damping: 32, mass: 1 }),
  bouncy: Object.freeze({ stiffness: 260, damping: 11, mass: 1 }),
});

/** @type {number} */
export const staggerStep = 40;

// --duration-* and --ease-in/out are the names ccm-design's audit-interface skill emits.
/** @type {Record<EasingToken, string[]>} */
const EASING_VARS = {
  standard: ['--motion-ease-standard', '--ease-standard', '--ease-in-out'],
  'emphasized-in': ['--motion-ease-emphasized-in', '--ease-emphasized-in', '--ease-in'],
  'emphasized-out': ['--motion-ease-emphasized-out', '--ease-emphasized-out', '--ease-out'],
  linear: ['--motion-ease-linear', '--ease-linear'],
};

/**
 * A CSS time ("240ms", "0.24s", "240") in milliseconds, or null.
 * @param {string | null | undefined} value
 * @returns {number | null}
 */
export function parseTime(value) {
  const m = /^\s*(-?\d*\.?\d+)\s*(ms|s)?\s*$/i.exec(String(value ?? ''));
  if (!m) return null;
  const n = Number(m[1]);
  return m[2] && m[2].toLowerCase() === 's' ? n * 1000 : n;
}

/**
 * Reads the project's motion custom properties, falling back to the kit defaults per token.
 * @param {StyleSource} [style] defaults to the computed style of <html>
 * @returns {MotionTokens}
 */
export function readTokens(style) {
  const source = style ?? (isBrowser ? getComputedStyle(document.documentElement) : null);
  /** @param {string[]} names */
  const read = (names) => {
    for (const name of names) {
      const v = source ? String(source.getPropertyValue(name) ?? '').trim() : '';
      if (v) return v;
    }
    return '';
  };
  const d = /** @type {Record<DurationToken, number>} */ ({});
  for (const k of /** @type {DurationToken[]} */ (Object.keys(durations))) {
    const ms = parseTime(read([`--motion-duration-${k}`, `--duration-${k}`]));
    d[k] = ms !== null && ms >= 0 ? ms : durations[k];
  }
  const e = /** @type {Record<EasingToken, string>} */ ({});
  for (const k of /** @type {EasingToken[]} */ (Object.keys(easings))) e[k] = read(EASING_VARS[k]) || easings[k];
  const s = /** @type {Record<SpringToken, SpringConfig>} */ ({});
  for (const k of /** @type {SpringToken[]} */ (Object.keys(springs))) {
    const [stiffness, damping, mass] = read([`--motion-spring-${k}`]).split(/[\s,]+/).map(Number);
    s[k] = stiffness > 0 && damping >= 0 ? { stiffness, damping, mass: mass > 0 ? mass : 1 } : { ...springs[k] };
  }
  const step = parseTime(read(['--motion-stagger']));
  return { durations: d, easings: e, springs: s, stagger: step !== null && step >= 0 ? step : staggerStep };
}

/** @type {MotionTokens | null} */
let cache = null;

/** The project's tokens, read once per page; call refreshTokens() after a theme swap. */
export function tokens() {
  return (cache ??= readTokens());
}

export function refreshTokens() {
  cache = null;
}

/**
 * @param {DurationToken | number | string | undefined} value a token name, milliseconds, or a CSS time
 * @param {DurationToken} [fallback]
 */
export function duration(value, fallback = 'base') {
  if (typeof value === 'number') return Math.max(0, value);
  const t = tokens().durations;
  if (value && value in t) return t[/** @type {DurationToken} */ (value)];
  return parseTime(value) ?? t[fallback];
}

/** Seconds, for libraries that count in them (Motion, GSAP). @param {DurationToken | number} value */
export function seconds(value) {
  return duration(value) / 1000;
}

/**
 * @param {EasingToken | string | undefined} value a token name or any CSS easing
 * @param {EasingToken} [fallback]
 */
export function easing(value, fallback = 'standard') {
  const t = tokens().easings;
  if (!value) return t[fallback];
  return value in t ? t[/** @type {EasingToken} */ (value)] : value;
}

/**
 * The four control points of a cubic-bezier token, for libraries that take an array (Motion).
 * @param {EasingToken | string} value
 * @returns {[number, number, number, number] | null}
 */
export function bezier(value) {
  const m = /cubic-bezier\(([^)]+)\)/.exec(easing(value));
  const p = m ? m[1].split(',').map(Number) : [];
  return p.length === 4 && p.every(Number.isFinite) ? /** @type {[number, number, number, number]} */ (p) : null;
}

/**
 * @param {SpringToken | Partial<SpringConfig> | undefined} value
 * @returns {SpringConfig}
 */
export function springConfig(value) {
  const t = tokens().springs;
  if (typeof value === 'string') return { ...(t[value] ?? t.snappy) };
  return { ...t.snappy, ...(value ?? {}) };
}

/**
 * A :root block declaring every kit token, for a project that has none yet.
 * @param {MotionTokens} [t]
 */
export function tokensCss(t = { durations, easings, springs, stagger: staggerStep }) {
  const lines = [];
  for (const [k, v] of Object.entries(t.durations)) lines.push(`  --motion-duration-${k}: ${v}ms;`);
  for (const [k, v] of Object.entries(t.easings)) lines.push(`  --motion-ease-${k}: ${v};`);
  for (const [k, v] of Object.entries(t.springs)) lines.push(`  --motion-spring-${k}: ${v.stiffness} ${v.damping} ${v.mass};`);
  lines.push(`  --motion-stagger: ${t.stagger}ms;`);
  return `:root {\n${lines.join('\n')}\n}\n`;
}
