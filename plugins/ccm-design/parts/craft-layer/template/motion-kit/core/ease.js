/** @typedef {(t: number) => number} EasingFunction */

/** @type {Record<string, [number, number, number, number]>} */
const KEYWORDS = {
  ease: [0.25, 0.1, 0.25, 1],
  'ease-in': [0.42, 0, 1, 1],
  'ease-out': [0, 0, 0.58, 1],
  'ease-in-out': [0.42, 0, 0.58, 1],
};

/**
 * @param {number} x1 @param {number} y1 @param {number} x2 @param {number} y2
 * @returns {EasingFunction}
 */
export function cubicBezier(x1, y1, x2, y2) {
  const cx = 3 * x1;
  const bx = 3 * (x2 - x1) - cx;
  const ax = 1 - cx - bx;
  const cy = 3 * y1;
  const by = 3 * (y2 - y1) - cy;
  const ay = 1 - cy - by;
  /** @param {number} t */
  const sampleX = (t) => ((ax * t + bx) * t + cx) * t;
  /** @param {number} t */
  const sampleY = (t) => ((ay * t + by) * t + cy) * t;
  /** @param {number} t */
  const slopeX = (t) => (3 * ax * t + 2 * bx) * t + cx;
  /** @param {number} x */
  const solveX = (x) => {
    let t = x;
    for (let i = 0; i < 8; i++) {
      const err = sampleX(t) - x;
      if (Math.abs(err) < 1e-6) return t;
      const d = slopeX(t);
      if (Math.abs(d) < 1e-6) break;
      t -= err / d;
    }
    let lo = 0;
    let hi = 1;
    t = x;
    while (lo < hi) {
      const v = sampleX(t);
      if (Math.abs(v - x) < 1e-6) return t;
      if (x > v) lo = t;
      else hi = t;
      t = (lo + hi) / 2;
      if (hi - lo < 1e-7) break;
    }
    return t;
  };
  return (x) => (x <= 0 ? 0 : x >= 1 ? 1 : sampleY(solveX(x)));
}

/** @param {string} body the inside of linear(...) */
function linearPoints(body) {
  /** @type {{ y: number, x: number | null }[]} */
  const stops = [];
  for (const part of body.split(',')) {
    const nums = part.trim().split(/\s+/);
    const y = Number(nums[0]);
    if (!Number.isFinite(y)) continue;
    const pcts = nums.slice(1).map((p) => Number.parseFloat(p) / 100);
    if (!pcts.length) stops.push({ y, x: null });
    for (const x of pcts) stops.push({ y, x });
  }
  if (!stops.length) return null;
  if (stops[0].x === null) stops[0].x = 0;
  if (stops.length > 1 && stops[stops.length - 1].x === null) stops[stops.length - 1].x = 1;
  for (let i = 1; i < stops.length; i++) {
    const prev = /** @type {number} */ (stops[i - 1].x);
    if (stops[i].x !== null) {
      stops[i].x = Math.max(prev, /** @type {number} */ (stops[i].x));
      continue;
    }
    let j = i;
    while (stops[j].x === null) j++;
    const end = /** @type {number} */ (stops[j].x);
    for (let k = i; k < j; k++) stops[k].x = prev + ((end - prev) * (k - i + 1)) / (j - i + 1);
  }
  return /** @type {{ y: number, x: number }[]} */ (stops);
}

/**
 * A JS function for a CSS easing: keywords, cubic-bezier(), steps() and linear() (the form a spring
 * easing compiles to). Anything else runs as the standard curve.
 * @param {string} css
 * @returns {EasingFunction}
 */
export function toEasingFunction(css) {
  const s = String(css).trim();
  if (s === 'linear') return (t) => t;
  if (s in KEYWORDS) return cubicBezier(...KEYWORDS[s]);
  const bez = /^cubic-bezier\(([^)]+)\)$/.exec(s);
  if (bez) {
    const p = bez[1].split(',').map(Number);
    if (p.length === 4 && p.every(Number.isFinite)) return cubicBezier(p[0], p[1], p[2], p[3]);
  }
  const steps = /^steps\(\s*(\d+)\s*(?:,\s*([a-z-]+))?\s*\)$/.exec(s);
  if (steps) {
    const n = Math.max(1, Number(steps[1]));
    const start = steps[2] === 'start' || steps[2] === 'jump-start';
    return (t) => (t >= 1 ? 1 : Math.min(1, (Math.floor(t * n) + (start ? 1 : 0)) / n));
  }
  const lin = /^linear\((.+)\)$/.exec(s);
  const stops = lin ? linearPoints(lin[1]) : null;
  if (stops && stops.length > 1) {
    return (t) => {
      if (t <= stops[0].x) return stops[0].y;
      for (let i = 1; i < stops.length; i++) {
        const a = stops[i - 1];
        const b = stops[i];
        if (t <= b.x) return b.x === a.x ? b.y : a.y + ((b.y - a.y) * (t - a.x)) / (b.x - a.x);
      }
      return stops[stops.length - 1].y;
    };
  }
  return cubicBezier(0.2, 0, 0, 1);
}
