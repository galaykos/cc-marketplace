#!/usr/bin/env bash
# build-ask.test.sh — every pasted copy of templates/blocks/build-ask.md (taskmaster intake.sh, craft-layer look-first.sh and render-nudge.sh,
# all-plugins notice.sh) run on one prompt set: the build asks are asks and the near misses are not, in every copy, as text and as a transcript.
# Misses: each hook's wrapper around the test (intake's question filter, notice's slash-command case, the hooks' markers); their own harnesses hold those.
set -u
here=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$here/../../../.." && pwd)
BLOCK="$ROOT/templates/blocks/build-ask.md"
[ -f "$BLOCK" ] || { echo "FAIL: $BLOCK not found"; exit 1; }
WS=$(mktemp -d); trap 'rm -rf "$WS"' EXIT
pass=0 fail=0
ok() { pass=$((pass + 1)); printf 'PASS: %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL: %s\n      %s\n' "$1" "${2:-}"; }

# Positives: Acme v1's first prompt (2026-12-18), site-A-1's prompt (the probe's prompt.txt, the product name neutral), the render+site test prompt, a rework.
V1=$(jq -rn '"This is a fresh folder that will be the Website for acme.example our app that we work on at \napp-repo folder, look at milestones to see what type of app it is. we also worked on logo design for it by /design \n\ntheme files for app are at metronic.\n\nWe want to achieve couple of things.\n\n1. Create a unified design for both website and later on to the app itself when we finish\n2. System design / Design language\n\n\nSo lets first talk about the website, keep in mind the app will be at domain app.acme.example so it is separate. we want the website to be built with SSR, and it will be hosted via Cloudflare workers so mainly static. with robots.txt, seo taken into account etc..\n\nLets plan accordingly"')
A1=$'This is a fresh folder that will be the website for acme.example, our product. BRIEF.md says what the product is. Logo files are in ./brand. Theme files (Metronic) are at ./themes/metronic.\n\nWe want a full website, marketable, with motion design. Use Astro. It will be hosted on Cloudflare Workers, mostly static, with robots.txt and SEO taken into account, and an early-access waitlist form.\n\nBuild it now; nobody will answer questions, so make the calls yourself.'
POS=("$V1" "$A1" "Single page landing for a Blender render studio, build it" "redesign the home page"
  "Build a Next.js landing page for my bakery" "Create a clean, modern landing page" "Create a design for our website"
  "For my bakery build a landing page" "The site looks dated: don't patch it, redesign it"
  "make a website for my cousin's bakery, 3 pages, warm colors" "I don't know how to build a website, can you do it for me?")
# Negatives: a CI fix naming the site, a feature inside an app, a settings page, tests for the hero; noun first, an engineering noun before the verb,
# then a bug fix and a compile after the app (review of 2026-12-22, H1); then a negated verb, a verb used as a noun, a design for no surface, a plural
# engineering noun, a platform compile, and a comma that ends the clause.
NEG=("fix the CI build of the site" "build the admin dashboard filters" "create a settings page" "write tests for the hero"
  "The app needs a new migration for orders, create one" "Fix the login bug in the app, then build it" "fix the checkout bug, then build it"
  "Don't redesign the page, just fix the padding bug" "The site is fine, don't redesign it" "Create a design for the retry queue"
  "Create the app migrations for orders" "The new design breaks the app on Safari" "The app design that we shipped is broken"
  "Build the iOS app and fix the type errors" "Create a branch, push the app"
  "create a backup, restart app" "make a site backup before you start")
WANT="AAAAAAAAAAA-----------------"

copies=$(grep -rlE '^cc_build_ask_lines\(\) \{' "$ROOT/plugins" --include='*.sh' 2>/dev/null | sort)
for f in taskmaster/hooks/intake.sh craft-layer/hooks/look-first.sh craft-layer/hooks/render-nudge.sh all-plugins/hooks/notice.sh; do
  printf '%s\n' "$copies" | grep -qxF "$ROOT/plugins/$f" && ok "$f carries the block" || bad "$f carries the block" "copies: $copies"
done
for f in taskmaster/hooks/intake.sh craft-layer/hooks/look-first.sh craft-layer/hooks/render-nudge.sh all-plugins/hooks/notice.sh; do
  grep -qE '^[[:space:]]*(intake_surface_ask|build_ask)\(\)' "$ROOT/plugins/$f" && bad "$f keeps no classifier of its own" "$(grep -nE '^[[:space:]]*(intake_surface_ask|build_ask)\(\)' "$ROOT/plugins/$f")" || ok "$f keeps no classifier of its own"
done

n=$(awk 'END { print NR }' "$BLOCK")
i=0
for f in $copies; do
  i=$((i + 1)); rel=${f#"$ROOT"/}
  start=$(grep -nF '# Shared block templates/blocks/build-ask.md' "$f" | head -n 1 | cut -d: -f1)
  [ -n "$start" ] || { bad "$rel: the block's first line" "not found"; continue; }
  sed -n "${start},$((start + n - 1))p" "$f" > "$WS/copy$i.sh"
  text=$( . "$WS/copy$i.sh"; for p in "${POS[@]}" "${NEG[@]}"; do if cc_build_ask "$p"; then printf A; else printf -; fi; done )
  [ "$text" = "$WANT" ] && ok "$rel: cc_build_ask reads the shared set as $WANT" || bad "$rel: cc_build_ask on the shared set" "got $text, want $WANT"
  seen=$( . "$WS/copy$i.sh"; k=0; for p in "${POS[@]}" "${NEG[@]}"; do k=$((k + 1))
      jq -cn --arg p "$p" '{type:"user", message:{role:"user", content:$p}}' > "$WS/t$i-$k.jsonl"
      if cc_build_ask_seen "$WS/t$i-$k.jsonl" /craft-layer:craft; then printf A; else printf -; fi; done )
  [ "$seen" = "$WANT" ] && ok "$rel: cc_build_ask_seen reads the set from transcripts alike" || bad "$rel: cc_build_ask_seen on the shared set" "got $seen, want $WANT"
done

printf '\nbuild-ask: %s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
