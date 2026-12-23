// frame.js — inlined first in each page serve.py answers under /_c/: stands in for localStorage and sessionStorage (256 KB each, the frame's own /_c/<seg> cut from keys), in memory on a static page and, framed, seeded from window.name and mirrored to the viewer; framed, names each document at random in its ready, in every request and in its answer to the viewer's ping; asks the viewer for /_feedback, /_checks, /_versions.json and /_restore under ids that start at random in each document, mirrors storage at most every 125 ms, gives /events a stand-in only the viewer opens, and sends a framed page opened as its own window to its page URL.
// Misses: a page can undo or imitate all of it (the viewer and the policy are the boundary); XMLHttpRequest, sendBeacon and forms to the four routes; a write in the 125 ms before the viewer removes the frame; a page path over 256 characters gets no hello; a page that navigates its frame hands the next page its storage until the viewer follows.
// Why, limits, history: rationale/derivations/plugin-taskmaster.md § plugins/taskmaster/skills/visual-decisions/assets/frame.js
(function () {
  if (window.__tmFrame) return;
  const at = /^(\/_c\/[\w-]{22}\.[\w-]+(\.s)?)\//.exec(location.pathname);
  if (!at) return;
  const own = at[1], framed = !at[2], viewer = window.parent, home = location.origin;
  Object.defineProperty(window, '__tmFrame', { value: Object.freeze({ framed: framed }) });
  if (framed && viewer === window) {
    stop(); // ends the parser: no page script runs
    return location.replace(home + location.pathname.slice(own.length) + location.search + location.hash);
  }
  const [later, cancel, real] = [setTimeout, clearTimeout, fetch].map((f) => f.bind(window));
  const { Response, Request, URL, TextEncoder, DOMException, EventTarget, Event, MessageEvent } = window, RealSource = window.EventSource;
  const send = (t, data) => viewer.postMessage(Object.assign({ tm: 1, t: t }, data), home);
  const doc = Array.from(crypto.getRandomValues(new Uint8Array(8)), (b) => b.toString(16).padStart(2, '0')).join('');
  if (framed) {
    let page = '';
    try { page = decodeURIComponent(location.pathname.slice(own.length + 1)); } catch (e) { /* not UTF-8: the viewer drops no page */ }
    send('ready', { page: page, doc: doc });
  }

  const CAP = 256 * 1024, AREAS = ['local', 'session'];
  const maps = { local: new Map(), session: new Map() };
  const waiting = { local: new Map(), session: new Map() }, cleared = { local: false, session: false };
  let timer = 0;
  function flush() {
    cancel(timer); timer = 0;
    for (const area of AREAS) {
      if (cleared[area]) send('store', { area: area, clear: true, items: [...waiting[area]] });
      else if (waiting[area].size) send('store', { area: area, items: [...waiting[area]] });
      cleared[area] = false; waiting[area].clear();
    }
  }
  function mirror(area, k, v) {
    if (!framed) return;
    if (k === undefined) { waiting[area].clear(); cleared[area] = true; } else waiting[area].set(k, v);
    if (!timer) timer = later(flush, 125); // 8 a second an area, so an unload's flush fits in the viewer's 20
  }
  function storage(area) {
    const map = maps[area];
    const short = (k) => String(k).split(own).join('');
    const cost = (k) => (map.has(k) ? k.length + map.get(k).length : 0);
    const keys = () => [...map.keys()];
    let size = 0;
    for (const k of keys()) size += cost(k);
    const api = {
      get length() { return map.size; },
      key: (i) => { const k = keys()[i]; return k === undefined ? null : k; },
      getItem: (k) => { const v = map.get(short(k)); return v === undefined ? null : v; },
      setItem(k, v) {
        k = short(k); v = String(v);
        const next = size - cost(k) + k.length + v.length;
        if (next > CAP || k.length > 256) throw new DOMException('over 256 KB in this storage, or a key over 256 characters', 'QuotaExceededError');
        size = next; map.set(k, v); mirror(area, k, v);
      },
      removeItem(k) {
        k = short(k);
        if (!map.has(k)) return;
        size -= cost(k); map.delete(k); mirror(area, k, null);
      },
      clear() { size = 0; map.clear(); mirror(area); },
    };
    const has = (k) => typeof k === 'string' && !(k in api) && map.has(short(k));
    return new Proxy(api, {
      get: (t, k) => (has(k) ? t.getItem(k) : t[k]),
      set: (t, k, v) => (t.setItem(k, v), true),
      has: (t, k) => k in t || has(k),
      deleteProperty: (t, k) => (t.removeItem(k), true),
      ownKeys: keys,
      getOwnPropertyDescriptor: (t, k) => (has(k) ? { value: t.getItem(k), writable: true, enumerable: true, configurable: true } : undefined),
    });
  }
  if (framed) {
    try {
      const from = JSON.parse(window.name);
      if (from && from.tm === 1) for (const area of AREAS) for (const [k, v] of Object.entries(from[area] || {})) if (typeof v === 'string') maps[area].set(k, v);
    } catch (e) { /* no seed: the page starts empty */ }
  }
  const stand = (name, value) => Object.defineProperty(window, name, { get: () => value });
  stand('localStorage', storage('local'));
  stand('sessionStorage', storage('session'));
  if (!framed) return;

  function leave() {
    flush();
    window.name = JSON.stringify({ tm: 1, local: Object.fromEntries(maps.local), session: Object.fromEntries(maps.session) }); // seeds the page's own reload
  }
  // beforeunload too: Chrome's pagehide messages name no source
  addEventListener('beforeunload', leave, true);
  addEventListener('pagehide', leave, true);

  const ROUTES = ['/_feedback', '/_checks', '/_versions.json', '/_restore'];
  const pending = new Map(), queued = [];
  // a random start, so a late answer meant for the document before this one names none of its ids
  let greeted = false, last = crypto.getRandomValues(new Uint32Array(1))[0] % 2147483647;
  const failed = (why) => new TypeError('Failed to fetch: ' + why);
  const aborted = () => new DOMException('The operation was aborted.', 'AbortError');
  window.fetch = function (input, init) {
    let u;
    try { u = new URL(input instanceof Request ? input.url : String(input), document.baseURI); } catch (e) { return real(input, init); }
    const method = String((init && init.method) || (input instanceof Request ? input.method : 'GET')).toUpperCase();
    if (u.protocol !== location.protocol || u.host !== location.host || !ROUTES.includes(u.pathname) || (method !== 'GET' && method !== 'POST')) return real(input, init);
    const signal = (init && init.signal) || (input instanceof Request ? input.signal : null);
    return new Promise((resolve, reject) => {
      // an abort rejects the page's promise; the request the viewer holds stays held
      if (signal && signal.aborted) return reject(aborted());
      if (signal) signal.addEventListener('abort', () => reject(aborted()), { once: true });
      (method === 'GET' ? Promise.resolve(null) : new Request(input, init).text()).then((body) => {
        if (u.search.length > 2049) throw failed('a query over 2048 characters');
        if (body !== null && new TextEncoder().encode(body).length > 8192) throw failed('a body over 8192 bytes');
        last = last % 2147483647 + 1;
        const ask = { id: last, method: method, path: u.pathname, query: u.search.slice(1), body: body, doc: doc };
        pending.set(ask.id, { resolve: resolve, reject: reject });
        if (greeted) return send('req', ask);
        queued.push(ask);
        later(() => { if (!greeted && pending.delete(ask.id)) reject(failed('no viewer answered in 2 s')); }, 2000);
      }).catch(reject);
    });
  };
  function answer(m) {
    const p = pending.get(m.id);
    if (!p) return;
    pending.delete(m.id);
    if (m.status < 200 || m.status > 599) return p.reject(failed('the viewer could not reach the server'));
    const empty = m.status === 204 || m.status === 205 || m.status === 304;
    p.resolve(new Response(empty ? null : JSON.stringify(m.body), { status: m.status, headers: { 'Content-Type': 'application/json' } }));
  }

  const CONNECTING = 0, OPEN = 1, CLOSED = 2, sources = new Set();
  let live = false;
  const key = () => { try { return decodeURIComponent(location.pathname).replace(/^\/+/, ''); } catch (e) { return ''; } };
  function fire(s, e) {
    s.dispatchEvent(e);
    const on = s['on' + e.type];
    if (typeof on === 'function') on.call(s, e);
  }
  function open(s) {
    if (s.readyState !== CONNECTING) return;
    s.readyState = OPEN;
    fire(s, new Event('open'));
  }
  class Source extends EventTarget {
    constructor(url) {
      super();
      Object.assign(this, { url: url, withCredentials: false, readyState: CONNECTING, onopen: null, onmessage: null, onerror: null });
      sources.add(this);
      if (live) later(() => open(this)); // after the page has added its listeners
    }
    close() { this.readyState = CLOSED; sources.delete(this); }
  }
  Object.assign(Source, { CONNECTING: CONNECTING, OPEN: OPEN, CLOSED: CLOSED });
  window.EventSource = function EventSource(url, options) {
    let u = null;
    try { u = new URL(String(url), document.baseURI); } catch (e) { /* the real one throws as it would */ }
    if (u && u.protocol === location.protocol && u.host === location.host && u.pathname === '/events') return new Source(u.href);
    return new RealSource(url, options);
  };

  const isId = (n) => Number.isInteger(n) && n >= 1 && n <= 2147483647;
  const HANDLERS = new Map([
    ['hello', [() => true, () => { greeted = true; for (const ask of queued.splice(0)) if (pending.has(ask.id)) send('req', ask); }]],
    ['res', [(m) => isId(m.id) && Number.isInteger(m.status) && 'body' in m, answer]],
    ['ping', [(m) => isId(m.n), (m) => send('pong', { n: m.n, doc: doc })]],
    ['events', [(m) => typeof m.open === 'boolean', (m) => { if (!m.open) return; live = true; for (const s of [...sources]) open(s); }]],
    ['checked', [() => true, () => { for (const s of [...sources]) if (s.readyState === OPEN) fire(s, new MessageEvent('checked', { data: key() })); }]],
    // the refused key goes again with the area's next store message
    ['storefull', [(m) => AREAS.includes(m.area) && typeof m.k === 'string', (m) => { if (maps[m.area].has(m.k)) waiting[m.area].set(m.k, maps[m.area].get(m.k)); }]],
  ]);
  addEventListener('message', (e) => {
    const m = e.data;
    if (e.source !== viewer || !m || m.tm !== 1) return;
    e.stopImmediatePropagation();
    const [fits, act] = HANDLERS.get(m.t) || [];
    if (fits && fits(m)) act(m);
  }, true);
})();
