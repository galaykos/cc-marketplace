#!/usr/bin/env node
// component-reuse.mjs — lists a project's components with their props and uses, then ranks reuse work: markup repeated across files (with the props
//   an extraction needs), repeated class strings (variant candidates), near-duplicate components. React .tsx/.jsx, Vue, Svelte, Blade, HTML; no dependencies.
// Misses: markup in plain .js/.ts or render functions, uses through renamed or re-exported imports, classes built at run time, Blade class-component props.
// Why, limits, history: rationale/derivations/plugin-ui-ux.md § plugins/ui-ux/scripts/component-reuse.mjs
import { execFileSync } from 'node:child_process'
import { existsSync, readdirSync, readFileSync, statSync } from 'node:fs'
import { homedir } from 'node:os'
import { dirname, join, relative, resolve, sep } from 'node:path'

const USAGE = 'usage: node component-reuse.mjs [root] [--json] [--inventory] [--min-size N] [--top K]'
const SKIP_DIRS = new Set(['node_modules', 'vendor', 'dist', 'build', '.next', 'coverage', '.nuxt', '.svelte-kit', '.output', 'storybook-static'])
const NOT_SOURCE = /(^|\/)(__tests__|__mocks__|e2e|cypress)\/|\.(test|spec|stories|story|cy)\.[^/]+$/i
const MAX_BYTES = 512 * 1024
const VOID = new Set(['area', 'base', 'br', 'col', 'embed', 'hr', 'img', 'input', 'link', 'meta', 'param', 'source', 'track', 'wbr'])
const RAW_TEXT = new Set(['script', 'style', 'textarea'])
const CLASS_ATTRS = new Set(['class', 'className', ':class', 'v-bind:class', 'x-bind:class', '@class'])
const NOT_PROP = /^(key|ref|style|v-(for|if|else|else-if|show|model|slot|html|text|once|memo|cloak|pre)(:.*)?|x-(data|init|show|if|for|cloak|ref|transition.*)|wire:key|bind:this|#.*|v-slot.*|\{\})$/
const KEYWORDS = new Set(['return', 'yield', 'await', 'case', 'default', 'else', 'do', 'in', 'of', 'typeof', 'void', 'delete', 'new', 'throw', 'instanceof'])
const UTILITY = /^-?(p[xytrblse]?|m[xytrblse]?|w|h|min-[wh]|max-[wh]|size|gap(-[xy])?|space-[xy]|inset|top|right|bottom|left|start|end|z|order|col|row|grid|flex|basis|grow|shrink|items|justify|content|self|place|text|font|leading|tracking|bg|from|via|to|border|rounded|shadow|ring|outline|opacity|blur|transition|duration|ease|delay|animate|scale|rotate|translate|skew|origin|cursor|select|resize|overflow|object|aspect|columns|break|decoration|underline|line|list|align|whitespace|truncate|fill|stroke|divide|sr|not-sr|backdrop|filter|drop|accent|caret|scroll|snap|touch|will|appearance|pointer|visible|invisible|static|fixed|absolute|relative|sticky|block|inline|hidden|table|contents|flow|container|isolate|float|clear|box|antialiased|italic|uppercase|lowercase|capitalize|normal|tabular|transform|peer|group|prose|d|fw|fs|g[xy]?|position|vstack|hstack|lead|small|visually|img|mx-auto)(-|$)/
const ELEMENT_SUFFIX = /[-_](header|body|footer|title|subtitle|text|content|item|icon|image|img|media|link|wrapper|inner|container|actions?|meta|label|value|desc|description)$/
const KEYWORD_NAMES = [['price|pricing|plan', 'Pricing'], ['avatar|profile|member|team', 'Profile'], ['stat|metric|kpi', 'Stat'], ['feature', 'Feature'], ['testimonial|quote|review', 'Testimonial'], ['badge|chip|tag', 'Badge'], ['alert|notice|toast|notification', 'Notice'], ['modal|dialog', 'Dialog'], ['nav|menu', 'Nav'], ['field|input|label|form', 'Field'], ['hero', 'Hero'], ['cta', 'Cta'], ['step', 'Step'], ['faq|accordion', 'Faq'], ['product', 'Product'], ['post|article|blog', 'Post'], ['empty', 'EmptyState']]

const usage = (why) => { console.error('component-reuse: ' + why + '\n' + USAGE); process.exit(2) }

let scanArg = null
let json = false
let inventoryOnly = false
let minSize = 4
let top = 10
let topSet = false
const argv = process.argv.slice(2).flatMap((a) => (/^--(min-size|top)=/.test(a) ? a.split('=') : [a]))
for (let i = 0; i < argv.length; i++) {
  const a = argv[i]
  if (a === '--json') json = true
  else if (a === '--inventory') inventoryOnly = true
  else if (a === '--min-size' || a === '--top') {
    const n = Number(argv[++i])
    if (!Number.isInteger(n) || n < 1) usage(a + ' needs a positive integer')
    if (a === '--top') { top = n; topSet = true } else minSize = n
  } else if (a === '-h' || a === '--help') { console.log(USAGE); process.exit(0) }
  else if (a.startsWith('-')) usage('unknown option ' + a)
  else if (scanArg !== null) usage('one root only')
  else scanArg = a
}
const scan = resolve(scanArg ?? '.')
if (!existsSync(scan) || !statSync(scan).isDirectory()) usage('not a directory: ' + scan)

// The nearest directory at or above the scan holding a package.json or composer.json, within its git work tree, else below the home directory.
function projectRoot(dir) {
  let work = null
  try {
    const up = execFileSync('git', ['-C', dir, 'rev-parse', '--show-cdup'], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] }).trim()
    work = resolve(dir, up || '.')
  } catch {}
  const home = resolve(homedir())
  for (let d = dir; ; d = dirname(d)) {
    if (!work && (d === home || d === dirname(d))) return dir
    if (existsSync(join(d, 'package.json')) || existsSync(join(d, 'composer.json'))) return d
    if (d === work || d === dirname(d)) return dir
  }
}
const root = projectRoot(scan)
const sub = relative(root, scan).split(sep).join('/')

function kindOf(p) {
  if (/\.blade\.php$/i.test(p)) return 'blade'
  const m = /\.(tsx|jsx|vue|svelte|html?)$/i.exec(p)
  if (!m) return null
  const e = m[1].toLowerCase()
  return e === 'tsx' || e === 'jsx' ? 'jsx' : e.startsWith('htm') ? 'html' : e
}

function walk(dir) {
  const out = []
  const stack = ['']
  while (stack.length) {
    const rel = stack.pop()
    let entries
    try { entries = readdirSync(join(dir, rel), { withFileTypes: true }) } catch { continue }
    for (const e of entries) {
      const p = rel ? rel + '/' + e.name : e.name
      if (e.isDirectory()) { if (!e.name.startsWith('.') && !SKIP_DIRS.has(e.name)) stack.push(p) }
      else if (e.isFile()) out.push(p)
    }
  }
  return out.sort()
}

function listFiles(dir) {
  let names = []
  try {
    names = execFileSync('git', ['-C', dir, 'ls-files', '-z', '--cached', '--others', '--exclude-standard'],
      { encoding: 'utf8', maxBuffer: 1 << 28, stdio: ['ignore', 'pipe', 'ignore'] }).split('\0')
  } catch {}
  const keep = (list) => [...new Set(list)].filter((p) => p && kindOf(p) && !NOT_SOURCE.test(p) && !p.split('/').some((s) => SKIP_DIRS.has(s)))
  // No source file from git: no repository, or a directory it ignores that the caller named on purpose.
  const found = keep(names)
  return found.length ? found : keep(walk(dir))
}

function load(rel) {
  try {
    const abs = join(root, rel)
    const st = statSync(abs)
    return st.isFile() && st.size <= MAX_BYTES ? readFileSync(abs, 'utf8') : null
  } catch { return null }
}

