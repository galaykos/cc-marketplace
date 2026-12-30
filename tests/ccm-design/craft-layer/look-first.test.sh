#!/usr/bin/env bash
# look-first.test.sh — hooks/look-first.sh on real-shaped PreToolUse payloads carrying real commands (fixtures/look-first-calls.json) against site-A-1's prompt and the skeleton of its transcript up to its first infra write: that write is denied once with the look-first steps as the reason and the marker lands; the same write retried, and a subagent's infra write, then pass; a prompt behind IDE context arms it; a subagent's write in a fresh session passes and claims nothing, and the deny names the way out; after a screenshot Read, here or in a subagent, it passes silently; a non-site repo, a page write, a non-write command, a heredoc body, build output and a migration in a vite+Laravel repo whose session never asked for a build pass silently; sed -i, Write and Edit are denied; off switches; fail-open.
# Misses: the hooks.json matcher (read it); whether the host honours the deny and the model takes the look (the live runs in the derivation).
# Why, limits, history: rationale/derivations/plugin-craft-layer.md § plugins/craft-layer/scripts/__tests__/look-first.test.sh
set -u
here=$(cd "$(dirname "$0")" && pwd)
HOOK="$here/../../hooks/look-first.sh"
FX="$here/fixtures"
[ -f "$HOOK" ] || { echo "FAIL: hook not found at $HOOK"; exit 2; }
WS=$(mktemp -d)
trap 'rm -rf "$WS"' EXIT
pass=0 fail=0
ok() { pass=$((pass + 1)); printf 'PASS: %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'FAIL: %s\n%s\n' "$1" "$(printf '%s\n' "${2:-}" | sed 's/^/      /' | head -c 600)"; }
call() { jq -r --arg k "$1" '.[$k]' "$FX/look-first-calls.json"; }

# site-A-1's prompt (the probe's prompt.txt, the product name neutral): the build ask the hook needs before it speaks.
A1_PROMPT=$'This is a fresh folder that will be the website for acme.example, our product. BRIEF.md says what the product is. Logo files are in ./brand. Theme files (Metronic) are at ./themes/metronic.\n\nWe want a full website, marketable, with motion design. Use Astro. It will be hosted on Cloudflare Workers, mostly static, with robots.txt and SEO taken into account, and an early-access waitlist form.\n\nBuild it now; nobody will answer questions, so make the calls yourself.'
transcript() { # session [extra jsonl...] -> a transcript path: site-A-1's prompt and skeleton up to its first infra write, then the extras
  local tp="$WS/projects/-tmp-site-probes-site-A-1/$1.jsonl"; shift
  mkdir -p "$(dirname "$tp")"
  { jq -cn --arg p "${PROMPT:-$A1_PROMPT}" '{type:"user", message:{role:"user", content:$p}}'; cat "$FX/look-first-a1-transcript.jsonl" "$@"; } > "$tp"; printf '%s' "$tp"
}
payload() { # tool arg cwd session transcript [agent_id]
  jq -cn --arg t "$1" --arg x "$2" --arg c "$3" --arg s "$4" --arg tp "$5" --arg a "${6:-}" '{
    session_id: $s, transcript_path: $tp, cwd: $c, permission_mode: "auto", hook_event_name: "PreToolUse", tool_name: $t,
    tool_input: (if $t == "Bash" then {command: $x, description: "Write the file"}
                 elif $t == "Edit" then {file_path: $x, old_string: "a", new_string: "b", replace_all: false}
                 else {file_path: $x, content: "(file text)"} end),
    tool_use_id: "toolu_01Abc"}
    + (if $a == "" then {} else {agent_id: $a, agent_type: "general-purpose"} end)'
}
ENVX=()
hook() { # tool arg cwd session transcript [agent_id] -> "DENY: <reason>", any other output as it came, or nothing
  payload "$@" | env -i HOME="$WS" PATH="$PATH" CLAUDE_PLUGIN_DATA="$WS/data" ${ENVX[@]+"${ENVX[@]}"} bash "$HOOK" 2>/dev/null \
    | jq -r 'if .hookSpecificOutput.permissionDecision == "deny" and .hookSpecificOutput.hookEventName == "PreToolUse"
             then "DENY: " + .hookSpecificOutput.permissionDecisionReason else tostring end' 2>/dev/null
}
marker() { # transcript -> the marker's content
  local k; k=$(printf '%s' "$1" | cksum | cut -d' ' -f1)
  cat "$WS"/data/*/craft-layer/look-first-"$k" 2>/dev/null
}
site() { # dir -> site-A-1's project as of its first infra write: package.json from its heredoc, dependencies npm install added
  mkdir -p "$1"
  call a1_package_json_cmd | sed -n '2,/^EOF$/p' | sed '$d' \
    | jq '. + {dependencies: {"astro": "^5.18.2", "@astrojs/sitemap": "^3.7.8"}}' > "$1/package.json"
}

S="$WS/site-A-1"; site "$S"
tp=$(transcript s1)
out=$(hook Bash "$(call a1_first_infra)" "$S" s1 "$tp")
miss=""
for want in 'DENY: ccm-design: worker/tsconfig.json is deploy or backend plumbing' 'looked at a screenshot of the site' "Look before plumbing: screenshot the home page's first viewport at 1440 and at 390 wide, Read both images and fix what is broken, then write this file." 'Art or copy the page still lacks is a question to the user, with options and their cost' 'render-kit.md' 'not work to add on your own' 'Did the user ask for this file now?' 'CC_LOOK_FIRST=off'; do
  case "$out" in *"$want"*) ;; *) miss="$miss [$want]" ;; esac
done
[ -z "$miss" ] && ok "site-A-1's first infra write (a Bash heredoc), replayed on its own transcript, is denied with the look-first steps, missing art or copy left to the user" \
  || bad "site-A-1 replay denied" "missing:$miss; got: ${out:-<silent>}"
kit=$(printf '%s\n' "$out" | grep -oE '/[^ ]*/render-kit\.md')
[ -n "$kit" ] && [ -f "$kit" ] && ok "the render-kit path it names exists" || bad "render-kit path exists" "${kit:-<none>}"
[ "$(marker "$tp")" = denied ] && ok "the marker landed under a hashed session key" || bad "marker landed" "$(ls -R "$WS/data" 2>/dev/null)"
out=$(hook Bash "$(call a1_first_infra)" "$S" s1 "$tp")
[ -z "$out" ] && ok "the same write retried after the deny, still without a look, passes silently (one send-back, no loop)" \
  || bad "retry passes" "$out"
out=$(hook Bash "$(call a5_sed_headers)" "$S" s1 "$tp" a5f0c2d9e1b3)
[ -z "$out" ] && ok "a second infra write in the session, from a subagent, passes silently" || bad "once per session" "$out"

tp=$(transcript s2 "$FX/look-first-a1-shot.jsonl")
out=$(hook Bash "$(call a1_first_infra)" "$S" s2 "$tp")
[ -z "$out" ] && [ "$(marker "$tp")" = looked ] && ok "the same write after site-A-1's screenshot Read passes silently and is remembered" \
  || bad "silent after a screenshot" "marker=$(marker "$tp"); ${out:-<silent>}"
tp=$(transcript s3); mkdir -p "${tp%.jsonl}/subagents"; cp "$FX/look-first-a1-shot.jsonl" "${tp%.jsonl}/subagents/agent-a5f0c2d9e1b3.jsonl"
out=$(hook Bash "$(call a1_first_infra)" "$S" s3 "$tp")
[ -z "$out" ] && ok "a screenshot a subagent of the session looked at counts: passes" || bad "subagent screenshot counts" "$out"

# A prompt typed in an IDE opens with its context block; the ask after it still arms the hook (string and list-of-blocks shapes).
ide_tx() { # session shape -> a transcript whose first prompt is site-A-1's behind IDE context
  local tp="$WS/projects/-tmp-site-probes-site-A-1/$1.jsonl"; mkdir -p "$(dirname "$tp")"
  { if [ "$2" = blocks ]; then
      jq -cn --arg p "$A1_PROMPT" '{type:"user", message:{role:"user", content:[{type:"text", text:"<ide_opened_file>The user opened the file /srv/site/src/pages/index.astro in the IDE. This may or may not be related to the current task.</ide_opened_file>"}, {type:"text", text:$p}]}}'
    else
      jq -cn --arg p "$A1_PROMPT" '{type:"user", message:{role:"user", content:("<ide_selection>The user selected the lines 1 to 3 from /srv/site/src/pages/index.astro:\n---\nconst x = 1;\n---</ide_selection>\n" + $p)}}'
    fi; cat "$FX/look-first-a1-transcript.jsonl"; } > "$tp"; printf '%s' "$tp"
}
for shape in blocks string; do
  out=$(hook Bash "$(call a1_first_infra)" "$S" "ide-$shape" "$(ide_tx "ide-$shape" "$shape")")
  case "$out" in 'DENY: ccm-design: worker/tsconfig.json is deploy'*) ok "site-A-1's prompt behind IDE context ($shape) still arms the deny" ;;
    *) bad "IDE-led prompt ($shape) arms the deny" "${out:-<silent>}" ;; esac
