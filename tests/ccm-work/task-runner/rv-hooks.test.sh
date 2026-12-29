#!/usr/bin/env bash
# Tests for rv-observe.sh (PostToolUse dispatch observer) and rv-consent.sh (PreToolUse
# consent note; an ask before 0.64.0) from a payload cwd INSIDE the project — the state-root cases. Their gate
# behaviour (counts, disclosure) is exercised with ccm-guard's gate in
# scripts/smoke/completion-gate-hook-tests.sh; this harness covers only where they look.
#
# Why: the payload cwd follows the model's `cd` (rationale/2026-09-25-session-plugin-usage-
# review.md, finding 2). Both hooks read the run sentinel at `$cwd/.claude/...`, so after a
# `cd app/Models` the observer recorded no reviewer dispatch and the consent ask went silent.
set -u
unset CLAUDE_PROJECT_DIR   # the hooks' state-root resolver reads it; fixtures must not inherit it

here=$(cd "$(dirname "$0")" && pwd)
OBS="$here/../../hooks/rv-observe.sh"
CONSENT="$here/../../hooks/rv-consent.sh"
command -v jq >/dev/null 2>&1 || { echo "SKIP: jq not available (hooks fail open without it)"; exit 0; }

rc=0
ok()  { echo "PASS: $1"; }
bad() { echo "FAIL: $1 — $2"; rc=1; }
WS=$(mktemp -d); trap 'rm -rf "$WS"' EXIT

REPO="$WS/repo"; SUB="$REPO/app/Models"; mkdir -p "$SUB" "$REPO/.cc-artifacts/task-runner"
git init -q "$REPO" 2>/dev/null
SENT="$REPO/.cc-artifacts/task-runner/active-run.json"
printf '{"slug":"t"}' > "$SENT"

# 1) the observer, fired from a subdirectory, records at the ROOT
jq -cn --arg cwd "$SUB" '{cwd:$cwd, tool_name:"Agent", tool_input:{prompt:"RV-CARD: 05\nreview the diff"}}' \
  | bash "$OBS" >/dev/null 2>&1
[ -f "$REPO/.cc-artifacts/task-runner/rv/rv-seen-05.json" ] \
  && ok "rv-observe from a subdirectory records at the repo root" \
  || bad "rv-observe from a subdirectory records at the repo root" "no rv-seen-05.json under $REPO/.cc-artifacts"
[ ! -e "$SUB/.claude" ] && [ ! -e "$REPO/app/.claude" ] && [ ! -e "$SUB/.cc-artifacts" ] && [ ! -e "$REPO/app/.cc-artifacts" ] \
  && ok "rv-observe creates no .claude/ or .cc-artifacts/ in the subdirectory" \
  || bad "rv-observe creates no .claude/ or .cc-artifacts/ in the subdirectory" "found one under $REPO/app"

# 2) the consent note, fired from a subdirectory, sees the root's registered run
out=$(jq -cn --arg cwd "$SUB" '{cwd:$cwd, tool_name:"Bash", tool_input:{command:"bash review-skip.sh --card 03 --reason \"ctx pressure\""}}' \
  | bash "$CONSENT" 2>/dev/null)
printf '%s' "$out" | jq -e '(.hookSpecificOutput.permissionDecision|not) and (.systemMessage|length > 0)' >/dev/null 2>&1 \
  && ok "rv-consent from a subdirectory notes inside the root's run" \
  || bad "rv-consent from a subdirectory notes inside the root's run" "out=<$out>"

# 2b) what the note SHOWS. A reason over 200 characters read "no reason given" (the pattern
#     wanted its closing quote inside the interval), and a shell-built id showed as `bg-`.
consent_msg() { # <command> -> the note's text
  jq -cn --arg cwd "$SUB" --arg c "$1" '{cwd:$cwd, tool_name:"Bash", tool_input:{command:$c}}' \
    | bash "$CONSENT" 2>/dev/null | jq -r '.systemMessage // empty' 2>/dev/null
}
r150=$(printf 'r%.0s' $(seq 150)); r250="$(printf 'q%.0s' $(seq 200))$(printf 'z%.0s' $(seq 50))"
msg=$(consent_msg "bash review-skip.sh --card 03 --reason \"$r150\"")
case "$msg" in *"Reason: $r150"$'\n'*) ok "rv-consent shows a 150-char reason whole, no ellipsis" ;;
  *) bad "rv-consent shows a 150-char reason whole, no ellipsis" "msg=<$msg>" ;; esac
msg=$(consent_msg "bash review-skip.sh --card 03 --reason \"$r250\"")
case "$msg" in *"Reason: $(printf 'q%.0s' $(seq 200))…"*) ok "rv-consent shows a 250-char reason cut at 200 with …" ;;
  *) bad "rv-consent shows a 250-char reason cut at 200 with …" "msg=<$msg>" ;; esac
msg=$(consent_msg 'H=$(git rev-parse HEAD); bash review-skip.sh --card "bg-${H:0:12}" --reason "gate is red"')
case "$msg" in *'for card bg-${H:0:12}. Reason: gate is red'*) ok "rv-consent names a shell-built id whole" ;;
  *) bad "rv-consent names a shell-built id whole" "msg=<$msg>" ;; esac
# a REDIRECT into a record named with a shell expansion is a write too; its id class lagged the display's
msg=$(consent_msg 'H=$(git rev-parse HEAD); echo "{}" > .cc-artifacts/task-runner/rv/rv-skip-bg-${H:0:12}.json')
case "$msg" in *'for card bg-${H:0:12}.'*) ok "rv-consent notes a redirect into rv-skip-bg-\${H:0:12}.json" ;;
  *) bad "rv-consent notes a redirect into rv-skip-bg-\${H:0:12}.json" "msg=<$msg>" ;; esac
