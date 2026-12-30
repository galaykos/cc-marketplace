#!/usr/bin/env bash
# DB-1: the Next.js scratch page sits where the App Router serves it, in src/app when that is the app folder, and a root app/ never appears beside it.
. "$(dirname "$0")/setup.sh"

db_new() { rm -rf "$P/$1"; mkdir -p "$P/$1"; git -C "$P/$1" init -q; }
db_dk() { (cd "$P/$1" && shift && bash "$design/parts/design-kit/scripts/dk.sh" "$@" 2>&1); }
for app in app src/app; do
  db_new db-next; mkdir -p "$P/db-next/$app"
  echo '{"dependencies":{"next":"16.0.0"}}' > "$P/db-next/package.json"; echo 'export default {}' > "$P/db-next/next.config.mjs"
  echo 'import "./globals.css";' > "$P/db-next/$app/layout.tsx"; echo '@import "tailwindcss";' > "$P/db-next/$app/globals.css"
  out=$(db_dk db-next scratch --detect; db_dk db-next scratch --create inbox --stack next)
  case "$out" in *stack=next*"wrote=$app/%5F_design-kit__/inbox/page.tsx"*"appended=$app/globals.css"*) ok ;; *) bad "scratch: a Next.js page under $app, first underscore as %5F" "$out" ;; esac
  if [ "$app" = app ] || [ ! -e "$P/db-next/app" ]; then ok; else bad "scratch: no root app/ beside src/app" "$(ls "$P/db-next")"; fi
  mkdir -p "$P/db-next/.next/server/app/__design-kit__"
  out=$(db_dk db-next scratch --cleanup; db_dk db-next scratch --verify); rc=$?
  if [ "$rc" = 0 ] && [ ! -e "$P/db-next/$app/%5F_design-kit__" ] && [ -d "$P/db-next/.next/server/app/__design-kit__" ] && [ "$(cat "$P/db-next/$app/globals.css")" = '@import "tailwindcss";' ]; then ok; else bad "scratch: cleanup takes the Next.js page and leaves .next alone" "rc=$rc $out"; fi
done

# DB-6: Nuxt 4 keeps pages and components under app/, and ~ points there; an older layout keeps the root pages/ and ~/ paths.
for root in app/ ""; do
  db_new db-nuxt; mkdir -p "$P/db-nuxt/${root}pages" "$P/db-nuxt/.cc-artifacts/design-kit/design-system"; echo 'export default {}' > "$P/db-nuxt/nuxt.config.ts"
  printf '{"components":[{"name":"Card","source":"%scomponents/Card.vue","props":[]}]}' "$root" > "$P/db-nuxt/.cc-artifacts/design-kit/design-system/components.json"
  out=$(db_dk db-nuxt scratch --create inbox; cat "$P/db-nuxt/${root}pages/__design-kit__/inbox.vue" 2>&1)
  case "$out" in *'import Card from "~/components/Card.vue"'*) ok ;; *) bad "scratch: a Nuxt page under ${root}pages imports from ~/components" "$out" ;; esac
done

# DB-2: cleanup strips a marked stylesheet in a project with no routes/web.php, and verify fails until it has.
db_new db-vite; mkdir -p "$P/db-vite/src"
echo '{"dependencies":{"react":"19.0.0","vite":"8.0.0"}}' > "$P/db-vite/package.json"; echo 'import "./index.css";' > "$P/db-vite/src/main.tsx"
printf '@import "tailwindcss";\n@theme { --color-primary: #0f5c4a; }\n' > "$P/db-vite/src/index.css"; cp "$P/db-vite/src/index.css" "$T/db-index.css"
db_port=$(python3 -c 'import socket; s = socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1])')
echo "export default { server: { port: $db_port } }" > "$P/db-vite/vite.config.ts"
out=$(db_dk db-vite scratch --create inbox)
case "$out" in *"open: no answer"*) ok ;; *) bad "scratch: no dev server is said, not guessed" "$out" ;; esac
rm -rf "$P/db-vite/__design-kit__" "$P/db-vite/src/__design-kit__"
out=$(db_dk db-vite scratch --verify); rc=$?
if [ "$rc" = 1 ]; then ok; else bad "scratch: verify fails on a marked stylesheet alone" "rc=$rc $out"; fi
out=$(db_dk db-vite scratch --cleanup)
if cmp -s "$P/db-vite/src/index.css" "$T/db-index.css"; then ok; else bad "scratch: cleanup gives the stylesheet its bytes back" "$out"; fi