function lineIndex(src) {
  const starts = [0]
  for (let i = src.indexOf('\n'); i >= 0; i = src.indexOf('\n', i + 1)) starts.push(i + 1)
  return starts
}
function lineOf(starts, off) {
  let lo = 0
  let hi = starts.length - 1
  while (lo < hi) {
    const mid = (lo + hi + 1) >> 1
    if (starts[mid] <= off) lo = mid
    else hi = mid - 1
  }
  return lo + 1
}

function hash(s) {
  let a = 0x811c9dc5
  let b = 0x01000193 ^ s.length
  for (let i = 0; i < s.length; i++) {
    const c = s.charCodeAt(i)
    a = Math.imul(a ^ c, 16777619)
    b = Math.imul(b ^ c, 2246822519)
  }
  return (a >>> 0).toString(36) + '.' + (b >>> 0).toString(36)
}

const isIdent = (c) => (c >= 48 && c <= 57) || (c >= 65 && c <= 90) || (c >= 97 && c <= 122) || c === 95 || c === 36
const isSpace = (c) => c === 32 || c === 9 || c === 10 || c === 13
const jsxAfter = (prev, word) => prev === '' || '(,=?:&|[{;!>'.includes(prev) || (prev === 'w' && KEYWORDS.has(word))
const regexAfter = (prev, word) => jsxAfter(prev, word) || '+-*%~^<'.includes(prev)

function skipQuoted(s, i, to) {
  const q = s[i]
  for (i++; i < to; i++) {
    if (s[i] === '\\') i++
    else if (s[i] === q) return i + 1
    else if (s[i] === '\n' && q !== '`') return i + 1
  }
  return to
}

function skipTemplate(s, i, to, sink) {
  for (i++; i < to; i++) {
    if (s[i] === '\\') i++
    else if (s[i] === '`') return i + 1
    else if (s[i] === '$' && s[i + 1] === '{') i = scanJs(s, i + 2, to, sink, true) - 1
  }
  return to
}

function skipRegex(s, i, to) {
  let cls = false
  for (let j = i + 1; j < to; j++) {
    const c = s[j]
    if (c === '\n') return i + 1
    if (c === '\\') j++
    else if (c === '[') cls = true
    else if (c === ']') cls = false
    else if (c === '/' && !cls) {
      j++
      while (j < to && /[a-z]/i.test(s[j])) j++
      return j
    }
  }
  return i + 1
}

// Walks JavaScript from i, collecting each top-level JSX element into sink; with untilBrace it returns past the brace that closes the expression.
function scanJs(s, i, to, sink, untilBrace) {
  let prev = ''
  let word = ''
  let depth = 0
  while (i < to) {
    const c = s[i]
    const code = s.charCodeAt(i)
    if (c === '/' && s[i + 1] === '/') { const e = s.indexOf('\n', i); i = e < 0 || e > to ? to : e; continue }
    if (c === '/' && s[i + 1] === '*') { const e = s.indexOf('*/', i + 2); i = e < 0 || e > to ? to : e + 2; continue }
    if (c === '"' || c === "'") { i = skipQuoted(s, i, to); prev = 'v'; word = ''; continue }
    if (c === '`') { i = skipTemplate(s, i, to, sink); prev = 'v'; word = ''; continue }
    if (c === '/' && regexAfter(prev, word)) { i = skipRegex(s, i, to); prev = 'v'; word = ''; continue }
    if (c === '<' && jsxAfter(prev, word) && /[A-Za-z>]/.test(s[i + 1] || '')) {
      const r = parseJsx(s, i, to)
      if (r) { sink.push(r.node); i = r.end; prev = 'v'; word = ''; continue }
    }
    if (isSpace(code)) { i++; continue }
    if (isIdent(code)) {
      let j = i + 1
      while (j < to && isIdent(s.charCodeAt(j))) j++
      word = s.slice(i, j)
      prev = code <= 57 && code >= 48 ? 'v' : 'w'
      i = j
      continue
    }
    if (c === '{') depth++
    else if (c === '}') {
      if (untilBrace && depth === 0) return i + 1
      depth--
    }
    prev = c
    word = ''
    i++
  }
  return to
}

const NAME = /[A-Za-z_$][\w$.:-]*/y
function readName(s, j) {
  NAME.lastIndex = j
  const m = NAME.exec(s)
  return m ? m[0] : null
}
function skipWs(s, j, to) {
  while (j < to) {
    if (isSpace(s.charCodeAt(j))) j++
    else if (s.startsWith('/*', j)) { const e = s.indexOf('*/', j + 2); j = e < 0 ? to : e + 2 }
    else if (s.startsWith('//', j)) { const e = s.indexOf('\n', j); j = e < 0 ? to : e }
    else break
  }
  return j
}

function addText(kids, raw) {
  const t = raw.replace(/\s+/g, ' ').trim()
  if (!t) return
  const last = kids[kids.length - 1]
  if (last && last.slot && !last.block) last.text += ' ' + t
  else kids.push({ slot: true, text: t })
}

