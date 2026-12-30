#!/usr/bin/env node
// motion-tokens.mjs [path] [--json] — audits a project's motion: durations, delays, easings, springs and @keyframes in CSS/SCSS/Less, Tailwind utilities, Motion, GSAP, anime.js, WAAPI, Vue and Svelte; prints the drift, a token scale mapped onto the motion kit's tokens and the replacement per file and line.
// Misses: values built at runtime (template strings, imported constants, theme() calls); a bare JS number with no library context is read as seconds under 10, ms from 10 up; it never edits a file.
// Why, limits, history: rationale/derivations/plugin-craft-layer.md § plugins/craft-layer/scripts/motion-tokens.mjs
import { readFileSync, readdirSync, statSync } from 'node:fs';
import { dirname, extname, join, relative, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { durations as KIT_DURATIONS, easings as KIT_EASINGS } from '../template/motion-kit/core/tokens.js';

const KIT = join(dirname(fileURLToPath(import.meta.url)), '..', 'template', 'motion-kit');
// An installed kit file the project has not changed holds the kit's internals (ease keywords, a 1000 ms scrub clock), not the project's motion.
const KIT_SOURCES = new Set(['core', 'react', 'vue'].flatMap((d) => readdirSync(join(KIT, d)).map((f) => readFileSync(join(KIT, d, f), 'utf8'))));

const SKIP_DIRS = new Set(['node_modules', '.git', 'dist', 'build', 'out', '.next', '.nuxt', '.output', '.svelte-kit', 'coverage', 'vendor', '.cc-artifacts', '.turbo', '.vercel', '.cache', 'storybook-static', 'motion-kit']);
const KINDS = { '.css': 'css', '.scss': 'css', '.sass': 'css', '.less': 'css', '.js': 'js', '.jsx': 'js', '.ts': 'js', '.tsx': 'js', '.mjs': 'js', '.cjs': 'js', '.vue': 'sfc', '.svelte': 'sfc', '.astro': 'sfc', '.html': 'sfc' };
const CSS_EASE_WORDS = new Set(['ease', 'ease-in', 'ease-out', 'ease-in-out', 'linear', 'step-start', 'step-end']);
const TW_EASE = { linear: 'linear', in: 'cubic-bezier(0.4, 0, 1, 1)', out: 'cubic-bezier(0, 0, 0.2, 1)', 'in-out': 'cubic-bezier(0.4, 0, 0.2, 1)' };
const NAMED_JS_EASE = /^(linear|none|ease(In|Out|InOut)?|(circ|back|sine|quad|cubic|quart|quint|expo|elastic|bounce)(In|Out|InOut)|(in|out|inOut)(Quad|Cubic|Quart|Quint|Sine|Expo|Circ|Back|Elastic|Bounce)?(\(\d*\.?\d*\))?|anticipate|(power[0-4]|sine|expo|circ|back|elastic|bounce|quad|cubic|quart|quint|strong)(\.(in|out|inOut))?)$/;

const args = process.argv.slice(2);
const json = args.includes('--json');
const root = resolve(args.find((a) => !a.startsWith('--')) ?? '.');

function walk(dir, out) {
  let entries;
  try {
    entries = readdirSync(dir, { withFileTypes: true });
  } catch {
    return out;
  }
  for (const e of entries) {
    const p = join(dir, e.name);
    if (e.isDirectory()) {
      if (!SKIP_DIRS.has(e.name) && !e.name.startsWith('.')) walk(p, out);
    } else if (e.isFile()) {
      const ext = e.name.endsWith('.blade.php') ? '.html' : extname(e.name);
      if (KINDS[ext] && !/\.min\.|\.d\.ts$/.test(e.name)) out.push({ path: p, kind: KINDS[ext] });
    }
  }
  return out;
}

const lineOf = (text, index) => text.slice(0, index).split('\n').length;
const blank = (s) => s.replace(/[^\n]/g, ' ');

function parseTime(raw) {
  const m = /^(-?\d*\.?\d+)(ms|s)$/i.exec(raw.trim());
  if (!m) return null;
  return m[2].toLowerCase() === 's' ? Number(m[1]) * 1000 : Number(m[1]);
}

function normEase(raw) {
  const s = raw.trim().replace(/_/g, ' ');
  const bez = /^cubic-bezier\(([^)]*)\)$/i.exec(s);
  if (bez) {
    const p = bez[1].split(',').map((n) => Number(n));
    if (p.length === 4 && p.every(Number.isFinite)) return 'cubic-bezier(' + p.map((n) => +n.toFixed(3)).join(', ') + ')';
  }
  return s;
}