# DB improvement 3: create and probe print the page's status; a name that is not this machine's is never asked.
(cd "$P/db-vite" && exec python3 -m http.server "$db_port" --bind 127.0.0.1 >/dev/null 2>&1) & db_srv=$!
sleep 1
out=$(db_dk db-vite scratch --create inbox)
case "$out" in *"open: HTTP 200"*) ok ;; *) bad "scratch: create prints the page's status" "$out" ;; esac
rm -rf "$P/db-vite/__design-kit__"; out=$(db_dk db-vite scratch --probe)
case "$out" in *"open: HTTP 404"*) ok ;; *) bad "scratch: probe prints a 404" "$out" ;; esac
kill "$db_srv" 2>/dev/null; wait "$db_srv" 2>/dev/null
db_new db-lara; mkdir -p "$P/db-lara/resources/views/layouts" "$P/db-lara/routes"; : > "$P/db-lara/artisan"; echo '<?php' > "$P/db-lara/routes/web.php"
echo "@vite(['resources/css/app.css'])" > "$P/db-lara/resources/views/layouts/app.blade.php"; echo 'APP_URL=https://shop.example.com' > "$P/db-lara/.env"
out=$(db_dk db-lara scratch --create inbox)
case "$out" in *"open: not checked, shop.example.com is not a local name"*) ok ;; *) bad "scratch: a live APP_URL is not asked" "$out" ;; esac

# DB-3: each script path the film roles hand a subagent exists.
out=$(grep -o '<plugin>/[A-Za-z0-9_./-]*' "$design/skills/film/references/roles.md" | sort -u | while read -r p; do [ -f "$design/${p#<plugin>/}" ] || echo "missing $p"; done)
if [ -z "$out" ] && grep -q '<plugin>/.*film.py' "$design/skills/film/references/roles.md"; then ok; else bad "film: the roles' script paths resolve" "$out"; fi

# DB-4: film.py's own music passes its loudness gate after the AAC encode.
if command -v ffmpeg >/dev/null 2>&1; then
  python3 "$design/parts/design-kit/scripts/film.py" music --bpm 120 --bars 8 --out "$T/db-m.wav" --timing "$T/db-t.json" >/dev/null 2>&1
  out=$(python3 "$design/parts/design-kit/scripts/film.py" loudness "$T/db-m.wav" --out "$T/db-m.m4a" 2>&1); rc=$?
  if [ "$rc" = 0 ]; then ok; else bad "film: loudness masters synthesized music under the ceiling" "rc=$rc $out"; fi
fi

# DB-5: text in a closed <details> covers nothing; two visible blocks on each other still do. Skipped where no browser runs.
db_new db-art; mkdir -p "$P/db-art/.cc-artifacts/design-kit/artifacts/.src/shut" "$P/db-art/.cc-artifacts/design-kit/artifacts/.src/real"
db_page() { printf '<!doctype html><html lang="en"><head><meta charset="utf-8"><title>T</title><meta name="viewport" content="width=device-width"></head><body><main><h1>Totals</h1>%s</main></body></html>' "$1"; }
db_page '<details><summary>More</summary><p>Hidden words that nobody sees until it opens</p></details><p>Visible words after the closed section</p>' > "$P/db-art/.cc-artifacts/design-kit/artifacts/.src/shut/index.html"
db_page '<div style="position:relative;height:40px"><p style="position:absolute;margin:0">First block of words</p><p style="position:absolute;margin:0">Other block of words</p></div>' > "$P/db-art/.cc-artifacts/design-kit/artifacts/.src/real/index.html"
for s in shut real; do db_dk db-art bundle ".cc-artifacts/design-kit/artifacts/.src/$s/index.html" --name "$s" >/dev/null; done
out=$(db_dk db-art check .cc-artifacts/design-kit/artifacts/shut.html); rc=$?
case "$rc:$out" in 4:*'no Chromium-family browser found'*) ;; 0:*) ok ;; *) bad "check: a closed details covers nothing" "rc=$rc $out" ;; esac
out=$(db_dk db-art check .cc-artifacts/design-kit/artifacts/real.html); rc=$?
case "$rc:$out" in 4:*'no Chromium-family browser found'*) ;; 1:*E2.overlap*) ok ;; *) bad "check: a real overlap is still found" "rc=$rc $out" ;; esac
db_dk db-art serve --stop >/dev/null

