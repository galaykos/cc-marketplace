// viewer.js — serve.py's /_viewer.js: the bar around a page's sandboxed frame. Asks /_page where the page is and frames it at the address's query and hash, seeded with what the page stored in this browser (its 0.19.3 board state moved in once); keeps the frame's hash, writes and print key, pings it, hands the scroll it answers with to the page's next frame and, at a save of the page, the JSON its own dkSnapshot returns, as that frame's dkRestored, kept nowhere else, and its sessionStorage with it, the same way, and says when it stops answering or left; frames it again, once its last messages are in, when the page's own /_events says so or a lost server is back; shows a board's reported pick in a strip, clamped as picks.py clamps it, until this tab sends or discards it, one row a send, by a press made 600 ms or more after the strips, the drawer or the window last changed, and says that it was sent or why not; asks in a strip for each host the page was refused, at most 10, posts an approval to /_allow and frames the page again, and lists the hosts allowed and blocked in a drawer; there too lists the page's threads, the newest 20 by their newest row, each its 50 newest replies and status changes by You or Session, read anew at the page stream's notes event, the newest read alone drawn, the closed Notes button counting the threads with a reply by session, an action or a status change this tab has not seen, a reply by session said once while the drawer is open, and has one typed, on an element picked in the page or on the page itself, and sent as a pick is; offers a link in a strip, or goes to it when it is a page here, the user acted, no note is half typed and no Send or Allow is pending; on another device has no pick, approval or note to send and says where they are; shows the last dk check, focuses the frame on load and by Tab, gives back the focus the page takes from a control of the viewer, and stops a page that took it from a text box ten times in 500 ms, or three times in 1 s, each within 500 ms of a key (while the pointer is over the page, or the viewer was last touched by a finger, each also after another key), forgets what deleted pages stored, and unregisters service workers; lists an artifact's versions in a panel, newest 20 in local time, older by number, and opens one read-only at ?v=N, marked Version N of M with Back to live, saying when a newer one is live; in a version view, hands the frame a copy of the page's storage, keeps none of its writes, and sends no note, pick or Allow; restores a version from its row on this machine alone, once per press, its reload handing the restored version no snapshot or sessionStorage, offered in a strip, as opening one is, while a note is half typed or a send, an Allow or a restore pends; takes a page's action, a name and a plain-object payload of at most 16,000 bytes of JSON, into a strip of its own with the payload's JSON as text and its size, sent as a pick is, with 404 and 409 as refusals, and kept in the tab until it is recorded, refused or discarded; on this machine alone, replies to, resolves and reopens a thread from the drawer through /_note_reply, once per press, the reply kept within 2,000 characters and its whole body within 8 KiB as it is typed, its errors said in its own composer, a 404 or 409 read as a refusal, and keeps the focus on a thread's control across a redraw; a loopback viewer's page keeps its localStorage on the server (POST /_state): each write checked against the page's 256 KB, queued in this tab's outbox, written to this origin before it is sent, one batch in flight under its own cid until an answer records or refuses it, retried at 1, 4 and 16 s, the frame seeded with the server's items and the outbox laid over them, the Not saved strip saying why, and this origin's 0.22.0 entries and 0.19.3 board key moved in once; a duplicated tab takes an id of its own, and a tab building a page's frame sends what a gone tab left in its outbox (its owner said goodbye or was last seen 2 minutes ago), each batch under its own cid, then deletes it; a batch older than a day is dropped and counted in the strip; shows, on this machine, one strip at a time for a command the session declared for the page and you have not allowed — its name, each argument and its folder drawn as text, its interval, and that it runs whatever those files hold — whose Allow posts its digest once per press, a changed command answered by the strip drawn again, and Not now hides it in this tab until the command changes; reads the page's commands again at each data event of its stream, the newest read alone taken; while a command of the page is allowed, Refresh data in the bar runs them once per press, and the Data panel lists each as running, updated at a local time, or failed with its error and the first 300 characters of its stderr as text, with Stop running, which removes its approval and stops its run; asks for a command with an interval while the page is shown and visible and its last run is older than its interval; seeds the frame with the page's values and the storage budget, and hands it the values of the newest read in one data message.
// Misses: a page that takes the focus gets what is typed until it is given back, a character or two, and all of it where nothing was typed for 500 ms and the pointer rests on the page or was last a finger; one that takes it more seldom, or from a button, is never stopped, and one that takes it as the pointer moves over it is, while a note on an element is open; the focus a screen reader, the browser's find or toolbar or a finger after a mouse moves into the page from a control of the viewer, given back too; a scroll inside an element of the page, or at a tab reload; until a second after the load, a page's own scroll, and a user's made with no wheel, key or press; the place in a page that reaches its height later; a host that an allowed one redirects to, which a browser reports under the allowed one's name; a host a page makes up, asked for like one it was refused; a host refused more than a second after a reload, off the list until then; an approval another tab made, until the next load; a kind of file a host is refused 300 ms or more after its first, said with the host again; the ring of a frame reached by Tab, there until the focus is back in the viewer; a note half typed at a tab reload; what a page says a note is on; the end of a long note, where what the page says of it leaves too little of the server's 8 KiB; a key or an element picked in the page while something can be sent or the Sent line shows, done up to 1.5 s late, or not at all where the frame is replaced or stopped meanwhile; messages of a frame that takes over 300 ms to answer; two tabs of one page overwrite each other's keys, and by writes at one instant pass its 256 KB; a frame that opened a blank page or a file of its own folder reads as one that does not answer; a page that never stops computing may block its own reload, which gets the same process, and so may a dkSnapshot that never returns, past the 300 ms the viewer waits for it; a page that floods it with messages slows the viewer too, and one that opens dialog after dialog keeps its Send and Discard from acting; a window that lost the focus for under 100 ms; a page drawing a bar of its own inside the frame; a Restore sent again after a tab reload is a second version; a restore made elsewhere (dk restore, another tab) hands the restored version the newer one's snapshot and sessionStorage, as a save does, and a save in the 5 s after this viewer's own restore, before its reload, hands none; an action's payload past its first 2,000 characters is sent unseen, and one of 16,001 to 16,384 bytes, which the server would take, is dropped; a reply by session that lands while the drawer is closed is counted, never said; threads past the newest 20 and replies past the newest 50 show only in dk notes --all; two threads whose newest rows share a second are ordered by their roots; a half-typed reply is lost at a tab reload; what is left changes as you type, so Send reply acts 600 ms after the last key; a write another tab made reaches this tab's frame only at its next build, and its count of the page's 256 KB only then or at a 507; a batch the server never answers stays in this browser until a frame build or a reconnect; two tabs that build one page's frame at one instant may both take up a gone tab's outbox, each batch then sent twice under its one cid, which the server applies once; what the files a command names hold, which the strip cannot show; a run that ends while the tab is hidden is shown at the next read; an interval in a hidden tab waits until it is shown.
// Why, limits, history: rationale/derivations/plugin-design-kit.md § plugins/design-kit/scripts/viewer.js
(() => {
  const $ = (id) => document.getElementById(id);
  const { page, version, v: viewed = '' } = document.body.dataset;
  const RULES = JSON.parse(document.body.dataset.rules); // serve.py's
  const about = (route, of) => route + '?page=' + encodeURIComponent(of);
  const ask = (route, of = page) => fetch(about(route, of), { cache: 'no-store' });
  const framing = () => fetch(about('/_page', page) + (viewed && '&v=' + viewed), { cache: 'no-store' });
  const json = (asked) => asked.then((r) => (r.ok ? r.json() : null)).catch(() => null);
  const make = (tag, text, more) => Object.assign(document.createElement(tag), { textContent: text }, more);
  const button = (label, act, more) => make('button', label, { type: 'button', onclick: () => act(), ...more });
  const isObject = (o) => Object.prototype.toString.call(o) === '[object Object]';

  // the time from which a press of a consent control counts
  let actsFrom = 0, holds = 0, painting = 0;
  function hold() {
    holds++;
    actsFrom = Infinity;
    painting ||= requestAnimationFrame(() => { // one at a time: a hidden tab runs none
      painting = 0;
      const mine = holds;
      setTimeout(() => { if (mine === holds) actsFrom = performance.now() + 600; }); // what changed is painted by then
    });
  }
  /** Makes control one that records or grants: act runs on a click, Enter or Space made 600 ms or more after what the last hold() was for was painted. */
  function guard(control, act) {
    control.dataset.consent = '';
    control.onclick = (e) => { if (e.timeStamp >= actsFrom && control.ariaDisabled !== 'true') act(); };
    return control;
  }

  const GONE = { text: 'This page was deleted' };
  const HUNG = { text: 'This page is not answering', acts: [['Reload page', show]] };
  const FULL = { text: 'Storage is full; changes to this page are not saved' };
  const KEYLESS = { text: 'This address needs its new key: open the URL dk serve --lan prints' };
  const MOVED = 'This address serves another project now: this note is not recorded here';
  // in the order they are shown
  const STRIPS = ['page', 'server', 'newer', 'storage', 'kept', 'pick', 'action', 'data', 'sent', 'blocked', 'more', 'link', 'version', 'lan'];
  /** Shows spec.text (a string or the nodes of a line), the elements of spec.more, and spec.acts (buttons, or a [label, act] for each) as the strip of this kind, and of this key where a kind has several, or removes that strip when spec is null; the same again is left alone, so it is announced once. The focus stays on the control it was on, else on the strip's first button, else goes to the frame. */
  function strip(kind, spec, key = '') {
    const all = [...$('strips').children], old = all.find((s) => s.dataset.kind === kind && s.dataset.key === key), el = make('div');
    if (spec) {
      Object.assign(el.dataset, { kind, key });
      el.append(make('p'), ...(spec.more || []), ...(spec.acts || []).map((act) => (Array.isArray(act) ? button(...act) : act)));
      el.firstChild.append(...[spec.text].flat());
      if (old?.isEqualNode(el)) return;
    }
    const at = focused(), held = old?.contains(at) && at;
    if (!spec) old?.remove();
    else if (old) old.replaceWith(el);
    else $('strips').insertBefore(el, all.find((s) => STRIPS.indexOf(s.dataset.kind) > STRIPS.indexOf(kind)) || null);
    const is = (s) => s.localName === held.localName && (s.localName !== 'button' || s.textContent === held.textContent);
    const to = held && ([...el.querySelectorAll('button, ul, pre')].find(is) || el.querySelector('button'));
    if (to) take(to); else if (held) enter();
  }
  let changed = -Infinity; // when the strips or the drawer last did
  const due = new Map();
  /** Draws what a page brought to the strip of this kind: while a consent control or the Sent line is there, no sooner than 1.5 s after the last change, so a page cannot keep the one from acting or the other from being read. */
  function bring(kind, draw) {
    due.set(kind, draw);
    settle();
  }
  let reframedByAllow = false;
  /** Drops what the page in the frame brought and is not drawn yet, but a link while an Allow's answer frames the page anew; a pick, a blocked host and storage are of the page, not of its frame. */
  function dropBrought() {
    for (const kind of ['note', 'link', 'drawer']) if (kind !== 'link' || !reframedByAllow) due.delete(kind);
  }
  function settle() {
    if (!due.size || document.querySelector('[data-consent], [data-kind="sent"]') && performance.now() < changed + 1500) return;
    for (const draw of due.values()) draw();
    due.clear();
  }
  const seen = new MutationObserver(() => { changed = performance.now(); hold(); });
  for (const id of ['strips', 'drawer']) seen.observe($(id), { attributes: true, characterData: true, childList: true, subtree: true });
  for (const [on, type] of [[$('strips'), 'scroll'], [$('drawer'), 'scroll'], [window, 'resize'], [document, 'visibilitychange'], [document, 'fullscreenchange']]) on.addEventListener(type, hold);
  let away = false;
  // not the focus event: the window gets one when the focus leaves the frame too, and none when it comes back with the focus in the frame
  setInterval(() => {
    const here = document.hasFocus();
    if (away || !here) hold();
    away = !here;
    settle();
  }, 100);

  // the viewer's element the focus is on, or was on when the page took it: a page's focus() takes it out of the viewer, whatever its sandbox says; null while it is the page's by right
  let holder = null, typed = -Infinity, tabbed = false, touched = false, gave = 0, ticking = 0;
  function setHolder(el) {
    holder = el;
    if (el) ticking ||= setTimeout(tick, 16);
  }
  /** While the viewer has the focus: Firefox does not tell it of one the page takes, and no browser does of one taken while the window has none. */
  function tick() {
    ticking = gave = 0;
    watchFocus();
    setHolder(holder);
  }
  /** What has the focus, or had it when the page took it. */
  function focused() {
    watchFocus();
    return holder || document.activeElement;
  }
  /** The focus to the page, by the viewer; where it is stopped, to the text that says so. */
  function enter() {
    setHolder(null);
    (frame || $('frame').querySelector('p'))?.focus();
  }
  /** The focus to one of the viewer's own. Firefox leaves it in the page otherwise: on an element focused there, or where it takes the viewer's own for focused still. */
  function take(el, options) {
    if (document.activeElement === frame) { frame.focus(); frame.blur(); }
    el.focus(options);
  }
  /** Gives back the focus the page took from the viewer, at most 8 times in 16 ms: that is, where the user did not move it there, by Tab or by a press (the pointer is over the page, or was last a finger, with nothing typed here for 500 ms). While an element picked in the page has a note, a press there picks another, and moves no focus. */
  function watchFocus() {
    const at = document.activeElement;
    if (!frame || at !== frame) setHolder(at === document.body ? null : at);
    if (!holder || at !== frame) return;
    const now = performance.now(), aimed = (touched || frame.matches(':hover')) && now > typed + 500 && !(noting && note?.picked);
    if (tabbed || aimed || !holder.checkVisibility()) return setHolder(null);
    if (gave === 8) return;
    gave++;
    take(holder, { preventScroll: true }); // a scroll would hold() what can be sent
    const mine = frame;
    if (holder.localName === 'textarea' && tooMany(now)) queueMicrotask(() => { if (mine === frame) stop('it kept taking the keyboard'); }); // not amid what asked who has the focus
  }
  // when the page took the focus from a text box, and when it did within 500 ms of a key, since its frame was built; the key of the last of these
  let takes = [], counted = [], keyed = -Infinity;
  /** Notes a take from a text box; true at the third in 1 s within 500 ms of a key, and at the tenth in 500 ms, which leave the viewer no key to see. */
  function tooMany(now) {
    const pressable = touched || frame.matches(':hover');
    takes = [...takes.filter((t) => t > now - 500), now];
    // under the pointer or a finger it may be the user's press, and the next ones too until another key
    if (now < typed + 500 && (!pressable || typed > keyed)) {
      counted = [...counted.filter((t) => t > now - 1000), now];
      keyed = typed;
    }
    return takes.length >= 10 || counted.length >= 3;
  }
  addEventListener('blur', () => setTimeout(watchFocus)); // a focus() made while this event is told moves the focus in name alone
  for (const type of ['keydown', 'input']) addEventListener(type, (e) => { typed = performance.now(); tabbed = e.key === 'Tab'; }, true);
  addEventListener('pointerover', (e) => { touched = e.pointerType === 'touch'; }, true);

  let gone = false, hung = false;
  function say(now) {
    ({ gone, hung } = { gone, hung, ...now });
    strip('page', gone ? GONE : hung ? HUNG : null);
  }

  const CAP = RULES.state_max; // serve.py's
  // the page's entries in localStorage are prefix + key; costs has what each counts towards CAP, stale says another tab changed one since, unsaved has the keys refused since the frame was built
  let prefix = '', used = 0, stale = false;
  const costs = new Map(), unsaved = new Set();
  // a name may hold the ":" that ends it in an entry
  const coded = (name) => name.replace(/[%:]/g, encodeURIComponent), decoded = (name) => name.replace(/%25|%3A/g, decodeURIComponent);
  const entries = (start) => { try { return Object.keys(localStorage).filter((name) => name.startsWith(start)); } catch (e) { return []; } }; // none where the browser keeps no site data
  function count(k, cost) {
    used += cost - (costs.get(k) || 0);
    if (cost) costs.set(k, cost); else costs.delete(k);
  }
  addEventListener('storage', ({ key }) => { stale ||= key === null || key.startsWith(prefix); });
  /** What the page stored, as a Map, counted anew. */
  function recount() {
    const kept = new Map();
    costs.clear();
    used = 0;
    stale = false;
    for (const name of entries(prefix)) {
      const k = name.slice(prefix.length), v = localStorage.getItem(name);
      kept.set(k, v);
      count(k, k.length + v.length);
    }
    return kept;
  }
  /** Writes one of the page's keys, or removes it when v is null; false when that is past CAP or the browser refuses. */
  function put(k, v) {
    const cost = v === null ? 0 : k.length + v.length;
    try {
      if (stale) recount();
      if (cost && used - (costs.get(k) || 0) + cost > CAP) return false;
      if (v === null) localStorage.removeItem(prefix + k); else localStorage.setItem(prefix + k, v);
    } catch (e) { return v === null; } // a browser that keeps no site data has nothing to remove
    count(k, cost);
    return true;
  }
  /** The keys a board of 0.19.3 may have at this page's address: typed, with what a URL would read otherwise encoded, and encoded as Python's quote() does. */
  function oldKeys() {
    const typed = new URL('/' + page.replace(/[%#?\\\t\n\r]/g, encodeURIComponent), location).pathname;
    return [typed, path.replace(/[!'()*]/g, (c) => '%' + c.charCodeAt().toString(16).toUpperCase())].map((at) => 'design-kit:' + at);
  }
  /** What the page stored, as a Map; 0.19.3's board state is moved in, under the key the page in the frame asks for, when there is none. */
  function stored(at) {
    let kept = new Map();
    prefix = `dk-store:${at.project}:${coded(page)}:`;
    unsaved.clear();
    try {
      kept = recount();
      const board = 'design-kit:/' + at.src.split('/').slice(3).join('/');
      const old = kept.has(board) ? undefined : oldKeys().find((one) => localStorage.getItem(one) !== null), v = old && localStorage.getItem(old);
      if (old && !viewed && put(board, v)) { kept.set(board, v); localStorage.removeItem(old); }
    } catch (e) { /* this browser keeps no site data: the page starts empty */ }
    return kept;
  }
  const isItem = (i) => Array.isArray(i) && i.length === 2 && typeof i[0] === 'string' && i[0].length <= 256 && (i[1] === null || typeof i[1] === 'string');
  const isSession = (s) => Array.isArray(s) && s.length <= CAP && [...s].every((i) => isItem(i) && i[1] !== null);
  const isStore = (m) => (m.items === undefined ? m.clear === true : m.clear === undefined && Array.isArray(m.items) && m.items.length <= CAP && [...m.items].every(isItem));
  function keep({ items }) {
    for (const [k, v] of items || [...entries(prefix).map((name) => name.slice(prefix.length)), ...unsaved].map((k) => [k, null])) {
      if (put(k, v)) { unsaved.delete(k); continue; }
      if (unsaved.size < 1000) unsaved.add(k); // a page may name any number
      tell('storefull', { k });
    }
    bring('storage', () => strip('storage', unsaved.size ? FULL : null));
  }
  /** Forgets what this project's deleted pages stored. */
  async function prune(project) {
    const mine = `dk-store:${project}:`, left = new Set(entries(mine).map((name) => decoded(name.split(':')[2])));
    left.delete(page);
    const list = left.size && await json(fetch('/_index.json', { cache: 'no-store' }));
    if (!list) return;
    for (const one of list) left.delete(one.path);
    for (const one of left) { // the list has only .html and .htm, and nothing of design-system/
      const r = await ask('/_page', one).catch(() => null);
      if (r?.status === 404) for (const name of entries(mine + coded(one) + ':')) localStorage.removeItem(name);
    }
  }

  // each field as it was typed: a page may read its query by its text
  const query = location.search.slice(1).split('&').filter((field) => !['static', 'key', ...(viewed ? ['v'] : [])].includes([...new URLSearchParams(field).keys()][0])).join('&');
  let frame;
  // where the page is scrolled to, by its own word; the same while its new frame is asked to go there; whether a hash was typed since; the project the page is of
  let scrolled = null, goal = null, jumped = false, project = '';
  const px = (v) => Math.min(1e7, Math.max(-1e7, v));
  /** Takes where a pong says the page is scrolled to, when that has its shape. */
  function locate({ moved, left, top }) {
    if (typeof moved !== 'boolean' || ![left, top].every(Number.isFinite)) return;
    if (moved) goal = null;
    if (!goal) scrolled = { left: px(left), top: px(top), behavior: 'instant' };
  }
  /** Asks the frame to scroll to where the page was, a few times, as a page may grow once loaded; frame.js takes none after the user's own scroll. */
  function rescroll() {
    if (goal) for (const ms of [0, 150, 400, 700, 1000]) setTimeout(() => { if (goal) tell('scroll', goal); }, ms);
  }
  function build(at, carried = {}, found = []) {
    const left = frame, was = focused(), mine = frame = document.createElement('iframe');
    takes = counted = [];
    dropBrought();
    if (jumped || at.project !== project) scrolled = null;
    if (at.project !== project) {
      refused.clear();
      failed = {};
      if (note?.project && note.project !== at.project) explain(MOVED);
      else if (note?.why.textContent === MOVED) explain('');
    }
    [goal, jumped, project] = [scrolled, false, at.project];
    frame.setAttribute('sandbox', RULES.sandbox);
    frame.setAttribute('allow', 'clipboard-write');
    frame.title = at.title;
    const seed = { dk: 1, max: RULES.state_max, store: Object.fromEntries(isObject(at.state) ? seeded(at, found) : stored(at)), ...(isObject(at.data) ? { data: forFrame(at.data) } : {}) }; // a version view's state is the live page's, its outbox empty
    if (carried.text !== undefined) seed.snap = carried.text; // the page's own snapshot, for this one frame
    // this tab's sessionStorage of the page, as its last frame held it at the save: only where it fits the 256 KB beside what stored(at) just counted
    if (carried.session?.length && carried.session.reduce((n, [k, v]) => n + k.length + v.length, used) <= CAP) seed.session = Object.fromEntries(carried.session);
    frame.name = JSON.stringify(seed);
    frame.src = at.src + (query && '?' + query) + location.hash;
    frame.onload = () => {
      rescroll();
      if (note?.asked) tell('ask'); // a frame replaced before it answered
      setTimeout(() => { if (mine === frame) { goal = null; unlist(); } }, 1000);
    };
    unsaved.clear();
    drawStorage();
    $('frame').replaceChildren(frame);
    if (was !== left && was.checkVisibility()) take(was);
    watch();
  }
  function tell(t, data) { frame?.contentWindow.postMessage({ dk: 1, t, ...data }, '*'); } // a null origin takes no other target

  let pings = 0, next = 0, patience = 0, answered = () => {};
  function ping() {
    clearTimeout(next);
    tell('ping', { n: ++pings });
    if (!document.hidden) next = setTimeout(ping, 2000);
  }
  function expect() {
    clearTimeout(patience);
    if (!document.hidden) patience = setTimeout(() => say({ hung: true }), 8000);
  }
  /** Pings the frame every 2 s and gives each answer 8 s, for as long as there is a frame and the viewer is visible. */
  function watch() {
    clearTimeout(next); clearTimeout(patience);
    if (frame) { expect(); ping(); }
  }
  document.addEventListener('visibilitychange', watch);
  /** Done when the frame has answered a ping, after the messages it still held, or after 300 ms. */
  const emptied = () => new Promise((done) => {
    ping();
    const n = pings;
    answered = (m) => { if (m.n >= n) done(); };
    setTimeout(done, 300);
  });
  let answer = null; // settles the snapshot ask the frame owes an answer to
  /** What the frame hands its next frame, asked at a save of the page: its snapshot message, or {} when none in shape comes in 300 ms (frame.js gives the page's own dkSnapshot 200 of them). */
  function snapshot() {
    return new Promise((done) => {
      const mine = (m) => { if (answer === mine) answer = null; done(m); };
      answer = mine;
      tell('snapshot?');
      setTimeout(() => mine({}), 300);
    });
  }

  /** Puts an area that says why, with a way back, in the frame's place; the focus stays on a control of the viewer, else goes to what it says. */
  function stop(why) {
    const left = frame, was = focused(), text = make('p', `Page stopped: ${why}.`, { tabIndex: -1 }), acts = make('div'), area = make('div');
    frame = null;
    dropBrought();
    watch(); say({ hung: false });
    const held = !was.isConnected || [left, document.body].includes(was);
    if (!held) area.setAttribute('role', 'alert');
    acts.append(button('Reload page', show, { className: 'primary' }), make('a', 'Back to gallery', { href: RULES.gallery, draggable: false }));
    area.className = 'stopped';
    area.append(text, acts);
    $('frame').replaceChildren(area);
    (held ? text : was).focus();
  }
  document.addEventListener('securitypolicyviolation', (e) => {
    if (frame && e.effectiveDirective === 'frame-src') stop('it tried to open another site');
  });

  const { knobs: KNOBS, picked: [FIRST, LAST] } = RULES; // a knob: its range, or its two values, and its words
  const whole = (pattern) => new RegExp(`^(?:${pattern})$`), SCOPE = whole(RULES.scope), PATH = whole(RULES.path);
  // what serve.py's _hidden escapes: it draws nothing, or reorders the text around it
  const HIDDEN = new RegExp(`([${RULES.hidden}])`, 'u');
  const isPick = (m) => (m.picked === null || Number.isInteger(m.picked)) && isObject(m.knobs) && isObject(m.text);
  /** [scope, its object] for the scopes named, then for the artboards 1 to 99 in order. */
  const scopes = (of, ...named) => [...named.map((k) => [k, of[k]]), ...Object.entries(of).filter(([k]) => SCOPE.test(k))].filter(([, v]) => isObject(v));
  function knob([low, high], v) {
    if (typeof low === 'string') return v === low || v === high ? v : undefined;
    return typeof v === 'number' && !Number.isNaN(v) ? Math.min(high, Math.max(low, v)) : undefined;
  }
  // by code point, and a lone surrogate as "?", as Python counts and serve.py stores them
  const cut = (s, n) => Array.from(s.slice(0, 2 * n)).slice(0, n).join('').replace(/\p{Cs}/gu, '?');
  const codePoints = (s) => Array.from(s).length;
  /** The picked, knobs and text of a report as picks.py would store them: what is shown is what is sent. */
  function clamp({ picked, knobs, text }) {
    const shot = { picked: picked >= FIRST && picked <= LAST ? picked : null, knobs: {}, text: {} };
    for (const [scope, given] of scopes(knobs, 'all')) {
      const own = Object.entries(KNOBS).map(([name, rule]) => [name, knob(rule, given[name])]).filter(([, v]) => v !== undefined);
      if (own.length) shot.knobs[scope] = Object.fromEntries(own);
    }
    let left = RULES.edits;
    for (const [scope, given] of scopes(text)) {
      for (const [path, edit] of Object.entries(given)) {
        if (!left || !PATH.test(path) || !isObject(edit) || typeof edit.was !== 'string' || typeof edit.now !== 'string') continue;
        (shot.text[scope] ||= {})[path] = { was: cut(edit.was, RULES.chars), now: cut(edit.now, RULES.chars) };
        left--;
      }
    }
    return shot;
  }
  /** A page's words, apart from the text around them, a character that draws nothing as its number. */
  function drawn(s) {
    const bdi = make('bdi');
    bdi.append(...s.split(HIDDEN).map((part, i) => (i % 2 ? make('code', 'U+' + part.codePointAt(0).toString(16).toUpperCase()) : part)));
    return bdi;
  }
  const worded = (name, v) => KNOBS[name][2].replace('{}', () => (typeof v === 'string' ? v : String(+v.toFixed(RULES.decimals))));
  /** A line for each knob value and each text edit, as the parts of a list item. */
  function lines({ knobs, text }) {
    const named = (scope) => (scope === 'all' ? 'All artboards' : 'Artboard ' + scope);
    return [
      ...scopes(knobs, 'all').flatMap(([scope, own]) => Object.entries(own).map(([name, v]) => [`${named(scope)}: ${worded(name, v)}`])),
      ...scopes(text).flatMap(([scope, own]) => Object.entries(own).map(([path, { was, now }]) => [`${named(scope)} text, ${path}: “`, drawn(was), '” → “', drawn(now), '”'])),
    ];
  }
  function list(label, items, more) {
    const ul = make('ul', null, more);
    ul.setAttribute('aria-label', label);
    for (const parts of items) {
      const li = make('li');
      li.append(...parts);
      ul.append(li);
    }
    return ul;
  }

  const REFUSALS = [400, 403, 413, 507];
  // the routes that read a 404 or a 409 as a refusal too: a root that is gone, or another project, is never recorded by sending again (spec 33)
  const REFUSED_TOO = { '/_action': [404, 409], '/_note_reply': [404, 409], '/_state': [404, 409] };
  const same = (a, b) => JSON.stringify(a) === JSON.stringify(b);
  const newCid = () => Array.from(crypto.getRandomValues(new Uint8Array(8)), (b) => b.toString(16).padStart(2, '0')).join('');
  /** Posts body to a write route, under the project body names, else the one shown, else none: what it said, why it is not recorded, '' once it is (taken says which answer says so), and whether the same again would be refused too. */
  async function post(route, header, body, taken = (said) => said?.recorded === true) {
    try {
      const r = await fetch(route, { method: 'POST', headers: { 'Content-Type': 'application/json', [header]: '1', ...(viewed ? { 'X-Design-Kit-View': viewed } : {}) }, body: JSON.stringify({ ...body, project: (body.project ?? project) || undefined }), signal: AbortSignal.timeout(10000) });
      const said = await r.json().catch(() => null);
      return { said, why: r.ok && taken(said) ? '' : 'Not recorded: ' + (said?.error || 'the server answered ' + r.status), refused: REFUSALS.includes(r.status) || !!REFUSED_TOO[route]?.includes(r.status) };
    } catch (e) {
      return { why: 'The preview server did not answer', refused: false };
    }
  }
  function keepInTab(name, value) {
    try {
      if (value === undefined) sessionStorage.removeItem(name); else sessionStorage.setItem(name, JSON.stringify(value));
    } catch (e) { /* this browser keeps no site data: as long as this viewer */ }
  }
  function keptInTab(name, otherwise) {
    try { return JSON.parse(sessionStorage.getItem(name)); } catch (e) { return otherwise; }
  }
  // A loopback viewer's live page keeps its state on the server (POST /_state, spec resolutions 45-48). This tab's id; where its outbox for the page is kept in this origin, '' where state stays in the browser (a LAN viewer) or is dropped (a version view); the project it was opened under; its batches, [{ cid, at, ops, sent }] or a move-in's [{ cid, at, movein, names, held, sent }], each given its cid as it is made, the first in flight once sent, the last taking new ops until it is sent; whether a post is out, the retry timer, how many retries were made, why the last batch was not saved, and whether this browser refused to keep the outbox
  // how long an outbox's owner counts as alive, how long since it was seen before another tab takes its outbox up, and how long a batch is kept (resolutions 45, 46)
  const ALIVE = 60 * 1000, UNSEEN = 2 * 60 * 1000, DAY = 24 * 3600 * 1000;
  const aliveOf = (name) => { try { return JSON.parse(localStorage.getItem(name))?.alive; } catch (e) { return undefined; } };
  // a duplicated tab carries the id of a tab still alive, and takes one of its own
  let TAB = keptInTab('dk-tab');
  if (!/^[0-9a-f]{16}$/.test(TAB) || entries('dk-outbox:').some((name) => name.endsWith(':' + TAB) && aliveOf(name) > Date.now() - ALIVE)) TAB = newCid();
  keepInTab('dk-tab', TAB);
  // the outboxes of this page that other, gone tabs left and this tab took up, [{ name, batches }], sent before its own
  let adopted = [];
  let outboxAt = '', stateProject = '', batches = [], posting = false, retrying = 0, tries = 0, notSaved = '', unkept = false;
  const RETRIES = [1000, 4000, 16000];
  const isOp = (op) => Array.isArray(op) && (op.length === 1 && op[0] === 'clear' || op.length === 2 && op[0] === 'del' && isText(op[1]) || op.length === 3 && op[0] === 'set' && isText(op[1]) && isText(op[2]));
  const isPair = (p) => Array.isArray(p) && p.length === 2 && isText(p[0]) && isText(p[1]);
  const isBatch = (b) => isObject(b) && /^[0-9a-f]{16}$/.test(b.cid) && Number.isFinite(b.at) && (b.sent === undefined || typeof b.sent === 'boolean') && (Array.isArray(b.ops) ? b.ops.every(isOp) : Array.isArray(b.movein) && b.movein.every(isPair) && Array.isArray(b.names) && b.names.every(isText) && Number.isInteger(b.held));
  const unitsOf = (op) => (op[0] === 'clear' ? 0 : op[1].length + (op[0] === 'set' ? op[2].length : 0));
  function apply(items, [verb, k, v]) {
    if (verb === 'set') items.set(k, v); else if (verb === 'del') items.delete(k); else items.clear();
  }
  function keptOutbox(name) {
    try {
      const kept = JSON.parse(localStorage.getItem(name));
      return Array.isArray(kept?.batches) ? kept.batches.filter(isBatch) : [];
    } catch (e) { return []; }
  }
  /** Writes the outbox to this origin before anything in it is sent (write-ahead); a browser that will not keep it is remembered, and said once a batch is not saved. */
  function keepOutbox() {
    try {
      localStorage.setItem(outboxAt, JSON.stringify({ alive: Date.now(), batches }));
      for (const one of adopted) {
        if (one.batches.length) localStorage.setItem(one.name, JSON.stringify({ alive: Date.now(), batches: one.batches }));
        else localStorage.removeItem(one.name);
      }
      adopted = adopted.filter((one) => one.batches.length);
      unkept = false;
    } catch (e) { unkept = true; }
  }
  /** Adds a write to the batch that takes new ops: a later op on a key replaces an earlier one there, and a clear() drops all before it. */
  function queue(op) {
    let next = batches[batches.length - 1];
    if (!next || next.sent || next.movein) batches.push(next = { cid: newCid(), at: Date.now(), ops: [] });
    next.ops = op[0] === 'clear' ? [] : next.ops.filter((o) => o[0] === 'clear' || o[1] !== op[1]);
    next.ops.push(op);
    keepOutbox();
  }
  /** A key the page's 256 KB has no room for: told to the frame, which reports it again with its next write, and shown in the FULL strip. */
  function refuseKey(k) {
    if (unsaved.size < 1000) unsaved.add(k); // a page may name any number
    tell('storefull', { k });
  }
  function drawStorage() {
    bring('storage', () => strip('storage', notSaved ? { text: notSaved } : unsaved.size ? FULL : null));
  }
  /** Takes a store message of the page into the outbox, each key checked against RULES.state_max as the server counts it (resolution 23). */
  function keepServed({ items, clear }) {
    if (clear) {
      costs.clear();
      used = 0;
      unsaved.clear();
      queue(['clear']);
    }
    for (const [k, v] of items || []) {
      const cost = v === null ? 0 : k.length + v.length;
      if (cost && used - (costs.get(k) || 0) + cost > CAP) {
        refuseKey(k);
        continue;
      }
      count(k, cost);
      unsaved.delete(k);
      queue(v === null ? ['del', k] : ['set', k, v]);
    }
    drawStorage();
    pump();
  }
  /** Sends the first batch, one post at a time, always under the cid it was made with, and acts on the answer: recorded drops it; 507 for the page's 256 KB refuses its sets and sends its removals on; any other refusal drops it with its line; no answer or a 500 is retried at 1, 4 and 16 s, then kept until the next frame build or stream reconnect (resolution 47). */
  async function pump() {
    const from = adopted.find((one) => one.batches.length), list = from ? from.batches : batches;
    if (posting || retrying || tries > RETRIES.length || !outboxAt || !list.length) return;
    const mine = list[0], at = outboxAt;
    if (!mine.sent) {
      let n = 0;
      const cut = mine.ops ? mine.ops.findIndex((op) => (n += unitsOf(op)) > CAP) : -1;
      if (cut > 0) list.splice(1, 0, { cid: newCid(), at: mine.at, ops: mine.ops.splice(cut) });
      mine.sent = true;
      keepOutbox();
    }
    posting = true;
    const { said, why, refused } = await post('/_state', 'X-Design-Kit-State', { page: path, ...(mine.ops ? { ops: mine.ops } : { movein: mine.movein }), cid: mine.cid, project: stateProject });
    posting = false;
    if (at !== outboxAt || list[0] !== mine) return;
    if (!why) {
      list.shift();
      tries = 0;
      notSaved = '';
      if (mine.movein) movedIn(mine, said);
    } else if (mine.ops && Number.isInteger(said?.bytes)) {
      list.shift();
      for (const [verb, k] of mine.ops) if (verb === 'set') { count(k, 0); refuseKey(k); }
      used = said.bytes;
      const rest = mine.ops.filter(([verb]) => verb !== 'set');
      if (rest.length) list.unshift({ cid: newCid(), at: mine.at, ops: rest });
    } else if (refused) {
      list.shift();
      tries = 0;
      notSaved = 'Not saved: ' + (said?.error || 'the server refused it');
    } else {
      notSaved = (unkept ? 'Not saved, and this browser would not keep them: ' : 'Not saved: ') + (said?.error || 'the preview server did not answer') + '. Changes are kept in this browser and sent when it is back.';
      if (tries < RETRIES.length) retrying = setTimeout(() => { retrying = 0; pump(); }, RETRIES[tries]);
      tries++;
      keepOutbox();
      return drawStorage();
    }
    keepOutbox();
    drawStorage();
    pump();
  }
  /** Takes up this tab's outbox for the page shown: a loopback viewer of the live page keeps its state on the server, a LAN viewer in this browser, a version view nowhere. */
  function openOutbox(at) {
    const now = local && !viewed && isObject(at.state) ? `dk-outbox:${at.project}:${coded(page)}:${TAB}` : '';
    if (now !== outboxAt) {
      outboxAt = now;
      stateProject = at.project;
      posting = false;
      batches = now ? keptOutbox(now) : [];
      adopted = [];
    }
    clearTimeout(retrying);
    retrying = tries = 0;
    notSaved = at.state?.error ? 'Not saved: ' + at.state.error : batches.length ? notSaved : '';
    adopt();
  }
  /** Takes up the outboxes other tabs left for this page, whose owner said goodbye (alive 0) or was last seen over 2 minutes ago, and drops every batch older than a day, saying how many changes went (resolutions 45, 46). */
  function adopt() {
    if (!outboxAt) return;
    const now = Date.now(), mine = outboxAt.slice(0, outboxAt.lastIndexOf(':') + 1);
    let dropped = 0;
    const fresh = (list) => list.filter((b) => now - b.at < DAY || ((dropped += (b.ops || b.movein).length), false));
    for (const name of entries(mine)) {
      if (name === outboxAt || adopted.some((one) => one.name === name)) continue;
      const alive = aliveOf(name);
      if (alive === 0 || Number.isFinite(alive) && alive < now - UNSEEN) adopted.push({ name, batches: keptOutbox(name) });
    }
    batches = fresh(batches);
    for (const one of adopted) one.batches = fresh(one.batches);
    keepOutbox();
    if (dropped) notSaved = `Not saved: ${dropped} ${dropped === 1 ? 'change' : 'changes'} older than a day ${dropped === 1 ? 'was' : 'were'} dropped.`;
  }
  /** This origin's 0.22.0 entries of the page, the 0.19.3 board key among them, as [[key, value]], and the names to remove once the server has them. */
  function oldStore(at) {
    const found = [], names = [];
    prefix = `dk-store:${at.project}:${coded(page)}:`;
    try {
      for (const name of entries(prefix)) { found.push([name.slice(prefix.length), localStorage.getItem(name)]); names.push(name); }
      const board = 'design-kit:/' + at.src.split('/').slice(3).join('/');
      const old = found.some(([k]) => k === board) ? undefined : oldKeys().find((one) => localStorage.getItem(one) !== null);
      if (old) { found.push([board, localStorage.getItem(old)]); names.push(old); }
    } catch (e) { /* this browser keeps no site data */ }
    return { found, names };
  }
  /** Queues one move-in of this origin's 0.22.0 entries for the keys the server lacks, ahead of the ops not yet sent; none while one is queued (resolution 48). */
  function moveIn(at, { found, names }) {
    if (!found.length || batches.some((b) => b.movein)) return;
    const movein = found.filter(([k]) => !Object.hasOwn(at.state.items, k));
    if (!movein.length) return movedIn({ names, held: found.length }, {}); // the server refuses an empty move-in
    batches.splice(batches[0]?.sent ? 1 : 0, 0, { cid: newCid(), at: Date.now(), movein, names, held: found.length - movein.length });
    keepOutbox();
  }
  /** Once a move-in is recorded: its entries leave this origin, and how many the server's own values outweighed is said once (resolution 30). */
  function movedIn({ names, held }, said) {
    for (const name of names) try { localStorage.removeItem(name); } catch (e) { /* gone */ }
    const n = held + (said.kept || 0);
    if (n) strip('kept', { text: `${n} older ${n === 1 ? 'value' : 'values'} in this browser ${n === 1 ? 'was' : 'were'} kept on the server's`, acts: [['Dismiss', () => strip('kept', null)]] });
  }
  /** The page's items as its frame reads them: the server's, then this origin's 0.22.0 entries for keys it lacks, then this tab's batches in order; counted for keepServed. */
  function seeded(at, found) {
    const items = new Map(Object.entries(at.state.items));
    for (const [k, v] of found) if (!items.has(k)) items.set(k, v);
    for (const b of [...adopted.flatMap((one) => one.batches), ...batches]) for (const op of b.ops || []) apply(items, op);
    costs.clear();
    used = 0;
    for (const [k, v] of items) count(k, k.length + v.length);
    return items;
  }
  setInterval(() => { if (outboxAt) keepOutbox(); }, 30000); // the owner is alive while it refreshes this
  addEventListener('pagehide', () => {
    if (!outboxAt) return;
    try {
      localStorage.setItem(outboxAt, JSON.stringify({ alive: 0, batches }));
      for (const one of adopted) localStorage.setItem(one.name, JSON.stringify({ alive: 0, batches: one.batches }));
    } catch (e) { /* this browser keeps no site data */ }
  });
  // sessionStorage's name for this page's pick, '' where none can be sent; the pick on screen, { shot, cid, project, updated, sending, why, refused, last }, last being why the one before it was not sent; the one reported since, { shot, updated, project }; the timer that ends the Sent line
  let place = '', pick = null, newer = null, sentFor = 0;
  function stash() {
    const { shot, cid } = newer && !same(newer.shot, pick?.shot) ? newer : pick || {};
    keepInTab(place, shot && { cid, ...shot });
  }
  /** Brings back the pick this tab has not sent, the first time, and once another project is served here. */
  function unstash(at) {
    const now = at.writable && page.startsWith('boards/') ? `dk-pick:${at.project}:${page}` : '';
    if (now === place) return;
    place = now;
    pick = newer = null;
    const { cid, ...shot } = keptInTab(place) || {};
    if (isPick(shot)) pick = { shot: clamp(shot), cid: /^[0-9a-f]{16}$/.test(cid) ? cid : newCid(), project: at.project };
    drawPick();
  }
  function report(m) {
    const shot = clamp(m);
    newer = { shot, updated: !!pick && (pick.updated || !same(shot, pick.shot)), project };
    stash();
    bring('pick', present);
  }
  function present() {
    if (!newer || pick?.sending) return;
    pick = { cid: same(newer.shot, pick?.shot) ? pick.cid : newCid(), last: pick?.why || pick?.last, ...newer };
    newer = null;
    stash();
    drawPick();
  }
  function drawPick() {
    strip('sent', null);
    if (!pick) return strip('pick', null);
    const why = pick.why || pick.last && 'Last Send: ' + pick.last, changes = lines(pick.shot), said = pick.shot.picked ? `Artboard ${pick.shot.picked} picked` : changes.length ? 'Changes, no artboard picked' : 'Pick cleared';
    strip('pick', {
      text: pick.updated ? [said + ' ', make('strong', 'Updated')] : said,
      more: [...(changes.length ? [list('Changes', changes, { tabIndex: 0 })] : []), ...(why ? [make('p', why, { className: 'why' })] : [])],
      acts: [...(pick.refused ? [] : [guard(button(pick.why ? 'Send again' : 'Send pick', null, { className: 'primary' }), send)]), guard(button('Discard'), discard)],
    });
  }
  function discard() {
    pick = null;
    stash();
    drawPick();
  }
  function send() {
    return sendStrip('pick', '/_decision', 'X-Design-Kit-Decision', { cid: pick.cid, board: page.split('/').pop(), ...pick.shot, project: pick.project });
  }

  const isText = (s) => typeof s === 'string';
  const isBox = (r, ...sides) => isObject(r) && sides.every((k) => Number.isFinite(r[k]));
  const isAnchor = (a) => a === null || isObject(a) && [a.selector, a.tag, a.text].every(isText) && isBox(a.rect, 'x', 'y', 'w', 'h');
  const isContext = (c) => isObject(c) && isBox(c.viewport, 'w', 'h') && isText(c.theme) && Array.isArray(c.console) && c.console.length <= 5 && [...c.console].every(isText);
  // what a page says, cut as serve.py's note_row cuts it: its bytes are taken from the note's own
  const anchorOf = ({ selector, tag, text, rect: { x, y, w, h } }) => ({ selector: cut(selector, 512), tag: cut(tag, 32), text: cut(text, 200), rect: { x, y, w, h } });
  const contextOf = ({ viewport: { w, h }, theme, console: lines }) => ({ viewport: { w, h }, theme: cut(theme, 16), console: lines.map((line) => cut(line, 300)) });

  const local = !$('notes').hidden; // another device leaves no note and approves no host
  const ACTION_NAME = whole(RULES.action_name);
  const bytesOf = (s) => new TextEncoder().encode(s).length;
  /** The UTF-8 bytes of a payload's JSON as serve.py writes it again, a byte more for each exponent JSON.stringify writes with one digit (1e-7, Python's 1e-07); Infinity for one JSON cannot write (a cycle, a BigInt). */
  function payloadBytes(payload) {
    try {
      const json = JSON.stringify(payload);
      return bytesOf(json) + (json.match(/\de-\d(?!\d)/g) || []).length;
    } catch (e) { return Infinity; }
  }
  const isAction = (m) => isText(m.name) && ACTION_NAME.test(m.name) && isObject(m.payload) && payloadBytes(m.payload) <= RULES.action_bytes;
  const sameAction = (a, b) => !!a && !!b && a.name === b.name && same(a.payload, b.payload);
  /** drawn() of each line of s, its line breaks kept as breaks. */
  function drawnLines(s) {
    const lines = make('span', null, { className: 'lines' });
    s.split('\n').forEach((line, i) => lines.append(...(i ? ['\n'] : []), drawn(line)));
    return lines;
  }
  // sessionStorage's name for this page's unsent action, '' where none can be sent; the action on screen, { name, payload, cid, project, updated, sending, why, refused, last }; the one reported since, { name, payload, updated, project }
  let actionAt = '', action = null, newerAction = null;
  function stashAction() {
    const one = newerAction && !sameAction(newerAction, action) ? newerAction : action?.refused ? null : action;
    keepInTab(actionAt, one ? { name: one.name, payload: one.payload, cid: one.cid } : undefined);
  }
  /** Brings back the action this tab has not sent, the first time, and once another project is served here; none in a version view or over the LAN. */
  function unstashAction(at) {
    const now = local && !viewed && at.writable ? `dk-action:${at.project}:${page}` : '';
    if (now === actionAt) return;
    actionAt = now;
    action = newerAction = null;
    const kept = now && keptInTab(now);
    if (kept && isAction(kept)) action = { name: kept.name, payload: kept.payload, cid: /^[0-9a-f]{16}$/.test(kept.cid) ? kept.cid : newCid(), project: at.project };
    drawAction();
  }
  function reportAction({ name, payload }) {
    newerAction = { name, payload, updated: !!action && (action.updated || !sameAction({ name, payload }, action)), project };
    stashAction();
    bring('action', presentAction);
  }
  function presentAction() {
    if (!newerAction || action?.sending) return;
    action = { cid: (sameAction(newerAction, action) && action.cid) || newCid(), last: action?.why || action?.last, ...newerAction };
    newerAction = null;
    stashAction();
    drawAction();
  }
  function drawAction() {
    strip('sent', null);
    if (!action) return strip('action', null);
    const json = JSON.stringify(action.payload, null, 2), shown = cut(json, 2000), size = sized(payloadBytes(action.payload));
    const said = `This page asks to send ${action.name} to the session`, why = action.why || (action.last && 'Last Send: ' + action.last), payload = make('pre', null, { tabIndex: 0 });
    payload.append(drawnLines(shown));
    strip('action', {
      text: action.updated ? [said + ' ', make('strong', 'Updated')] : said,
      more: [payload, make('p', shown === json ? size : size + '; the first 2,000 characters shown', { className: 'size' }), ...(why ? [make('p', why, { className: 'why' })] : [])],
      acts: [...(action.refused ? [] : [guard(button(action.why ? 'Send again' : 'Send action', null, { className: 'primary' }), sendAction)]), guard(button('Discard'), discardAction)],
    });
  }
  function discardAction() {
    action = null;
    stashAction();
    drawAction();
  }
  function sendAction() {
    return sendStrip('action', '/_action', 'X-Design-Kit-Action', { page: path, name: action.name, payload: action.payload, cid: action.cid, project: action.project });
  }
  // strip kind -> [the item it shows, and what sets it; what stashes it, draws it, and draws the one reported since; the command that reads it]
  const SHOWN = {
    pick: [() => pick, (now) => { pick = now; }, stash, drawPick, present, 'dk decision'],
    action: [() => action, (now) => { action = now; }, stashAction, drawAction, presentAction, 'dk notes'],
  };
  /** Posts the item a strip of kind shows, once, its consent controls pending; at the answer, while the strip still shows it, keeps it with why it was not recorded, a refusal of a route of REFUSED_TOO dropping its cid, or drops it and says Sent for 5 s. */
  async function sendStrip(kind, route, header, body) {
    const [shown, become, stashed, redraw, presented, reads] = SHOWN[kind], mine = shown();
    mine.sending = true;
    // not disabled, which would take the focus off it
    for (const one of document.querySelectorAll(`[data-kind="${kind}"] [data-consent]`)) one.ariaDisabled = 'true';
    const { why, refused } = await post(route, header, body);
    if (mine !== shown()) return;
    become(why ? { ...mine, sending: false, why, refused, cid: refused && REFUSED_TOO[route] ? null : mine.cid } : null);
    stashed();
    redraw();
    if (!why) {
      strip('sent', { text: `Sent. The session reads it with ${reads}.` });
      clearTimeout(sentFor);
      sentFor = setTimeout(() => strip('sent', null), 5000);
    }
    due.set(kind, presented); // bring() would draw it over this, which has not counted as a change yet
  }
  // a page's declared commands, as the server lists them to this machine's viewer of the live page (resolution 31), [{ name, argv, cwd, every, timeout, digest, approved }]; the newest GET /_data asked, whose answer alone is taken (resolution 39); sessionStorage's name for the commands Not now hid in this tab, by digest; whether an Allow or a Stop running waits for its answer; why the last Allow of a digest was not recorded
  let sources = [], dataAsked = 0, hiddenAt = '', allowing = false, askWhy = {};
  const isSource = (s) => isObject(s) && isText(s.name) && Array.isArray(s.argv) && s.argv.every(isText) && isText(s.cwd) && (s.every === null || Number.isInteger(s.every)) && isText(s.digest) && typeof s.approved === 'boolean';
  /** Takes the sources /_page or GET /_data listed: none in a version view or over the LAN. */
  function takeSources(list) {
    sources = local && !viewed && Array.isArray(list) ? list.filter(isSource) : [];
    bring('data', drawAsk);
  }
  /** Reads the page's values and sources again; an answer older than one already taken is dropped (resolution 39). */
  async function readData() {
    if (!local || viewed) return null;
    const mine = ++dataAsked, got = await json(ask('/_data', path));
    if (!got || mine !== dataAsked) return null;
    takeSources(got.sources);
    takeData(got);
    return got;
  }
  /** The data strip for the first command by name that is not allowed and that Not now did not hide in this tab: what the session set the page to run, each argument as text, its folder and interval (spec 12, resolution 36). */
  function drawAsk() {
    const hidden = keptInTab(hiddenAt, {}) || {}, src = sources.find((s) => !s.approved && hidden[s.name] !== s.digest);
    if (!src) return strip('data', null);
    const where = make('p', null, { className: 'where' });
    where.append('in ', drawn(src.cwd), src.every ? `, every ${src.every} s` : '', '; it runs whatever these files hold when it runs.');
    strip('data', {
      text: ['The session set this page to run ', drawn(src.name), ':'],
      more: [list('Command', src.argv.map((a) => [drawn(a)]), { tabIndex: 0, className: 'argv' }), where, ...(askWhy.digest === src.digest ? [make('p', askWhy.why, { className: 'why' })] : [])],
      acts: [guard(button('Allow', null, { className: 'primary', ariaDisabled: allowing ? 'true' : null }), () => allow(src)), guard(button('Not now'), () => notNow(src))],
    });
  }
  function notNow(src) {
    keepInTab(hiddenAt, { ...(keptInTab(hiddenAt, {}) || {}), [src.name]: src.digest });
    drawAsk();
  }
  /** Posts your Allow of src's digest once per press; a 409 (the command changed) draws the strip again from a fresh read, with the new command (spec 12). */
  async function allow(src) {
    if (allowing) return;
    allowing = true;
    for (const one of document.querySelectorAll('[data-kind="data"] [data-consent]')) one.ariaDisabled = 'true';
    const { why } = await post('/_data_allow', 'X-Design-Kit-Data', { page: path, name: src.name, digest: src.digest, cid: newCid(), project });
    allowing = false;
    askWhy = why ? { digest: src.digest, why } : {};
    if (!(await readData())) drawAsk();
  }
  // the page's values as the frame is handed them, {name: {value?, at, error?}} (never a stderr: I6); each one's last outcome as the Data panel shows it; when this viewer started each run it waits on; whether a press of Refresh data waits for its answer; when each interval request was last made
  let values = {}, outcomes = {}, running = {}, refreshing = false;
  const asked = {};
  const forFrame = (data) => Object.fromEntries(Object.entries(isObject(data) ? data : {}).filter(([, e]) => isObject(e) && isText(e.at)).map(([n, e]) => [n, Object.fromEntries(['value', 'at', 'error'].filter((k) => k in e).map((k) => [k, e[k]]))]));
  const ranAt = (e) => (isObject(e) && isText(e.at) ? Date.parse(e.at) : NaN);
  /** Takes a GET /_data answer: hands the frame the values (one data message, the whole set, resolution 39's newest read alone), and draws the bar's data controls and the Data panel. */
  function takeData(got) {
    const now = forFrame(got.data);
    for (const [name, since] of Object.entries(running)) if (ranAt(got.data?.[name]) >= since - 1000) delete running[name];
    if (!same(now, values)) tell('data', { data: now });
    values = now;
    drawData(got.data || {});
  }
  const dataList = list('Commands of this page', [], { className: 'sources' });
  /** Refresh data in the bar while a command of the page is allowed, Data with the panel that lists each command's last outcome and its Stop running (resolution 33). */
  function drawData(data) {
    outcomes = data;
    const shown = sources.length > 0, allowed = sources.some((s) => s.approved);
    if (!$('data') && shown) {
      $('notes').after(button('Data', null, { id: 'data' }), guard(button('Refresh data', null, { id: 'refresh' }), refreshData));
      panel('data', 'Live data on this page', dataList);
    }
    if (!$('data')) return;
    $('data').hidden = !shown;
    $('refresh').hidden = !allowed;
    $('refresh').ariaDisabled = refreshing ? 'true' : null;
    if (!shown && open === 'data') toggle('data');
    const now = list('Commands of this page', sources.map((s) => outcome(s, data[s.name])), { className: 'sources' });
    if (!dataList.isEqualNode(now)) {
      const at = focused(), held = dataList.contains(at) && at.dataset.stop;
      dataList.replaceChildren(...now.childNodes);
      const to = held && [...dataList.querySelectorAll('[data-stop]')].find((one) => one.dataset.stop === held);
      if (held) take(to || $('data'));
    }
  }
  /** One command's line: its name, then running, updated <local time> or failed: <error> with the first 300 characters of its stderr in a details region; Stop running while it is allowed. */
  function outcome(s, e) {
    const parts = [drawn(s.name), ': '];
    if (running[s.name]) parts.push('running');
    else if (isObject(e) && isText(e.error)) {
      const tail = make('details'), said = make('summary', 'failed: ');
      said.append(drawn(e.error));
      tail.append(said);
      if (isText(e.stderr) && e.stderr) {
        const pre = make('pre', null, { tabIndex: 0 });
        pre.append(drawnLines(cut(e.stderr, 300)));
        tail.append(pre);
      }
      parts.push(tail);
    } else parts.push(isObject(e) && isText(e.at) ? 'updated ' + when(e.at) : s.approved ? 'not run yet' : 'not allowed');
    if (s.approved) {
      const stop = guard(button('Stop running ' + s.name, null, { className: 'stop' }), () => revoke(s));
      stop.dataset.stop = s.name;
      parts.push(' ', stop);
    }
    return parts;
  }
  /** Runs every allowed command of the page once per press (spec 13); the answer says which started, and each outcome comes by the stream's data event. */
  async function refreshData() {
    if (refreshing) return;
    refreshing = true;
    $('refresh').ariaDisabled = 'true';
    const { said } = await post('/_data_run', 'X-Design-Kit-Data', { page: path, cid: newCid(), project }, (s) => Array.isArray(s?.started));
    refreshing = false;
    for (const name of said?.started || []) running[name] = Date.now();
    const got = await readData();
    if (!got) drawData(outcomes);
  }
  /** Stop running: the approval goes, so the strip asks again, and the server kills a run of it, which stores nothing (resolution 37). */
  async function revoke(s) {
    if (allowing) return;
    allowing = true;
    await post('/_data_allow', 'X-Design-Kit-Data', { page: path, name: s.name, revoke: true, cid: newCid(), project });
    allowing = false;
    delete running[s.name];
    await readData();
  }
  /** Each allowed command with an interval is asked for while the page's frame is shown and visible and its last run is older than its interval, an interval request naming it (spec 14, resolutions 51, 52); a hidden tab asks nothing. */
  setInterval(() => {
    if (!frame || document.visibilityState !== 'visible' || viewed || !local) return;
    const now = Date.now();
    for (const s of sources) {
      if (!s.approved || !s.every || running[s.name] || now - (asked[s.name] || 0) < s.every * 1000) continue;
      const last = ranAt(values[s.name]);
      if (now - last < s.every * 1000) continue;
      asked[s.name] = now;
      post('/_data_run', 'X-Design-Kit-Data', { page: path, name: s.name, interval: true, cid: newCid(), project }, (r) => Array.isArray(r?.started)).then(({ said }) => {
        if (said?.started?.includes(s.name)) running[s.name] = Date.now();
      });
    }
  }, 1000);
  const LOADS = new Map([['script', 'scripts'], ['style', 'styles'], ['img', 'images'], ['font', 'fonts'], ['media', 'media']]);
  const isBlocked = ({ host, kind }) => isText(host) && host.length > 0 && host.length <= 253 && LOADS.has(kind);
  const words = (kinds) => [...LOADS].filter(([kind]) => kinds.has(kind)).map(([, word]) => word).join(', ');
  // the hosts this page may load from; why it may from none; those to stay blocked in this tab, and sessionStorage's name for them; those a change is asked for; the last one refused
  let hosts = [], broken = '', kept = new Set(), keptAt = '', failed = {};
  const asking = new Set();
  // host -> the kinds of file the page was refused from it, none yet when it was just removed, the frame last refused one, and the project shown then
  const refused = new Map();
  let listing = make('div');
  const refusal = make('p', null, { className: 'why', role: 'status' });
  function refuse({ host: given, kind }) {
    const host = given.toLowerCase(), { kinds = new Set() } = refused.get(host) || {};
    if (hosts.includes(host) || !refused.has(host) && refused.size >= 100) return; // a page may name any number
    refused.set(host, { kinds: kinds.add(kind), frame, project });
    setTimeout(() => bring('blocked', drawHosts), 300); // the refusals of one load come one by one, and are said once
  }
  /** Forgets the hosts that only a frame before this one was refused; called once this one is loaded and has said its own. */
  function unlist() {
    for (const [host, at] of refused) if (at.frame !== frame) refused.delete(host);
    bring('blocked', drawHosts);
  }
  /** Takes /_page's word for what this page may load. */
  function admit(at) {
    if (!local) return;
    hosts = at.hosts;
    broken = at.hosts_error ? at.hosts_error[0].toUpperCase() + at.hosts_error.slice(1) : '';
    for (const host of hosts) refused.delete(host);
    keptAt = `dk-blocked:${at.project}:${page}`;
    kept = new Set(keptInTab(keptAt, kept) || []);
    drawHosts();
  }
  function keepBlocked(host, on) {
    if (on) kept.add(host); else kept.delete(host);
    keepInTab(keptAt, [...kept]);
  }
  /** Has the server let this page load from host, or no longer, and the page framed anew once it does. */
  async function permit(host, allow) {
    if (asking.has(host)) return;
    asking.add(host);
    failed = {};
    refusal.textContent = ''; // so the same refusal again is read out again
    for (const one of document.querySelectorAll('[data-host]')) if (one.dataset.host === host) one.ariaDisabled = 'true';
    const { said: answer, why } = await post('/_allow', 'X-Design-Kit-Allow', { page, host, allow, project: refused.get(host)?.project }, (given) => Array.isArray(given?.hosts));
    asking.delete(host);
    if (why) failed = { host, why };
    else {
      hosts = answer.hosts;
      refused.delete(host);
      if (allow) keepBlocked(host, false); else refused.set(host, { kinds: new Set() });
    }
    drawHosts();
    if (why) return;
    reframedByAllow = true;
    await show();
    reframedByAllow = false;
  }
  /** A button that lets this page load from host, or ends that: guarded both ways, as a double click on Allow reaches the Remove that takes its place. */
  function permitting(label, host, allow) {
    const control = button(label, null, { ariaLabel: `${label}: ${drawn(host).textContent}`, ariaDisabled: asking.has(host) ? 'true' : null });
    control.dataset.host = host;
    return guard(control, () => permit(host, allow));
  }
  function drawHosts() {
    const asks = [...refused].filter(([host, { kinds }]) => kinds.size && !kept.has(host)), shown = new Map(asks.slice(0, 10)), more = asks.length - shown.size;
    for (const { dataset: { key } } of $('strips').querySelectorAll('[data-kind="blocked"]')) if (!shown.has(key)) strip('blocked', null, key);
    for (const [host, { kinds }] of shown) {
      const whys = [host === asks[0][0] && broken, host === failed.host && failed.why].filter(Boolean);
      strip('blocked', {
        text: [drawn(host), ' blocked: ' + words(kinds)],
        more: whys.map((why) => make('p', why, { className: 'why' })),
        acts: [permitting('Allow for this page', host, true), button('Keep blocked', () => { keepBlocked(host, true); drawHosts(); }, { ariaLabel: 'Keep blocked: ' + drawn(host).textContent })],
      }, host);
    }
    strip('more', more ? { text: `${more} more ${more === 1 ? 'host' : 'hosts'} blocked; Network lists ${more === 1 ? 'it' : 'them'}` } : null);
    const n = hosts.length + refused.size, at = focused(), held = at === $('network') || listing.contains(at);
    $('network').hidden = !n;
    $('network').textContent = `Network (${n})`;
    if (!n && open === 'network') toggle('network');
    if (!n && held) enter();
    drawListing();
  }
  /** Lists the hosts while their panel is open; the focus stays at its host, else goes to the first. */
  function drawListing() {
    const now = make('div'), group = (title, rows) => (rows.length ? [make('h3', title), list(title + ' hosts', rows, { className: 'hosts' })] : []);
    if (open === 'network') {
      now.append(
        ...(broken ? [make('p', broken, { className: 'why' })] : []),
        ...group('Allowed', hosts.map((host) => [drawn(host), permitting('Remove', host, false)])),
        ...group('Blocked', [...refused].map(([host, { kinds }]) => [drawn(host), ...(kinds.size ? [make('span', words(kinds))] : []), permitting('Allow', host, true)])),
      );
    }
    const why = failed.why ? `${drawn(failed.host).textContent}: ${failed.why}` : '';
    if (refusal.textContent !== why) refusal.textContent = why; // a status written again is read out again
    if (listing.isEqualNode(now)) return;
    const at = focused(), held = listing.contains(at) && at.dataset.host;
    listing.replaceWith(now);
    listing = now;
    const to = held && ([...now.querySelectorAll('button')].find((one) => one.dataset.host === held) || now.querySelector('button'));
    if (to) take(to);
  }

  const path = '/' + page.split('/').map(encodeURIComponent).join('/'); // as page_of reads it
  const isArtifact = /^artifacts\/[a-z0-9-]+\.html$/.test(page);
  const mark = make('span', null, { id: 'version' });
  function marked(newest) { mark.textContent = 'Version ' + viewed + ' of ' + newest; }
  if (viewed) {
    marked(document.body.dataset.newest);
    $('chip').after(mark, make('a', 'Back to live', { id: 'live', href: path, draggable: false }));
  }
  const sized = (n) => (n < 1024 ? n + ' B' : n < 1048576 ? (n / 1024).toFixed(1) + ' KB' : (n / 1048576).toFixed(1) + ' MB');
  function when(iso) {
    const d = new Date(iso), two = (n) => String(n).padStart(2, '0');
    return Number.isNaN(d.getTime()) ? iso : `${d.getFullYear()}-${two(d.getMonth() + 1)}-${two(d.getDate())} ${two(d.getHours())}:${two(d.getMinutes())}`;
  }
  const since = make('p', null, { className: 'changed', hidden: true });
  let shownVersions = [], listedVersions = list('Versions of this page', [], { className: 'versions' }), older = null;
  let restorable = false, restoring = null; // whether this peer may restore, as /_versions.json says; the restore pressed last, { v, cid, sending }
  let hushed = 0; // until when a save's reload asks no snapshot: one this viewer's own restore caused hands the restored version nothing of the newer one
  const stated = make('p', null, { className: 'restored', role: 'status' });
  function versionRow({ v, date, bytes }) {
    const open = (e) => {
      if (e.button || e.ctrlKey || e.metaKey || e.shiftKey || e.altKey || !busy()) return;
      e.preventDefault();
      const to = e.currentTarget.href;
      offerVersion('Open', v, () => location.assign(to));
    };
    return [
      make('a', 'Version ' + v, { href: path + '?v=' + v, draggable: false, ariaCurrent: String(v) === viewed ? 'page' : null, onclick: open }), ' ', make('time', when(date), { dateTime: String(date) }), ' ', make('span', sized(bytes)),
      ...(restorable ? [' ', guard(button('Restore', null, { className: 'restore', ariaLabel: 'Restore version ' + v, ariaDisabled: restoring?.sending ? 'true' : null }), () => restore(v))] : []),
    ];
  }
  /** Asks, in a strip, before label (Open or Restore) of version v is done while busy(): act runs on the strip's guarded button, Dismiss drops it. */
  function offerVersion(label, v, act) {
    const done = () => strip('version', null);
    strip('version', { text: `${waiting()}. ${label} version ${v} anyway?`, acts: [guard(button(label, null, { className: 'primary' }), () => { done(); act(); }), ['Dismiss', done]] });
  }
  function restore(v) {
    if (restoring?.sending) return;
    if (busy()) return offerVersion('Restore', v, () => restoreNow(v));
    restoreNow(v);
  }
  /** Posts the restore of v once; the cid is kept for v while no answer says it was done or would be refused again, so a press after a lost answer makes no second version. */
  async function restoreNow(v) {
    if (restoring?.sending) return;
    if (restoring?.v !== v) restoring = { v, cid: newCid() };
    const mine = restoring;
    mine.sending = true;
    for (const one of document.querySelectorAll('#drawer .restore')) one.ariaDisabled = 'true';
    stated.textContent = 'Restoring version ' + v + '…';
    hushed = Infinity;
    const { said, why, refused } = await post('/_restore', 'X-Design-Kit-Restore', { page, v, cid: mine.cid }, (given) => given?.ok === true);
    if (hushed) hushed = refused ? 0 : performance.now() + 5000;
    mine.sending = false;
    for (const one of document.querySelectorAll('#drawer .restore')) one.ariaDisabled = null;
    if (!why || refused) restoring = null;
    stated.textContent = why ? why.replace(/^Not recorded: /, 'Not restored: ') : `Version ${said.version} restored from version ${said.from}` + (said.source_restored ? ', with its source.' : `; the source was not restored, as version ${said.from} kept no copy of it.`);
    if (!why) versionsOf();
  }
  async function versionsOf(before = 0) {
    if (!isArtifact) return;
    const at = await json(fetch('/_versions.json?page=' + encodeURIComponent(page) + (before ? '&before=' + before : ''), { cache: 'no-store' }));
    if (!at || !Array.isArray(at.versions)) return;
    restorable = at.restore === true; // the route's own peer rule, not local: a version view restores, a LAN peer never
    if (!at.versions.length && !before) {
      if (!$('versions')) return;
      if (open === 'versions') toggle('versions');
      $('versions').hidden = true;
      return;
    }
    if (!$('versions')) {
      $('notes').after(button('Versions', null, { id: 'versions' }));
      panel('versions', 'Versions', since, stated, listedVersions);
    }
    $('versions').hidden = false;
    if (viewed) marked(at.newest);
    since.textContent = 'Changes since v' + at.newest;
    since.hidden = !at.changed;
    shownVersions = (before ? shownVersions : []).concat(at.versions);
    const now = list('Versions of this page', shownVersions.map(versionRow), { className: 'versions' }), was = focused();
    if (!listedVersions.isEqualNode(now)) {
      const kind = listedVersions.contains(was) && (was.matches('.restore') ? '.restore' : 'a'), named = (one) => one.ariaLabel || one.textContent;
      listedVersions.replaceWith(now);
      listedVersions = now;
      if (kind) take([...now.querySelectorAll(kind)].find((one) => named(one) === named(was)) || now.querySelector(kind) || now.querySelector('a'));
    }
    const pressed = !!older && was === older;
    older?.remove();
    older = at.older ? button('Older versions', () => versionsOf(shownVersions[shownVersions.length - 1].v)) : null;
    if (older) listedVersions.after(older);
    const to = pressed && ((before && listedVersions.querySelectorAll('a')[shownVersions.length - at.versions.length]) || older || listedVersions.querySelector('a'));
    if (to) take(to);
  }
  const HINT = 'Click an element, or Tab to one and press Enter, to leave a note on it. Escape closes.';
  const chips = [$('chip'), make('p', null, { id: 'check' })];
  const said = make('p', null, { role: 'status' });
  const onPage = button('Note on this page', () => {
    if (note?.sending) return;
    compose(null, { console: [] }, onPage);
    note.asked = true;
    tell('ask');
  });
  const notesList = (items) => list('Notes left on this page', items);
  let listed = notesList([]);
  // the id of the button whose panel is open in the drawer, '' when none is; whether that is the notes; the note being written, or null: its elements, the button that opened it, the project shown then, what the page said, the body last sent with its cid
  let open = '', noting = false, note = null;
  const panels = new Map();
  function panel(id, title, ...parts) {
    const section = make('section', null, { ariaLabel: title, hidden: true });
    section.append(make('h2', title), ...parts);
    $('drawer').append(section);
    Object.assign($(id), { ariaExpanded: 'false', onclick: () => toggle(id) });
    $(id).setAttribute('aria-controls', 'drawer');
    panels.set(id, section);
  }
  if (local) {
    panel('notes', 'Notes on this page', chips[1], onPage, said, listed);
    Object.assign($('notes'), { title: 'Notes on this page (Alt+N)', ariaKeyShortcuts: 'Alt+N' });
    panel('network', 'Network', refusal, listing);
  }
  /** Opens a panel, in place of the other, or closes it; while the notes are open the page reports what is picked in it. */
  function toggle(id) {
    if (!panels.has(id)) return;
    open = open === id ? '' : id;
    $('drawer').hidden = !open;
    for (const [one, section] of panels) {
      section.hidden = one !== open;
      $(one).ariaExpanded = String(one === open);
    }
    if (open === 'versions') versionsOf();
    const on = open === 'notes';
    if (on !== noting) tell('notes', { on });
    noting = on;
    said.textContent = '';
    if (noting) {
      refresh();
      requestAnimationFrame(() => { said.textContent = HINT; }); // a live region reads out only what changes once it is shown
    } else {
      if (note && !note.sending && !note.text.value.trim()) leave(false);
      if (reply && !reply.sending && !reply.text.value.trim()) leaveReply(false);
    }
    drawListing();
  }
  function back() {
    if (!open) return;
    if (noting && reply && (!note || reply.box.contains(focused()))) return dropReply();
    if (noting && note) return drop();
    const was = $(open);
    toggle(open);
    take(was);
  }
  // the newest /_notes read sent, whose answer alone is drawn (spec 36); sessionStorage's name for this page's seen mark, '' where there are no notes
  let notesAsked = 0, seenAt = '';
  const STATUS_WORDS = { open: 'Open', addressed: 'Addressed', dismissed: 'Dismissed', resolved: 'Resolved' };
  const rowsOf = (t) => [t, ...(Array.isArray(t.thread) ? t.thread : [])];
  const newestOf = (rows) => rows.reduce((at, r) => (isText(r.ts) && r.ts > at ? r.ts : at), '');
  /** A row the closed Notes button counts: a reply by session, an action root, a status change (spec 21). */
  const telling = (r) => (r.kind === 'reply' && r.by === 'session') || r.kind === 'action' || r.kind === 'status';
  const bySession = (r) => r.kind === 'reply' && r.by === 'session' && isText(r.id);
  /** What names a thread in the drawer's words: Action <name>, else the first 60 characters of its note. */
  const labelOf = (t) => (t.kind === 'action' ? 'Action ' + String(t.name) : cut(String(t.text ?? ''), 60));
  function refresh() {
    check();
    readNotes();
  }
  /** Reads the page's threads and draws the newest read's answer: counts what this tab has not seen, moves the seen mark while the drawer is open, and says there, once, a reply by session the tab has not had; a nudge to a closed drawer counts alone. */
  async function readNotes(nudged = false) {
    if (!local) return;
    const mine = ++notesAsked;
    const threads = await json(ask('/_notes', path));
    if (!Array.isArray(threads) || mine !== notesAsked) return;
    const kept = seenAt ? keptInTab(seenAt, null) : null, mark = isObject(kept) && Array.isArray(kept.ids) && Array.isArray(kept.said) ? kept : null;
    const all = threads.flatMap(rowsOf), newest = newestOf(all);
    const unseen = (r) => !mark?.ts || (isText(r.ts) && (r.ts > mark.ts || (r.ts === mark.ts && !mark.ids.includes(r.id))));
    const told = threads.filter((t) => rowsOf(t).some((r) => bySession(r) && !mark?.said.includes(r.id)));
    if (noting && mark && told.length) said.textContent = told.map((t) => 'Session replied on ' + labelOf(t)).join('; ');
    const next = noting ? { ts: newest || null, ids: all.filter((r) => r.ts === newest && isText(r.id)).map((r) => r.id) } : { ts: mark?.ts ?? null, ids: mark?.ids ?? [] };
    if (seenAt) keepInTab(seenAt, { ...next, said: all.filter(bySession).map((r) => r.id) });
    const count = noting ? 0 : threads.filter((t) => rowsOf(t).some((r) => telling(r) && unseen(r))).length;
    $('notes').textContent = count ? `Notes (${count})` : 'Notes';
    if (nudged && !noting) return; // a hidden list redrawn would hold every consent control 600 ms, a change no one sees (spec 4)
    const order = threads.map((t, i) => [t, newestOf(rowsOf(t)), i]).sort((a, b) => (a[1] === b[1] ? b[2] - a[2] : a[1] < b[1] ? 1 : -1)).slice(0, 20).map(([t]) => t);
    const now = order.length ? threadsList(order) : notesList([['No notes on this page yet.']]);
    if (listed.isEqualNode(now)) return;
    const at = focused(), held = listed.contains(at) && at.dataset.act ? [at.closest('li').dataset.root, at.dataset.act] : null;
    listed.replaceWith(now);
    listed = now;
    if (held) {
      const li = [...now.querySelectorAll('li[data-root]')].find((one) => one.dataset.root === held[0]);
      take([...(li?.querySelectorAll('[data-act]') || [])].find((one) => one.dataset.act === held[1]) || li?.querySelector('[data-act]') || $('notes'));
    }
  }
  function threadsList(threads) {
    const ul = notesList(threads.map(threadItem));
    threads.forEach((t, i) => { ul.children[i].dataset.root = String(t.id); });
    return ul;
  }
  /** One thread's parts: its status, its root, "N earlier replies" past 50, then its newest 50 replies with the status changes among them, each by You or Session. */
  function threadItem(t) {
    const status = Object.hasOwn(STATUS_WORDS, t.status) ? t.status : 'open', word = status === 'open' && t.waiting === 'you' ? 'Open, waiting on you' : STATUS_WORDS[status];
    const parts = [make('span', word, { className: 'st ' + status }), ' '];
    if (t.kind === 'action') {
      const json = JSON.stringify(t.payload) ?? '', name = make('b', 'Action '), payload = make('div', null, { className: 'payload' });
      name.append(drawn(String(t.name)));
      payload.append(drawn(cut(json, 300)));
      parts.push(name, payload, make('span', sized(bytesOf(json)), { className: 'size' }));
    } else {
      const on = make('b', t.anchor?.tag ? '<' : 'Page');
      if (t.anchor?.tag) on.append(drawn(String(t.anchor.tag)), '>');
      parts.push(on, make('div', String(t.text ?? '')));
    }
    const rows = rowsOf(t).slice(1), replies = rows.filter((r) => r.kind === 'reply'), from = replies.length > 50 ? rows.indexOf(replies[replies.length - 50]) : 0;
    if (from) parts.push(make('div', `${replies.length - 50} earlier ${replies.length - 50 === 1 ? 'reply' : 'replies'}`, { className: 'earlier' }));
    for (const r of rows.slice(from)) {
      const line = make('div', null, { className: r.kind === 'reply' ? 'reply' : 'change' }), who = make('b', r.by === 'you' ? 'You' : 'Session');
      if (r.kind === 'reply') line.append(who, ': ', drawnLines(String(r.text)));
      else line.append(who, ' marked it ' + String(r.status));
      parts.push(line);
    }
    return [...parts, ...threadControls(t)];
  }
  // the reply being written, or null: its elements, the thread it answers, the project shown when it opened, the text as last fitted, the body last sent with its cid, whether it is being sent
  let reply = null;
  // root id -> the Resolve or Reopen pressed there and not yet recorded or refused: { status, cid, project, sending }
  const changing = new Map();
  /** A thread's Reply, and its Resolve or Reopen (spec 29), which records and so is guarded. */
  function threadControls(t) {
    const id = String(t.id), to = t.status === 'resolved' ? 'open' : 'resolved', word = to === 'open' ? 'Reopen' : 'Resolve', label = labelOf(t);
    const answer = button('Reply', () => openReply(id, label), { ariaLabel: 'Reply on ' + label });
    const change = guard(button(word, null, { ariaLabel: word + ' ' + label, ariaDisabled: changing.get(id)?.sending ? 'true' : null }), () => changeStatus(id, to));
    answer.dataset.act = 'reply';
    change.dataset.act = word.toLowerCase();
    return [answer, change];
  }
  /** Posts a Resolve or Reopen once: its cid kept while no answer records or refuses it, its button disabled until the answer is shown, which the notes' status line says. */
  async function changeStatus(id, status) {
    let mine = changing.get(id);
    if (mine?.sending) return;
    if (mine?.status !== status) mine = { status, cid: newCid(), project };
    mine.sending = true;
    changing.set(id, mine);
    const pending = (on) => { for (const one of document.querySelectorAll('#drawer li[data-root] [data-act]')) if (one.closest('li').dataset.root === id && one.dataset.act !== 'reply') one.ariaDisabled = on ? 'true' : null; };
    pending(true);
    const { why, refused } = await post('/_note_reply', 'X-Design-Kit-Note', { page: path, parent: id, status, cid: mine.cid, project: mine.project });
    mine.sending = false;
    if (!why || refused) changing.delete(id);
    pending(false);
    said.textContent = why || (status === 'open' ? 'Reopened.' : 'Resolved.') + ' The session reads it with dk notes.';
    readNotes();
  }
  const replyBody = (text) => JSON.stringify({ page: path, parent: reply.parent, text, cid: '0'.repeat(16), project: reply.project || undefined });
  /** Opens the one reply composer on thread id, or names that thread in the one open, its text kept; the focus goes to its text. */
  function openReply(id, label) {
    if (reply?.sending) return;
    reply ||= replyBox();
    reply.parent = id;
    reply.on.replaceChildren('Reply on ', drawn(label));
    tellReply('');
    fitReply();
    take(reply.text);
  }
  function replyBox() {
    const box = make('div', null, { id: 'reply', role: 'group', ariaLabel: 'Write a reply' }), label = make('label', 'Reply'), acts = make('div');
    const on = make('p', null, { id: 'reply-on' }), why = make('p', null, { id: 'reply-why', className: 'why', role: 'status' }), left = make('span', null, { className: 'left' });
    const text = make('textarea', null, { required: true, oninput: () => { fitReply(); if (why.textContent) tellReply(''); } });
    const send = guard(button('Send reply', null, { className: 'primary' }), sendReply), cancel = button('Cancel', dropReply);
    text.setAttribute('aria-describedby', 'reply-on reply-why');
    label.append(text);
    acts.append(send, left, cancel);
    box.append(on, label, why, acts);
    said.after(box);
    return { box, on, why, text, send, cancel, left, kept: '', project };
  }
  /** Keeps the reply within RULES.reply_chars code points and its whole body within RULES.note_max bytes: of what was typed or pasted since the last input, as many characters as fit both (spec 37); says what is left of the nearer limit. */
  function fitReply() {
    const was = reply.kept, now = reply.text.value, fits = (s) => codePoints(s) <= RULES.reply_chars && bytesOf(replyBody(s)) <= RULES.note_max;
    let value = now;
    if (!fits(now)) {
      let head = 0, tail = 0;
      while (head < was.length && was[head] === now[head]) head++;
      while (tail < was.length - head && was[was.length - 1 - tail] === now[now.length - 1 - tail]) tail++;
      if (/[\uD800-\uDBFF]/.test(now[head - 1] ?? '')) head--;
      if (/[\uDC00-\uDFFF]/.test(now[now.length - tail] ?? '')) tail--;
      const before = now.slice(0, head), after = now.slice(now.length - tail), added = Array.from(now.slice(head, now.length - tail));
      let lo = 0, hi = added.length;
      while (lo < hi) {
        const mid = (lo + hi + 1) >> 1;
        if (fits(before + added.slice(0, mid).join('') + after)) lo = mid; else hi = mid - 1;
      }
      const kept = added.slice(0, lo).join('');
      value = before + kept + after;
      reply.text.value = value;
      reply.text.setSelectionRange(before.length + kept.length, before.length + kept.length);
    }
    reply.kept = value;
    const chars = RULES.reply_chars - codePoints(value), bytes = RULES.note_max - bytesOf(replyBody(value));
    reply.left.textContent = chars <= bytes ? `${chars} characters left` : `${bytes} bytes left`;
  }
  function tellReply(why, label = 'Send reply') {
    if (!label && focused() === reply.send) take(reply.text);
    reply.text.ariaInvalid = 'false';
    reply.why.textContent = why;
    reply.send.textContent = label;
    reply.send.hidden = !label;
  }
  function leaveReply(focus) {
    const { box, parent } = reply;
    reply = null;
    if (focus) take([...document.querySelectorAll('#drawer li[data-root]')].find((li) => li.dataset.root === parent)?.querySelector('[data-act="reply"]') || $('notes'));
    box.remove();
  }
  function dropReply() {
    if (!reply.sending) leaveReply(true);
  }
  async function sendReply() {
    const mine = reply, body = { page: path, parent: mine.parent, text: mine.text.value };
    if (!body.text.trim()) {
      tellReply('A reply needs text');
      mine.text.ariaInvalid = 'true';
      return mine.text.focus();
    }
    const json = JSON.stringify(body);
    if (json !== mine.json) Object.assign(mine, { json, cid: newCid() });
    const pending = (on) => {
      mine.sending = mine.text.readOnly = on;
      for (const one of [mine.send, mine.cancel]) one.ariaDisabled = on ? 'true' : null;
    };
    pending(true);
    const { why, refused } = await post('/_note_reply', 'X-Design-Kit-Note', { ...body, cid: mine.cid, project: mine.project });
    pending(false);
    if (why) {
      if (refused) mine.json = null; // a refusal keeps no cid: the next Send is a new reply (spec 33)
      tellReply(why, refused ? '' : 'Send again');
      if (!mine.box.contains(focused())) take(mine.text);
      return;
    }
    said.textContent = 'Sent. The session reads it with dk notes.';
    leaveReply(mine.box.contains(focused()));
    readNotes();
  }
  /** The note being written is now on anchor, or on the page when that is null; a composer is opened for it, by opener, when there is none. */
  function compose(anchor, context, opener) {
    note ||= blank(opener);
    Object.assign(note, { anchor, context, asked: false, picked: opener !== onPage });
    const words = anchor ? cut(anchor.text, 60) : '';
    note.on.replaceChildren(...(anchor ? ['On <', drawn(anchor.tag), '>', ...(words ? [' “', drawn(words), '”'] : [])] : ['On this page']));
    explain('');
    // a page must not take the focus from Send pick
    if (![note.box, $('strips')].some((at) => at.contains(focused()))) take(note.text);
  }
  function blank(opener) {
    const box = make('div', null, { role: 'group', ariaLabel: 'Write a note' }), label = make('label', 'Note'), acts = make('div');
    const on = make('p', null, { id: 'on' }), why = make('p', null, { id: 'why', className: 'why', role: 'status' });
    const text = make('textarea', null, { maxLength: 2000, required: true, oninput: () => { if (why.textContent) explain(''); } });
    const send = guard(button('', null, { className: 'primary' }), sendNote), cancel = button('Cancel', drop);
    text.setAttribute('aria-describedby', 'on why');
    label.append(text);
    acts.append(send, cancel);
    box.append(on, label, why, acts);
    onPage.after(box);
    return { box, on, why, text, send, cancel, opener, project };
  }
  function explain(why, label = 'Send note') {
    if (!label && focused() === note.send) take(note.text);
    note.text.ariaInvalid = 'false';
    note.why.textContent = why;
    note.send.textContent = label;
    note.send.hidden = !label;
  }
  function leave(focus) {
    const { box, opener } = note;
    note = null;
    if (focus) take(opener);
    box.remove();
  }
  function drop() {
    if (!note.sending) leave(true);
  }
  async function sendNote() {
    const mine = note, body = { page: path, text: mine.text.value.trim(), anchor: mine.anchor, context: { ...mine.context, console: [...mine.context.console] } };
    if (!body.text) {
      explain('A note needs text');
      mine.text.ariaInvalid = 'true';
      return mine.text.focus();
    }
    const over = () => new TextEncoder().encode(JSON.stringify(body)).length > 8000;
    while (over() && body.context.console.length) body.context.console.shift();
    while (over() && body.text) body.text = cut(body.text, Math.floor(codePoints(body.text) * 0.8));
    const json = JSON.stringify(body);
    mine.asked = false; // a context that comes now would make what is sent again another note
    if (json !== mine.json) Object.assign(mine, { json, cid: newCid() });
    const pending = (on) => {
      mine.sending = mine.text.readOnly = on;
      for (const one of [mine.send, mine.cancel]) one.ariaDisabled = on ? 'true' : null;
    };
    pending(true);
    said.textContent = 'Sending…';
    const { why, refused } = await post('/_note', 'X-Design-Kit-Note', { cid: mine.cid, project: mine.project, ...body });
    pending(false);
    said.textContent = why ? '' : 'Sent. The session reads it with dk notes.';
    if (why) explain(why, refused ? '' : 'Send again'); else leave(mine.box.contains(focused()));
    if (!why) refresh();
  }

  const isLink = ({ href }) => isText(href) && href.length <= 2048 && /^(https?|mailto):/.test(href) && URL.canParse(href);
  function offer(to) {
    const done = () => strip('link', null);
    strip('link', { text: to.href, acts: [guard(button('Open'), () => { window.open(to.href, '_blank', 'noopener,noreferrer'); done(); }), ['Dismiss', done]] });
  }
  /** Goes to a page of this docroot when the user acted and no note is half typed; offers any other address. */
  async function follow(to) {
    const active = () => !!navigator.userActivation?.isActive, of = frame;
    if (to.origin === location.origin) {
      to.search = '';
      if (!busy()) {
        const there = active() && await fetch(to.href, { method: 'HEAD', cache: 'no-store' }).catch(() => null);
        if (!active() || of !== frame) return;
        if (there?.ok && /^text\/html\b/.test(there.headers.get('Content-Type')) && !busy()) return location.assign(to.href);
      }
    }
    bring('link', () => offer(to));
  }

  /** A key of the page: pressed there only while the page has the focus, by right, and done while it still has. */
  function pressed(act) {
    const there = () => { watchFocus(); return document.activeElement === frame && !holder; };
    const before = due.get('drawer');
    if (there()) bring('drawer', () => { before?.(); if (there()) act(); });
  }
  const KEYS = new Map([
    ['print', () => tell('print')],
    ['notes', () => pressed(() => toggle('notes'))],
    ['escape', () => pressed(() => { if (!noting || !drafted()) back(); })],
  ]);
  const isHash = (h) => typeof h === 'string' && /^#[\w/=&.%-]{0,128}$/.test(h);
  const SNAPSHOT = 64 * 1024; // characters of JSON, as frame.js counts them
  const isSnapshot = (s) => { try { return typeof s === 'string' && s.length <= SNAPSHOT && (JSON.parse(s), true); } catch (e) { return false; } };
  // message type -> [whether its fields have their shape, what it does]
  const HANDLERS = new Map([
    ['ready', [(m) => isHash(m.hash), () => { rescroll(); if (noting) tell('notes', { on: true }); if (document.activeElement === document.body) enter(); }]],
    ['hash', [(m) => isHash(m.hash), (m) => history.replaceState(null, '', m.hash)]],
    ['pong', [(m) => Number.isInteger(m.n) && m.n > 0 && m.n <= pings, (m) => { expect(); say({ hung: false }); locate(m); answered(m); }]],
    ['store', [(m) => !viewed && isStore(m), (m) => (outboxAt ? keepServed(m) : keep(m))]],
    ['pick', [(m) => !viewed && place && isPick(m), report]],
    ['action', [(m) => !!actionAt && isAction(m), reportAction]],
    ['anchor', [(m) => !viewed && noting && isAnchor(m.anchor) && isContext(m.context), ({ anchor, context }) => bring('note', () => { if (noting && !note?.sending) compose(anchor && anchorOf(anchor), contextOf(context), $('notes')); })]],
    ['context', [(m) => !viewed && note?.asked && isContext(m.context), (m) => Object.assign(note, { context: contextOf(m.context), asked: false })]],
    ['blocked', [(m) => !viewed && local && isBlocked(m), refuse]],
    ['link', [isLink, ({ href }) => follow(new URL(href))]],
    ['key', [(m) => KEYS.has(m.name), (m) => KEYS.get(m.name)()]],
    ['snapshot', [(m) => !!answer && (m.text === undefined || isSnapshot(m.text)) && (m.session === undefined || isSession(m.session)), (m) => answer(m)]],
  ]);
  const acted = []; // when, the last 50
  function spare() {
    const now = performance.now();
    if (acted.length === 50 && now - acted[0] < 1000) return false;
    if (acted.push(now) > 50) acted.shift();
    return true;
  }
  addEventListener('message', (e) => {
    const m = e.data;
    if (!frame || e.source !== frame.contentWindow || !m || m.dk !== 1) return;
    const [fits, act] = HANDLERS.get(m.t) || [];
    if (fits?.(m) && (m.t === 'store' || spare())) act(m);
  });
  addEventListener('keydown', (e) => {
    if (!frame || !(e.ctrlKey || e.metaKey) || e.altKey || e.shiftKey || !/^p$/i.test(e.key)) return;
    e.preventDefault();
    tell('print');
  });
  addEventListener('keydown', (e) => {
    if (e.altKey && !e.ctrlKey && !e.metaKey && e.code === 'KeyN' && !/^(input|textarea|select)$/.test(e.target.localName)) {
      e.preventDefault();
      toggle('notes');
      $('notes').focus();
    } else if (e.key === 'Escape' && !e.isComposing) back(); // one that ends an IME's composition drops no draft
  });
  // Chrome's Tab passes by a frame whose page has nothing to focus, a deck say
  addEventListener('keydown', (e) => {
    if (!frame || e.key !== 'Tab' || e.shiftKey || e.altKey || e.ctrlKey || e.metaKey) return;
    if (e.target !== [...document.querySelectorAll('a, button, textarea, [tabindex="0"]')].filter((one) => one.checkVisibility()).pop()) return;
    e.preventDefault();
    enter();
    frame.dataset.reached = '';
  });
  document.addEventListener('focusin', ({ target }) => {
    setHolder(target === frame ? null : target);
    tabbed = false;
    frame?.removeAttribute('data-reached');
  });
  addEventListener('hashchange', () => { jumped = true; show(); }); // typed into the address: the frame's own hash comes by replaceState, which tells no one

  async function check() {
    const c = await json(ask('/_checks', path));
    if (!c) return;
    const textContent = !c.checked ? 'Not checked' : `Checked, ${c.findings} ${c.findings === 1 ? 'problem' : 'problems'}${c.changed_since ? '; page changed since' : ''}`;
    const className = !c.checked || c.changed_since ? '' : c.findings ? 'warn' : 'ok';
    for (const chip of chips) if (chip.textContent !== textContent) Object.assign(chip, { textContent, className });
  }

  const drafted = () => [...document.querySelectorAll('textarea')].some((t) => t.value.trim());
  // what a reload of the viewer would lose, each with its words, in the order they are said
  const PENDING = [
    [() => !!note?.text.value.trim(), 'A note is half typed'],
    [() => !!reply?.text.value.trim(), 'A reply is half typed'],
    [() => !!pick?.sending, 'A pick is being sent'],
    [() => asking.size > 0, 'An approval is being sent'],
    [() => !!reply?.sending, 'A reply is being sent'],
    [() => [...changing.values()].some((c) => c.sending), 'A Resolve or Reopen is being sent'],
    [() => !!newerAction || (!!action && !action.refused), 'An action is not sent yet'],
    [() => batches.length > 0 || adopted.length > 0, 'A change of this page is not saved yet'],
    [() => allowing, 'An Allow or a Stop running is being sent'],
    [() => refreshing, "A run of the page's commands is being asked for"],
    [() => !!restoring?.sending, 'A restore is being sent'],
  ];
  const busy = () => PENDING.some(([test]) => test());
  const waiting = () => PENDING.find(([test]) => test())?.[1];

  let turn = 0, pruned = false;
  async function show(saved = false) {
    const mine = ++turn;
    const r = await framing().catch(() => null);
    const at = r?.ok && await r.json().catch(() => null);
    if (mine !== turn) return;
    if (!at && r?.status !== 404) return lose();
    wait = 0;
    if (retry) { clearTimeout(retry); connect(); } // a save made before the stream is back would go unseen
    strip('server', null);
    if (!at) return say({ gone: true });
    say({ gone: false });
    // asked before the ping, so what the page's dkSnapshot writes is in before its frame goes; a save of this page, in this project, alone hands one over
    const hush = saved && performance.now() < hushed;
    const asked = saved && frame && at.project === project && !hush ? snapshot() : {};
    if (frame) await emptied();
    const carried = await asked;
    if (mine !== turn) return;
    if (hush) hushed = 0;
    if (String(at.version) !== version && !busy()) return location.reload();
    document.title = $('title').textContent = $('title').title = at.title;
    unstash(at);
    unstashAction(at);
    openOutbox(at);
    const old = outboxAt ? oldStore(at) : { found: [], names: [] };
    moveIn(at, old);
    build(at, carried, old.found);
    pump();
    hiddenAt = local && !viewed ? `dk-notnow:${at.project}:${page}` : '';
    takeSources(at.sources);
    values = forFrame(at.data);
    drawData(isObject(at.data) ? at.data : {});
    admit(at);
    versionsOf();
    seenAt = local && !viewed ? `dk-seen:${at.project}:${page}` : '';
    if (at.writable) refresh();
    else strip('lan', { text: `Open ${at.local} on the computer running the server to leave notes, picks or approvals.` });
    if (!pruned) prune(at.project);
    pruned = true;
  }

  let events, wait = 0, retry = 0;
  function connect() {
    retry = 0;
    events = new EventSource(about('/_events', page));
    events.onopen = () => { if (wait) show(); };
    events.onmessage = (e) => (viewed && e.data === 'reload' ? superseded() : show(e.data === 'reload')); // reload or gone: /_page says which; a reload is a save of the page, the one reload a snapshot crosses
    events.addEventListener('notes', () => readNotes(true)); // named, so a 0.21 viewer's onmessage never frames the page again for it (spec 12)
    events.addEventListener('data', () => readData()); // named, so a 0.22 viewer's onmessage never frames the page again for it
    events.onerror = lose;
  }
  function superseded() {
    strip('newer', { text: 'A newer version is live' });
    versionsOf();
  }
  async function lose() {
    events.close();
    if (retry) return;
    const mine = ++turn; // an answer still on its way is from before
    wait = Math.min(wait * 2 || 1000, 30000);
    retry = setTimeout(connect, wait);
    const r = await framing().catch(() => null);
    if (mine !== turn) return;
    const deleted = r?.status === 404; // a deleted page has no stream
    strip('server', !r ? { text: 'Preview server stopped; retrying' } : r.status === 403 ? KEYLESS : null);
    if (deleted) say({ gone: true });
  }

  document.querySelector('#bar a').draggable = false;
  navigator.serviceWorker?.getRegistrations().then((all) => all.forEach((one) => one.unregister()));
  connect();
  show();
})();