function bezierShape([x1, y1, x2, y2]) {
  if ([y1, y2].some((y) => y < 0 || y > 1)) return 'spring';
  if (Math.abs(x1 - y1) < 0.05 && Math.abs(x2 - y2) < 0.05) return 'linear';
  const [sx, sy] = x1 === 0 && y1 === 0 ? [x2, y2] : [x1, y1];
  const [ex, ey] = x2 === 1 && y2 === 1 ? [x1, y1] : [x2, y2];
  const start = sx > 0 ? sy / sx : Infinity;
  const end = ex < 1 ? (1 - ey) / (1 - ex) : Infinity;
  if (start > 1.3 && end < 0.77) return 'emphasized-out';
  if (start < 0.77 && end > 1.3) return 'emphasized-in';
  return 'standard';
}

// The kit token an easing plays the role of, 'spring' for overshoot and physics, null for steps.
function classifyEase(raw) {
  const s = normEase(raw);
  const bez = /^cubic-bezier\(([^)]*)\)$/.exec(s);
  if (bez) return bezierShape(bez[1].split(',').map(Number));
  if (/^\[/.test(s)) return bezierShape(s.slice(1, -1).split(',').map(Number));
  const k = s.toLowerCase().replace(/[^a-z.()-]/g, '');
  if (/^steps|step-/.test(k)) return null;
  if (/^linear|^none$/.test(k)) return 'linear';
  if (/spring|elastic|bounce|back|anticipate/.test(k)) return 'spring';
  if (/in-?out|inout/.test(k)) return 'standard';
  if (/out$|^out|\.out|decelerate/.test(k)) return 'emphasized-out';
  if (/in$|^in|\.in|accelerate/.test(k)) return 'emphasized-in';
  if (k === 'ease') return 'standard';
  return 'standard';
}

const TOKENS = Object.keys(KIT_DURATIONS);
function durationToken(ms) {
  if (ms <= 0 || ms < 50) return 'instant';
  if (ms > 1000) return 'long';
  let best = 'base';
  let bestD = Infinity;
  for (const t of TOKENS) {
    if (t === 'instant') continue;
    const d = Math.abs(Math.log(ms / KIT_DURATIONS[t]));
    if (d < bestD) {
      best = t;
      bestD = d;
    }
  }
  return best;
}