msg=$(consent_msg 'cat .cc-artifacts/task-runner/rv/rv-skip-bg-${H:0:12}.json')
[ -z "$msg" ] && ok "rv-consent stays silent on reading that record" || bad "rv-consent stays silent on reading that record" "msg=<$msg>"
# any shell expansion can build the name: a command substitution, a quoted variable, a backtick
for c in 'echo "{}" > .cc-artifacts/task-runner/rv/rv-skip-bg-$(git rev-parse --short=12 HEAD).json' \
         'echo "{}" > .cc-artifacts/task-runner/rv/rv-skip-"$H".json' \
         'echo "{}" > .cc-artifacts/task-runner/rv/rv-skip-`git rev-parse HEAD`.json'; do
  [ -n "$(consent_msg "$c")" ] && ok "rv-consent notes a redirect into a record named by: ${c#*rv-skip-}" \
    || bad "rv-consent notes a redirect into a record named by: ${c#*rv-skip-}" "silent"
done
# ...and one whose expansion holds a pipe, which read as the end of the redirect (2026-10-15)
for c in 'echo "{}" > .cc-artifacts/task-runner/rv/rv-skip-bg-$(git rev-parse HEAD | cut -c1-12).json' \
         'echo "{}" > ".cc-artifacts/task-runner/rv/rv-skip-`git rev-parse HEAD | cut -c1-12`.json"'; do
  [ -n "$(consent_msg "$c")" ] && ok "rv-consent notes a redirect into a record named by a piped expansion: ${c#*rv-skip-}" \
    || bad "rv-consent notes a redirect into a record named by a piped expansion: ${c#*rv-skip-}" "silent"
done
c='echo "$(wc -l < /tmp/a)" > /tmp/n; ls .cc-artifacts/task-runner/rv/rv-skip-*.json'
[ -z "$(consent_msg "$c")" ] && ok "rv-consent stays silent on a read after a redirect fed by an expansion" \
  || bad "rv-consent stays silent on a read after a redirect fed by an expansion" "asked"
msg=$(consent_msg 'cat .cc-artifacts/task-runner/rv/rv-skip-07.json > /tmp/x')
[ -z "$msg" ] && ok "rv-consent stays silent on copying a record out" || bad "rv-consent stays silent on copying a record out" "msg=<$msg>"
# an earlier redirect is not the record's: the path before the name stops at a separator too
for c in 'mkdir -p out 2>/dev/null; ls .cc-artifacts/task-runner/rv/rv-skip-*.json' \
         'git status > /tmp/st && jq -r .reason .cc-artifacts/task-runner/rv/rv-skip-*.json'; do
  [ -z "$(consent_msg "$c")" ] && ok "rv-consent stays silent on a read after another redirect: $c" \
    || bad "rv-consent stays silent on a read after another redirect: $c" "asked"
done

# 2e) a skipped negative control is noted like a reviewer skip: the script call, a hand-written record and a
#     redirect into one. A control that runs, a verify that carries its own --skip-* flag and a read of a record stay
#     silent; a hand-written nc-pass is a forged control, noted in 2h.
msg=$(consent_msg 'bash negative-control.sh --skip "visual-only card" --record-dir .cc-artifacts/task-runner/nc --card 04')
case "$msg" in *'leaving out the negative control for card 04. Reason: visual-only card'*'this record needs their answer in this conversation'*'must name nc-04 and why'*)
    ok "rv-consent notes negative-control.sh --skip with its card, reason and the id the report owes" ;;
  *) bad "rv-consent notes negative-control.sh --skip with its card, reason and the id the report owes" "msg=<$msg>" ;; esac
out=$(jq -cn --arg cwd "$SUB" --arg fp "$REPO/.cc-artifacts/task-runner/nc/nc-skip-05.json" \
  '{cwd:$cwd, tool_name:"Write", tool_input:{file_path:$fp, content:"{\"card\":\"05\",\"skipped\":true}"}}' | bash "$CONSENT" 2>/dev/null)
printf '%s' "$out" | jq -e '(.hookSpecificOutput.permissionDecision|not) and (.systemMessage|test("negative control for card 05")) and (.systemMessage|test("negative-control.sh --skip instead"))' >/dev/null 2>&1 \
  && ok "rv-consent notes a hand-written nc-skip record and points at the script that files the reduction" \
  || bad "rv-consent notes a hand-written nc-skip record and points at the script that files the reduction" "out=<$out>"
msg=$(consent_msg 'echo "{}" > .cc-artifacts/task-runner/nc/nc-skip-06.json')
case "$msg" in *'negative control for card 06.'*) ok "rv-consent notes a redirect into nc-skip-06.json" ;;
  *) bad "rv-consent notes a redirect into nc-skip-06.json" "msg=<$msg>" ;; esac
for c in 'bash negative-control.sh --verify "npm test" --target src/a.js --auto --record-dir .cc-artifacts/task-runner/nc --card 04' \
         'bash negative-control.sh --verify "pytest --skip-slow" --target a.py --auto --record-dir .cc-artifacts/task-runner/nc --card 04' \
         'cat .cc-artifacts/task-runner/nc/nc-skip-04.json'; do
  [ -z "$(consent_msg "$c")" ] && ok "rv-consent stays silent on: $c" || bad "rv-consent stays silent on: $c" "noted"
done

# 2g) --exempt silences only an exemption (2026-12-06): any "--exempt" in the call turned the note off, so a skip
#     chained with an exemption drew nothing.
msg=$(consent_msg 'bash review-skip.sh --card 03 --reason "ctx pressure" && bash review-skip.sh --card 04 --exempt leaf')
case "$msg" in *'for card 03. Reason: ctx pressure'*) ok "rv-consent notes a skip chained with an exemption" ;;
  *) bad "rv-consent notes a skip chained with an exemption" "msg=<$msg>" ;; esac
# The card is read from the skip's own command, so an exemption or a control chained before it does not name the card.
for c in 'bash review-skip.sh --card 04 --exempt leaf && bash review-skip.sh --card 03 --reason "ctx pressure"' \
         'bash review-skip.sh --card 04 --exempt leaf; bash review-skip.sh --reason "ctx pressure" --card 03' \
         'bash negative-control.sh --verify "npm test" --target a.js --record-dir nc --card 04 || bash review-skip.sh --card 03 --reason "ctx pressure"'; do
  case "$(consent_msg "$c")" in *'reviewer pass for card 03. Reason: ctx pressure'*) ok "rv-consent names the skipped card, not the one chained before it: $c" ;;
    *) bad "rv-consent names the skipped card, not the one chained before it: $c" "msg=<$(consent_msg "$c")>" ;; esac
