// site-check.js — site-check.py and site-engines.mjs evaluate it in a loaded page: it scrolls the page through in steps, so reveal-on-scroll content shows, then returns its h1s, whether it scrolls sideways and the widest elements past the right edge, its same-origin links and ids, and axe-core's WCAG 2.1 AA serious and critical violations when axe-core is loaded.
// Misses: content cut off by a root that clips overflow-x; a scroll-scrubbed animation (read back at the top); links a script adds on interaction; past 6000 elements, the rest.
// Why, limits, history: rationale/derivations/plugin-design-kit.md § plugins/design-kit/scripts/site-check.js
(async () => {
'use strict';
const WALK = 6000;
const pause = (ms) => new Promise((r) => setTimeout(r, ms));
const squash = (s) => String(s ?? '').replace(/\s+/g, ' ').trim().slice(0, 80);
const de = document.documentElement;
const root = () => document.scrollingElement || de;
const go = (y) => window.scrollTo({ top: y, left: 0, behavior: 'instant' });

function selectorOf(el) {
  const parts = [];
  for (let n = el; n && n.nodeType === 1 && parts.length < 4; n = n.parentElement) {
    if (n.id) { parts.unshift('#' + CSS.escape(n.id)); break; }
    const cls = Array.from(n.classList).slice(0, 2).map((c) => '.' + CSS.escape(c)).join('');
    parts.unshift(n.localName + cls);
    if (n === document.body) break;
  }
  return parts.join(' > ');
}

// A fixed box, or one inside an ancestor that clips or scrolls sideways, does not widen the page.
function contained(el) {
  for (let e = el; e && e !== document.body && e !== de; e = e.parentElement) {
    const cs = getComputedStyle(e);
    if (cs.position === 'fixed' || (e !== el && cs.overflowX !== 'visible')) return true;
  }
  return false;
}

if (document.fonts) await Promise.race([document.fonts.ready, pause(3000)]);
const step = Math.max(200, Math.floor(innerHeight * 0.8));
for (let y = 0, n = 0; n < 120; n++) {
  const bottom = root().scrollHeight - innerHeight;
  if (y >= bottom) break;
  y = Math.min(y + step, bottom);
  go(y);
  await pause(100);
}
await pause(400);
go(0);
await pause(700);

const vw = de.clientWidth, scrollWidth = root().scrollWidth;
const clipsX = (el) => !!el && /^(hidden|clip)$/.test(getComputedStyle(el).overflowX);
const sideways = !clipsX(de) && !clipsX(document.body) && scrollWidth > vw + 1;
const wide = [];
if (sideways && document.body) {
  const all = document.body.getElementsByTagName('*');
  let last = null;
  for (let i = 0; i < Math.min(all.length, WALK); i++) {
    const el = all[i];
    if (last && last.contains(el)) continue;
    const r = el.getBoundingClientRect();
    if (r.width < 1 || r.height < 1 || r.right <= vw + 1 || contained(el)) continue;
    last = el;
    wide.push({ el, right: r.right, width: r.width });
  }
  wide.sort((a, b) => b.right - a.right);
}

const h1 = Array.from(document.querySelectorAll('h1')).filter((h) => h.getClientRects().length > 0);
const links = new Set();
for (const a of document.querySelectorAll('a[href], area[href]')) {
  if (links.size >= 1000) break;
  if (typeof a.href !== 'string') continue;
  try { if (new URL(a.href).origin === location.origin) links.add(a.href); } catch (e) { /* not a URL */ }
}
const ids = new Set();
for (const e of document.querySelectorAll('[id], a[name]')) {
  if (ids.size >= 5000) break;
  ids.add(e.id || e.getAttribute('name'));
}

let axe = null;
if (window.axe && typeof window.axe.run === 'function') {
  const r = await window.axe.run(document, { runOnly: { type: 'tag', values: ['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa'] }, resultTypes: ['violations'] });
  axe = r.violations.filter((v) => v.impact === 'serious' || v.impact === 'critical').map((v) => ({
    id: v.id, impact: v.impact, help: v.help, count: v.nodes.length,
    targets: v.nodes.slice(0, 3).map((n) => (n.target || []).map((t) => (Array.isArray(t) ? t.join(' ') : String(t))).join(' >>> ')),
  }));
}

const nav = performance.getEntriesByType('navigation')[0];
return {
  status: nav && nav.responseStatus ? nav.responseStatus : null,
  type: document.contentType,
  height: Math.max(root().scrollHeight, document.body ? document.body.scrollHeight : 0),
  width: vw, scrollWidth, sideways,
  wide: wide.slice(0, 5).map((w) => ({ selector: selectorOf(w.el), right: Math.round(w.right), width: Math.round(w.width), text: squash(w.el.textContent) })),
  h1: { count: h1.length, texts: h1.slice(0, 3).map((h) => squash(h.textContent)) },
  links: Array.from(links), ids: Array.from(ids), axe,
};
})();
