// viewer.js — serve.py's /_viewer.js: frames its page (body data-page) in a sandboxed iframe that fills the window, laid out before its src is set and named with what the page stored in this tab, under the page's title and data-URL icon; answers each ready from its frame with hello and each load of it with a ping its frame client answers with its document's name, reads /_feedback and /_checks for its own page and /_versions.json as asked, refuses a wrong method with 405, keeps the frame's storage under tm-store: and tm-sess: (256 KB a store, 20 messages a second) and says in the bar when it cannot, opens /events, where a change of its page builds a new frame from a new /_page and a checked tells the frame, after it opens and after each ready the frame hears it is open; a stopped server is said at the top and asked again at 1 to 30 s, then the frame rebuilt, or the viewer reloaded when the server's version changed (what waits dropped, a post on its way answered first); a stream refused before it opened is said once; another project at the address, or a frame that tried another site, gets a pane; a ready naming another page is followed only on the user's activation, else offered; a back-forward cache return rebuilds the frame; each frame takes the focus at its first ready, and again when the viewer's window gets it while the frame is its active element, or its body is, the frame having had the focus and nothing in the window been pressed since; service workers at the address are unregistered; holds a pick, a note or a restore the page asks for in the bar, its line drawn from the request with hidden characters and every space but U+0020 as \u{XXXX} and a note whole to the 2000 code points serve.py keeps, its count under it and, while its box overflows, scroll to read all and the box a named group in the Tab order, a newer one replacing it (409, Updated, the old one's failure line gone), and posts it only on Send, with the viewer's page, project and a cid, saying the server's refusal or Not sent with Send again, or answers 409 on Discard, 400 for a request it cannot read and, on another device, 403 with no bar; takes a press of Send pick, Send note, Restore, Send again, Discard or Open only 600 ms or more after the bar last appeared or changed, the window was resized, the tab came back, the window regained focus or fullscreen ended (the time in body data-consent); drops what a document held once its frame is rebuilt or replaced or another document is in it, named by its ready or the first pong to a load's ping (none in 500 ms: a document without the frame client until that pong, a request it makes meanwhile answered 503), the bar's buttons off until then, nothing sent, a post on its way answered if that pong names its document; says each held line, offer, bar line (a repeated drop line too) and top line, and Sent (also for a post whose document left) or Discarded as the bar closes, in one status region outside the bar; gives a bar of a line alone Dismiss, a redrawn bar's button the focus one it removed had while the bar holds the same request or offer, else its Discard or Dismiss, a pane's Reload page the focus, and the page the focus after a key closed the bar; and drops a message of another window or shape, a store past 20 a second, a ready past 50 and any other but pong past 50, answering a request among them 400 or 429, and gives none to a request of a document no longer in the frame.
// Misses: a store message past 20 a second is lost (the frame client sends at most 20: 16 from its 125 ms timer, 4 at unload); two tabs of one page overwrite each other's keys; the storage of deleted pages is never pruned; a stream refused for up to 30 s after a tab of the port closed (serve.py holds a closed tab's until a write to it fails); a page that navigates itself at every load is rebuilt again and again; whether Chrome keeps the viewer in its back-forward cache; a confirmed row's element, context and console, which the bar does not show (page data); a reload of the tab drops what waits; a window that lost the focus for under 100 ms; a page's alert loop can keep the bar from acting; a post already on its way when its frame goes is not unsent; a Send pressed after the frame began loading another document, before that document's ready or load, still sends what the last one held; a read the last document asked for can be answered into a document without the frame client in the 500 ms before it is noticed; a document whose pong comes past 500 ms loses what it held and had not sent then, unanswered, and one it makes before that pong that the viewer refuses for its pace or shape gets no answer; a page that forges its own ready or pong can lose or keep its own requests.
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
  const SILENT = { error: 'the page was not answering; try again' };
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
  const text = make('p', { id: 'tm-bar-text' }), count = make('p', { id: 'tm-bar-count' }), mark = make('span', { id: 'tm-bar-mark' }), acts = make('div', { id: 'tm-bar-acts' }), live = make('p', { id: 'tm-live' });
  bar.append(text, count, mark, acts, live);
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
  addEventListener('resize', () => counted());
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
  // preview-feedback.sh's hidden(): every C* category, Zl, Zp and its BLANK set; and every space but U+0020, whose runs could push a note's tail out of sight
  const HIDDEN = /[\p{C}\p{Zl}\p{Zp}\u{FE00}-\u{FE0F}\u{E0100}-\u{E01EF}\u{180B}-\u{180F}\u{115F}\u{1160}\u{3164}\u{FFA0}\u{2800}]|(?! )\p{Zs}/gu;
  const escaped = (s) => s.replace(HIDDEN, (c) => '\\u{' + c.codePointAt(0).toString(16).toUpperCase().padStart(4, '0') + '}');
  const button = (label, act, primary) => make('button', { type: 'button', textContent: label, className: primary ? 'primary' : '', onclick: act });
  const url = (p) => '/' + p.replace(/^\/+/, '').split('/').map(encodeURIComponent).join('/'); // a leading slash would make //host, another site
  let offered = null; // the page a frame asked to open with no user activation
  let held = null, next = null; // the request the bar shows; one that came while it was on its way
  let checking = false, lostFocus = null, drawnFor = null; // a load's ping not answered yet; the label and owner of a bar button whose focus a redraw left with no enabled button; the request or offer the buttons were drawn for
  const asking = (p) => 'This page asked to open ' + escaped(p);
  const CLOSERS = ['Discard', 'Dismiss'];
  const lineActs = () => (live.textContent ? [button('Dismiss', (e) => { say(''); if (e.detail === 0) enter(); })] : []);
  /** Draws the bar from what waits in it; the focus a removed button had goes to the new one of its label, or to Send again from its own request's send, while the bar holds the same request or offer, else to Discard or Dismiss, never to another that sends or opens. */
  function draw() {
    const active = document.activeElement, had = acts.contains(active) ? { label: active.textContent, of: drawnFor } : active === document.body ? lostFocus : null;
    lostFocus = null;
    drawnFor = held || offered;
    if (held) {
      text.textContent = held.line;
      mark.textContent = held.updated ? 'Updated' : '';
      const buttons = held.closed ? [guard(button('Discard'), discard)] : [guard(button(held.why ? 'Send again' : held.label, null, true), send), guard(button('Discard'), discard)];
      for (const one of buttons) one.disabled = held.sending || checking;
      acts.replaceChildren(...buttons);
    } else {
      text.textContent = offered === null ? '' : asking(offered);
      mark.textContent = '';
      acts.replaceChildren(...(offered === null ? lineActs() : [guard(button('Open', null, true), () => location.assign(url(offered))), button('Dismiss', () => { offered = null; draw(); })]));
    }
    fit();
    counted();
    if (had === null) return;
    const all = [...acts.children], again = (b) => b.textContent === 'Send again' && !!held && had.label === held.label; // only a send of the held request shows Send again
    const to = (had.of === drawnFor && all.find((b) => !b.disabled && (b.textContent === had.label || again(b)))) || all.find((b) => !b.disabled && CLOSERS.includes(b.textContent));
    if (to) to.focus(); else if (all.length) lostFocus = had;
  }
  /** A note's count under its box, and the box a named group in the Tab order, so keys scroll it, while it overflows. */
  function counted() {
    const n = held ? held.count : 0, over = !!n && text.scrollHeight > text.clientHeight;
    count.textContent = n ? '(' + n + (n === 1 ? ' character' : ' characters') + (over ? '; scroll to read all)' : ')') : '';
    if (over) {
      text.tabIndex = 0;
      text.setAttribute('role', 'group'); // ARIA prohibits a name on a paragraph
      text.setAttribute('aria-label', 'Note text');
    } else {
      text.removeAttribute('tabindex');
      text.removeAttribute('role');
      text.removeAttribute('aria-label');
    }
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
      const kept = Array.from(typeof body.text === 'string' ? body.text : '').slice(0, NOTE_MAX); // code points, as serve.py cuts
      const on = body.variant === undefined || body.variant === null ? 'Note on this page' : 'Note on ' + letter;
      return { kind: 'note', line: on + ': "' + escaped(kept.join('')) + '"', label: 'Send note', count: kept.length };
    }
    return null;
  }
  function hold(m, done) {
    if (!at.writable) return done(403, { recorded: false, error: 'Picks, notes and restores are taken only on the computer running the preview: open ' + at.local + ' there' });
    let body = null;
    try { body = JSON.parse(m.body); } catch (e) { /* not JSON: unreadable */ }
    const said = words(m.path, body);
    if (!said) return done(400, UNREAD);
    const one = Object.assign({ path: m.path, body: body, done: done, cid: newCid(), doc: m.doc, updated: false, sending: false, closed: false, why: '' }, said);
    if (held && held.sending) {
      if (next) next.done(409, REPLACED);
      next = one;
      return;
    }
    if (held) {
      if (!held.closed) held.done(409, REPLACED);
      unsay(held);
      one.updated = true;
    }
    held = one;
    draw();
    waits(one);
  }
  function waits(h) { status.textContent = h.line + ' waits: press ' + h.label + ' in the bar'; }
  const unsay = (h) => { if (h.why && live.textContent === h.why) say(''); };
  /** Ends the held request's place in the bar, said being what the status region says if the bar closes; the one that came while it was sent takes it. */
  function close(h, byKey, said) {
    held = next ? Object.assign(next, { updated: true }) : null;
    next = null;
    unsay(h);
    draw();
    if (held) waits(held); else if (said) status.textContent = said;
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
    if (h.gone && h.doc !== doc) {
      say(r && r.ok ? '' : 'The page changed, so the waiting ' + h.kind + ' was not sent');
      return close(h, false, r && r.ok ? 'Sent' : ''); // a request the new document asked for meanwhile takes the bar
    }
    if (h !== held) return; // dropped while it was on its way
    const sentence = said && typeof said.error === 'string' && said.error.length <= 200 ? said.error : r ? 'the server answered ' + r.status : '';
    if (r && r.ok) {
      h.done(r.status, said);
      return close(h, byKey, 'Sent');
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
    close(h, !!e && e.detail === 0, 'Discarded');
  }
  /** The frame's document is now d, null for none or one without the frame client: what another document holds goes, nothing sent and no res; one already on its way finishes first, and is answered if d names its document again by then. */
  function now(d) {
    if (d !== doc) asked.clear();
    doc = d;
    if (next && next.doc !== d) next = null;
    if (held && held.doc === d) held.gone = false;
    if (!held || held.doc === d) return;
    if (held.sending) {
      held.gone = true;
      return;
    }
    const kind = held.kind;
    held = null;
    say('The page changed, so the waiting ' + kind + ' was not sent', true);
    draw();
  }
  const drop = () => now(null);
  /** The focus to the page, when the viewer has it and nothing of the viewer's own holds it. */
  function enter() {
    if (frame && document.hasFocus() && (document.activeElement === document.body || document.activeElement === frame)) frame.focus();
  }
  // Chrome under load can give the focus back to the viewer's window just after the frame took it, the frame still its active element; inside that focus event no frame can take it
  let inPage = false; // the focus last went from this window to the frame's document, with no press in the window since
  addEventListener('blur', () => { inPage = !!frame && document.activeElement === frame; });
  addEventListener('pointerdown', () => { inPage = false; }, true);
  addEventListener('focus', () => setTimeout(() => { if (frame && (document.activeElement === frame || inPage && document.activeElement === document.body)) frame.contentWindow.focus(); }));
  /** Shows the bar while it holds a line or a button; the status region is cleared as it closes. */
  function fit() {
    const shut = !(text.textContent || live.textContent || acts.childElementCount);
    if (shut && !bar.hidden) status.textContent = '';
    bar.hidden = shut;
  }
  /** The bar's live line, and its Dismiss when the line is all the bar holds; the same line again holds no press off, and only anew is it said again in the status region. */
  function say(line, anew) {
    if (live.textContent === line) {
      if (anew && status.textContent !== line) status.textContent = line;
      return;
    }
    live.textContent = line;
    if (line) status.textContent = line;
    if (!held && offered === null && !!line !== !!acts.childElementCount) acts.replaceChildren(...lineActs());
    fit();
  }

  // the latest /_page answer; the project of the first; the iframe; the name of its document; its count of readies; the pings sent and the last one's 500 ms; the ids of the requests its document has open
  let at = null, project = null, frame = null, doc = null, readies = 0, pinged = 0, unchecked = 0;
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
    inPage = false; // focusing a frame before its document is there can leave Chrome with no frame focused
    drop();
    if (frame && document.activeElement === frame) frame.blur(); // Chrome can leave no frame focused once a focused one is removed: hasFocus() stays false and the new frame never takes the focus
    if (frame) frame.remove();
    frame = make('iframe', { id: 'tm-frame', title: at.title });
    frame.setAttribute('sandbox', SANDBOX);
    frame.setAttribute('allow', 'clipboard-write');
    frame.name = JSON.stringify({ tm: 1, local: Object.fromEntries(entries('local')), session: Object.fromEntries(entries('session')) });
    document.body.prepend(frame);
    frame.getBoundingClientRect(); // laid out first, so the page's first script sees the window's size
    frame.src = at.src + location.hash;
    frame.addEventListener('load', loaded); // after insertion, which fires a load of about:blank at once in Chrome
    readies = 0;
    checking = false;
    clearTimeout(unchecked);
    if (live.textContent === FULL) say('');
  }
  function tell(t, data) { if (frame) frame.contentWindow.postMessage(Object.assign({ tm: 1, t: t }, data), '*'); } // a null origin takes no other target
  function dress() {
    document.title = at.title;
    const old = document.querySelector('link[rel~="icon"]');
    if (old) old.remove();
    if (at.icon) document.head.append(make('link', { rel: 'icon', href: at.icon }));
  }

  /** What answers request m of the frame's current document: nothing once another document, or another frame, is there. */
  function answerer(m) {
    const of = { frame: frame, doc: m.doc }, id = m.id;
    asked.add(id);
    return (status, body) => {
      if (of.frame !== frame || of.doc !== doc) return;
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
  /** Each load of the frame, with the frame client or without: Send waits until the document there names itself by its pong or its ready, or 500 ms pass. */
  function loaded(e) {
    if (e.target !== frame) return;
    checking = true;
    tell('ping', { n: ++pinged });
    clearTimeout(unchecked);
    unchecked = setTimeout(known, 500, null);
    if (held) draw();
  }
  /** The document in the frame is d, null for one without the frame client. */
  function known(d) {
    const was = checking;
    clearTimeout(unchecked);
    checking = false;
    now(d);
    if (held && was) draw();
  }
  function pong(m) { if (m.n === pinged && (checking || doc === null)) known(m.doc); } // only the first answer to the last ping counts, also one past its 500 ms
  function ready(m) {
    known(m.doc);
    readies++;
    tell('hello', {});
    if (streamOpen) tell('events', { open: true });
    if (m.page !== page) return follow(m.page);
    if (readies === 1) enter();
  }
  /** A page the frame went to on its own: the viewer goes too only on the user's activation, else frames its own page again and offers the other. */
  function follow(other) {
    if (navigator.userActivation && navigator.userActivation.isActive) return location.assign(url(other));
    offered = other;
    draw();
    status.textContent = asking(other);
    show();
  }
  function req(m) {
    if (doc === null) return tell('res', { id: m.id, status: 503, body: SILENT }); // a document silent past its load's 500 ms, until its pong
    if (m.doc !== doc || asked.has(m.id)) return; // a document no longer in the frame: no res
    const done = answerer(m);
    if (m.method === 'GET' ? !GETS.includes(m.path) : !POSTS.includes(m.path)) return done(405, { error: 'method not allowed' });
    if (m.method === 'GET') read(m, done); else hold(m, done);
  }

  const isId = (n) => Number.isInteger(n) && n >= 1 && n <= 2147483647;
  const isDoc = (d) => typeof d === 'string' && /^[0-9a-f]{16}$/.test(d);
  const isItem = (i) => Array.isArray(i) && i.length === 2 && typeof i[0] === 'string' && i[0].length <= 256 && (i[1] === null || typeof i[1] === 'string');
  const SHAPES = new Map([
    ['ready', [(m) => typeof m.page === 'string' && m.page.length <= 256 && isDoc(m.doc), ready]],
    ['pong', [(m) => isId(m.n) && isDoc(m.doc), pong]],
    ['store', [(m) => (m.area === 'local' || m.area === 'session') && (!('clear' in m) || m.clear === true) && Array.isArray(m.items) && m.items.every(isItem), keep]],
    ['req', [(m) => isId(m.id) && (m.method === 'GET' || m.method === 'POST') && ROUTES.includes(m.path) && typeof m.query === 'string' && m.query.length <= 2048
      && (m.body === null || typeof m.body === 'string' && new TextEncoder().encode(m.body).length <= 8192) && isDoc(m.doc), req]],
  ]);
  const paced = { store: [], ready: [], other: [] };
  /** Room for one more message of this kind in the last second, at most most of them. */
  function spare(kind, most) {
    const now = performance.now(), times = paced[kind];
    while (times.length && now - times[0] >= 1000) times.shift();
    if (times.length >= most) return false;
    times.push(now);
    return true;
  }
  /** A request the viewer will not act on still gets its answer, so the page's fetch settles, unless it names a document no longer in the frame. */
  function refuse(m, status, why) {
    if (m.t === 'req' && isId(m.id) && !(isDoc(m.doc) && m.doc !== doc) && !asked.has(m.id)) tell('res', { id: m.id, status: status, body: { error: why } });
  }
  addEventListener('message', (e) => {
    const m = e.data;
    if (!frame || e.source !== frame.contentWindow || !m || m.tm !== 1) return;
    const [fits, act] = SHAPES.get(m.t) || [];
    if (!fits || !fits(m)) return refuse(m, 400, UNREAD.error);
    // a ready, one a document, keeps its own count, so a page's reads cannot keep its next document from being followed; a pong is not counted, as pong() takes one a ping
    if (m.t !== 'pong' && !(m.t === 'store' ? spare('store', 20) : spare(m.t === 'ready' ? 'ready' : 'other', 50))) return refuse(m, 429, 'too many requests');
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