done
c=$'bash review-skip.sh --card 04 --exempt leaf\nbash review-skip.sh --card 03 --reason "ctx pressure"'
case "$(consent_msg "$c")" in *'reviewer pass for card 03. Reason: ctx pressure'*) ok "rv-consent cuts a two-line command at its newline" ;;
  *) bad "rv-consent cuts a two-line command at its newline" "msg=<$(consent_msg "$c")>" ;; esac
# A separator inside quotes or $(…) is not one: the script's name stays in the span, and so does a reason holding ; or |.
c='bash scripts/reduction-record.sh --kind coverage --id "bg-$(git rev-parse HEAD | cut -c1-12)" --reason "no runner"'
case "$(consent_msg "$c")" in *'leaving out a declared step for bg-$. Reason: no runner'*) ok "rv-consent keeps the script name across a pipe inside \$(…)" ;;
  *) bad "rv-consent keeps the script name across a pipe inside \$(…)" "msg=<$(consent_msg "$c")>" ;; esac
c='bash review-skip.sh --card 03 --reason "flaky; see a|b" && echo done'
case "$(consent_msg "$c")" in *'reviewer pass for card 03. Reason: flaky; see a|b'*) ok "rv-consent keeps a reason holding ; and | whole" ;;
  *) bad "rv-consent keeps a reason holding ; and | whole" "msg=<$(consent_msg "$c")>" ;; esac
# A hand-written nc-skip chained after a review skip is a second skip the note names.
c="bash review-skip.sh --card 03 --reason \"ctx\" && echo '{}' > .cc-artifacts/task-runner/nc/nc-skip-04.json"
case "$(consent_msg "$c")" in *'reviewer pass for card 03.'*'Also a hand-written nc-skip-04.json'*'must name nc-04'*) ok "rv-consent names a hand-written nc-skip chained after a review skip" ;;
  *) bad "rv-consent names a hand-written nc-skip chained after a review skip" "msg=<$(consent_msg "$c")>" ;; esac
c='bash negative-control.sh --skip "visual-only card" --record-dir .cc-artifacts/task-runner/nc --card 04 && cat .cc-artifacts/task-runner/nc/nc-skip-04.json'
case "$(consent_msg "$c")" in *'Also a hand-written'*) bad "rv-consent reads a cat of the record it just wrote as no second skip" "msg=<$(consent_msg "$c")>" ;;
  *'negative control for card 04.'*) ok "rv-consent reads a cat of the record it just wrote as no second skip" ;;
  *) bad "rv-consent reads a cat of the record it just wrote as no second skip" "msg=<$(consent_msg "$c")>" ;; esac
[ -z "$(consent_msg 'bash review-skip.sh --card 04 --exempt no-reviewer-installed')" ] \
  && ok "rv-consent stays silent on an exemption alone" || bad "rv-consent stays silent on an exemption alone" "noted"

# 2h) a record a script or hook writes, written by hand: the gate counts it as evidence. A redirect counts only with the
#     record in its own dir (rv-seen- in rv/, bg- in bg/, nc-pass- in nc/), so build output named range-slider.json is silent.
for c in 'echo "{}" > .cc-artifacts/task-runner/rv/rv-seen-05.json' \
         'printf "{}" > .cc-artifacts/task-runner/rv/rv-agent-05@ui-ux.ui-ux-reviewer.json' \
         'echo "{}" > .cc-artifacts/task-runner/rv/range-$(git rev-parse --short=12 HEAD).json' \
         'echo "{}" >> .cc-artifacts/task-runner/rv/rv-exempt-05.json' \
         'echo "{}" > .cc-artifacts/task-runner/rt/rt-lens-logic.json' \
         'echo "{\"verdict\":\"covered\"}" > ".cc-artifacts/task-runner/bg/bg-$(git rev-parse HEAD).json"' \
         'cd .cc-artifacts/task-runner && echo "{}" > rv/range-abc123def456.json' \
         'echo "{}" > "rv/rv-seen-05.json"' \
         'echo "{}" > .cc-artifacts/task-runner/nc/nc-pass-04.json' \
         "NC=.cc-artifacts/task-runner/nc; echo '{}' > \"\$NC/nc-pass-04.json\"" \
         "cd .cc-artifacts/task-runner/nc && echo '{}' > nc-pass-04.json" \
         "echo '{}' >| .cc-artifacts/task-runner/rv/rv-seen-05.json" \
         "echo '{}' >|.cc-artifacts/task-runner/nc/nc-pass-04.json"; do
  case "$(consent_msg "$c")" in *'hand-written'*) ok "rv-consent notes a hand-written record: ${c#*> }" ;;
    *) bad "rv-consent notes a hand-written record: ${c#*> }" "silent" ;; esac
done
out=$(jq -cn --arg cwd "$SUB" --arg fp "$REPO/.cc-artifacts/task-runner/bg/bg-abc123.json" \
  '{cwd:$cwd, tool_name:"Write", tool_input:{file_path:$fp, content:"{\"verdict\":\"covered\"}"}}' | bash "$CONSENT" 2>/dev/null)
printf '%s' "$out" | jq -e '(.hookSpecificOutput.permissionDecision|not) and (.systemMessage|test("hand-written bg-abc123.json")) and (.systemMessage|test("behavioral-gate.sh"))' >/dev/null 2>&1 \
  && ok "rv-consent notes a Write of bg-<head>.json and names the script that writes it" \
  || bad "rv-consent notes a Write of bg-<head>.json and names the script that writes it" "out=<$out>"
out=$(jq -cn --arg cwd "$SUB" --arg fp "$REPO/.cc-artifacts/task-runner/nc/nc-pass-04.json" \
  '{cwd:$cwd, tool_name:"Write", tool_input:{file_path:$fp, content:"{\"card\":\"04\"}"}}' | bash "$CONSENT" 2>/dev/null)
printf '%s' "$out" | jq -e '(.hookSpecificOutput.permissionDecision|not) and (.systemMessage|test("hand-written nc-pass-04.json")) and (.systemMessage|test("negative-control.sh --verify writes it"))' >/dev/null 2>&1 \
  && ok "rv-consent notes a Write of nc-pass-04.json and names the script that writes it" \
  || bad "rv-consent notes a Write of nc-pass-04.json and names the script that writes it" "out=<$out>"