done

# A subagent's infra write passes and claims nothing; the main thread's write in that session is still sent back, with a way out.
tp=$(transcript sub1)
out=$(hook Bash "$(call a1_first_infra)" "$S" sub1 "$tp" a5f0c2d9e1b3)
[ -z "$out" ] && [ -z "$(marker "$tp")" ] && ok "a subagent's first infra write passes and leaves no marker" \
  || bad "subagent passes, claims nothing" "marker=$(marker "$tp"); $out"
out=$(hook Bash "$(call a1_first_infra)" "$S" sub1 "$tp")
case "$out" in 'DENY: '*'Not site work'*'Say so in one line and write the file again'*) ok "the main thread's write after it is denied, naming the way out for work that is not a site build" ;;
  *) bad "main thread denied after a subagent write, with the way out" "${out:-<silent>}" ;; esac

N="$WS/tool"; mkdir -p "$N/.github/workflows"; printf '[project]\nname = "tool"\n' > "$N/pyproject.toml"
out=$(hook Bash "$(call v1_first_infra)" "$N" s4 "$(transcript s4)")
[ -z "$out" ] && ok "v1's cloudflare.config.ts heredoc in a repo with no package.json or pages is silent" || bad "non-site silent" "$out"
P="$WS/plain"; mkdir -p "$P"; printf '<h1>Kiln</h1>\n' > "$P/index.html"
out=$(hook Bash "$(call v1_first_infra)" "$P" s5 "$(transcript s5)")
case "$out" in 'DENY: '*'cloudflare.config.ts is deploy'*) ok "the same heredoc in a site that has only an index.html is denied" ;;
  *) bad "pages-only site denied" "${out:-<silent>}" ;; esac

