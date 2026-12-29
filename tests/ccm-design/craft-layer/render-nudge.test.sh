#!/usr/bin/env bash
# render-nudge.test.sh — hooks/render-nudge.sh on real-shaped PostToolUse payloads, with a fake Blender in a temp ~/Applications and a transcript holding the session's build prompt: a hero .html speaks once, leaving the render to the user with three options and the measured cost of the runs that rendered, naming the file, version, path and each render-kit step by a path that exists; a second hero file, an Edit and a subagent of that session stay silent; hero.webp, <picture>, a .glb, a .css, dist/ and node_modules/ output, a "superheroes" class and prose stay silent; a favicon or og:image .png does not silence it; find-blender runs once per session and never for a non-markup file; no Blender is silent and cached; a fix prompt's Hero.tsx edit is silent and spends nothing; /ccm-design:craft counts as a build ask; so does one behind IDE context; the off switches; fail-open.
# Misses: the hooks.json matcher (read it); a real Blender; whether the model follows the steps (the fresh-session runs in the derivation).
# Why, limits, history: rationale/derivations/plugin-craft-layer.md § plugins/craft-layer/scripts/__tests__/render-nudge.test.sh
set -u
here=$(cd "$(dirname "$0")" && pwd)
HOOK="$here/../../hooks/render-nudge.sh"
[ -f "$HOOK" ] || { echo "FAIL: hook not found at $HOOK"; exit 2; }
WS=$(mktemp -d)
trap 'rm -rf "$WS"' EXIT
pass=0 fail=0
ok() { pass=$((pass + 1)); printf 'PASS: %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL: %s\n%s\n' "$1" "$(printf '%s\n' "${2:-}" | sed 's/^/      /' | head -c 600)"; }

# A PATH with no Blender on it: only what the hook and find-blender.sh call.
mkdir -p "$WS/bin"
for t in bash sh sed grep head sort cut cksum mkdir dirname cat jq git timeout awk; do
  p=$(command -v "$t") && ln -s "$p" "$WS/bin/$t"
done
CALLS="$WS/calls"; : > "$CALLS"
fake() { # home version -> the fake binary's path; each run appends to $CALLS
  local b="$1/Applications/blender-$2-linux-x64/blender"
  mkdir -p "$(dirname "$b")"
  printf '#!/bin/sh\necho run >> "%s"\necho "Blender %s"\n' "$CALLS" "$2" > "$b"
  chmod +x "$b"
  printf '%s' "$b"
}
BUILD='Build a single-page landing, marketable, with motion design. A static site is fine; pick the stack yourself.'
tx() { # session prompt: append a typed prompt to the session's transcript, as the host writes it
  mkdir -p "$WS/projects"
  jq -cn --arg s "$1" --arg p "$2" '{type:"user", sessionId:$s, message:{role:"user", content:$p}}' >> "$WS/projects/$1.jsonl"
}
payload() { # tool file cwd session [agent_id]; a session with no transcript yet gets the build prompt
  [ -f "$WS/projects/$4.jsonl" ] || tx "$4" "$BUILD"
  jq -cn --arg t "$1" --arg f "$2" --arg c "$3" --arg s "$4" --arg a "${5:-}" --arg tp "$WS/projects/$4.jsonl" '{
    session_id: $s, transcript_path: $tp, cwd: $c,
    permission_mode: "auto", hook_event_name: "PostToolUse", tool_name: $t,
    tool_input: (if $t == "Edit" then {file_path: $f, old_string: "a", new_string: "b", replace_all: false}
                 else {file_path: $f, content: "(on disk)"} end),
    tool_response: {filePath: $f, success: true}, tool_use_id: "toolu_01Abc"}
    + (if $a == "" then {} else {agent_id: $a, agent_type: "general-purpose"} end)'
}
ENVX=()
hook() { # home tool file cwd session [agent_id] -> additionalContext, or nothing
  payload "$2" "$3" "$4" "$5" "${6:-}" \
    | env -i HOME="$1" PATH="$WS/bin" CLAUDE_PLUGIN_DATA="$WS/data" ${ENVX[@]+"${ENVX[@]}"} bash "$HOOK" 2>/dev/null \
    | jq -r '.hookSpecificOutput | select(.hookEventName == "PostToolUse") | .additionalContext // empty' 2>/dev/null
}
page() { # cwd relpath content -> absolute path
  mkdir -p "$(dirname "$1/$2")"; printf '%s\n' "$3" > "$1/$2"; printf '%s' "$1/$2"
}
calls() { wc -l < "$CALLS" | tr -d ' '; }
HERO='<section class="hero"><h1>Kiln</h1><p>Builds you already built.</p></section>'