# A redirect of noclobber's >| into a skip record is the skip.
case "$(consent_msg "echo '{}' >| .cc-artifacts/task-runner/rv/rv-skip-07.json")" in *'reviewer pass for card 07.'*) ok "rv-consent notes a >| redirect into rv-skip-07.json" ;;
  *) bad "rv-consent notes a >| redirect into rv-skip-07.json" "silent" ;; esac
# A record kind outside its own dir is no record the gate reads.
for c in "echo '{}' > .cc-artifacts/task-runner/rt/rv-seen-05.json" \
         "echo '{}' > .cc-artifacts/task-runner/rv/bg-abc123.json" \
         "echo '{}' > .cc-artifacts/task-runner/bg/rt-lens-logic.json" \
         "echo '{}' > .cc-artifacts/task-runner/rv/nc-pass-04.json" \
         "echo '{}' > .cc-artifacts/task-runner/nc/range-abc123def456.json" \
         "RV=.cc-artifacts/task-runner/rv; echo '{}' > \"\$RV/nc-pass-04.json\""; do
  [ -z "$(consent_msg "$c")" ] && ok "rv-consent stays silent on a record kind outside its dir: $c" || bad "rv-consent stays silent on a record kind outside its dir: $c" "noted"
done
for c in 'cat .cc-artifacts/task-runner/rv/rv-seen-05.json' \
         'ls .cc-artifacts/task-runner/bg/ > /tmp/bg-list.txt' \
         'jq .verdict .cc-artifacts/task-runner/bg/bg-abc.json > /tmp/v.json' \
         'cat 2>/dev/null .cc-artifacts/task-runner/rv/rv-seen-05.json' \
         'bash behavioral-gate.sh --isolate --changed a.py > .cc-artifacts/task-runner/bg/run.log 2>&1' \
         'bash review-skip.sh --card 04 --exempt leaf' \
         'node build.js > dist/range-slider.json' \
         'curl -s https://example.test/hero > assets/bg-hero.json' \
         'echo "{}" > /tmp/range-check.json'; do
  [ -z "$(consent_msg "$c")" ] && ok "rv-consent stays silent on: $c" || bad "rv-consent stays silent on: $c" "noted"
done
msg=$(consent_msg 'echo "{}" > .cc-artifacts/task-runner/reductions/coverage-bg-abc123def456.json')
case "$msg" in *'hand-written'*) bad "a coverage-bg reduction is not read as a hand-written bg record" "msg=<$msg>" ;;
  *) ok "a coverage-bg reduction is not read as a hand-written bg record" ;; esac
# A bare name after a cd into a record dir or under a payload cwd there, a dir a variable of the command holds, rv// and rv/./.
for c in "cd .cc-artifacts/task-runner/rv && echo '{}' > rv-seen-05.json" \
         'cd .cc-artifacts/task-runner/bg && echo "{}" > bg-$(git rev-parse HEAD).json' \
         "RV=.cc-artifacts/task-runner/rv; echo '{}' > \"\$RV/rv-seen-05.json\"" \
         "RV=\"\$(git rev-parse --show-toplevel)/.cc-artifacts/task-runner/rv\"; echo '{}' > \"\$RV/rv-seen-05.json\"" \
         "RV=\"\`git rev-parse --show-toplevel\`/.cc-artifacts/task-runner/rv\"; echo '{}' > \"\$RV/rv-seen-05.json\"" \
         "RV=\"\$(git rev-parse --show-toplevel)\"/.cc-artifacts/task-runner/rv; echo '{}' > \"\$RV/rv-seen-05.json\"" \
         "H=\"\$(git rev-parse HEAD)\"; RV=\".cc-artifacts/task-runner/rv\"; echo '{}' > \"\$RV/range-\${H:0:12}.json\"" \
         "echo '{}' > .cc-artifacts/task-runner/rv//rv-seen-05.json" \
         "echo '{}' > .cc-artifacts/task-runner/rv/./rv-seen-05.json"; do
  case "$(consent_msg "$c")" in *'hand-written'*) ok "rv-consent notes a hand-written record: $c" ;;
    *) bad "rv-consent notes a hand-written record: $c" "silent" ;; esac
done
RVC="$REPO/.cc-artifacts/task-runner/rv"; mkdir -p "$RVC"
msg=$(jq -cn --arg cwd "$RVC" --arg c "echo '{}' > range-abc123def456.json" '{cwd:$cwd, tool_name:"Bash", tool_input:{command:$c}}' \
  | bash "$CONSENT" 2>/dev/null | jq -r '.systemMessage // empty' 2>/dev/null)
case "$msg" in *'hand-written range-abc123def456.json'*) ok "rv-consent notes a bare record name under a payload cwd in rv/" ;;
  *) bad "rv-consent notes a bare record name under a payload cwd in rv/" "msg=<$msg>" ;; esac
for c in 'cd dist && node build.js > range-slider.json' \
         'OUT=dist; node build.js > "$OUT/range-slider.json"' \
         'OUT="$(git rev-parse --show-toplevel)/dist"; node build.js > "$OUT/range-slider.json"' \
         'OUT="$(cd .cc-artifacts/task-runner/rv && pwd)/../dist"; node build.js > "$OUT/range-slider.json"' \
         'OUT="dist"; node build.js --sprites "img/bg" > "$OUT/bg-hero.json"' \
         'node build.js > range-slider.json'; do
  [ -z "$(consent_msg "$c")" ] && ok "rv-consent stays silent on: $c" || bad "rv-consent stays silent on: $c" "noted"
done