function parseJsx(s, i, to) {
  let j = i + 1
  let tag = ''
  const attrs = []
  if (s[j] === '>') j++
  else {
    tag = readName(s, j)
    if (!tag) return null
    j += tag.length
    if (!/[\s>/]/.test(s[j] || '')) return null
    for (;;) {
      j = skipWs(s, j, to)
      if (j >= to) return null
      if (s[j] === '>') { j++; break }
      if (s[j] === '/' && s[j + 1] === '>') return { node: { tag, attrs, kids: [], start: i, end: j + 2 }, end: j + 2 }
      if (s[j] === '{') {
        const e = scanJs(s, j + 1, to, [], true)
        attrs.push(['{}', s.slice(j + 1, e - 1), 'expr'])
        j = e
        continue
      }
      const name = readName(s, j)
      if (!name) return null
      j = skipWs(s, j + name.length, to)
      if (s[j] !== '=') { attrs.push([name, 'true', 'bool']); continue }
      j = skipWs(s, j + 1, to)
      if (s[j] === '"' || s[j] === "'") {
        const e = s.indexOf(s[j], j + 1)
        if (e < 0) return null
        attrs.push([name, s.slice(j + 1, e), 'str'])
        j = e + 1
      } else if (s[j] === '{') {
        const e = scanJs(s, j + 1, to, [], true)
        attrs.push([name, s.slice(j + 1, e - 1), 'expr'])
        j = e
      } else if (s[j] === '<') {
        const r = parseJsx(s, j, to)
        if (!r) return null
        attrs.push([name, s.slice(j, r.end), 'expr'])
        j = r.end
      } else return null
    }
  }
  const kids = []
  for (;;) {
    if (j >= to) return null
    const c = s[j]
    if (c === '<' && s[j + 1] === '/') {
      const close = s.indexOf('>', j)
      if (close < 0 || s.slice(j + 2, close).trim() !== tag) return null
      return { node: { tag, attrs, kids, start: i, end: close + 1 }, end: close + 1 }
    }
    if (c === '<') {
      const r = parseJsx(s, j, to)
      if (!r) return null
      kids.push(r.node)
      j = r.end
      continue
    }
    if (c === '{') {
      const inner = []
      const e = scanJs(s, j + 1, to, inner, true)
      const raw = s.slice(j + 1, e - 1).trim()
      if (inner.length) kids.push({ tag: '{}', attrs: [], kids: inner, raw, start: j, end: e })
      else if (raw.replace(/\/\*[\s\S]*?\*\//g, '').trim()) addText(kids, '{' + raw + '}')
      j = e
      continue
    }
    let e = j
    while (e < to && s[e] !== '<' && s[e] !== '{') e++
    addText(kids, s.slice(j, e))
    j = e
  }
}

function skipMustache(s, i, to, flavor) {
  if (s.startsWith('{{', i)) { const e = s.indexOf('}}', i + 2); return e < 0 ? to : e + 2 }
  if (s.startsWith('{!!', i)) { const e = s.indexOf('!!}', i + 3); return e < 0 ? to : e + 3 }
  return flavor === 'svelte' ? scanJs(s, i + 1, to, [], true) : i + 1
}

function closeQuote(s, k, to, flavor) {
  for (let e = k + 1; e < to; e++) {
    if (s.startsWith('{{', e)) { const z = s.indexOf('}}', e + 2); e = z < 0 ? to : z + 1; continue }
    if (flavor === 'svelte' && s[e] === '{') { e = skipMustache(s, e, to, flavor) - 1; continue }
    if (s[e] === s[k]) return e + 1
  }
  return to
}

function readTag(s, i, to, flavor) {
  const name = readName(s, i + 1)
  if (!name) return null
  let j = i + 1 + name.length
  if (!/[\s>/]/.test(s[j] || '')) return null
  const attrs = []
  const ATTR = /[^\s"'>/=]+/y
  while (j < to) {
    while (j < to && isSpace(s.charCodeAt(j))) j++
    const c = s[j]
    if (c === '>') return { name, attrs, end: j + 1, selfClose: false }
    if (c === '/' && s[j + 1] === '>') return { name, attrs, end: j + 2, selfClose: true }
    if (c === '{') {
      const e = skipMustache(s, j, to, flavor)
      attrs.push(['{}', s.slice(j, e), 'expr'])
      j = Math.max(e, j + 1)
      continue
    }
    if (c === '@' && flavor === 'blade' && /[a-z]/i.test(s[j + 1] || '')) {
      const d = readName(s, j + 1)
      let e = j + 1 + d.length
      if (s[e] === '(') e = matchClose(s, e) + 1
      attrs.push(['@' + d, s.slice(j + 1 + d.length, e), 'expr'])
      j = e
      continue
    }
    ATTR.lastIndex = j
    const m = ATTR.exec(s)
    if (!m) { j++; continue }
    const an = m[0]
    j += an.length
    let k = j
    while (k < to && isSpace(s.charCodeAt(k))) k++
    if (s[k] !== '=') { attrs.push([an, 'true', 'bool']); continue }
    k++
    while (k < to && isSpace(s.charCodeAt(k))) k++
    if (s[k] === '"' || s[k] === "'") {
      const e = closeQuote(s, k, to, flavor)
      attrs.push([an, s.slice(k + 1, e - 1), 'str'])
      j = e
    } else if (s[k] === '{' && flavor === 'svelte') {
      const e = skipMustache(s, k, to, flavor)
      attrs.push([an, s.slice(k + 1, e - 1), 'expr'])
      j = e
    } else {
      let e = k
      while (e < to && !/[\s>]/.test(s[e])) e++
      attrs.push([an, s.slice(k, e), 'str'])
      j = e
    }
  }
  return null
}

const BLOCK_MARK = { svelte: /\{[#:/@][^}]*\}/g, blade: /(?<![\w@])@[a-z]+(?:\s*\((?:[^()]|\([^()]*\))*\))?/gi }
function addMarkupText(kids, raw, flavor) {
  const re = BLOCK_MARK[flavor]
  let from = 0
  if (re) for (const m of raw.matchAll(re)) {
    addText(kids, raw.slice(from, m.index))
    kids.push({ slot: true, block: /^[{@][#:/@]?[a-z]*/i.exec(m[0])[0].toLowerCase(), text: m[0] })
    from = m.index + m[0].length
  }
  addText(kids, raw.slice(from))
}

function parseMarkup(s, from, to, flavor) {
  const rootNode = { tag: '#root', attrs: [], kids: [], start: from, end: to }
  const open = [rootNode]
  let i = from
  let t = from
  const flush = (e) => { if (e > t) addMarkupText(open[open.length - 1].kids, s.slice(t, e), flavor) }
  while (i < to) {
    const c = s[i]
    if (c === '{' && (s[i + 1] === '{' || s[i + 1] === '!' || flavor === 'svelte')) { i = Math.max(skipMustache(s, i, to, flavor), i + 1); continue }
    if (c !== '<') { i++; continue }
    if (s.startsWith('<!--', i)) { flush(i); const e = s.indexOf('-->', i + 4); i = t = e < 0 ? to : e + 3; continue }
    if (s[i + 1] === '?') { flush(i); const e = s.indexOf('?>', i + 2); i = t = e < 0 ? to : e + 2; continue }
    if (s[i + 1] === '!') { flush(i); const e = s.indexOf('>', i + 2); i = t = e < 0 ? to : e + 1; continue }
    if (s[i + 1] === '/') {
      const e = s.indexOf('>', i + 2)
      if (e < 0 || e > to) { i++; continue }
      const name = s.slice(i + 2, e).trim().toLowerCase()
      let k = open.length - 1
      while (k > 0 && open[k].tag.toLowerCase() !== name) k--
      flush(i)
      if (k > 0) while (open.length > k) open.pop().end = e + 1
      i = t = e + 1
      continue
    }
    if (!/[A-Za-z]/.test(s[i + 1] || '')) { i++; continue }
    const tag = readTag(s, i, to, flavor)
    if (!tag) { i++; continue }
    flush(i)
    const node = { tag: tag.name, attrs: tag.attrs, kids: [], start: i, end: tag.end }
    open[open.length - 1].kids.push(node)
    i = t = tag.end
    const lower = tag.name.toLowerCase()
    if (tag.selfClose || VOID.has(lower)) continue
    if (RAW_TEXT.has(lower)) {
      const re = new RegExp('</' + lower + '\\s*>', 'ig')
      re.lastIndex = i
      const m = re.exec(s)
      node.end = m && m.index < to ? m.index + m[0].length : to
      i = t = node.end
      continue
    }
    open.push(node)
  }
  flush(to)
  while (open.length > 1) open.pop().end = to
  return rootNode
}

function vueTemplate(s) {
  const re = /<(\/?)template\b([^>]*)>/gi
  let depth = 0
  let start = -1
  for (let m = re.exec(s); m; m = re.exec(s)) {
    if (!m[1]) {
      if (/\/\s*$/.test(m[2])) continue
      if (depth === 0) {
        if (/\blang\s*=\s*["'](?!html)/i.test(m[2])) return null
        start = m.index + m[0].length
      }
      depth++
    } else if (depth > 0 && --depth === 0) return [start, m.index]
  }
  return null
}

function parseFile(src, kind) {
  if (kind === 'jsx') {
    const sink = []
    scanJs(src, 0, src.length, sink, false)
    return sink
  }
  if (kind === 'vue') {
    const r = vueTemplate(src)
    return r ? parseMarkup(src, r[0], r[1], 'vue').kids : []
  }
  return parseMarkup(src, 0, src.length, kind).kids
}

function matchClose(s, i) {
  let depth = 0
  for (let j = i; j < s.length; j++) {
    const c = s[j]
    if (c === '"' || c === "'" || c === '`') { j = skipQuoted(s, j, s.length) - 1; continue }
    if (c === '/' && s[j + 1] === '/') { const e = s.indexOf('\n', j); j = e < 0 ? s.length : e; continue }
    if (c === '/' && s[j + 1] === '*') { const e = s.indexOf('*/', j + 2); j = e < 0 ? s.length : e + 1; continue }
    if (c === '(' || c === '[' || c === '{') depth++
    else if (c === ')' || c === ']' || c === '}') { if (--depth === 0) return j }
  }
  return s.length
}

function angleClose(s, i) {
  let depth = 0
  for (let j = i; j < s.length; j++) {
    const c = s[j]
    if (c === '"' || c === "'" || c === '`') { j = skipQuoted(s, j, s.length) - 1; continue }
    if (c === '(' || c === '[' || c === '{') { j = matchClose(s, j); continue }
    if (c === '<') depth++
    else if (c === '>' && s[j - 1] !== '=' && --depth === 0) return j
  }
  return s.length
}

function splitTop(s, seps) {
  const out = []
  let depth = 0
  let angle = 0
  let from = 0
  for (let j = 0; j < s.length; j++) {
    const c = s[j]
    if (c === '"' || c === "'" || c === '`') { j = skipQuoted(s, j, s.length) - 1; continue }
    if (c === '(' || c === '[' || c === '{') depth++
    else if (c === ')' || c === ']' || c === '}') depth--
    else if (c === '<') angle++
    else if (c === '>' && s[j - 1] !== '=' && angle > 0) angle--
    else if (depth === 0 && angle === 0 && seps.includes(c)) { out.push(s.slice(from, j)); from = j + 1 }
  }
  out.push(s.slice(from))
  return out
}

function destructured(body) {
  const names = []
  let rest = false
  for (const item of splitTop(body, ',')) {
    const t = item.trim()
    if (t.startsWith('...')) { rest = true; continue }
    const m = /^['"]?([A-Za-z_$][\w$-]*)/.exec(t)
    if (m) names.push(m[1])
  }
  return { names, rest }
}

function objectKeys(body) {
  const keys = []
  for (const item of splitTop(body, ',')) {
    const m = /^\s*['"]?([A-Za-z_$][\w$-]*)['"]?\s*(?:[:(]|$)/.exec(item)
    if (m) keys.push(m[1])
  }
  return keys
}

function members(body) {
  const names = []
  for (const item of splitTop(body, ';,\n')) {
    const m = /^\s*(?:readonly\s+)?['"]?([A-Za-z_$][\w$-]*)['"]?\s*\??\s*[:(]/.exec(item)
    if (m && !names.includes(m[1])) names.push(m[1])
  }
  return names
}

function declaredType(src, name) {
  const n = name.replace(/\$/g, '\\$')
  const m = new RegExp('\\binterface\\s+' + n + '\\b([^{]*)\\{|\\btype\\s+' + n + '\\b\\s*(?:<[^=]*>)?\\s*=').exec(src)
  if (!m) return null
  if (m[0].endsWith('{')) {
    const s = m.index + m[0].length - 1
    const ext = /\bextends\s+([\s\S]+)$/.exec(m[1])
    return src.slice(s, matchClose(src, s) + 1) + (ext ? ' & ' + ext[1] : '')
  }
  let j = m.index + m[0].length
  const from = j
  for (; j < src.length && j - from < 4000; j++) {
    const c = src[j]
    if (c === '(' || c === '[' || c === '{') { j = matchClose(src, j); continue }
    if (c === ';') break
    if (c === '\n' && !/^\s*[|&<>.{(]/.test(src.slice(j + 1, j + 40)) && !/[=|&<,(:]\s*$/.test(src.slice(from, j))) break
  }
  return src.slice(from, j)
}

function cvaKeys(src, name) {
  const m = new RegExp('\\b(?:const|let|var)\\s+' + name.replace(/\$/g, '\\$') + '\\s*=\\s*cva\\s*\\(').exec(src)
  if (!m) return []
  const call = src.slice(m.index + m[0].length - 1, matchClose(src, m.index + m[0].length - 1) + 1)
  const v = /\bvariants\s*:\s*\{/.exec(call)
  return v ? objectKeys(call.slice(v.index + v[0].length, matchClose(call, v.index + v[0].length - 1))) : []
}

function typeFields(src, text, depth) {
  const out = []
  const push = (n) => { if (!out.includes(n)) out.push(n) }
  let outside = ''
  for (let i = 0; i < text.length; i++) {
    if (text[i] === '{') {
      const e = matchClose(text, i)
      for (const n of members(text.slice(i + 1, e))) push(n)
      i = e
    } else outside += text[i]
  }
  const vp = /VariantProps\s*<\s*typeof\s+([\w$]+)\s*>/.exec(outside)
  if (vp) for (const n of cvaKeys(src, vp[1])) push(n)
  if (depth < 2) for (const m of outside.matchAll(/(?<![.\w$])([A-Z][\w$]*)\b(?!\s*\.)/g)) {
    const body = declaredType(src, m[1])
    if (body) for (const n of typeFields(src, body, depth + 1)) push(n)
  }
  return out
}

function pascal(s) {
  return s.replace(/\.[^.]*$/, '').split(/[^A-Za-z0-9]+/).filter(Boolean).map((w) => w[0].toUpperCase() + w.slice(1)).join('')
}
const kebab = (s) => s.replace(/([a-z0-9])([A-Z])/g, '$1-$2').toLowerCase()
function defaultName(path) {
  const parts = path.replace(/\.[^./]+$/, '').split('/')
  const base = parts.pop()
  return pascal(base === 'index' && parts.length ? parts.pop() : base)
}

function initInfo(s) {
  let off = 0
  let typeText = null
  for (let k = 0; k < 3; k++) {
    const w = /^(?:React\.)?(forwardRef|memo|observer)\s*(?:<([^>]*(?:<[^>]*>[^>]*)*)>)?\s*\(\s*/.exec(s.slice(off))
    if (!w) break
    if (w[1] === 'forwardRef' && w[2]) typeText = splitTop(w[2], ',').slice(1).join(',').trim() || null
    off += w[0].length
  }
  const rest = s.slice(off)
  let m = /^(?:async\s+)?function\b[^(]*\(/.exec(rest)
  if (!m) m = /^(?:async\s*)?(?:<[^>]*>\s*)?\(/.exec(rest)
  if (m) return { paramAt: off + m[0].length - 1, typeText }
  if (/^(?:async\s+)?[A-Za-z_$][\w$]*\s*=>/.test(rest) || off > 0) return { paramAt: null, typeText }
  return null
}

function reactProps(src, d) {
  let props = []
  let rest = false
  let typeText = d.typeText
  if (d.paramAt != null) {
    const close = matchClose(src, d.paramAt)
    const first = (splitTop(src.slice(d.paramAt + 1, close), ',')[0] || '').trim()
    if (first.startsWith('{')) {
      const e = matchClose(first, 0)
      const keys = destructured(first.slice(1, e))
      props = keys.names
      rest = keys.rest
      const ann = first.slice(e + 1).trim()
      if (ann.startsWith(':') && !typeText) typeText = ann.slice(1)
    } else {
      const ann = /^[A-Za-z_$][\w$]*\s*\??\s*:\s*([\s\S]+)$/.exec(first)
      if (ann && !typeText) typeText = ann[1]
    }
  }
  if (typeText && (!props.length || rest)) for (const n of typeFields(src, typeText, 0)) if (!props.includes(n)) props.push(n)
  return { props, rest }
}

function reactComponents(f) {
  const { src } = f
  const defs = new Map()
  const add = (name, at, paramAt, typeText, exported) => {
    const d = defs.get(name)
    if (!d) { defs.set(name, { name, at, paramAt, typeText, exported }); return }
    d.at = Math.min(d.at, at)
    d.exported = d.exported || exported
    d.typeText = d.typeText || typeText
    if (d.paramAt == null) d.paramAt = paramAt
  }
  for (const m of src.matchAll(/(^|[^\w$.])(export\s+(default\s+)?)?(?:async\s+)?function\s*\*?\s*([A-Z][\w$]*)?\s*(?:<[^()]*?>)?\s*\(/g)) {
    const name = m[4] || (m[3] ? defaultName(f.path) : null)
    if (name) add(name, m.index + m[1].length, m.index + m[0].length - 1, null, !!m[2])
  }
  for (const m of src.matchAll(/(^|[^\w$.])(export\s+)?(?:const|let|var)\s+([A-Z][\w$]*)\s*(?::\s*([^=;]+?))?\s*=(?![=>])\s*/g)) {
    const at = m.index + m[0].length
    const info = initInfo(src.slice(at, at + 600))
    if (!info) continue
    const fc = m[4] && /(?:FC|FunctionComponent|VFC|ComponentType)\s*<([\s\S]+)>\s*$/.exec(m[4].trim())
    add(m[3], m.index + m[1].length, info.paramAt == null ? null : at + info.paramAt, (fc && fc[1]) || info.typeText, !!m[2])
  }
  for (const m of src.matchAll(/(^|[^\w$.])(export\s+(default\s+)?)?class\s+([A-Z][\w$]*)\s+extends\s+(?:React\.)?(?:Pure)?Component\s*(?:<\s*([^,>]+))?/g))
    add(m[4], m.index + m[1].length, null, m[5] || null, !!m[2])
  for (const m of src.matchAll(/export\s*\{([^}]*)\}(?!\s*from)/g))
    for (const part of m[1].split(',')) { const d = defs.get(part.trim().split(/\s+as\s+/)[0]); if (d) d.exported = true }
  for (const m of src.matchAll(/export\s+default\s+(?:(?:React\.)?(?:memo|forwardRef|observer)\s*\(\s*)*([A-Z][\w$]*)\b(?!\s*[(.=])/g)) {
    const d = defs.get(m[1])
    if (d) d.exported = true
  }
  const list = [...defs.values()].sort((a, b) => a.at - b.at)
  list.forEach((d, i) => { d.end = i + 1 < list.length ? list[i + 1].at : src.length })
  const out = []
  for (const d of list) {
    if (!d.exported || !f.elements.some((n) => n.start >= d.at && n.start < d.end)) continue
    const p = reactProps(src, d)
    out.push({ name: d.name, tags: [d.name], kind: 'react', path: f.path, line: lineOf(f.starts, d.at), start: d.at, end: d.end, props: p.props, rest: p.rest, file: f })
  }
  return out
}

const scriptOf = (src, keep) => [...src.matchAll(/<script\b([^>]*)>([\s\S]*?)<\/script>/gi)].filter((m) => keep(m[1])).map((m) => m[2]).join('\n')

function literalKeys(text, i) {
  if (text[i] === '[') return [...text.slice(i, matchClose(text, i)).matchAll(/['"]([^'"]+)['"]/g)].map((m) => m[1])
  if (text[i] === '{') return objectKeys(text.slice(i + 1, matchClose(text, i)))
  return []
}

function vueProps(src) {
  const script = scriptOf(src, () => true)
  let m = /\bdefineProps\s*(<)?/.exec(script)
  if (m && m[1]) {
    const s = m.index + m[0].length - 1
    return { props: typeFields(script, script.slice(s + 1, angleClose(script, s)), 0), rest: false }
  }
  if (m) {
    const s = script.indexOf('(', m.index)
    const arg = script.slice(s + 1, matchClose(script, s)).trim()
    return { props: literalKeys(arg, 0), rest: false }
  }
  m = /\bprops\s*:\s*(?=[[{])/.exec(script)
  return { props: m ? literalKeys(script, m.index + m[0].length) : [], rest: false }
}

function svelteProps(src) {
  const script = scriptOf(src, (attrs) => !/context\s*=\s*["']module|\bmodule\b/.test(attrs))
  const props = [...script.matchAll(/\bexport\s+let\s+([A-Za-z_$][\w$]*)/g)].map((m) => m[1])
  let rest = false
  for (const m of script.matchAll(/\blet\s*\{/g)) {
    const s = m.index + m[0].length - 1
    const e = matchClose(script, s)
    if (!/^\s*(?::[^=]+)?=\s*\$props\s*\(/.test(script.slice(e + 1, e + 300))) continue
    const d = destructured(script.slice(s + 1, e))
    props.push(...d.names)
    rest = rest || d.rest
  }
  return { props: [...new Set(props)], rest }
}

function bladeComponent(f) {
  const m = /(?:^|\/)resources\/views\/components\/(.+)\.blade\.php$/.exec(f.path)
  if (!m) return []
  const segs = m[1].split('/')
  const last = segs[segs.length - 1]
  if (segs.length > 1 && (last === 'index' || last === segs[segs.length - 2])) segs.pop()
  const name = 'x-' + segs.join('.')
  const p = /@props\s*\(\s*\[/.exec(f.src)
  const props = p ? splitTop(f.src.slice(p.index + p[0].length, matchClose(f.src, p.index + p[0].length - 1)), ',')
    .map((t) => (/^\s*['"]([\w-]+)['"]/.exec(t) || [])[1]).filter(Boolean) : []
  return [{ name, tags: [name], kind: 'blade', path: f.path, line: 1, start: 0, end: f.src.length, props, rest: false, file: f }]
}

function sfc(f, p) {
  const name = defaultName(f.path)
  return { name, tags: [name, kebab(name)], kind: f.kind, path: f.path, line: 1, start: 0, end: f.src.length, props: p.props, rest: p.rest, file: f }
}

function addTok(set, t) {
  t = t.trim()
  if (t && /^[^\s{}$'"`<>;,]+$/.test(t) && /[a-z]/i.test(t) && !/^\(/.test(t) && !['true', 'false', 'null', 'undefined'].includes(t)) set.add(t)
}

function literalTokens(code, set) {
  for (const m of code.matchAll(/(["'`])((?:\\.|(?!\1)[^\\])*)\1/g)) {
    const before = code.slice(Math.max(0, m.index - 24), m.index)
    const after = code.slice(m.index + m[0].length, m.index + m[0].length + 4)
    if (/[=!]==?\s*$/.test(before) || /^\s*[=!]==?/.test(after) || /(?:^|[{,]\s*)[\w$]+\s*:\s*$/.test(before)) continue
    for (const t of m[2].replace(/\$\{[^}]*\}/g, ' ').split(/\s+/)) addTok(set, t)
  }
}

function classesOf(n) {
  const set = new Set()
  for (const [a, v, k] of n.attrs) {
    if (CLASS_ATTRS.has(a)) {
      if (k === 'bool') continue
      if (k === 'str' && !a.includes(':') && a !== '@class') {
        for (const t of v.replace(/\{\{[\s\S]*?\}\}|\{[^{}]*\}/g, ' ').split(/\s+/)) addTok(set, t)
        for (const m of v.matchAll(/\{\{([\s\S]*?)\}\}|\{([^{}]*)\}/g)) literalTokens(m[1] ?? m[2], set)
      } else literalTokens(v, set)
    } else if (a === '{}') {
      const m = /['"]class['"]\s*=>\s*(['"])([^'"]*)\1/.exec(v)
      if (m) for (const t of m[2].split(/\s+/)) addTok(set, t)
      else if (/->class\s*\(/.test(v)) literalTokens(v.slice(v.indexOf('->class')), set)
    }
  }
  return [...set].sort()
}

const isElement = (n) => !n.slot && n.tag !== '' && n.tag !== '{}' && n.tag !== '#root'
const nodes = []

function index(f, node, parent) {
  node.file = f
  node.parent = parent
  node.id = nodes.length
  nodes.push(node)
  let size = isElement(node) ? 1 : 0
  const parts = []
  for (const k of node.kids) {
    if (k.slot) { parts.push(k.block || '#'); continue }
    index(f, k, node)
    size += k.size
    parts.push(k.key)
  }
  node.size = size
  node.cls = isElement(node) ? classesOf(node) : []
  node.key = hash(node.tag + '.' + node.cls.join('.') + '(' + parts.join(',') + ')')
  node.line = lineOf(f.starts, node.start)
  node.endLine = lineOf(f.starts, Math.max(node.start, node.end - 1))
  if (isElement(node)) f.elements.push(node)
}

function stackOf(paths) {
  const deps = new Set()
  const dirs = new Set([''])
  for (const p of paths) for (let d = dirname(p); d !== '.' && d !== '/' && !dirs.has(d); d = dirname(d)) dirs.add(d)
  for (const d of dirs) {
    try {
      const j = JSON.parse(readFileSync(join(root, d, 'package.json'), 'utf8'))
      for (const k of ['dependencies', 'devDependencies', 'peerDependencies']) for (const n of Object.keys(j[k] || {})) deps.add(n)
    } catch {}
  }
  let laravel = false
  try { laravel = /"laravel\/framework"/.test(readFileSync(join(root, 'composer.json'), 'utf8')) } catch {}
  const frameworks = [['react', 'react'], ['next', 'next'], ['vue', 'vue'], ['nuxt', 'nuxt'], ['svelte', 'svelte'], ['@sveltejs/kit', 'sveltekit'], ['tailwindcss', 'tailwind']]
    .filter(([d]) => deps.has(d)).map(([, n]) => n)
  if (laravel) frameworks.push('laravel')
  return { frameworks, cva: deps.has('class-variance-authority'), tailwindMerge: deps.has('tailwind-merge'), tailwindVariants: deps.has('tailwind-variants') }
}

const files = listFiles(scan).map((p) => (sub ? sub + '/' + p : p))
const parsed = []
for (const path of files) {
  const src = load(path)
  if (src === null) continue
  const kind = kindOf(path)
  const f = { path, kind, src, starts: lineIndex(src), elements: [] }
  f.tops = parseFile(src, kind)
  for (const n of f.tops) if (!n.slot) index(f, n, null)
  parsed.push(f)
}

const tagCounts = new Map()
for (const f of parsed) for (const m of f.src.matchAll(/<([A-Za-z][\w.:-]*)/g)) {
  const names = [m[1]]
  const dot = m[1].indexOf('.')
  if (dot > 0 && f.kind === 'jsx') names.push(m[1].slice(0, dot))
  for (const t of names) {
    let byFile = tagCounts.get(t)
    if (!byFile) tagCounts.set(t, (byFile = new Map()))
    byFile.set(f.path, (byFile.get(f.path) || 0) + 1)
  }
}

const comps = []
for (const f of parsed) {
  const found = f.kind === 'jsx' ? reactComponents(f) : f.kind === 'vue' ? [sfc(f, vueProps(f.src))]
    : f.kind === 'svelte' ? [sfc(f, svelteProps(f.src))] : f.kind === 'blade' ? bladeComponent(f) : []
  comps.push(...found)
}
const nameCount = new Map()
for (const c of comps) nameCount.set(c.name, (nameCount.get(c.name) || 0) + 1)
for (const c of comps) {
  c.uses = 0
  for (const t of new Set(c.tags)) for (const [p, k] of tagCounts.get(t) || []) if (p !== c.path) c.uses += k
  c.shared = nameCount.get(c.name) > 1
}
comps.sort((a, b) => b.uses - a.uses || a.name.localeCompare(b.name))
const byFile = new Map()
for (const c of comps) {
  if (!byFile.has(c.path)) byFile.set(c.path, [])
  byFile.get(c.path).push(c)
}
function ownerOf(n) {
  let best = null
  for (const c of byFile.get(n.file.path) || []) if (n.start >= c.start && n.start < c.end && (!best || c.start > best.start)) best = c
  return best
}
function isTop(n) {
  let p = n.parent
  while (p && !isElement(p)) p = p.parent
  return !p
}

const stack = stackOf(parsed.map((f) => f.path))
const dirCount = new Map()
for (const c of comps) { const k = c.kind + '\t' + dirname(c.path); dirCount.set(k, (dirCount.get(k) || 0) + 1) }
const perKind = new Map()
stack.componentDirs = [...dirCount].sort((a, b) => b[1] - a[1]).map(([k, n]) => ({ dir: k.split('\t')[1], kind: k.split('\t')[0], components: n }))
  .filter((d) => { const seen = perKind.get(d.kind) || 0; perKind.set(d.kind, seen + 1); return seen < 3 })
const FRAMEWORK = { jsx: 'react', vue: 'vue', svelte: 'svelte', blade: 'blade', html: 'html' }

const cap = (s) => s.charAt(0).toUpperCase() + s.slice(1)
const camel = (s) => s.replace(/[-_.:]+([a-z0-9])/gi, (_, c) => c.toUpperCase()).replace(/^[A-Z]/, (c) => c.toLowerCase())
const short = (v) => (v.length > 40 ? v.slice(0, 39) + '…' : v)
const loc = (n) => ({ path: n.file.path, line: n.line, endLine: n.endLine })

function isUtility(tok) {
  const base = tok.split(':').pop().replace(/^!/, '')
  return UTILITY.test(base) || /[[\]/\d]/.test(base)
}
const blockOf = (tok) => tok.split('__')[0].replace(ELEMENT_SUFFIX, '')

function textName(el, ctx) {
  const cls = el.cls.join(' ').toLowerCase()
  for (const [re, name] of [[/price|amount|cost/, 'price'], [/badge|chip|\btag\b/, 'badge'], [/date|time/, 'date'], [/eyebrow|kicker|overline/, 'eyebrow'],
    [/count|value|stat|metric/, 'value'], [/author|byline/, 'author'], [/quote/, 'quote'], [/subtitle/, 'subtitle'], [/name/, 'name'], [/label/, 'label']])
    if (re.test(cls)) return name
  const t = el.tag
  if (/^h[1-6]$/i.test(t)) return ctx.headings++ === 0 ? 'title' : 'subtitle'
  if (/^[A-Z]/.test(t) || t.startsWith('x-')) {
    const bare = t.replace(/^x-/, '').split(/[.:]/).pop()
    if (/(Title|Heading|title|heading)$/.test(bare)) return ctx.headings++ === 0 ? 'title' : 'subtitle'
    if (/(Description|Subtitle|description)$/.test(bare)) return 'description'
    if (/(Button|Link|button|link)$/.test(bare)) return 'label'
    return camel(bare)
  }
  return { p: 'description', a: 'label', button: 'label', label: 'label', li: 'item', td: 'cell', th: 'heading', time: 'date', figcaption: 'caption', blockquote: 'quote', dt: 'term', dd: 'detail' }[t.toLowerCase()] || 'text'
}

function attrName(a, tag) {
  const ev = /^(?:@|v-on:|x-on:|on:)([\w-]+)/.exec(a)
  if (ev) return 'on' + cap(camel(ev[1]))
  const base = a.replace(/^(?:v-bind:|x-bind:|:)/, '')
  if (base === 'src') return tag.toLowerCase() === 'img' ? 'imageSrc' : 'src'
  if (base === 'alt') return 'imageAlt'
  return camel(base)
}

function exprName(raw) {
  const m = /([A-Za-z_$][\w$]*)\s*\??\.\s*(?:map|filter|slice|flatMap|forEach)\s*\(/.exec(raw)
  if (m) return m[1]
  const chain = /^[!\s(]*([A-Za-z_$][\w$]*(?:\??\.[A-Za-z_$][\w$]*)*)/.exec(raw)
  return chain ? chain[1].split(/\??\./).pop() : 'content'
}

function attrText(hit) { return hit[2] === 'bool' ? 'true' : String(hit[1]).trim() }
function distinct(vals) { return [...new Set(vals.filter((v) => v != null).map((v) => v.replace(/\s+/g, ' ').trim()))].slice(0, 3).map(short) }

function inferProps(occ) {
  const props = []
  const used = new Map()
  const name = (base) => { const k = used.get(base) || 0; used.set(base, k + 1); return k ? base + (k + 1) : base }
  const ctx = { headings: 0 }
  const visit = (ns) => {
    const first = ns[0]
    if (isElement(first)) {
      const attrNames = new Set()
      for (const n of ns) for (const [a] of n.attrs) attrNames.add(a)
      for (const a of attrNames) {
        if (CLASS_ATTRS.has(a) || NOT_PROP.test(a.replace(/^(?:v-bind:|x-bind:|:)/, '')) || (a[0] === '@' && first.file.kind === 'blade')) continue
        const vals = ns.map((n) => { const hit = n.attrs.find((x) => x[0] === a); return hit ? attrText(hit) : null })
        if (vals.every((v) => v === vals[0])) continue
        props.push({ name: name(attrName(a, first.tag)), from: first.tag + '[' + a + ']', values: distinct(vals), optional: vals.includes(null) })
      }
    }
    for (let i = 0; i < first.kids.length; i++) {
      const ks = ns.map((n) => n.kids[i])
      if (ks.some((k) => !k)) return
      const k0 = first.kids[i]
      if (k0.block) continue
      if (k0.slot) {
        const vals = ks.map((k) => k.text)
        if (!vals.every((v) => v === vals[0])) props.push({ name: name(textName(first, ctx)), from: (isElement(first) ? first.tag : '{…}') + ' text', values: distinct(vals), optional: false })
      } else if (k0.tag === '{}') {
        const raws = ks.map((k) => k.raw)
        if (!raws.every((v) => v === raws[0])) props.push({ name: name(exprName(raws[0])), from: '{…} with markup', values: distinct(raws), optional: false })
      } else visit(ks)
    }
  }
  visit(occ)
  return props
}

function proposeName(occ, taken) {
  const rootEl = occ[0]
  const tally = new Map()
  const count = (t, w) => tally.set(t, (tally.get(t) || 0) + w)
  for (const o of occ) for (const t of o.cls) if (!isUtility(t) && blockOf(t).length > 1) count(blockOf(t), 3)
  const walkDown = (n) => { for (const k of n.kids) if (!k.slot) { if (isElement(k)) for (const t of k.cls) if (!isUtility(t) && blockOf(t).length > 1) count(blockOf(t), 1); walkDown(k) } }
  walkDown(rootEl)
  let base = [...tally].sort((a, b) => b[1] - a[1])[0]?.[0]
  base = base ? pascal(base) : null
  const role = rootEl.attrs.find((a) => a[0] === 'role' && a[2] === 'str')
  if (!base && role) base = pascal(role[1])
  if (!base) {
    const words = []
    const gather = (n) => { if (isElement(n)) words.push(n.tag.toLowerCase(), ...n.cls.map((c) => c.toLowerCase())); for (const k of n.kids) if (!k.slot) gather(k) }
    gather(rootEl)
    const hay = ' ' + words.join(' ') + ' '
    const hit = KEYWORD_NAMES.find(([re]) => new RegExp('[\\s:_-](' + re + ')').test(hay))
    const tag = rootEl.tag
    const shape = /^[A-Z]/.test(tag) ? tag.split('.').pop() : tag.startsWith('x-') ? pascal(tag.slice(2)) : { li: 'Item', tr: 'Row', a: 'Link', button: 'Button', form: 'Form', section: 'Section', nav: 'Nav', header: 'Header', footer: 'Footer', label: 'Field', figure: 'Figure', table: 'Table', ul: 'List', ol: 'List' }[tag.toLowerCase()]
      || (/\sh[1-6]\s/.test(hay) ? 'Card' : 'Block')
    base = hit ? (shape.endsWith(hit[1]) || hit[1] === shape ? shape : hit[1] + shape) : /^[A-Z]/.test(tag) || tag.startsWith('x-') ? shape + 'Block' : shape
  }
  let name = base
  for (let k = 2; taken.has(name); k++) name = base + k
  taken.add(name)
  return name
}

function describe(n) {
  const c = n.cls.length ? ' class="' + n.cls.slice(0, 6).join(' ') + (n.cls.length > 6 ? ' …' : '') + '"' : ''
  return '<' + n.tag + c + '>'
}

function analyse() {
  const groups = new Map()
  for (const n of nodes) if (isElement(n) && n.size >= minSize && n.tag !== 'template') {
    const k = n.file.kind + ':' + n.key
    let g = groups.get(k)
    if (!g) groups.set(k, (g = []))
    g.push(n)
  }
  const spread = (occ) => occ.length >= 3 || new Set(occ.map((o) => o.file.path)).size >= 2
  const covered = new Set()
  const cover = (n) => { covered.add(n.id); for (const k of n.kids) if (!k.slot) cover(k) }
  const taken = new Set(comps.map((c) => c.name))
  const duplicates = []
  const mergeGroup = new Map()
  for (const all of [...groups.values()].filter(spread).sort((a, b) => b[0].size - a[0].size || b.length - a.length)) {
    const occ = all.filter((o) => !covered.has(o.id))
    if (!spread(occ)) continue
    const owners = occ.map(ownerOf)
    const rooted = [...new Set(occ.filter((o, i) => owners[i] && isTop(o)).map(ownerOf))]
    const existing = rooted[0] || null
    const copies = existing ? occ.filter((o, i) => owners[i] !== existing) : occ
    if (!copies.length) continue
    const action = rooted.length > 1 ? 'merge' : existing ? 'reuse' : 'extract'
    if (action === 'merge') for (const c of rooted) mergeGroup.set(c, rooted)
    const props = inferProps(occ)
    const lines = copies.map((o) => o.endLine - o.line + 1)
    const call = props.length <= 3 ? 1 : props.length + 2
    const body = existing ? 0 : Math.round(lines.reduce((a, b) => a + b, 0) / lines.length) + 4
    const saved = Math.max(0, lines.reduce((a, b) => a + b, 0) - call * copies.length - body)
    for (const o of occ) cover(o)
    duplicates.push({
      name: existing ? existing.name : proposeName(occ, taken),
      action,
      kind: FRAMEWORK[occ[0].file.kind],
      existing: existing ? { path: existing.path, line: existing.line } : null,
      components: action === 'merge' ? rooted.map((c) => ({ name: c.name, path: c.path, line: c.line, uses: c.uses })) : [],
      occurrences: copies.map(loc),
      files: new Set(copies.map((o) => o.file.path)).size,
      elements: occ[0].size,
      root: describe(occ[0]),
      props,
      linesSaved: saved,
      score: saved * copies.length + occ[0].size * copies.length / 100,
    })
  }
  duplicates.sort((a, b) => b.score - a.score)

  const classSets = new Map()
  for (const n of nodes) if (isElement(n) && n.cls.length >= 5 && !covered.has(n.id)) {
    const k = n.cls.join(' ')
    if (!classSets.has(k)) classSets.set(k, { tokens: n.cls, occ: [] })
    classSets.get(k).occ.push(n)
  }
  const variantStyle = stack.cva ? 'cva' : stack.tailwindVariants ? 'tailwind-variants' : stack.tailwindMerge ? 'variant-map' : 'component'
  const classStrings = []
  const claimed = new Set()
  const sets = [...classSets.values()]
  for (const b of sets.filter((s) => s.occ.length >= 3).sort((x, y) => y.occ.length * y.tokens.length - x.occ.length * x.tokens.length)) {
    if (claimed.has(b)) continue
    let core = b.tokens
    const members = [b]
    claimed.add(b)
    for (const s of sets) {
      if (claimed.has(s)) continue
      const inter = core.filter((t) => s.tokens.includes(t))
      if (inter.length >= 5 && s.tokens.length - inter.length <= 4 && core.length - inter.length <= 4) { core = inter; members.push(s); claimed.add(s) }
    }
    const occ = members.flatMap((m) => m.occ)
    classStrings.push({
      classes: core.join(' '),
      count: occ.length,
      occurrences: occ.map(loc),
      variants: members.length > 1 ? members.map((m) => ({ extra: m.tokens.filter((t) => !core.includes(t)).join(' '), count: m.occ.length })) : [],
      suggest: variantStyle,
    })
  }
  classStrings.sort((a, b) => b.count * b.classes.split(' ').length - a.count * a.classes.split(' ').length)

  function shingles(c) {
    const s = new Set()
    for (const n of c.file.elements) if (n.start >= c.start && n.start < c.end) {
      let p = n.parent
      while (p && !isElement(p)) p = p.parent
      s.add((p ? p.tag + '.' + p.cls.join('.') : '^') + '>' + n.tag + '.' + n.cls.join('.'))
    }
    return s
  }
  const tokensOf = (c) => new Set(c.file.elements.filter((n) => n.start >= c.start && n.start < c.end).flatMap((n) => n.cls))
  const shaped = comps.map((c) => ({ c, s: shingles(c) })).filter((x) => x.s.size >= 3).sort((a, b) => a.s.size - b.s.size)
  const nearDuplicates = []
  for (let i = 0; i < shaped.length; i++) for (let j = i + 1; j < shaped.length; j++) {
    const A = shaped[i]
    const B = shaped[j]
    if (A.s.size < 0.8 * B.s.size) break
    if (mergeGroup.has(A.c) && mergeGroup.get(A.c) === mergeGroup.get(B.c)) continue
    let inter = 0
    for (const x of A.s) if (B.s.has(x)) inter++
    const sim = inter / (A.s.size + B.s.size - inter)
    if (sim < 0.8) continue
    const ta = tokensOf(A.c)
    const tb = tokensOf(B.c)
    nearDuplicates.push({
      a: { name: A.c.name, path: A.c.path, line: A.c.line, uses: A.c.uses },
      b: { name: B.c.name, path: B.c.path, line: B.c.line, uses: B.c.uses },
      similarity: Math.round(sim * 100) / 100,
      onlyA: [...ta].filter((t) => !tb.has(t)).slice(0, 6),
      onlyB: [...tb].filter((t) => !ta.has(t)).slice(0, 6),
      propsOnlyA: A.c.props.filter((p) => !B.c.props.includes(p)),
      propsOnlyB: B.c.props.filter((p) => !A.c.props.includes(p)),
    })
  }
  nearDuplicates.sort((x, y) => y.similarity - x.similarity)
  return { duplicates, classStrings, nearDuplicates }
}

const scanned = { dir: sub || '.', files: parsed.length, byKind: {} }
for (const f of parsed) scanned.byKind[f.kind] = (scanned.byKind[f.kind] || 0) + 1
const inventory = comps.map((c) => ({ name: c.name, kind: c.kind, path: c.path, line: c.line, props: c.props, rest: c.rest, uses: c.uses, shared: c.shared }))
const found = inventoryOnly ? null : analyse()
const rows = inventoryOnly && topSet ? inventory.slice(0, top) : inventory

const esc = (s) => String(s).replace(/\|/g, '\\|')
const at = (o) => o.path + ':' + o.line + (o.endLine && o.endLine !== o.line ? '-' + o.endLine : '')
const list = (items, n) => items.slice(0, n).join(', ') + (items.length > n ? ', and ' + (items.length - n) + ' more' : '')
const SUGGEST = {
  cva: 'a cva() variant (class-variance-authority is installed)',
  'tailwind-variants': 'a tv() variant (tailwind-variants is installed)',
  'variant-map': 'a variant map merged with twMerge (tailwind-merge is installed)',
  component: 'a component, or one shared class constant (no variant library is installed)',
}

function inventoryTable(rows) {
  const out = ['| Component | Path | Props | Uses |', '|---|---|---|---|']
  for (const c of rows) {
    const shown = c.props.slice(0, 8).join(', ') + (c.props.length > 8 ? ', …' : '') + (c.rest ? (c.props.length ? ', ' : '') + '...rest' : '')
    out.push('| ' + esc(c.kind === 'blade' ? '<' + c.name + '>' : c.name) + ' | ' + esc(c.path + ':' + c.line) + ' | ' + esc(shown || '-') + ' | ' + c.uses + (c.shared ? ' (name shared)' : '') + ' |')
  }
  return out.join('\n')
}

function markdown() {
  const kinds = Object.entries(scanned.byKind).map(([k, n]) => n + ' ' + k).join(', ')
  const out = ['# Component reuse: ' + root + (sub ? ' (' + sub + ')' : ''), '',
    parsed.length + ' files' + (kinds ? ' (' + kinds + ')' : '') + ', ' + comps.length + ' components'
      + (stack.frameworks.length ? '; stack: ' + stack.frameworks.join(', ') : '')
      + (stack.componentDirs.length ? '; components live in ' + stack.componentDirs.map((d) => d.dir + ' (' + d.components + ' ' + d.kind + ')').join(', ') : '') + '.']
  if (inventoryOnly) {
    out.push('', comps.length ? inventoryTable(rows) : 'No components found.')
    if (rows.length < inventory.length) out.push('', 'And ' + (inventory.length - rows.length) + ' more; --inventory without --top lists every one.')
    return out.join('\n')
  }
  const { duplicates, classStrings, nearDuplicates } = found
  out.push('', '## Repeated markup (' + duplicates.length + ')', '')
  if (!duplicates.length) out.push('None of ' + minSize + ' or more elements in two files or three places.')
  duplicates.slice(0, top).forEach((d, i) => {
    const head = d.action === 'merge' ? 'Merge <' + d.name + '>**: ' + d.components.length + ' components render this markup (' + list(d.components.map((c) => c.name + ' at ' + c.path + ':' + c.line), 4) + ')'
      : d.action === 'reuse' ? 'Use <' + d.name + '>** (exists at ' + d.existing.path + ':' + d.existing.line + '): ' + d.occurrences.length + ' hand-written ' + (d.occurrences.length === 1 ? 'copy' : 'copies')
        : d.name + '**: new component, ' + d.occurrences.length + ' copies in ' + d.files + (d.files === 1 ? ' file' : ' files')
    out.push((i + 1) + '. **' + head
      + (d.linesSaved ? ', about ' + d.linesSaved + ' lines saved' : ', no net lines saved (one source instead of ' + d.occurrences.length + ')'))
    out.push('   - at ' + list(d.occurrences.map(at), 6))
    out.push('   - root ' + d.root + ', ' + d.elements + ' elements')
    if (d.props.length) out.push('   - props: ' + d.props.slice(0, 8).map((p) => '`' + p.name + '` (' + p.from + (p.optional ? ', optional' : '') + ': ' + p.values.map((v) => JSON.stringify(v)).join(' | ') + ')').join('; ')
      + (d.props.length > 8 ? '; and ' + (d.props.length - 8) + ' more (--json lists them)' : ''))
  })
  out.push('', '## Repeated class strings (' + classStrings.length + ')', '')
  if (!classStrings.length) out.push('None of five or more classes in three places.')
  classStrings.slice(0, top).forEach((c, i) => {
    out.push((i + 1) + '. `' + c.classes + '` x' + c.count + ' -> ' + SUGGEST[c.suggest])
    if (c.variants.length) out.push('   - variants: ' + c.variants.map((v) => (v.extra ? '`' + v.extra + '`' : '(base only)') + ' x' + v.count).join(', '))
    out.push('   - at ' + list(c.occurrences.map(at), 5))
  })
  out.push('', '## Near-duplicate components (' + nearDuplicates.length + ')', '')
  if (!nearDuplicates.length) out.push('No two components share 80% of their markup shape.')
  nearDuplicates.slice(0, top).forEach((p, i) => {
    out.push((i + 1) + '. ' + p.a.name + ' (' + p.a.path + ':' + p.a.line + ', ' + p.a.uses + ' uses) and ' + p.b.name + ' (' + p.b.path + ':' + p.b.line + ', ' + p.b.uses + ' uses): '
      + Math.round(p.similarity * 100) + '% the same shape')
    const diff = []
    if (p.onlyA.length || p.onlyB.length) diff.push('classes only in ' + p.a.name + ': ' + (p.onlyA.join(' ') || '-') + '; only in ' + p.b.name + ': ' + (p.onlyB.join(' ') || '-'))
    if (p.propsOnlyA.length || p.propsOnlyB.length) diff.push('props only in ' + p.a.name + ': ' + (p.propsOnlyA.join(', ') || '-') + '; only in ' + p.b.name + ': ' + (p.propsOnlyB.join(', ') || '-'))
    if (diff.length) out.push('   - ' + diff.join('. '))
  })
  const shown = Math.max(top * 2, 20)
  out.push('', '## Inventory (' + comps.length + ')', '', comps.length ? inventoryTable(inventory.slice(0, shown)) : 'No components found.')
  if (comps.length > shown) out.push('', 'And ' + (comps.length - shown) + ' more; --inventory lists every one.')
  return out.join('\n')
}

if (json) {
  const report = { root, scanned, stack, inventory: rows }
  if (found) {
    report.duplicates = found.duplicates.slice(0, top)
    report.classStrings = found.classStrings.slice(0, top)
    report.nearDuplicates = found.nearDuplicates.slice(0, top)
    report.totals = { duplicates: found.duplicates.length, classStrings: found.classStrings.length, nearDuplicates: found.nearDuplicates.length }
  }
  process.stdout.write(JSON.stringify(report, null, 2) + '\n')
} else process.stdout.write(markdown() + '\n')