H1="$WS/h1"; B=$(fake "$H1" 4.2.0)
S="$WS/site1"; mkdir -p "$S"
f=$(page "$S" index.html "$HERO")
out=$(hook "$H1" Write "$f" "$S" s1)
miss=""
for want in 'index.html has a hero section' "Blender 4.2.0" "$B" 'render-kit.md' 'artwork/render-kit/' 'hero-dock.py' 'render.sh --size 400' 'layer-motion.css' 'ASSETS.md' "Whether it does is the user's choice: render nothing yet." 'said no imagery' 'ask with AskUserQuestion' '- Render product art:' "- The user's own photo or artwork:" '- Keep the hero as it is:' 'No answer: leave the hero as it is' '1. Read /' '$3.94 and $3.55 (13.5 and 12.5 minutes)'; do
  case "$out" in *"$want"*) ;; *) miss="$miss [$want]" ;; esac
done
for gone in '$2.65' 'budget' 'product art now' 'is not a reason to skip' 'Next tool call'; do case "$out" in *"$gone"*) miss="$miss [not: $gone]" ;; esac; done
[ -n "$out" ] && [ -z "$miss" ] && ok "a hero .html with no art speaks once, naming the file, Blender's version and path, and has the user pick a render, their own art or none before the render-kit steps" \
  || bad "hero .html speaks with every step" "missing:$miss; got: ${out:-<silent>}"
gone=""
for p in $(printf '%s\n' "$out" | grep -oE '/[^ ]*/craft-layer/[^ ]*' | sed 's/[.,:]$//'); do [ -e "$p" ] || gone="$gone $p"; done
[ -n "$out" ] && [ -z "$gone" ] && ! printf '%s' "$out" | grep -qF 'CLAUDE_PLUGIN_ROOT' && ok "every plugin path the message names exists, the root expanded" \
  || bad "plugin paths in the message exist" "missing:$gone"
marker=$(find "$WS/data" -name 'render-nudge-*' -type f 2>/dev/null | head -1)
[ "$(cat "$marker" 2>/dev/null)" = "$(printf '%s\t4.2.0' "$B")" ] && ok "the marker caches find-blender's answer under a hashed key" \
  || bad "marker caches the answer" "marker=$marker: $(cat "$marker" 2>/dev/null)"

f=$(page "$S" about.html '<header id="hero"><h1>About</h1></header>')
out=$(hook "$H1" Edit "$f" "$S" s1)
[ -z "$out" ] && ok "a second hero file in the session (an Edit) is silent" || bad "second hero write silent" "$out"
out=$(hook "$H1" Write "$S/index.html" "$S" s1 a5f0c2d9e1b3)
[ -z "$out" ] && ok "a subagent of the same session is silent" || bad "subagent silent" "$out"
[ "$(calls)" = 1 ] && ok "find-blender ran once for three hero writes in one session" || bad "find-blender once per session" "$(calls) runs"

S2="$WS/site2"; mkdir -p "$S2"
for c in '<section class="hero"><img src="hero.webp" alt="" width="1400" height="1400"></section>' \
         '<div class="hero"><picture><source srcset="a.avif"><img src="a.jpg" alt=""></picture></div>' \
         '<section id="hero"><model-viewer src="dock.glb"></model-viewer></section>'; do
  f=$(page "$S2" index.html "$c")
  out=$(hook "$H1" Write "$f" "$S2" s2)
  [ -z "$out" ] && ok "silent when the hero has art: ${c:0:60}" || bad "hero with art silent: $c" "$out"
done
before=$(calls)
f=$(page "$S2" src/styles.css '/* <section class="hero"> */
.hero { min-height: 80vh; }')
out=$(hook "$H1" Write "$f" "$S2" s2)
[ -z "$out" ] && [ "$(calls)" = "$before" ] && ok "a .css quoting hero markup is silent and runs no find-blender" || bad ".css silent, no search" "calls $before -> $(calls); $out"
for rel in dist/index.html build/index.html .next/server/index.html node_modules/kit/index.html; do
  f=$(page "$S2" "$rel" "$HERO")
  out=$(hook "$H1" Write "$f" "$S2" s2)
  [ -z "$out" ] && ok "build output is silent: $rel" || bad "build output silent: $rel" "$out"
done
for c in '<div class="superheroes"></div>' '<p>our hero feature ships today</p>'; do
  f=$(page "$S2" team.html "$c")
  out=$(hook "$H1" Write "$f" "$S2" s2)
  [ -z "$out" ] && ok "no hero element is silent: $c" || bad "no hero element silent: $c" "$out"
done
f=$(page "$S2" src/Landing.tsx 'export const Landing = () => <section className="hero-grid"><h1>Kiln</h1></section>')
out=$(hook "$H1" Write "$f" "$S2" s2)
case "$out" in *'src/Landing.tsx has a hero section'*) ok "the silences spent nothing: a JSX className hero still speaks in that session" ;;
  *) bad "JSX hero after silences" "${out:-<silent>}" ;; esac