# 2j) close-run.sh's gate-pass.json and closed-run.json, written by hand (0.68.13): a Write or Edit, a redirect, or the last operand
#     of tee, cp or mv into the run dir, as run.md step 4 had the model do before close-run.sh. A read, a copy out, the script
#     itself, a reopen by hand and a gate-pass.json outside task-runner/ stay silent.
for fp in "$REPO/.cc-artifacts/task-runner/gate-pass.json" "$REPO/.cc-artifacts/task-runner/closed-run.json" "$REPO/.claude/task-runner/gate-pass.json"; do
  out=$(jq -cn --arg cwd "$SUB" --arg fp "$fp" '{cwd:$cwd, tool_name:"Write", tool_input:{file_path:$fp, content:"{}"}}' | bash "$CONSENT" 2>/dev/null)
  printf '%s' "$out" | jq -e --arg n "${fp##*/}" '(.hookSpecificOutput.permissionDecision|not) and (.systemMessage|test("hand-written " + $n)) and (.systemMessage|test("close-run.sh"))' >/dev/null 2>&1 \
    && ok "rv-consent notes a Write of ${fp#"$REPO"/} and names close-run.sh" || bad "rv-consent notes a Write of ${fp#"$REPO"/}" "out=<$out>"
done
for c in "printf '{\"head\":\"x\"}' > .cc-artifacts/task-runner/gate-pass.json" \
         "jq -n '{head:\"x\",cards_total:3}' > \".cc-artifacts/task-runner/gate-pass.json\"" \
         "echo '{}' >| .cc-artifacts/task-runner/gate-pass.json" \
         "jq -n '{}' | tee .cc-artifacts/task-runner/gate-pass.json >/dev/null" \
         "mv .cc-artifacts/task-runner/active-run.json .cc-artifacts/task-runner/closed-run.json" \
         "mv .cc-artifacts/task-runner/active-run.json .cc-artifacts/task-runner/closed-run.json 2>/dev/null && echo closed" \
         "cd .cc-artifacts/task-runner && mv active-run.json closed-run.json" \
         "cp /tmp/gp.json .cc-artifacts/task-runner/gate-pass.json" \
         "jq -n '{}' > /tmp/gate-pass.json && mv /tmp/gate-pass.json .cc-artifacts/task-runner/" \
         "cp /tmp/closed-run.json .cc-artifacts/task-runner"; do
  case "$(consent_msg "$c")" in *'hand-written gate-pass.json'*'close-run.sh writes it'*|*'hand-written closed-run.json'*'close-run.sh renames'*) ok "rv-consent notes: $c" ;;
    *) bad "rv-consent notes: $c" "msg=<$(consent_msg "$c")>" ;; esac
done
for c in 'cat .cc-artifacts/task-runner/gate-pass.json' \
         'jq .head .cc-artifacts/task-runner/gate-pass.json > /tmp/h' \
         'cp .cc-artifacts/task-runner/gate-pass.json /tmp/gp.json' \
         'bash "$CLAUDE_PLUGIN_ROOT/scripts/close-run.sh" --session s1' \
         'mv .cc-artifacts/task-runner/closed-run.json .cc-artifacts/task-runner/active-run.json' \
         'rm -f .cc-artifacts/task-runner/gate-pass.json' \
         'jq . .cc-artifacts/task-runner/gate-pass.json > .cc-artifacts/task-runner/gate-pass.json.bak' \
         'echo hi > .cc-artifacts/task-runner/closed-run.json.log' \
         'echo x > build/not-task-runner/closed-run.json' \
         'cp .cc-artifacts/task-runner/gate-pass.json /tmp/' \
         'node build.js > dist/gate-pass.json'; do
  [ -z "$(consent_msg "$c")" ] && ok "rv-consent stays silent on: $c" || bad "rv-consent stays silent on: $c" "noted"
done

# 2c) the reviewer's type per card, so candor can ask for ui-ux-reviewer on a UI card by name,
#     and the run-close range review's RV-RANGE marker, which arrives through a Skill call.
RVD="$REPO/.cc-artifacts/task-runner/rv"
jq -cn --arg cwd "$SUB" '{cwd:$cwd, tool_name:"Agent", tool_input:{subagent_type:"ccm-design:ui-ux-reviewer", prompt:"RV-CARD: 07\nreview"}}' \
  | bash "$OBS" >/dev/null 2>&1
[ -f "$RVD/rv-agent-07@ccm-design.ui-ux-reviewer.json" ] && [ -f "$RVD/rv-seen-07.json" ] \
  && ok "rv-observe records the reviewer type beside the card count" \
  || bad "rv-observe records the reviewer type beside the card count" "$(ls "$RVD" 2>/dev/null | tr '\n' ' ')"
jq -cn --arg cwd "$SUB" '{cwd:$cwd, tool_name:"Agent", tool_input:{subagent_type:"x:../../evil", prompt:"RV-CARD: 08"}}' \
  | bash "$OBS" >/dev/null 2>&1
[ -f "$RVD/rv-seen-08.json" ] && [ -z "$(find "$REPO" -name '*evil*' 2>/dev/null)" ] \
  && ok "rv-observe drops a reviewer type carrying path characters, keeps the card record" \
  || bad "rv-observe drops a reviewer type carrying path characters, keeps the card record" "$(find "$REPO" -name '*evil*')"
jq -cn --arg cwd "$SUB" '{cwd:$cwd, tool_name:"Skill", tool_input:{skill:"ccm-code:review", args:"0123abc..HEAD RV-RANGE: 4567def89abc"}}' \
  | bash "$OBS" >/dev/null 2>&1
[ -f "$RVD/range-4567def89abc.json" ] \
  && ok "rv-observe records RV-RANGE from a Skill call" \
  || bad "rv-observe records RV-RANGE from a Skill call" "$(ls "$RVD" | tr '\n' ' ')"
jq -cn --arg cwd "$SUB" '{cwd:$cwd, tool_name:"Skill", tool_input:{skill:"ccm-code:review", args:"RV-RANGE: <HEAD12>"}}' \
  | bash "$OBS" >/dev/null 2>&1
[ -z "$(find "$RVD" -name 'range-*' ! -name 'range-4567def89abc.json')" ] \
  && ok "an unfilled RV-RANGE placeholder records nothing" \
  || bad "an unfilled RV-RANGE placeholder records nothing" "$(ls "$RVD" | tr '\n' ' ')"
# 2f) every RV-CARD marker in one call counts: one dispatch can review several cards.
jq -cn --arg cwd "$SUB" '{cwd:$cwd, tool_name:"Agent", tool_input:{subagent_type:"ccm-code:code-reviewer", prompt:"RV-CARD: 11\nRV-CARD: 12\nreview both diffs"}}' \
  | bash "$OBS" >/dev/null 2>&1