// Ranges of @media (prefers-reduced-motion: reduce) blocks: their values are the reduced path, not drift.
function reducedRanges(text) {
  const out = [];
  const re = /@media[^{]*prefers-reduced-motion\s*:\s*reduce[^{]*\{/g;
  let m;
  while ((m = re.exec(text))) {
    let depth = 1;
    let i = re.lastIndex;
    while (i < text.length && depth) {
      if (text[i] === '{') depth++;
      else if (text[i] === '}') depth--;
      i++;
    }
    out.push([m.index, i]);
  }
  return out;
}

function splitTop(value, sep) {
  const parts = [];
  let depth = 0;
  let start = 0;
  for (let i = 0; i <= value.length; i++) {
    const c = value[i];
    if (c === '(' || c === '[') depth++;
    else if (c === ')' || c === ']') depth--;
    if (i === value.length || (depth === 0 && sep.test(c))) {
      if (i > start) parts.push({ text: value.slice(start, i), index: start });
      start = i + 1;
    }
  }
  return parts;
}

function cssValues(file, text, add) {
  const skip = reducedRanges(text);
  const re = /(?<![\w-])(transition|animation)(-duration|-delay|-timing-function)?\s*:\s*([^;{}]+)/g;
  let m;
  while ((m = re.exec(text))) {
    if (skip.some(([a, b]) => m.index >= a && m.index < b)) continue;
    const [, prop, long, value] = m;
    const valueAt = m.index + m[0].length - value.length;
    for (const part of splitTop(value, /,/)) {
      let times = 0;
      for (const tok of splitTop(part.text, /\s/)) {
        const [, quote, raw] = /^(['"\x60]?)([\s\S]*?)['"\x60]?$/.exec(tok.text.trim());
        if (!raw) continue;
        const at = valueAt + part.index + tok.index + (tok.text.length - tok.text.trimStart().length) + quote.length;
        const base = { file, line: lineOf(text, at), raw, at, syntax: 'css' };
        if (/^var\(/.test(raw)) {
          add({ ...base, kind: 'tokenized' });
          continue;
        }
        const ms = parseTime(raw);
        if (ms !== null && long !== '-timing-function') {
          const kind = long === '-delay' || (!long && times === 1) ? 'delay' : 'duration';
          times++;
          add({ ...base, kind, ms });
        } else if (long !== '-duration' && long !== '-delay' && (CSS_EASE_WORDS.has(raw) || /^(cubic-bezier|steps|linear)\(/.test(raw))) {
          add({ ...base, kind: 'easing', ease: normEase(raw) });
        }
      }
    }
  }
}

function customProperties(file, text, defs) {
  const re = /(?<![\w-])--([\w-]+)\s*:\s*([^;{}]+)/g;
  let m;
  while ((m = re.exec(text))) {
    const value = m[2].trim();
    const ms = parseTime(value);
    if (ms !== null) defs.push({ name: '--' + m[1], value, ms, file, line: lineOf(text, m.index) });
    else if (/^(cubic-bezier|linear)\(|^(ease|ease-in|ease-out|ease-in-out)$/.test(value)) defs.push({ name: '--' + m[1], value: normEase(value), ease: normEase(value), file, line: lineOf(text, m.index) });
  }
}

function keyframes(file, text, frames) {
  const re = /@(?:-webkit-)?keyframes\s+([\w-]+)\s*\{/g;
  let m;
  while ((m = re.exec(text))) {
    let depth = 1;
    let i = re.lastIndex;
    while (i < text.length && depth) {
      if (text[i] === '{') depth++;
      else if (text[i] === '}') depth--;
      i++;
    }
    frames.push({ name: m[1], body: text.slice(re.lastIndex, i - 1).replace(/\s+/g, ''), file, line: lineOf(text, m.index) });
  }
}

function tailwind(file, text, add) {
  const re = /(?<![\w\[-])((?:[\w-]+:)*)(duration|delay|ease)-(\[[^\]\s]+\]|\(--[\w-]+\)|\d+|linear|in-out|in|out)(?![\w-])/g;
  let m;
  while ((m = re.exec(text))) {
    const lineStart = text.lastIndexOf('\n', m.index) + 1;
    if (/(transition|animation)[\w-]*\s*:\s*(['"\x60][^'"\x60]*|[^'"\x60]*)$/.test(text.slice(lineStart, m.index))) continue;
    const [, , util, val] = m;
    const at = m.index + m[1].length;
    const raw = util + '-' + val;
    const base = { file, line: lineOf(text, at), raw, at, syntax: 'tailwind' };
    if (/^\(|^\[var\(/.test(val)) {
      add({ ...base, kind: 'tokenized' });
      continue;
    }
    if (util === 'ease') {
      const ease = val.startsWith('[') ? normEase(val.slice(1, -1)) : TW_EASE[val];
      if (ease) add({ ...base, kind: 'easing', ease });
      continue;
    }
    const ms = val.startsWith('[') ? parseTime(val.slice(1, -1)) : Number(val);
    if (ms !== null && Number.isFinite(ms)) add({ ...base, kind: util === 'delay' ? 'delay' : 'duration', ms });
  }
}

// The library a JS value is written for: its enclosing call or prop, then the file's imports.
function libContext(text, index, fileLib) {
  let depth = 0;
  for (let i = index - 1, n = Math.max(0, index - 2000); i >= n; i--) {
    const c = text[i];
    if (c === ')' || c === '}' || c === ']') depth++;
    else if (c === '(' || c === '{' || c === '[') {
      if (depth > 0) {
        depth--;
        continue;
      }
      if (c === '[') continue;
      const before = text.slice(Math.max(0, i - 80), i);
      if (c === '(') {
        const callee = /([\w$.]+)\s*$/.exec(before)?.[1] ?? '';
        if (/(^|\.)(to|from|fromTo|set|timeline|add)$/.test(callee) && /gsap|tl|timeline/i.test(callee)) return 'gsap';
        if (/\.animate$/.test(callee)) return 'waapi';
        if (/^(fly|fade|slide|scale|draw|blur|crossfade|tweened|spring)$/.test(callee)) return 'svelte';
        if (callee === 'animate') return fileLib ?? 'motion';
      } else if (/(transition|variants|whileHover|whileTap|whileInView|animate|initial|exit)\s*[=:]\s*\{?\s*$/.test(before)) {
        return fileLib === 'anime' || fileLib === 'svelte' ? fileLib : 'motion';
      }
    }
  }
  return fileLib;
}

function jsValues(file, text, add) {
  const fileLib = /from\s+['"]gsap[\w/]*['"]/.test(text)
    ? 'gsap'
    : /from\s+['"](framer-motion|motion|motion\/react|motion\/mini|motion-v|@vueuse\/motion)['"]/.test(text)
      ? 'motion'
      : /from\s+['"]animejs['"]/.test(text)
        ? 'anime'
        : /from\s+['"]svelte\/(transition|animate|motion)['"]/.test(text) || file.endsWith('.svelte')
          ? 'svelte'
          : null;
  const num = /(?<![\w$.-])(duration|delay|repeatDelay|delayChildren|stagger|staggerChildren)\s*:\s*(-?\d*\.?\d+)(?![\w.])/g;
  let m;
  while ((m = num.exec(text))) {
    const n = Number(m[2]);
    const lib = libContext(text, m.index, fileLib);
    const unit = lib === 'gsap' || lib === 'motion' ? 's' : lib ? 'ms' : n < 10 ? 's' : 'ms';
    const at = m.index + m[0].length - m[2].length;
    const kind = m[1] === 'duration' ? 'duration' : 'delay';
    add({ file, line: lineOf(text, at), raw: m[2], at, kind, ms: unit === 's' ? Math.round(n * 1000) : n, syntax: unit === 's' ? 'js-s' : 'js-ms', key: m[1] });
  }
  const ease = /(?<![\w$.-])(ease|easing)\s*:\s*(?:(['"\x60])([^'"\x60\n]+)\2|(\[\s*-?\d*\.?\d+\s*(?:,\s*-?\d*\.?\d+\s*){3}\])|([A-Za-z_$][\w$.]*))/g;
  while ((m = ease.exec(text))) {
    const raw = m[3] ?? m[4] ?? m[5];
    if (m[5] && !NAMED_JS_EASE.test(m[5])) continue;
    if (m[3] && !(NAMED_JS_EASE.test(m[3]) || CSS_EASE_WORDS.has(m[3]) || /^(cubic-bezier|steps|linear)\(/.test(m[3]))) continue;
    const shown = m[3] !== undefined ? m[2] + m[3] + m[2] : raw;
    const at = m.index + m[0].length - shown.length;
    const value = m[4] ? 'cubic-bezier(' + m[4].slice(1, -1).split(',').map((n) => +Number(n).toFixed(3)).join(', ') + ')' : normEase(raw);
    const lib = libContext(text, m.index, fileLib);
    // GSAP falls back to its default ease on an array, anime.js to linear on a CSS string: their own names stay.
    const syntax = lib === 'gsap' || lib === 'anime' ? 'js-name' : m[4] || lib === 'motion' ? 'js-array' : m[3] ? 'js-string' : 'js-name';
    add({ file, line: lineOf(text, at), raw: shown, at, kind: 'easing', ease: value, syntax });
  }
  const spring = /type\s*:\s*['"]spring['"]/g;
  while ((m = spring.exec(text))) {
    const near = text.slice(Math.max(0, m.index - 200), m.index + 200);
    const read = (k) => new RegExp('\\b' + k + '\\s*:\\s*(\\d*\\.?\\d+)').exec(near)?.[1];
    add({ file, line: lineOf(text, m.index), raw: m[0], at: m.index, kind: 'spring', stiffness: read('stiffness'), damping: read('damping'), syntax: 'js' });
  }
  const vue = /:duration\s*=\s*"([^"]+)"/g;
  while ((m = vue.exec(text))) {
    for (const n of m[1].matchAll(/\d+/g)) {
      const at = m.index + m[0].indexOf(m[1]) + n.index;
      add({ file, line: lineOf(text, at), raw: n[0], at, kind: 'duration', ms: Number(n[0]), syntax: 'js-ms', key: ':duration' });
    }
  }
}

const files = walk(root, []);
let kitFiles = 0;
const found = [];
const defs = [];
const frames = [];
for (const f of files) {
  let text;
  try {
    if (statSync(f.path).size > 1_000_000) continue;
    text = readFileSync(f.path, 'utf8');
  } catch {
    continue;
  }
  if (KIT_SOURCES.has(text)) {
    kitFiles++;
    continue;
  }
  const rel = relative(root, f.path) || f.path;
  const add = (o) => found.push(o);
  const noComments = f.kind === 'css' ? text.replace(/\/\*[\s\S]*?\*\//g, blank) : text.replace(/\/\*[\s\S]*?\*\/|<!--[\s\S]*?-->/g, blank);
  cssValues(rel, noComments, add);
  customProperties(rel, noComments, defs);
  keyframes(rel, noComments, frames);
  if (f.kind === 'css') {
    for (const ap of noComments.matchAll(/@apply[^;]+;/g)) tailwind(rel, blank(noComments.slice(0, ap.index)) + ap[0], add);
  } else {
    jsValues(rel, noComments, add);
    tailwind(rel, noComments, add);
  }
}

const taken = new Map();
const values = found.filter((v) => {
  const spans = taken.get(v.file) ?? [];
  const end = v.at + v.raw.length;
  if (spans.some(([a, b]) => v.at < b && end > a)) return false;
  spans.push([v.at, end]);
  taken.set(v.file, spans);
  return true;
});

const count = (list, keyOf) => {
  const m = new Map();
  for (const v of list) {
    const k = keyOf(v);
    const e = m.get(k) ?? { value: k, count: 0, where: [] };
    e.count++;
    e.where.push(v.file + ':' + v.line);
    m.set(k, e);
  }
  return [...m.values()];
};

const durationsFound = values.filter((v) => v.kind === 'duration');
const delays = values.filter((v) => v.kind === 'delay');
const eases = values.filter((v) => v.kind === 'easing');
const springsFound = values.filter((v) => v.kind === 'spring');
const tokenized = values.filter((v) => v.kind === 'tokenized').length;

const scale = [];
for (const t of [...TOKENS, 'long']) {
  const members = count(durationsFound.filter((v) => durationToken(v.ms) === t), (v) => v.ms).sort((a, b) => a.value - b.value);
  if (t === 'long' && !members.length) continue;
  const kit = KIT_DURATIONS[t];
  const own = defs.find((d) => d.ms !== undefined && d.name === '--motion-duration-' + t) ?? defs.find((d) => d.ms !== undefined && d.name === '--duration-' + t);
  const byValue = defs.find((d) => d.ms !== undefined && !own && durationToken(d.ms) === t && !/^--(motion-)?duration-/.test(d.name));
  const top = [...members].sort((a, b) => b.count - a.count || Math.abs(a.value - kit) - Math.abs(b.value - kit))[0];
  const proposed = t === 'instant' ? 0 : top ? top.value : kit;
  scale.push({ token: t, kit: kit ?? null, proposed: t === 'long' ? null : proposed, members, project: own?.name ?? byValue?.name ?? null });
}
const easeScale = [];
for (const t of [...Object.keys(KIT_EASINGS), 'spring', 'other']) {
  const members = count(eases.filter((v) => (classifyEase(v.ease) ?? 'other') === t), (v) => v.ease);
  if ((t === 'spring' || t === 'other') && !members.length) continue;
  const bez = [...members].filter((x) => /^cubic-bezier/.test(x.value)).sort((a, b) => b.count - a.count)[0];
  const own = defs.find((d) => d.ease && d.name === '--motion-ease-' + t) ?? defs.find((d) => d.ease && !d.name.startsWith('--motion-ease-') && classifyEase(d.ease) === t);
  easeScale.push({ token: t, kit: KIT_EASINGS[t] ?? null, proposed: t in KIT_EASINGS ? (bez?.value ?? KIT_EASINGS[t]) : null, members, project: own?.name ?? null });
}

const byFrameName = count(frames, (f) => f.name).filter((e) => e.count > 1);
const byBody = new Map();
for (const f of frames) byBody.set(f.body, [...(byBody.get(f.body) ?? []), f.name]);
const sameBody = [...byBody.values()].filter((names) => new Set(names).size > 1).map((names) => [...new Set(names)]);

const replacements = [];
for (const v of [...durationsFound, ...eases]) {
  const token = v.kind === 'duration' ? durationToken(v.ms) : classifyEase(v.ease);
  if (!token || token === 'long' || token === 'spring' || token === 'other') continue;
  const cssVar = v.kind === 'duration' ? '--motion-duration-' + token : '--motion-ease-' + token;
  let to = null;
  if (v.syntax === 'css') to = 'var(' + cssVar + ')';
  else if (v.syntax === 'tailwind') to = (v.kind === 'duration' ? 'duration' : 'ease') + '-[var(' + cssVar + ')]';
  else if (v.syntax === 'js-s') to = "seconds('" + token + "')";
  else if (v.syntax === 'js-ms') to = "duration('" + token + "')";
  else if (v.syntax === 'js-array') to = token === 'linear' ? "'linear'" : "bezier('" + token + "')";
  else if (v.syntax === 'js-string') to = "easing('" + token + "')";
  if (to && to !== v.raw.replace(/["\x60]/g, "'")) replacements.push({ file: v.file, line: v.line, from: v.raw, to, token });
}
replacements.sort((a, b) => a.file.localeCompare(b.file) || a.line - b.line);

const distinct = (list, keyOf) => new Set(list.map(keyOf)).size;
const report = {
  root,
  files: files.length - kitFiles,
  kitFiles,
  values: values.length - tokenized,
  tokenized,
  drift: {
    durations: distinct(durationsFound, (v) => v.ms),
    durationTokens: scale.filter((s) => s.members.length && s.token !== 'long').length,
    easings: distinct(eases, (v) => v.ease),
    easingTokens: easeScale.filter((s) => s.members.length && s.token in KIT_EASINGS).length,
    delays: distinct(delays, (v) => v.ms),
    springs: springsFound.length,
    keyframes: frames.length,
  },
  durations: scale,
  easings: easeScale,
  delays: count(delays, (v) => v.ms).sort((a, b) => a.value - b.value),
  springs: springsFound.map((s) => ({ where: s.file + ':' + s.line, stiffness: s.stiffness ?? null, damping: s.damping ?? null })),
  keyframes: { names: frames.map((f) => ({ name: f.name, where: f.file + ':' + f.line })), duplicateNames: byFrameName.map((e) => ({ name: e.value, where: e.where })), sameBody },
  projectTokens: defs.map((d) => ({ name: d.name, value: d.value, where: d.file + ':' + d.line })),
  css: '',
  replacements,
};

const lines = [];
const declare = (name, project, literal) => {
  if (project !== name) lines.push('  ' + name + ': ' + (project ? 'var(' + project + ')' : literal) + ';');
};
for (const s of scale) if (s.token !== 'long') declare('--motion-duration-' + s.token, s.project, s.proposed + 'ms');
for (const s of easeScale) if (s.token in KIT_EASINGS) declare('--motion-ease-' + s.token, s.project, s.proposed);
report.css = lines.length ? [':root {', ...lines, '}'].join('\n') : '';

if (json) {
  process.stdout.write(JSON.stringify(report, null, 2) + '\n');
} else {
  const fmt = (members, unit = '') => members.map((m) => m.value + unit + '×' + m.count).join(' ');
  const d = report.drift;
  const out = [];
  out.push('motion-tokens: ' + report.files + ' files scanned' + (kitFiles ? ' (' + kitFiles + ' unchanged motion-kit files skipped)' : '') + ', ' + report.values + ' motion values (' + report.tokenized + ' already use a token), ' + d.keyframes + ' @keyframes');
  out.push('Drift: ' + d.durations + ' distinct durations → ' + d.durationTokens + ' tokens · ' + d.easings + ' distinct easings → ' + d.easingTokens + ' tokens · ' + d.delays + ' distinct delays · ' + d.springs + ' spring configs');
  out.push('', 'Durations');
  for (const s of scale) {
    if (!s.members.length && s.token !== 'instant') {
      out.push('  ' + s.token.padEnd(11) + String(s.kit).padStart(4) + 'ms  (unused; kit default)');
      continue;
    }
    if (s.token === 'long') out.push('  long (kept)        ← ' + fmt(s.members, 'ms') + '  ' + s.members.flatMap((m) => m.where).slice(0, 3).join(', '));
    else if (s.members.length) out.push('  ' + s.token.padEnd(11) + String(s.kit).padStart(4) + 'ms  ← ' + fmt(s.members, 'ms').padEnd(34) + ' propose ' + (s.project ? s.project : s.proposed + 'ms'));
  }
  out.push('', 'Easings');
  for (const s of easeScale) {
    if (!s.members.length) continue;
    out.push('  ' + (s.token + (s.token in KIT_EASINGS ? '' : ' (kept)')).padEnd(16) + '← ' + fmt(s.members));
  }
  if (springsFound.length) out.push('  springs (kept)  ← ' + report.springs.map((s) => 'stiffness ' + (s.stiffness ?? '?') + ' damping ' + (s.damping ?? '?') + ' (' + s.where + ')').join(', '));
  if (delays.length) out.push('', 'Delays: ' + fmt(report.delays, 'ms') + '  (list steps: the --motion-stagger token)');
  if (frames.length) {
    out.push('', 'Keyframes: ' + frames.map((f) => f.name).join(', '));
    for (const e of report.keyframes.duplicateNames) out.push('  duplicate name ' + e.value + ': ' + e.where.join(', '));
    for (const names of sameBody) out.push('  same frames, different names: ' + names.join(', '));
  }
  out.push('', report.css ? 'Proposed tokens (the motion kit reads these; a proposal for the global CSS, ask before adding it):\n' + report.css : 'Proposed tokens: none, the project declares every kit token.');
  out.push('', 'Replacements (' + replacements.length + ')');
  let last = '';
  for (const r of replacements) {
    if (r.file !== last) out.push('  ' + r.file);
    last = r.file;
    out.push('    ' + String(r.line).padStart(4) + '  ' + r.from + ' → ' + r.to);
  }
  if (replacements.some((r) => /\(/.test(r.to) && !r.to.startsWith('var(') && !/^(duration|ease)-/.test(r.to))) {
    out.push('  JS helpers come from the kit: import { seconds, duration, easing, bezier } from "<kit>/core/index.js"');
  }
  process.stdout.write(out.join('\n') + '\n');
}
