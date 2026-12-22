// site-engines.mjs — site-check.py's Firefox and WebKit: --which names the engines the project's Playwright (chromium.mjs's resolution) has a browser for; --run opens each page at each width in them, runs site-check.js after axe-core and prints one JSON line per page, width and engine.
// Misses: Chromium (site-check.py drives it over DevTools); an engine whose browser Playwright has not installed; it installs and downloads nothing.
// Why, limits, history: rationale/derivations/plugin-design-kit.md § plugins/design-kit/scripts/site-engines.mjs
import { existsSync, readFileSync } from 'node:fs'
import { join } from 'node:path'
import { loadPlaywright } from './chromium.mjs'

const ENGINES = ['firefox', 'webkit']
const line = (e) => String((e && e.message) || e).split('\n')[0].slice(0, 300)
const print = (o) => process.stdout.write(JSON.stringify(o) + '\n')

function which(project) {
  let pw, name
  try {
    ({ pw, name } = loadPlaywright(project))
  } catch {
    return { engines: [], why: `no Playwright resolvable from ${project} or NODE_PATH (playwright, playwright-core, @playwright/test)` }
  }
  const has = (e) => { try { return existsSync(pw[e].executablePath()) } catch { return false } }
  return { engines: ENGINES.filter(has), missing: ENGINES.filter((e) => !has(e)), via: name }
}

async function measure(browser, engine, url, n, width, spec, probe, axe) {
  const run = { engine, url, width, console: [], exceptions: [], failed: [] }
  const origin = new URL(url).origin
  const height = spec.heights[String(width)]
  const context = await browser.newContext({ viewport: { width, height } })
  try {
    const page = await context.newPage()
    page.on('console', (m) => { if (m.type() === 'error' || m.type() === 'assert') run.console.push(line(m.text() || 'console.error()')) })
    page.on('pageerror', (e) => run.exceptions.push(line(e)))
    page.on('response', (r) => {
      if (r.status() < 400 || new URL(r.url()).origin !== origin) return
      if (r.request().isNavigationRequest() && r.frame() === page.mainFrame()) return
      const u = new URL(r.url())
      run.failed.push(`HTTP ${r.status()} ${u.pathname}${u.search}`)
    })
    const resp = await page.goto(url, { waitUntil: 'load', timeout: spec.load_ms })
    run.status = resp ? resp.status() : null
    if (axe) await page.evaluate(axe)
    const p = await page.evaluate(probe)
    run.probe = p
    if (p && /^(text\/html|application\/xhtml\+xml)$/.test(p.type)) {
      const w = Math.round(Math.min(Math.max(width, p.sideways ? p.scrollWidth : width), 2 * width))
      const h = Math.round(Math.min(Math.max(height, p.height || 0), spec.cap))
      run.shot = join(spec.raw, `${n}-${engine}-${width}.png`)
      await page.screenshot({ path: run.shot, fullPage: true, clip: { x: 0, y: 0, width: w, height: h }, timeout: 60000 })
      run.drawn = [w, h]
    }
  } catch (e) {
    run.error = line(e)
  } finally {
    await context.close().catch(() => {})
  }
  return run
}

async function run(spec) {
  const { pw } = loadPlaywright(spec.project)
  const probe = readFileSync(spec.probe, 'utf8')
  const axe = spec.axe ? readFileSync(spec.axe, 'utf8') : null
  for (const engine of spec.engines.filter((e) => ENGINES.includes(e))) {
    let browser
    try {
      browser = await pw[engine].launch({ headless: true })
    } catch (e) {
      print({ engine, unstarted: (/\[err\] ([^\n]+)/.exec(String(e && e.message)) || [])[1]?.slice(0, 300) || line(e) })
      continue
    }
    try {
      for (const [n, url] of spec.pages.entries()) for (const width of spec.widths) print(await measure(browser, engine, url, n, width, spec, probe, axe))
    } finally {
      await browser.close().catch(() => {})
    }
  }
}

const [mode, arg] = process.argv.slice(2)
if (mode === '--which') print(which(arg || process.cwd()))
else if (mode === '--run') await run(JSON.parse(readFileSync(arg, 'utf8')))
else { process.stderr.write('usage: site-engines.mjs --which <project> | --run <spec.json>\n'); process.exit(2) }