# DB-20, 21, 22: gradient words are not split, a wrapper marks focus on the control inside it, a number on screen keeps its value and an undefined option is no NaN.
cat > "$T/db-kit.mjs" <<'EOF'
const fails = [];
class El extends EventTarget {
  constructor(o = {}) { super(); this.childNodes = o.kids ?? []; this.text = o.text ?? ''; this.clip = o.clip; this.focused = false; this.top = o.top ?? 10; this.attrs = {}; this.tagName = 'SPAN'; this.style = { setProperty() {}, removeProperty() {}, getPropertyValue: () => '', getPropertyPriority: () => '' }; this.dataset = {}; }
  get textContent() { return this.childNodes.length ? this.childNodes.map((c) => c.textContent).join('') : this.text; }
  set textContent(v) { this.childNodes = []; this.text = v; (this.log ??= []).push(v); }
  append(...n) { this.childNodes.push(...n); }
  replaceChildren(...n) { this.childNodes = n; this.replaced = true; }
  contains(n) { return n === this || this.childNodes.some((c) => c.contains?.(n)); }
  querySelector(s) { return s === ':focus-visible' ? (this.childNodes.find((c) => c.focused) ?? null) : null; }
  querySelectorAll() { return this.childNodes; }
  matches() { return this.focused; }
  setAttribute(k, v) { this.attrs[k] = v; }
  removeAttribute(k) { delete this.attrs[k]; }
  getAttribute(k) { return this.attrs[k] ?? null; }
  getBoundingClientRect() { return { top: this.top, bottom: this.top + 20, left: 0, right: 100, width: 100, height: 20 }; }
}
Object.assign(globalThis, { window: globalThis, innerHeight: 600, innerWidth: 900, requestAnimationFrame: () => 1, cancelAnimationFrame() {},
  document: { createElement: () => new El(), documentElement: new El(), body: new El(), head: new El(), addEventListener() {}, removeEventListener() {} },
  matchMedia: () => ({ matches: false, addEventListener() {}, removeEventListener() {} }), getComputedStyle: (n) => ({ backgroundClip: n.clip ?? 'border-box', getPropertyValue: () => '' }),
  IntersectionObserver: class { observe() {} disconnect() {} } });
const core = process.argv[2] + '/parts/craft-layer/template/motion-kit/core/';
const { focusParity } = await import(core + 'env.js'), { splitText } = await import(core + 'split-text.js'), { counter } = await import(core + 'counter.js');
const fire = (el, type, relatedTarget) => el.dispatchEvent(Object.assign(new Event(type), { relatedTarget }));
const a = new El(), b = new El(), wrap = new El({ kids: [a, b] }); focusParity(wrap, 'data-on');
a.focused = true; fire(wrap, 'focusin'); if (wrap.attrs['data-on'] !== 'active') fails.push('a focused control does not mark its wrapper');
fire(wrap, 'focusout', b); if (wrap.attrs['data-on'] !== 'active') fails.push('focus moving inside clears the mark');
fire(wrap, 'focusout', null); if (wrap.attrs['data-on']) fails.push('the mark stays after focus left');
const h = new El({ kids: [new El({ text: 'We ' }), new El({ text: 'build', clip: 'text' })] });
try { splitText(h, { trigger: 'manual' }); } catch { h.replaced = true; } if (h.replaced) fails.push('a heading with a gradient word is split');
const shown = (el) => el.childNodes[0].childNodes[1];
const top = new El({ text: '1,250' }); counter(top, { locale: 'en', from: undefined, startOnView: undefined }); if (shown(top).log.join() !== '1,250') fails.push('a number on screen shows ' + shown(top).log);
const low = new El({ text: '980', top: 5000 }); counter(low, { locale: 'en', from: undefined, startOnView: undefined }); if (shown(low).log.join() !== '0') fails.push('a number below the fold starts at ' + shown(low).log);
const zero = new El({ text: '0' }); counter(zero, { locale: 'en', to: 1250 }); if (shown(zero).log.join() !== '0') fails.push('a counter that starts at its own from value shows ' + shown(zero).log);
console.log(fails.join('; ')); process.exit(fails.length ? 1 : 0);
EOF
out=$(node "$T/db-kit.mjs" "$design" 2>&1) && ok || bad "motion kit: gradient split, focus inside a wrapper, counters on screen" "$out"
miss=""; for f in magnetic tilt; do f="$design/parts/craft-layer/template/motion-kit/core/$f.js"; grep -q '^import .*hasKeyboardFocus.* from ' "$f" && grep -q '!hasKeyboardFocus(el)' "$f" || miss="$miss $f"; done
[ -z "$miss" ] && ok || bad "a pointer leaving keeps the mark of a focused control" "$miss"
db_new db-ign; printf '.cc-artifacts/\n__design-kit__/\n' > "$P/db-ign/.gitignore"; mkdir -p "$P/db-ign/.cc-artifacts/design-kit"; db_dk db-ign decision --latest >/dev/null
[ "$(cat "$P/db-ign/.gitignore")" = $'.cc-artifacts/\n__design-kit__/' ] && ok || bad "a read leaves a complete .gitignore alone" "$(cat "$P/db-ign/.gitignore")"
# DB-7: the first verb keeps the scratch folders out of git through .git/info/exclude, from a linked worktree too, and writes no .gitignore.
db_new db-ig; git -C "$P/db-ig" -c user.name=t -c user.email=t@t commit -q --allow-empty -m i; git -C "$P/db-ig" worktree add -q "$P/db-ig-wt" -b ig
out=$(db_dk db-ig-wt status)
if [ ! -e "$P/db-ig-wt/.gitignore" ] && git -C "$P/db-ig-wt" check-ignore -q .cc-artifacts/design-kit/x && git -C "$P/db-ig-wt" check-ignore -q __design-kit__/x && grep -q 'design-kit scratch (managed' "$P/db-ig/.git/info/exclude"; then ok; else bad "dk: scratch is ignored through info/exclude, no .gitignore written" "$out"; fi

finish