n=0
for c in "Bash|$(call a5_sed_headers)|public/_headers" "Write|$S/worker/api.ts|worker/api.ts" "Edit|$S/.github/workflows/deploy.yml|.github/workflows/deploy.yml"; do
  n=$((n + 1)); t=${c%%|*}; r=${c#*|}; x=${r%|*}; want=${r##*|}
  out=$(hook "$t" "$x" "$S" "w$n" "$(transcript "w$n")")
  case "$out" in "DENY: "*"$want is deploy"*) ok "$t of $want is denied" ;; *) bad "$t of $want denied" "${out:-<silent>}" ;; esac
done

tp=$(transcript s6)
body=$(printf "cat > RUN.md <<'EOF'\n# Backup\n\nnpx wrangler d1 export acme-waitlist --remote > migrations/backup.sql\nEOF")
n=0
for c in "Write|$S/src/pages/index.astro" "Bash|$(call a1_build)" "Bash|$body" "Write|$S/dist/_headers" "Write|/tmp/scratch/wrangler.toml"; do
  n=$((n + 1)); t=${c%%|*}; x=${c#*|}
  out=$(hook "$t" "$x" "$S" s6 "$tp")
  [ -z "$out" ] && [ -z "$(marker "$tp")" ] && ok "silent, nothing spent: $t $(printf '%s' "${x#"$S"/}" | head -1 | cut -c1-50)" \
    || bad "silent: $t $x" "marker=$(marker "$tp"); $out"
done
out=$(hook Bash "$(call a1_first_infra)" "$S" s6 "$tp")
case "$out" in "DENY: "*) ok "after those silences the session's first infra write is still denied" ;; *) bad "silences spent nothing" "${out:-<silent>}" ;; esac

# A backend session in an existing vite+Laravel app: package.json names vite, the prompt asks for a migration, not a site.
L="$WS/laravel"; mkdir -p "$L/database/migrations" "$L/resources/js/pages"
printf '{"private":true,"type":"module","devDependencies":{"laravel-vite-plugin":"^1.2.0","vite":"^6.0.11"}}\n' > "$L/package.json"
printf '{"require":{"laravel/framework":"^12.0"}}\n' > "$L/composer.json"
tp=$(PROMPT='add a migration for the invoices table, with a status column' transcript s9)
out=$(hook Write "$L/database/migrations/2026_12_21_000000_create_invoices_table.php" "$L" s9 "$tp")
[ -z "$out" ] && [ -z "$(marker "$tp")" ] && ok "a migration in a vite+Laravel repo whose prompt asks no build is silent, nothing spent" \
  || bad "vite+Laravel migration silent" "marker=$(marker "$tp"); $out"

n=0
for e in CC_LOOK_FIRST=off CLAUDE_PLUGIN_OPTION_CC_LOOK_FIRST=false CC_REMIND=off; do
  n=$((n + 1)); ENVX=("$e")
  out=$(hook Bash "$(call a1_first_infra)" "$S" "off$n" "$(transcript "off$n")")
  [ -z "$out" ] && ok "$e silences it" || bad "$e silences it" "$out"
done
ENVX=()

rc=0; printf '' | bash "$HOOK" >/dev/null 2>&1 || rc=$?
printf 'not json' | bash "$HOOK" >/dev/null 2>&1 || rc=$?
[ "$rc" = 0 ] && ok "empty and malformed stdin exit 0" || bad "fail-open" "rc=$rc"
out=$(hook Bash "$(call a1_first_infra)" "$S" s7 "$WS/projects/none/s7.jsonl")
[ -z "$out" ] && ok "a transcript that is not there is silent" || bad "no transcript silent" "$out"
gonecwd="$WS/gone"; mkdir -p "$gonecwd"; rm -rf "$gonecwd"
out=$(hook Bash "$(call a1_first_infra)" "$gonecwd" s8 "$(transcript s8)")
[ -z "$out" ] && [ ! -e "$gonecwd" ] && ok "a deleted cwd is silent and not recreated" || bad "deleted cwd" "$out"

printf '\nlook-first: %s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
