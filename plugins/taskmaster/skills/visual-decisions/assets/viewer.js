// viewer.js — serve.py's /_viewer.js: frames its page (body data-page) in a sandboxed iframe that fills the window, laid out before its src is set and named with what the page stored in this tab, under the page's title and data-URL icon; answers each ready from its frame with hello, reads /_feedback and /_checks for its own page and /_versions.json as asked, refuses a wrong method with 405, keeps the frame's storage under tm-store: and tm-sess: (256 KB a store, 20 messages a second) and says in the bar when it cannot, and drops a message of another window or shape and any but store past 50 a second.
// Misses: a page that writes past 20 store messages a second loses the rest; two tabs of one page overwrite each other's keys; the storage of deleted pages is never pruned.
// Why, limits, history: rationale/derivations/plugin-taskmaster.md § plugins/taskmaster/skills/visual-decisions/assets/viewer.js
(() => {
  const page = document.body.dataset.page;
  const make = (tag, props) => Object.assign(document.createElement(tag), props);
  const CAP = 256 * 1024;
  const SANDBOX = 'allow-scripts allow-forms allow-modals allow-downloads';
  const ROUTES = ['/_feedback', '/_checks', '/_versions.json', '/_restore'];
  const GETS = ['/_feedback', '/_checks', '/_versions.json'], POSTS = ['/_feedback', '/_restore'];
  const FULL = "Storage is full; this page's saved choices are not kept";

  const bar = make('div', { id: 'tm-bar', hidden: true });
  bar.setAttribute('role', 'region');
  bar.setAttribute('aria-label', 'Waiting for you');
  const text = make('p', { id: 'tm-bar-text' }), mark = make('span', { id: 'tm-bar-mark' }), acts = make('div', { id: 'tm-bar-acts' }), live = make('p', { id: 'tm-live' });
  live.setAttribute('aria-live', 'polite');
  bar.append(text, mark, acts, live);
  document.body.append(bar);
  /** Shows the bar while it holds a line or a button. */
  function fit() { bar.hidden = !(text.textContent || live.textContent || acts.childElementCount); }
  function say(line) { live.textContent = line; fit(); }

  // the latest /_page answer; the project of the first; the iframe; its document's count of ready messages; the ids of the requests that document has open
  let at = null, project = null, frame = null, instance = 0;
  const asked = new Set();

  const coded = (s) => s.replace(/[%:]/g, encodeURIComponent);
  const store = (area) => (area === 'local' ? localStorage : sessionStorage);
  const prefix = (area) => (area === 'local' ? 'tm-store:' : 'tm-sess:') + project + ':' + coded(page) + ':';
  /** This page's entries in one of the viewer's own storages; none where the browser keeps no site data. */
  function entries(area) {
    const out = new Map();
    try {
      const s = store(area), p = prefix(area);
      for (let i = 0; i < s.length; i++) {
        const name = s.key(i);
        if (name.startsWith(p)) out.set(name.slice(p.length), s.getItem(name));
      }
    } catch (e) { /* no site data: the page starts empty */ }
    return out;
  }
  function keep(m) {
    const have = entries(m.area), p = prefix(m.area);
    let size = 0;
    for (const [k, v] of have) size += k.length + v.length;
    for (const [k, v] of m.clear ? [...have.keys()].map((k) => [k, null]) : m.items) {
      const was = have.has(k) ? k.length + have.get(k).length : 0, cost = v === null ? 0 : k.length + v.length;
      try {
        if (size - was + cost > CAP) throw new RangeError('past 256 KB');
        if (v === null) store(m.area).removeItem(p + k); else store(m.area).setItem(p + k, v);
        size += cost - was;
        if (v === null) have.delete(k); else have.set(k, v);
      } catch (e) {
        if (v === null) continue;
        tell('storefull', { area: m.area, k: k });
        say(FULL);
      }
    }
  }

  const ASK = '/_page?page=' + encodeURIComponent(page) + '&query=' + encodeURIComponent(location.search.slice(1)); // /_page puts this query, without key and static, on src
  function build() {
    if (frame) frame.remove();
    frame = make('iframe', { id: 'tm-frame', title: at.title });
    frame.setAttribute('sandbox', SANDBOX);
    frame.setAttribute('allow', 'clipboard-write');
    frame.name = JSON.stringify({ tm: 1, local: Object.fromEntries(entries('local')), session: Object.fromEntries(entries('session')) });
    document.body.prepend(frame);
    frame.getBoundingClientRect(); // laid out first, so the page's first script sees the window's size
    frame.src = at.src + location.hash;
    instance = 0;
    asked.clear();
    if (live.textContent === FULL) say('');
  }
  function tell(t, data) { if (frame) frame.contentWindow.postMessage(Object.assign({ tm: 1, t: t }, data), '*'); } // a null origin takes no other target
  function dress() {
    document.title = at.title;
    const old = document.querySelector('link[rel~="icon"]');
    if (old) old.remove();
    if (at.icon) document.head.append(make('link', { rel: 'icon', href: at.icon }));
  }

  /** What answers request id of the frame's current document: nothing once another document, or another frame, is there. */
  function answerer(id) {
    const of = { frame: frame, instance: instance };
    asked.add(id);
    return (status, body) => {
      if (of.frame !== frame || of.instance !== instance) return;
      asked.delete(id);
      tell('res', { id: id, status: status, body: body });
    };
  }
  async function read(m, done) {
    const q = new URLSearchParams(m.query);
    if (m.path !== '/_versions.json') q.set('page', page);
    const asks = m.path === '/_versions.json' ? m.query : q.toString();
    try {
      const r = await fetch(m.path + (asks && '?' + asks), { cache: 'no-store', signal: AbortSignal.timeout(10000) });
      const got = await r.text();
      let body = null;
      try { body = JSON.parse(got); } catch (e) { /* not JSON: null */ }
      done(r.status, body);
    } catch (e) {
      done(0, null); // no answer in 10 s or none at all: the frame rejects as a failed fetch
    }
  }
  function ready() {
    instance++;
    asked.clear();
    tell('hello', {});
  }
  function req(m) {
    if (asked.has(m.id)) return;
    const done = answerer(m.id);
    if (m.method === 'GET' ? !GETS.includes(m.path) : !POSTS.includes(m.path)) return done(405, { error: 'method not allowed' });
    if (m.method === 'GET') read(m, done);
  }

  const isId = (n) => Number.isInteger(n) && n >= 1 && n <= 2147483647;
  const isItem = (i) => Array.isArray(i) && i.length === 2 && typeof i[0] === 'string' && i[0].length <= 256 && (i[1] === null || typeof i[1] === 'string');
  const SHAPES = new Map([
    ['ready', [(m) => typeof m.page === 'string' && m.page.length <= 256, ready]],
    ['store', [(m) => (m.area === 'local' || m.area === 'session') && (m.clear === true ? !('items' in m) : !('clear' in m) && Array.isArray(m.items) && m.items.every(isItem)), keep]],
    ['req', [(m) => isId(m.id) && (m.method === 'GET' || m.method === 'POST') && ROUTES.includes(m.path) && typeof m.query === 'string' && m.query.length <= 2048
      && (m.body === null || typeof m.body === 'string' && new TextEncoder().encode(m.body).length <= 8192), req]],
  ]);
  const paced = { store: [], other: [] };
  /** Room for one more message of this kind in the last second, at most most of them. */
  function spare(kind, most) {
    const now = performance.now(), times = paced[kind];
    while (times.length && now - times[0] >= 1000) times.shift();
    if (times.length >= most) return false;
    times.push(now);
    return true;
  }
  addEventListener('message', (e) => {
    const m = e.data;
    if (!frame || e.source !== frame.contentWindow || !m || m.tm !== 1) return;
    const [fits, act] = SHAPES.get(m.t) || [];
    if (fits && fits(m) && (m.t === 'store' ? spare('store', 20) : spare('other', 50))) act(m);
  });

  async function show() {
    const r = await fetch(ASK, { cache: 'no-store' }).catch(() => null);
    const answer = r && r.ok ? await r.json().catch(() => null) : null;
    if (!answer) return;
    at = answer;
    if (project === null) project = at.project;
    dress();
    build();
  }
  show();
})();