# A bug fix in an app with a hero, not a build: silent, no search, nothing spent; a build prompt later in the session still speaks.
S7="$WS/site7"; mkdir -p "$S7"; tx fx1 'fix the hero: the CTA button overlaps the headline on mobile'
f=$(page "$S7" src/components/Hero.tsx 'export function Hero() { return <section className="hero"><h1>Kiln</h1><a href="/start">Start</a></section> }')
before=$(calls)
out=$(hook "$H1" Edit "$f" "$S7" fx1)
[ -z "$out" ] && [ "$(calls)" = "$before" ] && ok "a fix prompt's Edit of Hero.tsx is silent and runs no find-blender" || bad "fix prompt silent" "calls $before -> $(calls); $out"
tx fx1 'now build a landing page for Kiln around it'
out=$(hook "$H1" Edit "$f" "$S7" fx1)
case "$out" in *'Hero.tsx has a hero section'*) ok "the fix session's silence spent nothing: its later build prompt speaks" ;;
  *) bad "build prompt after a fix speaks" "${out:-<silent>}" ;; esac
tx cr1 $'<command-message>ccm-design:craft</command-message>\n<command-name>/ccm-design:craft</command-name>\n<command-args>a landing page for Kiln</command-args>'
S8="$WS/site8"; mkdir -p "$S8"; f=$(page "$S8" index.html "$HERO")
out=$(hook "$H1" Write "$f" "$S8" cr1)
[ -n "$out" ] && ok "a /ccm-design:craft run counts as a build ask" || bad "/ccm-design:craft counts" "silent"

# A prompt typed in an IDE opens with its context block; the build ask after it still counts (string and list-of-blocks shapes).
S9="$WS/site9"; mkdir -p "$S9"; f=$(page "$S9" index.html "$HERO")
jq -cn --arg p "$BUILD" '{type:"user", sessionId:"ide1", message:{role:"user", content:("<ide_opened_file>The user opened the file /srv/site/index.html in the IDE.</ide_opened_file>\n" + $p)}}' > "$WS/projects/ide1.jsonl"
jq -cn --arg p "$BUILD" '{type:"user", sessionId:"ide2", message:{role:"user", content:[{type:"text", text:"<ide_selection>The user selected the lines 1 to 2 from /srv/site/index.html:\n<section class=\"hero\">\n</ide_selection>"}, {type:"text", text:$p}]}}' > "$WS/projects/ide2.jsonl"
for s in ide1 ide2; do
  out=$(hook "$H1" Write "$f" "$S9" "$s")
  case "$out" in *'index.html has a hero section'*) ok "a build ask behind IDE context counts ($s)" ;; *) bad "IDE-led build ask counts ($s)" "${out:-<silent>}" ;; esac
done

S3="$WS/site3"; mkdir -p "$S3"
f=$(page "$S3" index.html '<head><link rel="icon" href="/favicon.png"><meta property="og:image" content="/og.png"></head>
'"$HERO")
out=$(hook "$H1" Write "$f" "$S3" s3)
[ -n "$out" ] && ok "a favicon and og:image .png in <link>/<meta> do not count as hero art" || bad "favicon/og:image is not art" "silent"

S4="$WS/site4"; mkdir -p "$S4"; f=$(page "$S4" index.html "$HERO")
n=0
for e in CC_RENDER_NUDGE=off CLAUDE_PLUGIN_OPTION_CC_RENDER_NUDGE=false CC_REMIND=off; do
  n=$((n + 1)); ENVX=("$e")
  out=$(hook "$H1" Write "$f" "$S4" "off$n")
  [ -z "$out" ] && ok "$e silences it" || bad "$e silences it" "$out"
done
ENVX=()

system=$(compgen -G '/opt/blender*/blender'; ls /snap/bin/blender /Applications/Blender.app/Contents/MacOS/Blender 2>/dev/null)
if [ -n "$system" ]; then
  printf 'SKIP: this machine has a system Blender (%s), so the no-Blender cases cannot be isolated\n' "$system"
else
  H0="$WS/h0"; mkdir -p "$H0"; S5="$WS/site5"; mkdir -p "$S5"
  f=$(page "$S5" index.html "$HERO")
  out=$(hook "$H0" Write "$f" "$S5" s5)
  [ -z "$out" ] && ok "no Blender: silent" || bad "no Blender silent" "$out"
  fake "$H0" 4.5.0 >/dev/null; before=$(calls)
  out=$(hook "$H0" Write "$f" "$S5" s5)
  [ -z "$out" ] && [ "$(calls)" = "$before" ] && ok "no Blender is cached for the session: a Blender installed later is not searched for" \
    || bad "no-Blender answer cached" "calls $before -> $(calls); $out"
fi

S6="$WS/site6"; mkdir -p "$S6"; f=$(page "$S6" index.html "$HERO")
rc=0; printf '' | bash "$HOOK" >/dev/null 2>&1 || rc=$?
printf 'not json' | bash "$HOOK" >/dev/null 2>&1 || rc=$?
[ "$rc" = 0 ] && ok "empty and malformed stdin exit 0" || bad "fail-open" "rc=$rc"
gonecwd="$WS/gone"; mkdir -p "$gonecwd"; rm -rf "$gonecwd"
out=$(hook "$H1" Write "$f" "$gonecwd" s6)
[ -z "$out" ] && [ ! -e "$gonecwd" ] && ok "a deleted cwd is silent and not recreated" || bad "deleted cwd" "$out"

printf '\nrender-nudge: %s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