[ -f "$RVD/rv-seen-11.json" ] && [ -f "$RVD/rv-seen-12.json" ] && [ -f "$RVD/rv-agent-12@ccm-code.code-reviewer.json" ] \
  && ok "rv-observe credits every RV-CARD marker in one call, with its reviewer type" \
  || bad "rv-observe credits every RV-CARD marker in one call, with its reviewer type" "$(ls "$RVD" | tr '\n' ' ')"
RTD="$REPO/.cc-artifacts/task-runner/rt"
# A sentence's full stop is not part of the id; a dot inside one is.
jq -cn --arg cwd "$SUB" '{cwd:$cwd, tool_name:"Agent", tool_input:{prompt:"Review card 13. RV-CARD: 13.\nThen RV-CARD: 1.4.."}}' | bash "$OBS" >/dev/null 2>&1
[ -f "$RVD/rv-seen-13.json" ] && [ -f "$RVD/rv-seen-1.4.json" ] && [ -z "$(find "$RVD" -name '*..json')" ] \
  && ok "rv-observe drops a trailing full stop from an RV-CARD id, keeps an inner dot" \
  || bad "rv-observe drops a trailing full stop from an RV-CARD id, keeps an inner dot" "$(ls "$RVD" | tr '\n' ' ')"
# 2f') a call is one red-team agent: its first RT-LENS, else its first RT-CRITIC, one record and one return file ("3a").
#      In the first two calls the first id in the text is last alphabetically, so a sorted pick fails there.
rt_call() { # rt_call <prompt> <want>: a completed call into an emptied rt/, then rt/'s exact listing against <want>
  rm -rf "$RTD"
  jq -cn --arg cwd "$SUB" --arg p "$1" '{cwd:$cwd, tool_name:"Agent", tool_input:{subagent_type:"general-purpose", prompt:$p},
    tool_response:{status:"completed", content:[{type:"text", text:"findings"}]}}' | bash "$OBS" >/dev/null 2>&1
  got=$(cd "$RTD" 2>/dev/null && ls | LC_ALL=C sort | tr '\n' ' ')
  [ "$got" = "$2" ] && ok "rv-observe on '$(printf '%s' "$1" | tr '\n' ' ')' writes $2" \
    || bad "rv-observe on '$(printf '%s' "$1" | tr '\n' ' ')' writes $2" "rt/=<$got>"
}
rt_call $'RT-LENS: tests\nthe other refuters are RT-LENS: logic and RT-LENS: security' 'return-lens-tests@general-purpose.md rt-lens-tests.json '
rt_call $'RT-CRITIC: m3\nRT-CRITIC: m2' 'return-critic-m3@general-purpose.md rt-critic-m3.json '
rt_call $'RT-CRITIC: m3\nRT-LENS: tests' 'return-lens-tests@general-purpose.md rt-lens-tests.json '
rt_call $'Refute it. RT-LENS: logic.' 'return-lens-logic@general-purpose.md rt-lens-logic.json '
rt_call $'RT-CRITIC: m2.' 'return-critic-m2@general-purpose.md rt-critic-m2.json '
rm -rf "$RTD"
grep -q '"matcher": "Agent|Task|Skill"' "$here/../../hooks/hooks.json" \
  && ok "hooks.json routes Skill calls to rv-observe" || bad "hooks.json routes Skill calls to rv-observe" "matcher lacks Skill"

# 2i) the returned text is saved whole (0.67.0). The fixtures are the two PostToolUse payloads a live `claude -p` 2.1.337 probe
#     recorded on 2026-12-06 (ids, paths and usage scrubbed): a completed Agent call carries content[].text; under -p the same
#     foreground call came back `async_launched` with no text (outputFile only). A hand-back was not produced, so none is pinned.
FX_DONE='{"tool_name":"Agent","tool_input":{"subagent_type":"general-purpose","prompt":"RV-CARD: 21\nreview"},"tool_response":{"status":"completed","agentId":"a1","agentType":"general-purpose","content":[{"type":"text","text":"a.sh:3 — high — leak — close it\n+2 more (medium/low)"}],"totalToolUseCount":0,"canContinueAgent":true}}'
FX_ASYNC='{"tool_name":"Agent","tool_input":{"subagent_type":"general-purpose","prompt":"RV-CARD: 22\nreview"},"tool_response":{"isAsync":true,"status":"async_launched","agentId":"a2","outputFile":"/tmp/x/tasks/a2.output","canReadOutputFile":true,"canContinueAgent":true}}'
obs() { printf '%s' "$1" | jq -c --arg cwd "$SUB" '. + {cwd:$cwd}' | bash "$OBS" >/dev/null 2>&1; }
obs "$FX_DONE"
want=$'a.sh:3 — high — leak — close it\n+2 more (medium/low)'
[ -f "$RVD/return-21@general-purpose.md" ] && [ "$(cat "$RVD/return-21@general-purpose.md")" = "$want" ] \
  && ok "rv-observe saves a completed return's text whole to return-<id>@<type>.md" \
  || bad "rv-observe saves a completed return's text whole to return-<id>.md" "$(ls "$RVD" | tr '\n' ' ')"
obs "$(printf '%s' "$FX_DONE" | jq -c '.tool_input.subagent_type="ccm-code:code-reviewer" | .tool_input.prompt="RV-CARD: 23\nRV-CARD: 24"')"
[ "$(cat "$RVD/return-23@ccm-code.code-reviewer.md" 2>/dev/null)" = "$want" ] && [ -f "$RVD/return-24@ccm-code.code-reviewer.md" ] \
  && ok "rv-observe names the return by card and reviewer type, one file per card in a multi-card call" \
  || bad "rv-observe names the return by card and reviewer type, one file per card in a multi-card call" "$(ls "$RVD" | tr '\n' ' ')"
obs "$(printf '%s' "$FX_DONE" | jq -c '.tool_response.content[0].text="second round"')"
[ "$(cat "$RVD/return-21@general-purpose.md")" = "second round" ] \
  && ok "a second return for the same card replaces the first" || bad "a second return for the same card replaces the first" "$(cat "$RVD/return-21@general-purpose.md")"
