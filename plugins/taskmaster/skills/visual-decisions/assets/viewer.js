// viewer.js — serve.py's /_viewer.js: frames its page (body data-page) in a sandboxed iframe that fills the window, laid out before its src is set and named with what the page stored in this tab, under the page's title and data-URL icon; answers each ready from its frame with hello, reads /_feedback and /_checks for its own page and /_versions.json as asked, refuses a wrong method with 405, keeps the frame's storage under tm-store: and tm-sess: (256 KB a store, 20 messages a second) and says in the bar when it cannot, opens /events, where a change of its page builds a new frame from a new /_page and a checked tells the frame, after it opens and after each ready the frame hears it is open; a stopped server is said at the top and asked again at 1 to 30 s, then the frame rebuilt, or the viewer reloaded when the server's version changed (what waits dropped, a post on its way answered first); a stream refused before it opened is said once; another project at the address, or a frame that tried another site, gets a pane; a ready naming another page is followed only on the user's activation, else offered; a back-forward cache return rebuilds the frame; each frame takes the focus at its first ready; service workers at the address are unregistered; holds a pick, a note or a restore the page asks for in the bar, its line drawn from the request with hidden characters as \u{XXXX} and a note whole to the 2000 code points serve.py keeps, a newer one replacing it (409, Updated), and posts it only on Send, with the viewer's page, project and a cid, saying the server's refusal or Not sent with Send again, or answers 409 on Discard, 400 for a request it cannot read and, on another device, 403 with no bar; takes a press of Send pick, Send note, Restore, Send again, Discard or Open only 600 ms or more after the bar last appeared or changed, the window was resized, the tab came back, the window regained focus or fullscreen ended (the time in body data-consent); drops what a frame held once that frame is rebuilt, replaced or loads a second document, with the frame client or without, nothing sent; says each held line, bar line and top line in one status region outside the bar; gives a bar of a line alone Dismiss, a pane's Reload page the focus, and the page the focus after a key closed the bar; and drops a message of another window or shape and any but store past 50 a second, answering a request among them 400 or 429.
// Misses: a store message past 20 a second is lost, which the frame client reaches only by an unload's flush in a busy second; two tabs of one page overwrite each other's keys; the storage of deleted pages is never pruned; a stream refused for up to 30 s after a tab of the port closed (serve.py holds a closed tab's until a write to it fails); a page that navigates itself at every load is rebuilt again and again; whether Chrome keeps the viewer in its back-forward cache; a confirmed row's element, context and console, which the bar does not show (page data); a reload of the tab drops what waits; a window that lost the focus for under 100 ms; a page's alert loop can keep the bar from acting; a post already on its way when its frame goes is not unsent; a Send pressed while the frame loads another document still sends what the last one held, and what such a document asks for before its load is dropped at it; a document after a first one that left before its load is not noticed; a read the last document asked for can be answered into a document without the frame client.
// Why, limits, history: rationale/derivations/plugin-taskmaster.md § plugins/taskmaster/skills/visual-decisions/assets/viewer.js
(() => {
  const page = document.body.dataset.page;
  const make = (tag, props) => Object.assign(document.createElement(tag), props);
  const CAP = 256 * 1024;
  const SANDBOX = 'allow-scripts allow-forms allow-modals allow-downloads';
  const ROUTES = ['/_feedback', '/_checks', '/_versions.json', '/_restore'];
  const GETS = ['/_feedback', '/_checks', '/_versions.json'], POSTS = ['/_feedback', '/_restore'];
  const FULL = "Storage is full; this page's saved choices are not kept";
  const LOOK = /^[A-Za-z0-9 _-]{1,24}$/; // serve.py's LOOK_NAME
  const NOTE_MAX = 2000; // code points of a note serve.py keeps
  const isObject = (o) => Object.prototype.toString.call(o) === '[object Object]';
  const UNREAD = { recorded: false, error: 'the preview bar could not read this request' };
  const REPLACED = { recorded: false, error: 'Replaced by a newer request; nothing was sent' };
  const DISCARDED = { recorded: false, error: 'Discarded in the preview bar; nothing was sent' };
  const newCid = () => Array.from(crypto.getRandomValues(new Uint8Array(8)), (b) => b.toString(16).padStart(2, '0')).join('');
  // Chrome before 103, Firefox before 100 and Safari before 16 have no AbortSignal.timeout: a timer aborts in its place, as in shell.html
  function timeLimit(ms) {
    if (AbortSignal.timeout) return AbortSignal.timeout(ms);
    const limit = new AbortController();
    setTimeout(() => limit.abort(), ms);
    return limit.signal;
  }

  const bar = make('div', { id: 'tm-bar', hidden: true });
  bar.setAttribute('role', 'region');
  bar.setAttribute('aria-label', 'Waiting for you');
  const text = make('p', { id: 'tm-bar-text' }), mark = make('span', { id: 'tm-bar-mark' }), acts = make('div', { id: 'tm-bar-acts' }), live = make('p', { id: 'tm-live' });
  bar.append(text, mark, acts, live);
  const status = make('p', { id: 'tm-status' }); // the one live region: present and in the tree from load, so its first line is read out
  status.setAttribute('role', 'status');
  document.body.append(bar, status);
  // the time from which a press of a consent button counts; the harness reads it as body data-consent
  let actsFrom = 0, holds = 0, painting = 0;
  document.body.dataset.consent = '0';
  function holdOff() {
    holds++;
    actsFrom = Infinity;
    document.body.dataset.consent = 'Infinity';
    painting ||= requestAnimationFrame(() => { // one at a time: a hidden tab runs none
      painting = 0;
      const mine = holds;
      setTimeout(() => { // what changed is painted by then
        if (mine !== holds) return;
        actsFrom = performance.now() + 600;
        document.body.dataset.consent = String(actsFrom);
      });
    });
  }
  /** A consent button: act runs on a click, Enter or Space made 600 ms or more after what the last holdOff() was for was painted. */
  function guard(control, act) {
    control.onclick = (e) => { if (e.timeStamp >= actsFrom) act(e); };
    return control;
  }
  new MutationObserver(holdOff).observe(bar, { attributes: true, characterData: true, childList: true, subtree: true });
  addEventListener('resize', holdOff);
  document.addEventListener('visibilitychange', holdOff);
  document.addEventListener('fullscreenchange', holdOff);
  let away = false;
  // not the focus event: the window gets one when the focus leaves the frame too, and none when it comes back with the focus in the frame
  setInterval(() => {
    const here = document.hasFocus();
    if (away || !here) holdOff();
    away = !here;
  }, 100);
  const top = make('p', { id: 'tm-top', hidden: true });
  const paneText = make('p'), toGallery = make('a', { href: '/gallery/', textContent: 'Back to the gallery', hidden: true });
  const paneActs = make('div'), paneBox = make('div', { id: 'tm-pane', hidden: true });
  paneText.setAttribute('role', 'alert');
  const reload = make('button', { type: 'button', className: 'primary', textContent: 'Reload page', onclick: () => location.reload() });
  paneActs.append(reload, toGallery);
  paneBox.append(paneText, paneActs);
  document.body.append(top, paneBox);
  const STOPPED = 'Preview server stopped. This page reloads when it is back.';
  const NO_LIVE = 'Live reload is off in this tab; reload the tab to try again.';
  const ELSEWHERE = "Another project's preview now answers on this port.";
  const OFFSITE = 'Page stopped: it tried to open another site.';
  function sayTop(line) {
    top.textContent = line;
    top.hidden = !line;
    if (line) status.textContent = line;
  }
  /** The frame gone, a pane in its place: why, Reload page and, for a page that tried another site, the gallery. */
  function pane(line, gallery) {
    drop();
    if (frame) frame.remove();
    frame = null;
    paneText.textContent = line;
    toGallery.hidden = !gallery;
    paneBox.hidden = false;
    reload.focus();
  }
  // preview-feedback.sh's hidden(): every C* category, Zl, Zp and its BLANK set
  const HIDDEN = /[\p{C}\p{Zl}\p{Zp}\u{FE00}-\u{FE0F}\u{E0100}-\u{E01EF}\u{180B}-\u{180F}\u{115F}\u{1160}\u{3164}\u{FFA0}\u{2800}]/gu;
  const escaped = (s) => s.replace(HIDDEN, (c) => '\\u{' + c.codePointAt(0).toString(16).toUpperCase().padStart(4, '0') + '}');
  const button = (label, act, primary) => make('button', { type: 'button', textContent: label, className: primary ? 'primary' : '', onclick: act });
  const url = (p) => '/' + p.replace(/^\/+/, '').split('/').map(encodeURIComponent).join('/'); // a leading slash would make //host, another site
  let offered = null; // the page a frame asked to open with no user activation
  let held = null, next = null; // the request the bar shows; one that came while it was on its way
  /** Draws the bar from what waits in it. */
  function draw() {
    if (held) {
      text.textContent = held.line;
      mark.textContent = held.updated ? 'Updated' : '';
      const buttons = held.closed ? [guard(button('Discard'), discard)] : [guard(button(held.why ? 'Send again' : held.label, null, true), send), guard(button('Discard'), discard)];
      for (const one of buttons) one.disabled = held.sending;
      acts.replaceChildren(...buttons);
    } else {
      text.textContent = offered === null ? '' : 'This page asked to open ' + escaped(offered);
      mark.textContent = '';
      const offer = offered === null ? [] : [guard(button('Open', null, true), () => location.assign(url(offered))), button('Dismiss', () => { offered = null; draw(); })];
      acts.replaceChildren(...(offer.length || !live.textContent ? offer : [button('Dismiss', (e) => { say(''); if (e.detail === 0) enter(); })]));
    }
    fit();
  }
  /** The bar's words for a held body, or null where it cannot read one. */
  function words(path, body) {
    if (!isObject(body)) return null;
    if (path === '/_restore') {
      const name = body.name;
      if (typeof name !== 'string' || !/^[^/]{1,128}$/.test(name) || !/\.html$/i.test(name) || name === '.' || name === '..') return null;
      return { kind: 'restore', line: 'Restore ' + escaped(name) + ' over current.html', label: 'Restore' };
    }
    const letter = typeof body.variant === 'string' && /^[A-F]$/.test(body.variant) ? body.variant : '?'; // a test() of ['A'] reads 'A', which serve.py stores as no letter
    if (body.kind === 'pick') {
      const pass = Number.isInteger(body.pass) && body.pass >= 1 && body.pass <= 9 ? ' on pass ' + body.pass : '';
      const look = isObject(body.switchers) ? ['palette', 'style', 'type'].map((k) => body.switchers[k]).filter((n) => typeof n === 'string' && LOOK.test(n)) : [];
      return { kind: 'pick', line: 'Pick ' + letter + pass + (look.length ? ' with ' + look.join(' · ') : ''), label: 'Send pick' };
    }
    if (body.kind === 'note') {
      const kept = Array.from(typeof body.text === 'string' ? body.text : '').slice(0, NOTE_MAX).join(''); // code points, as serve.py cuts
      const on = body.variant === undefined || body.variant === null ? 'Note on this page' : 'Note on ' + letter;
      return { kind: 'note', line: on + ': "' + escaped(kept) + '"', label: 'Send note' };
    }
    return null;
  }
  function hold(m, done) {
    if (!at.writable) return done(403, { recorded: false, error: 'Picks, notes and restores are taken only on the computer running the preview: open ' + at.local + ' there' });
    let body = null;
    try { body = JSON.parse(m.body); } catch (e) { /* not JSON: unreadable */ }
    const said = words(m.path, body);
    if (!said) return done(400, UNREAD);
    const one = Object.assign({ path: m.path, body: body, done: done, cid: newCid(), updated: false, sending: false, closed: false, why: '' }, said);
    if (held && held.sending) {
      if (next) next.done(409, REPLACED);
      next = one;
      return;
    }
    if (held) {
      if (!held.closed) held.done(409, REPLACED);
      one.updated = true;
    }
    held = one;
    draw();
    waits(one);
  }
  function waits(h) { status.textContent = h.line + ' waits: press ' + h.label + ' in the bar'; }
  /** Ends the held request's place in the bar; the one that came while it was sent takes it. */
  function close(h, byKey) {
    held = null;
    if (h.why && live.textContent === h.why) say('');
    if (next) {
      held = Object.assign(next, { updated: true });
      next = null;
    }
    draw();
    if (held) waits(held);
    if (byKey && !held) enter();
  }
  async function send(e) {
    const byKey = !!e && e.detail === 0; // a click made by Enter or Space has no click count
    const h = held;
    if (!h || h.sending || h.closed) return;
    h.sending = true;
    draw();
    const body = Object.assign({}, h.body, { page: page, project: project }, h.path === '/_feedback' ? { cid: h.cid } : {});
    let r = null, said = null, lostWhy = '';
    try {
      r = await fetch(h.path, { method: 'POST', headers: { 'Content-Type': 'application/json', [h.path === '/_feedback' ? 'X-Preview-Feedback' : 'X-Preview-Restore']: '1' }, body: JSON.stringify(body), signal: timeLimit(10000) });
      said = await r.json().catch(() => null);
    } catch (e) {
      lostWhy = e && (e.name === 'TimeoutError' || e.name === 'AbortError') ? 'no answer from the server in 10 s' : 'the preview server did not answer'; // AbortError: timeLimit's timer
    }
    h.sending = false;
    if (reloading) return location.reload();
    if (h.gone) {
      say(r && r.ok ? '' : 'The page changed, so the waiting ' + h.kind + ' was not sent');
      return close(h); // a request the new document asked for meanwhile takes the bar
    }
    if (h !== held) return; // dropped while it was on its way
    const sentence = said && typeof said.error === 'string' && said.error.length <= 200 ? said.error : r ? 'the server answered ' + r.status : '';
    if (r && r.ok) {
      h.done(r.status, said);
      return close(h, byKey);
    }
    if (!r || r.status === 500) {
      h.why = 'Not sent: ' + (lostWhy || sentence);
    } else {
      h.done(r.status, said);
      h.closed = true;
      h.why = sentence;
    }
    say(h.why);
    if (next) {
      if (!h.closed) h.done(409, REPLACED); // a failed send of what a newer request replaces
      return close(h);
    }
    draw();
  }
  function discard(e) {
    const h = held;
    if (!h || h.sending) return;
    if (!h.closed) h.done(409, DISCARDED);
    close(h, !!e && e.detail === 0);
  }
  /** The frame that asked is gone: what it held goes too, nothing sent and no res; one already on its way finishes first. */
  function drop() {
    next = null;
    if (!held) return;
    if (held.sending) {
      held.gone = true;
      return;
    }
    const kind = held.kind;
    held = null;
    say('The page changed, so the waiting ' + kind + ' was not sent');
    draw();
  }
  /** The focus to the page, when the viewer has it and nothing of the viewer's own holds it. */
  function enter() {
    if (frame && document.hasFocus() && (document.activeElement === document.body || document.activeElement === frame)) frame.focus();
  }
  /** Shows the bar while it holds a line or a button. */
  function fit() { bar.hidden = !(text.textContent || live.textContent || acts.childElementCount); }
  function say(line) {
    live.textContent = line;
    if (line) status.textContent = line;
    if (held) fit(); else draw();
  }

  // the latest /_page answer; the project of the first; the iframe; its count of documents; its count of loads; the ids of the requests its document has open
  let at = null, project = null, frame = null, instance = 0, loads = 0;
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
    for (const [k, v] of (m.clear ? [...have.keys()].map((k) => [k, null]) : []).concat(m.items)) {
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
    paneBox.hidden = true;
    drop();
    if (frame) frame.remove();
    frame = make('iframe', { id: 'tm-frame', title: at.title });
    frame.setAttribute('sandbox', SANDBOX);
    frame.setAttribute('allow', 'clipboard-write');
    frame.name = JSON.stringify({ tm: 1, local: Object.fromEntries(entries('local')), session: Object.fromEntries(entries('session')) });
    document.body.prepend(frame);
    frame.getBoundingClientRect(); // laid out first, so the page's first script sees the window's size
    frame.src = at.src + location.hash;
    frame.addEventListener('load', loaded); // after insertion, which fires a load of about:blank at once
    instance = loads = 0;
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
      const r = await fetch(m.path + (asks && '?' + asks), { cache: 'no-store', signal: timeLimit(10000) });
      const got = await r.text();
      let body = null;
      try { body = JSON.parse(got); } catch (e) { /* not JSON: null */ }
      done(r.status, body);
    } catch (e) {
      done(0, null); // no answer in 10 s or none at all: the frame rejects as a failed fetch
    }
  }
  function anew() {
    drop();
    instance++;
    asked.clear();
  }
  /** Every load after an iframe's first is another document than the one build() asked for, with the frame client or without. */
  function loaded(e) {
    if (e.target === frame && ++loads > 1) drop();
  }
  function ready(m) {
    anew();
    tell('hello', {});
    if (streamOpen) tell('events', { open: true });
    if (m.page !== page) return follow(m.page);
    if (instance === 1) enter();
  }
  /** A page the frame went to on its own: the viewer goes too only on the user's activation, else frames its own page again and offers the other. */
  function follow(other) {
    if (navigator.userActivation && navigator.userActivation.isActive) return location.assign(url(other));
    offered = other;
    draw();
    show();
  }
  function req(m) {
    if (asked.has(m.id)) return;
    const done = answerer(m.id);
    if (m.method === 'GET' ? !GETS.includes(m.path) : !POSTS.includes(m.path)) return done(405, { error: 'method not allowed' });
    if (m.method === 'GET') read(m, done); else hold(m, done);
  }

  const isId = (n) => Number.isInteger(n) && n >= 1 && n <= 2147483647;
  const isItem = (i) => Array.isArray(i) && i.length === 2 && typeof i[0] === 'string' && i[0].length <= 256 && (i[1] === null || typeof i[1] === 'string');
  const SHAPES = new Map([
    ['ready', [(m) => typeof m.page === 'string' && m.page.length <= 256, ready]],
    ['store', [(m) => (m.area === 'local' || m.area === 'session') && (!('clear' in m) || m.clear === true) && Array.isArray(m.items) && m.items.every(isItem), keep]],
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
  /** A request the viewer will not act on still gets its answer, so the page's fetch settles. */
  function refuse(m, status, why) {
    if (m.t === 'req' && isId(m.id) && !asked.has(m.id)) tell('res', { id: m.id, status: status, body: { error: why } });
  }
  addEventListener('message', (e) => {
    const m = e.data;
    if (!frame || e.source !== frame.contentWindow || !m || m.tm !== 1) return;
    const [fits, act] = SHAPES.get(m.t) || [];
    if (!fits || !fits(m)) return refuse(m, 400, UNREAD.error);
    if (!(m.t === 'store' ? spare('store', 20) : spare('other', 50))) return refuse(m, 429, 'too many requests');
    act(m);
  });

  let turn = 0;
  /** /_page's answer for this page, or null: none, not JSON, or not 200. */
  async function framing() {
    const r = await fetch(ASK, { cache: 'no-store' }).catch(() => null);
    return r && r.ok ? r.json().catch(() => null) : null;
  }
  /** Frames the page as /_page now says, unless another project answers. */
  function take(answer) {
    if (project !== null && answer.project !== project) return pane(ELSEWHERE, false);
    at = answer;
    if (project === null) project = at.project;
    dress();
    build();
  }
  async function show() {
    const mine = ++turn;
    const answer = await framing();
    if (mine !== turn || !answer) return; // a later ask wins; a lost server is lost()'s to say
    take(answer);
  }

  let stream = null, streamOpen = false, wait = 0, reloading = false;
  const bare = (data) => String(data || '').trim().replace(/^\/+/, '');
  function connect() {
    let opened = false;
    stream = new EventSource('/events');
    stream.onopen = () => { opened = streamOpen = true; tell('events', { open: true }); };
    stream.addEventListener('change', (e) => { if (bare(e.data) === page) show(); });
    stream.addEventListener('checked', (e) => { if (bare(e.data) === page) tell('checked', {}); });
    stream.onerror = () => {
      stream.close();
      streamOpen = false;
      if (opened) lost(); else refused();
    };
  }
  function lost() {
    sayTop(STOPPED);
    wait = Math.min(wait * 2 || 1000, 30000);
    setTimeout(back, wait);
  }
  async function back() {
    const mine = ++turn, answer = await framing();
    if (mine !== turn) return;
    if (!answer) {
      wait = Math.min(wait * 2, 30000);
      return setTimeout(back, wait);
    }
    wait = 0;
    sayTop('');
    if (at && answer.project === project && String(answer.version) !== String(at.version)) return renew();
    connect();
    take(answer);
  }
  /** A post on its way reloads the tab once answered, in send(). */
  function renew() {
    reloading = true;
    drop();
    if (!held) location.reload();
  }
  async function refused() {
    const r = await fetch(ASK, { cache: 'no-store' }).catch(() => null);
    if (r) sayTop(NO_LIVE); else lost(); // an answer of any status: the server is there and refused the stream
  }
  document.addEventListener('securitypolicyviolation', (e) => { if (frame && e.effectiveDirective === 'frame-src') pane(OFFSITE, true); });
  addEventListener('pageshow', (e) => { if (e.persisted) show(); });
  if (navigator.serviceWorker) navigator.serviceWorker.getRegistrations().then((all) => all.forEach((one) => one.unregister()), () => {});
  connect();
  show();
})();