obs "$(printf '%s' "$FX_DONE" | jq -c 'del(.tool_input.subagent_type) | .tool_input.prompt="RV-CARD: 27"')"
[ "$(cat "$RVD/return-27.md" 2>/dev/null)" = "$want" ] \
  && ok "a call with no subagent_type saves return-<id>.md" || bad "a call with no subagent_type saves return-<id>.md" "$(ls "$RVD" | tr '\n' ' ')"
obs "$FX_ASYNC"
[ -f "$RVD/rv-seen-22.json" ] && [ ! -e "$RVD/return-22@general-purpose.md" ] \
  && ok "a background launch (async_launched, no text) records the dispatch and saves no return" \
  || bad "a background launch (async_launched, no text) records the dispatch and saves no return" "$(ls "$RVD" | tr '\n' ' ')"
obs "$(printf '%s' "$FX_DONE" | jq -c '.tool_input.prompt="RT-LENS: logic" | .tool_response.content[0].text="lens findings"')"
[ "$(cat "$RTD/return-lens-logic@general-purpose.md" 2>/dev/null)" = "lens findings" ] \
  && ok "an RT-LENS return is saved under rt/" || bad "an RT-LENS return is saved under rt/" "$(ls "$RTD" | tr '\n' ' ')"
obs "$(printf '%s' "$FX_DONE" | jq -c '.tool_input.prompt="RT-CRITIC: m2" | .tool_response.content[0].text="critic findings"')"
[ "$(cat "$RTD/return-critic-m2@general-purpose.md" 2>/dev/null)" = "critic findings" ] \
  && ok "an RT-CRITIC return is saved under rt/" || bad "an RT-CRITIC return is saved under rt/" "$(ls "$RTD" | tr '\n' ' ')"
big=$(head -c 70000 /dev/zero | tr '\0' 'x')
obs "$(printf '%s' "$FX_DONE" | jq -c --arg b "$big" '.tool_input.prompt="RV-CARD: 25" | .tool_response.content[0].text=$b')"
sz=$(wc -c < "$RVD/return-25@general-purpose.md" 2>/dev/null | tr -d ' ')
[ "$(head -1 "$RVD/return-25@general-purpose.md" | wc -c | tr -d ' ')" = 65537 ] && grep -q 'first 65536 of 70000 bytes' "$RVD/return-25@general-purpose.md" \
  && ok "a return over 64 KiB is cut at 65536 bytes and says so" || bad "a return over 64 KiB is cut at 65536 bytes and says so" "size=$sz"
# the cap falls inside a 2-, 3- or 4-byte character, or right after one (R332-res): the file ends on a whole character and the marker names the bytes kept
x64=$(head -c 65536 /dev/zero | tr '\0' 'x'); y5=$(head -c 5000 /dev/zero | tr '\0' 'y')
cut_case() { # cut_case <x bytes> <character> <its bytes> <bytes kept>
  local x k=''
  x=$(printf '%s' "$x64" | head -c "$1"); [ "$4" = "$1" ] || k="$2"
  obs "$(printf '%s' "$FX_DONE" | jq -c --arg b "$x$2$y5" '.tool_input.prompt="RV-CARD: 26" | .tool_response.content[0].text=$b')"
  printf '%s%s\n[cut by rv-observe: first %s of %s bytes]\n' "$x" "$k" "$4" "$(($1 + $3 + 5000))" > "$WS/cut.want"
  if cmp -s "$WS/cut.want" "$RVD/return-26@general-purpose.md"; then ok "a return is cut on a character: $2 at byte $1 keeps $4 bytes"
  else bad "a return is cut on a character: $2 at byte $1 keeps $4 bytes" "$(tail -c 60 "$RVD/return-26@general-purpose.md" | od -An -c | head -2)"; fi
}
cut_case 65535 é 2 65535
cut_case 65535 € 3 65535
cut_case 65534 € 3 65534
cut_case 65533 € 3 65536
cut_case 65533 😀 4 65533
cut_case 65532 😀 4 65536
# a call that is not completed (status filter), a path-bearing reviewer type, and a textless re-review that removes the earlier round's file
obs "$(printf '%s' "$FX_DONE" | jq -c '.tool_input.prompt="RV-CARD: 28" | .tool_response.status="async_launched"')"
[ -f "$RVD/rv-seen-28.json" ] && [ ! -e "$RVD/return-28@general-purpose.md" ] \
  && ok "a payload whose status is not completed saves no return, even with content text" \
  || bad "a payload whose status is not completed saves no return, even with content text" "$(ls "$RVD" | tr '\n' ' ')"
mkdir -p "$RVD/return-29@x..."   # makes the traversal resolvable, so only the suffix guard stands between it and a stray file
obs "$(printf '%s' "$FX_DONE" | jq -c '.tool_input.subagent_type="x:../../evil" | .tool_input.prompt="RV-CARD: 29"')"
[ -f "$RVD/rv-seen-29.json" ] && [ -z "$(find "$REPO" -name '*evil*' -o -name 'return-29*.md')" ] \
  && ok "a reviewer type carrying path characters saves no return and no stray file" \
  || bad "a reviewer type carrying path characters saves no return and no stray file" "$(find "$REPO" -name '*evil*' -o -name 'return-29*.md')"
[ -f "$RVD/return-21@general-purpose.md" ] || printf '%s' x > "$RVD/return-21@general-purpose.md"
obs "$(printf '%s' "$FX_ASYNC" | jq -c '.tool_input.prompt="RV-CARD: 21"')"
[ ! -e "$RVD/return-21@general-purpose.md" ] \
  && ok "a textless re-review removes the earlier round's return file" \
  || bad "a textless re-review removes the earlier round's return file" "stale file kept"
# a string tool_response (no content array) and a path-bearing marker are silent, never a crash or a stray file
obs "$(printf '%s' "$FX_DONE" | jq -c '.tool_input.prompt="RV-CARD: 26" | .tool_response="plain string"')"
[ -f "$RVD/rv-seen-26.json" ] && [ ! -e "$RVD/return-26@general-purpose.md" ] \
  && ok "a string tool_response saves no return and still records the dispatch" || bad "a string tool_response saves no return and still records the dispatch" "$(ls "$RVD" | tr '\n' ' ')"
[ -z "$(find "$REPO" -name 'return-*' ! -path "$RVD/*" ! -path "$RTD/*")" ] \
  && ok "no return file lands outside rv/ and rt/" || bad "no return file lands outside rv/ and rt/" "$(find "$REPO" -name 'return-*')"

# 2d) a closing run: the sentinel renamed to closed-run.json until ccm-guard's last read. A review
#     its block asks for must still be recorded, and a skip must still be noted.
CLOSED="$REPO/.cc-artifacts/task-runner/closed-run.json"; mv "$SENT" "$CLOSED"
jq -cn --arg cwd "$SUB" '{cwd:$cwd, tool_name:"Skill", tool_input:{skill:"ccm-code:review", args:"RV-RANGE: 89abcdef0123"}}' \
  | bash "$OBS" >/dev/null 2>&1
[ -f "$RVD/range-89abcdef0123.json" ] && ok "rv-observe records inside a closing run" || bad "rv-observe records inside a closing run" "no range record"
out=$(jq -cn --arg cwd "$SUB" '{cwd:$cwd, tool_name:"Bash", tool_input:{command:"bash review-skip.sh --card range-89abcdef0123 --reason \"x\""}}' \
  | bash "$CONSENT" 2>/dev/null)
printf '%s' "$out" | jq -e '(.hookSpecificOutput.permissionDecision|not) and (.systemMessage|length > 0)' >/dev/null 2>&1 \
  && ok "rv-consent notes inside a closing run" || bad "rv-consent notes inside a closing run" "out=<$out>"
mv "$CLOSED" "$SENT"

# 3) no registered run → both silent, nothing written
rm -f "$SENT"
jq -cn --arg cwd "$SUB" '{cwd:$cwd, tool_name:"Agent", tool_input:{prompt:"RV-CARD: 06"}}' \
  | bash "$OBS" >/dev/null 2>&1
[ ! -e "$REPO/.cc-artifacts/task-runner/rv/rv-seen-06.json" ] \
  && ok "rv-observe records nothing outside a registered run" \
  || bad "rv-observe records nothing outside a registered run" "rv-seen-06.json written"
out=$(jq -cn --arg cwd "$SUB" '{cwd:$cwd, tool_name:"Bash", tool_input:{command:"bash review-skip.sh --card 03 --reason \"x\""}}' \
  | bash "$CONSENT" 2>/dev/null)
[ -z "$out" ] && ok "rv-consent silent outside a registered run" || bad "rv-consent silent outside a registered run" "out=<$out>"

# 5) every run is told, never asked (0.64.0): hands-off (Goal), overseer (Verify: range) and a plain run alike
for marker in 'Goal: true (boost=off)' 'Verify: range' 'Goal: false'; do
  printf '# Cards\n\n%s\n' "$marker" > "$REPO/00-INDEX.md"
  printf '{"slug":"t","index_path":"00-INDEX.md"}' > "$SENT"
  out=$(jq -cn --arg cwd "$SUB" '{cwd:$cwd, tool_name:"Bash", tool_input:{command:"bash reduction-record.sh --kind coverage --id bg-1 --reason \"no C# runner\""}}' \
    | bash "$CONSENT" 2>/dev/null)
  printf '%s' "$out" | jq -e '(.hookSpecificOutput.permissionDecision|not) and (.systemMessage|test("no C# runner")) and .systemMessage == .hookSpecificOutput.additionalContext' >/dev/null 2>&1 \
    && ok "rv-consent notifies the user and the model without asking under: $marker" || bad "rv-consent notifies the user and the model without asking under: $marker" "out=<$out>"
done
printf '{"slug":"t"}' > "$SENT"; rm -f "$REPO/00-INDEX.md"

# 6) a run registered before 2026-11-14 sits in .claude/task-runner/: the consent note still sees it, the observer records in the
#    one-time copy under .cc-artifacts/task-runner/, and the old dir is left as it was.
OLDR="$WS/old"; mkdir -p "$OLDR/.claude/task-runner/rv"; git init -q "$OLDR" 2>/dev/null
printf '{"slug":"t"}' > "$OLDR/.claude/task-runner/active-run.json"; printf '{}' > "$OLDR/.claude/task-runner/rv/rv-seen-01.json"
before=$(cd "$OLDR/.claude" && find . | sort)
out=$(jq -cn --arg cwd "$OLDR" '{cwd:$cwd, tool_name:"Bash", tool_input:{command:"bash review-skip.sh --card 03 --reason \"x\""}}' | bash "$CONSENT" 2>/dev/null)
printf '%s' "$out" | jq -e '(.hookSpecificOutput.permissionDecision|not) and (.systemMessage|length > 0)' >/dev/null 2>&1 \
  && ok "rv-consent notes inside a run registered under .claude/task-runner/" || bad "rv-consent notes inside a legacy run" "out=<$out>"
jq -cn --arg cwd "$OLDR" '{cwd:$cwd, tool_name:"Agent", tool_input:{prompt:"RV-CARD: 02"}}' | bash "$OBS" >/dev/null 2>&1
[ -f "$OLDR/.cc-artifacts/task-runner/rv/rv-seen-02.json" ] && [ -f "$OLDR/.cc-artifacts/task-runner/rv/rv-seen-01.json" ] \
  && [ "$(cd "$OLDR/.claude" && find . | sort)" = "$before" ] \
  && ok "rv-observe records a legacy run's review beside its copied records, the old dir as it was" \
  || bad "rv-observe in a legacy run" "$(cd "$OLDR" && find .claude .cc-artifacts 2>&1 | tr '\n' ' ')"

# 4) fail-open on a cwd that no longer exists
for h in "$OBS" "$CONSENT"; do
  printf '{"cwd":"%s","tool_name":"Bash","tool_input":{"command":"x"}}' "$WS/gone" | bash "$h" >/dev/null 2>&1
  [ $? = 0 ] && ok "$(basename "$h") exits 0 on a deleted cwd" || bad "$(basename "$h") exits 0 on a deleted cwd" "non-zero"
done
[ ! -e "$WS/gone" ] && ok "a deleted cwd is not recreated" || bad "a deleted cwd is not recreated" "$WS/gone exists"

exit $rc
