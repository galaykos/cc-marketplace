#!/usr/bin/env bash
# ccm-install-tests.sh [install|move] — install: the host's strict validator on the marketplace and each plugin, a scratch install, every hook started, each lookup from one plugin into another. move: old plugins of commit 6179f67c installed in scratch profiles become their ccm-* successors after one marketplace update and one session start.
# Misses: whether a skill triggers, anything that needs a model (the session is not logged in), a move at project scope, a plugin on account-wide but off in one project, a marketplace served from GitHub.
# Why, limits, history: rationale/derivations/scripts.md § scripts/smoke/ccm-install-tests.sh
set -u
cd "$(dirname "$0")/../.." || exit 2
unset CLAUDE_PROJECT_DIR CLAUDE_PLUGIN_ROOT CLAUDE_PLUGIN_DATA CLAUDE_CODE_SESSION_ID
case "${1:-all}" in all | install | move) arm=${1:-all} ;; *) echo "usage: ccm-install-tests.sh [install|move]" >&2; exit 2 ;; esac
for tool in claude jq git python3; do command -v "$tool" >/dev/null 2>&1 || { echo "FAIL: $tool not on PATH"; exit 1; }; done

R=$PWD OLD=6179f67c
T=$(mktemp -d) || exit 2
trap 'rm -rf "${T:?}"' EXIT
pass=0; fail=0
ok() { pass=$((pass + 1)); }
bad() { fail=$((fail + 1)); printf 'FAIL %s: %s\n' "$1" "$(printf '%s' "$2" | head -c 500)"; }
# new_market <dir>: the marketplace of the working tree, ccm-* only.
new_market() { rm -rf "${1:?}/plugins"; mkdir -p "$1/.claude-plugin" "$1/plugins"; cp .claude-plugin/marketplace.json "$1/.claude-plugin/"; cp -R plugins/ccm-* "$1/plugins/"; }

move_arm() {
  local C home p want old_json i v
  git cat-file -e "$OLD^{commit}" 2>/dev/null || { bad "commit $OLD" "not in this clone: fetch the whole history (fetch-depth: 0)"; return; }
  mkdir -p "$T/old" && git archive "$OLD" .claude-plugin plugins | tar -x -C "$T/old" || { bad "the old marketplace" "git archive failed"; return; }
  # ccm-guard as it was published until then: from a branch ccm, at the last built version.
  git init -q -b ccm "$T/branch" && cp -R plugins/ccm-guard "$T/branch/ccm-guard"
  jq '.version = "0.1.2185"' plugins/ccm-guard/.claude-plugin/plugin.json > "$T/branch/ccm-guard/.claude-plugin/plugin.json"
  git -C "$T/branch" add -A && git -C "$T/branch" -c user.name=t -c user.email=t@example.org commit -qm built || { bad "the ccm branch" "no commit"; return; }
  old_json=$(jq --arg u "file://$T/branch" '.plugins |= map(if .name == "ccm-guard" then .source.url = $u else . end)' "$T/old/.claude-plugin/marketplace.json") && printf '%s\n' "$old_json" > "$T/old/.claude-plugin/marketplace.json"
  v=$(jq -r .version plugins/ccm-work/.claude-plugin/plugin.json)

  cl() { env -i PATH="$PATH" HOME="$C/home" CLAUDE_CONFIG_DIR="$C/home/.claude" DISABLE_AUTOUPDATER=1 CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1 CC_PLUGIN_UPDATER_AUTO=off claude "$@" </dev/null 2>&1; }
  # start <case> <scope> <plugin>...: a profile with these old plugins; turn: the new marketplace, its update, one session.
  start() { C="$T/$1"; mkdir -p "$C/home/.claude" "$C/p"; cp -R "$T/old" "$C/mp"; cd "$C/p" && git init -q . || return 1; cl plugin marketplace add "$C/mp" >/dev/null; local s=$2; shift 2; for p in "$@"; do cl plugin install "$p@cc-plugins-marketplace" --scope "$s" >/dev/null || return 1; done; }
  turn() { (cd "$R" && new_market "$C/mp"); cl plugin marketplace update cc-plugins-marketplace >/dev/null; cl -p ok --max-turns 1 >/dev/null || :; }
  on() { jq -r '.enabledPlugins | to_entries[] | "\(.key | split("@")[0])=\(.value)"' "$1" | sort | paste -sd ' ' -; }
  have() { jq -r '.plugins | to_entries[] | select(.value | length > 0) | "\(.key | split("@")[0]):\(.value[0].scope):\(.value[0].version)"' "$C/home/.claude/plugins/installed_plugins.json" | sort | paste -sd ' ' -; }
  verdict() { if [ "$2" = "$3" ]; then ok; echo "PASS case $1"; else bad "case $1" "want [$3] got [$2]"; fi; }

  start local local laravel taskmaster task-runner candor && turn
  verdict local "$(on .claude/settings.local.json) | $(have)" "ccm-code=true ccm-guard=true ccm-work=true | ccm-code:local:$v ccm-guard:local:$v ccm-work:local:$v"

  start off local secret-scanning candor && jq '.enabledPlugins["candor@cc-plugins-marketplace"] = false' .claude/settings.local.json > "$C/s" && mv "$C/s" .claude/settings.local.json && turn
  verdict off "$(on .claude/settings.local.json | tr ' ' '\n' | grep '^ccm-')" "ccm-guard=true"

  start user user laravel && turn
  verdict user "$(on "$C/home/.claude/settings.json") | $(have)" "ccm-code=true | ccm-code:user:$v"

  start update local ccm-guard && want=$(have) && turn && cl plugin update ccm-guard@cc-plugins-marketplace --scope local >/dev/null
  verdict update "${want:-} | $(have)" "ccm-guard:local:0.1.2185 | ccm-guard:local:$v"
  cd "$R" || exit 2
}

install_arm() {
out=$(grep -rnE '@ccm($|[^a-z-])' "$R"/plugins/ccm-* | head -3); [ -z "$out" ] && grep -q 'ccm-guard@cc-plugins-marketplace' "$R/plugins/ccm-work/parts/task-runner/scripts/register-run.sh" && ok || bad "install lines name the main marketplace" "$out"
grep -q '`ccm-work:grill` first' "$R/plugins/ccm-work/skills/approach-deliberation/SKILL.md" && ok || bad "a skill of the same plugin is named without an install check" "$(grep -n 'grill first' "$R/plugins/ccm-work/skills/approach-deliberation/SKILL.md")"
olds='api-design|approaches|ask-ledger|brain|candor|code-architecture|code-review|craft-layer|database|debugging|design-kit|devops|git-workflow|hindsight|laravel|overseer|plugin-updater|resilience|secret-scanning|security|session-hud|skill-router|stack-scan|task-runner|taskmaster|testing|ui-libraries|ui-ux|ultra-deep-research|web-dev'
out=$(grep -rnE "([\"'\`(}]|ℹ )($olds)(:|'s| (blocked|denied|sent|kept|intake|brief|dispatch|scope))" "$R"/plugins/ccm-*/parts/*/hooks | grep -vE '^[^:]*:[0-9]+: *(#|//)' | head -5)
[ -z "$out" ] && ok || bad "no hook message opens with an old plugin's name" "$out"
out=$(cd "$R/plugins" && grep -rnE '\b(yagni-check|solid-principles|domain-modeling|review-exchange|worktree-isolation|data-privacy|observability-design|pattern-selection|rollout-planning|(mariadb|mui|primereact|astryx|aceternity)-best-practices)`? skill\b' ccm-* --include='*.md' | head -5)
[ -z "$out" ] && ok || bad "no text calls a guide a skill" "$out"
grep -q "nextjs-\`, \`react-native-\` and" "$R/plugins/ccm-work/skills/overseer/references/capability-map.md" && ok || bad "the capability map names what the stack check accepts" "$(grep -n '"stack" is' "$R/plugins/ccm-work/skills/overseer/references/capability-map.md")"
out=$(grep -ohE "ccm-work('\"'\"'s|'s|:) (parts|skills|commands)/[a-z/.-]+[a-z]" "$R/plugins/ccm-guard/parts/candor/hooks/gate.sh" | sed "s/^[^ ]* //" | sort -u)
miss=""; for f in $out; do [ -e "$R/plugins/ccm-work/$f" ] || miss="$miss $f"; done
[ -z "$miss" ] && [ "$(printf '%s\n' "$out" | wc -l)" -ge 6 ] && ok || bad "gate messages name existing paths" "missing:$miss of $out"
miss=""
for s in 'approach-deliberation/references/pattern-selection|name the trade-offs|Implement the recommended' 'approach-deliberation/references/rollout-planning|`Compatibility window:`|whether it has been exercised' \
  'low-cognitive-load/references/solid-principles|why it violates the principle|which fixes to apply' 'low-cognitive-load/references/yagni-check|−M dependencies|which proposals to apply'; do
  IFS='|' read -r g one two <<<"$s"; g="$R/plugins/ccm-work/skills/$g/guide.md"
  grep -qF -- "$one" "$g" && grep -qF -- "$two" "$g" && grep -q '^Only then: ' "$g" && ! grep -qE '\$ARGUMENTS|from this plugin against' "$g" || miss="$miss ${g%/guide.md}"
done
grep -q 'offer a decision record: `plan-before-code`' "$R/plugins/ccm-work/skills/system-design/SKILL.md" || miss="$miss system-design"
[ -z "$miss" ] && ok || bad "dropped steps are in their guides" "$miss"
miss=""; for f in ccm-code/commands/resilience-review.md ccm-code/skills/performance-tuning/SKILL.md ccm-design/commands/craft-audit.md ccm-work/skills/task-execution/references/routing.md; do
  flat=$(tr '\n' ' ' < "$R/plugins/$f" | tr -s ' ')
  case "$flat" in *'a before and an after number for each fix, or "not measured" and why'*) ;; *) miss="$miss $f" ;; esac
  case "$f:$flat" in *routing.md:* | *'installed → inline'* | *'installed, else inline'*) ;; *) miss="$miss $f:inline" ;; esac; done
[ -z "$miss" ] && ok || bad "measured work carries its rubric" "$miss"
miss=""; d="$R/plugins/ccm-code/skills/vercel-skills-scout"
grep -qF 'Its engine, `rtk-engine`, is under BUSL-1.1: source-available, not open source — check the terms before commercial use.' "$d/references/outside-tools.md" || miss="$miss rtk-licence"
grep -q 'An opt-in row prints only when the user asks' "$d/references/official-complements.md" && tr '\n' ' ' < "$d/SKILL.md" | grep -q 'rows and rows a request earns print only when the user asks' || miss="$miss opt-in"
for want in 'laravel/boost' 'context7' 'Remotion needs a paid company licence' 'duplicate `ccm-code`'; do grep -qF "$want" "$d/references/official-complements.md" || miss="$miss $want"; done
grep -q 'references/official-complements.md' "$d/SKILL.md" && grep -q 'Print the commands, never run them' "$d/SKILL.md" || miss="$miss skill"
[ -z "$miss" ] && ok || bad "the outside tools list ships" "$miss"
[ -z "$(grep -rl 'plugin-scout' "$R"/plugins/ccm-* --include='*.md')" ] && ok || bad "no text names plugin-scout" "$(grep -rl 'plugin-scout' "$R"/plugins/ccm-* --include='*.md')"
miss=""
for p in "$R"/plugins/ccm-*; do
  while IFS=$'\t' read -r k d; do grep -qF "| \`$k\` | \`$(printf '%s' "$k" | tr '[:lower:]' '[:upper:]')\` | \`$d\` | " "$p/README.md" || miss="$miss ${p##*/}:$k"; done \
    < <(jq -r '.userConfig | to_entries[] | [.key, (.value.default | if . == true then "on" elif . == false then "off" else tostring end)] | @tsv' "$p/.claude-plugin/plugin.json")
  grep -q 'the options saved for the first one that moved are kept: set those of the others again' "$p/README.md" || miss="$miss ${p##*/}:carry"
done
grep -q '^| `cc_remind`.*these parts: ui-ux, craft-layer, design-kit' "$R/plugins/ccm-design/README.md" && grep -q '^| `cc_remind`.*these parts: secret-scanning, skill-router\.' "$R/plugins/ccm-guard/README.md" || miss="$miss merged-switch"
tr '\n' ' ' < "$R/ARCHIVE.md" | grep -q 'the options saved for the first one that moved are kept. Set the others again' || miss="$miss ARCHIVE.md:carry"
[ -z "$miss" ] && ok || bad "every option is in the README" "$miss"
d="$R/plugins/ccm-design/README.md"; grep -q '^### Behind a login' "$d" && grep -q 'browser_run_code_unsafe' "$d" && grep -q 'motion-check.mjs' "$d" && [ -s "$R/plugins/ccm-code/skills/comment-discipline/references/hook-limits.md" ] && ok || bad "how-tos that messages point to ship" "$(grep '^#' "$d")"
miss=""; for f in resilience-review review; do for g in observability-design event-driven; do
  grep -q "$g" "$R/plugins/ccm-code/commands/$f.md" && [ -f "$R/plugins/ccm-code/skills/resilience-design/references/$g/guide.md" ] || miss="$miss $f:$g"; done
  grep -q 'skills/resilience-design/references/<guide>/guide.md' "$R/plugins/ccm-code/commands/$f.md" || miss="$miss $f:path"; done
[ -z "$miss" ] && ok || bad "review rubrics open existing files" "$miss"

new_market "$T/mp"
want=$(for p in plugins/ccm-*; do jq -c '{name, description, source: ("./plugins/" + .name)}' "$p/.claude-plugin/plugin.json"; done | jq -Scs 'sort_by(.name)')
got=$(jq -Sc '[.plugins[] | select(.name | startswith("ccm-")) | {name, description, source}] | sort_by(.name)' .claude-plugin/marketplace.json)
[ "$got" = "$want" ] && ok || bad "marketplace.json lists the five from plugins/" "$got"
for p in "$R" "$R"/plugins/ccm-*; do
  out=$(claude plugin validate --strict "$p" 2>&1 </dev/null) && ok || bad "validate ${p##*/}" "$(printf '%s' "$out" | grep -A3 'Found .* error')"
done

export HOME="$T/home" CLAUDE_CONFIG_DIR="$T/home/.claude" CC_PLUGIN_UPDATER_AUTO=off DISABLE_AUTOUPDATER=1
P="$T/proj"; mkdir -p "$CLAUDE_CONFIG_DIR" "$P/app/Http/Controllers"; cd "$P" || exit 2
git init -q . && git config user.email t@example.org && git config user.name t
printf '{"require":{"laravel/framework":"^12.0"}}\n' > composer.json
git add -A && git commit -qm init
claude plugin marketplace add "$T/mp" --scope local >/dev/null 2>&1 </dev/null || bad "marketplace add" "failed"
for n in work code design guard updater; do claude plugin install "ccm-$n@cc-plugins-marketplace" --scope local >/dev/null 2>&1 </dev/null || bad "install ccm-$n" "failed"; done
at() { claude plugin list --json </dev/null | jq -r --arg i "ccm-$1@cc-plugins-marketplace" '.[] | select(.id == $i and .enabled) | .installPath'; }
work=$(at work) code=$(at code) design=$(at design) guard=$(at guard) updater=$(at updater)
[ -d "$work" ] && [ -d "$code" ] && [ -d "$design" ] && [ -d "$guard" ] && [ -d "$updater" ] && ok || { bad "installed copies" "$work|$code|$design|$guard|$updater"; exit 1; }

# run <root> <event> <script> <payload>: the registered command, as the host runs it.
run() {
  local cmd
  cmd=$(jq -r --arg e "$2" --arg s "/$3\"" 'first(.hooks[$e][].hooks[] | select(.command | contains($s)) | .command)' "$1/hooks/hooks.json")
  printf '%s' "$4" | CLAUDE_PLUGIN_ROOT="$1" CLAUDE_PLUGIN_DATA="$T/data" CLAUDE_PROJECT_DIR="$P" bash -c "$cmd" 2>&1
}
pay() { jq -cn --arg d "$P" --arg e "$1" --argjson x "$2" '{session_id:"s1",transcript_path:($d+"/t.jsonl"),cwd:$d,hook_event_name:$e} + $x'; }

for root in "$work" "$code" "$design" "$guard" "$updater"; do
  while IFS=$'\t' read -r event cmd; do
    x='{"tool_name":"Write","tool_input":{"file_path":"'"$P"'/a.txt","content":"x"},"prompt":"hello","source":"startup"}'
    err=$(pay "$event" "$x" | CLAUDE_PLUGIN_ROOT="$root" CLAUDE_PLUGIN_DATA="$T/data" CLAUDE_PROJECT_DIR="$P" CC_PLUGIN_UPDATER_AUTO=off bash -c "$cmd" 2>&1 >/dev/null)
    rc=$?
    if [ "$rc" -eq 0 ] && ! printf '%s' "$err" | grep -qE 'No such file|command not found|cannot open'; then ok; else bad "${root%/*} $event starts" "rc=$rc $cmd $err"; fi
  done < <(jq -r '.hooks | to_entries[] | .key as $e | .value[].hooks[] | [$e, .command] | @tsv' "$root/hooks/hooks.json" | sed 's/\\\\/\\/g')
done

f="$P/app/Http/Controllers/UserController.php"; printf '<?php\nclass UserController {}\n' > "$f"
out=$(run "$guard" PostToolUse skill-router/hooks/route.sh "$(pay PostToolUse '{"tool_name":"Edit","tool_input":{"file_path":"'"$f"'","old_string":"a","new_string":"b"},"tool_response":{"success":true}}')")
path=$(printf '%s' "$out" | grep -oE '/[^ )"]*laravel-best-practices/SKILL\.md' | head -1)
case "$out" in *'ccm-code:laravel-best-practices'*) [ -f "$path" ] && ok || bad "router names a real path" "$out" ;; *) bad "router reaches ccm-code" "$out" ;; esac

# A folded skill reaches Claude as its guide: once per library, for MariaDB only, and a guide already read is not named again.
edit_of() { pay PostToolUse '{"transcript_path":"'"$P/$1.jsonl"'","tool_name":"Edit","tool_input":{"file_path":"'"$2"'","old_string":"a","new_string":"b"},"tool_response":{"success":true}}'; }
guide_in() { local g; g=$(printf '%s' "$1" | jq -r '.hookSpecificOutput.additionalContext // empty' | grep -oE "/[^ ]*/references/$2/guide\\.md" | head -1); [ -n "$g" ] && [ -f "$g" ]; }
got=""
for pair in component-libraries:@radix-ui/react-dialog mui-best-practices:@mui/material primereact-best-practices:primereact/button astryx-best-practices:@astryxdesign/core; do
  want=${pair%%:*}; printf 'import X from "%s"\nexport default () => <X/>\n' "${pair#*:}" > "$P/$want.tsx"
  out=$(run "$guard" PostToolUse skill-router/hooks/route.sh "$(edit_of lib "$P/$want.tsx")")
  if [ "$want" = component-libraries ]; then case "$out" in *'ccm-design:component-libraries`'*) ;; *) got="$got $want" ;; esac
  else case "$out" in *"Read the \`$want\` guide of"*) guide_in "$out" "$want" || got="$got $want" ;; *) got="$got $want" ;; esac; fi
done
[ -z "$got" ] && ok || bad "each library is nudged once with its guide" "missing:$got"
out=$(run "$guard" PostToolUse skill-router/hooks/route.sh "$(pay PostToolUse '{"tool_name":"Bash","tool_input":{"command":"npx shadcn@latest add @magicui/marquee"},"tool_response":{"stdout":""}}')")
guide_in "$out" aceternity-best-practices && ok || bad "a Magic UI install names the Aceternity guide" "$out"
Q="$T/mariadb"; mkdir -p "$Q/.claude"; cp "$P/.claude/settings.local.json" "$Q/.claude/"; git init -q "$Q"; printf 'select 1;\n' > "$Q/q.sql"
sql_case() { # sql_case <image> <yes|no> <compose file>
  local start work_note edit miss=""
  rm -f "$Q"/*.yml; printf 'services:\n  db:\n    image: %s\n' "$1" > "$Q/$3"
  start=$(cd "$Q" && P=$Q run "$guard" SessionStart skill-router/hooks/prime.sh "$(P=$Q pay SessionStart '{"source":"startup"}')")
  edit=$(cd "$Q" && P=$Q run "$guard" PostToolUse skill-router/hooks/route.sh "$(P=$Q edit_of "$2$3" "$Q/q.sql")")
  work_note=$(cd "$Q" && P=$Q run "$guard" SubagentStart skill-router/hooks/subagent-skills.sh "$(P=$Q pay SubagentStart '{"agent_type":"ccm-code:database-engineer","agent_id":"d1"}')")
  case "$start$edit$work_note" in *sql-best-practices*) ;; *) miss="$miss no-sql-rules" ;; esac
  for o in "$start" "$edit" "$work_note"; do case "$o" in */mariadb-best-practices/guide.md*) [ "$2" = yes ] || miss="$miss unwanted" ;; *) [ "$2" = no ] || miss="$miss missing" ;; esac; done
  [ -z "$miss" ] && ok || bad "MariaDB guide reaches edit, start and worker ($1, $3)" "$miss | $start | $edit | $work_note"
}
sql_case mariadb:11 yes compose.yml; sql_case mariadb:11 yes docker-compose.yml; sql_case postgres:17 no compose.yml
g=$(ls "$design"/skills/component-libraries/references/mui-best-practices/guide.md)
printf '%s\n' '{"type":"user","timestamp":"2026-01-01T00:00:00Z","message":{"content":"go"}}' '{"type":"assistant","timestamp":"2026-01-01T00:00:01Z","message":{"content":[{"type":"tool_use","id":"t1","name":"Read","input":{"file_path":"'"$g"'"}}]}}' > "$P/read.jsonl"
out=$(run "$guard" PostToolUse skill-router/hooks/route.sh "$(edit_of read "$P/mui-best-practices.tsx")")
used=$(run "$guard" Stop skill-router/hooks/skills-used.sh "$(pay Stop '{"transcript_path":"'"$P/read.jsonl"'"}')")
case "$out|$used" in *'mui-best-practices` guide'*) bad "a read guide counts as loaded" "$out" ;; *'ccm-design:component-libraries (mui-best-practices guide)'*) ok ;; *) bad "a read guide counts as loaded" "$used" ;; esac

out=$(run "$guard" SubagentStart skill-router/hooks/subagent-skills.sh "$(pay SubagentStart '{"agent_type":"ccm-code:backend-engineer","agent_id":"a1"}')")
path=$(printf '%s' "$out" | jq -r '.hookSpecificOutput.additionalContext // empty' | grep -oE '^/.*SKILL\.md$' | head -1)
[ -n "$path" ] && [ -f "$path" ] && ok || bad "a worker gets real skill paths" "$out"

out=$(cd "$P" && bash "$work/parts/overseer/scripts/skill-path.sh" ccm-code laravel-best-practices 2>&1)
[ -f "$out" ] && ok || bad "skill-path.sh finds a ccm-code skill" "$out"

out=$(cd "$P" && bash "$work/parts/overseer/scripts/capability-scan.sh" --root "$P" 2>&1)
printf '%s\n' "$out" | grep -qE $'^build\tccm-work,ccm-code,ccm-design\t-' && ok || bad "capability-scan sees all four" "$out"

bash "$work/parts/task-runner/scripts/register-run.sh" --slug demo --session s1 --stay >"$T/reg" 2>&1 </dev/null || true
if grep -q '^registered' "$T/reg"; then
  grep -q 'ccm-guard is not enabled' "$T/reg" && bad "register-run sees ccm-guard" "$(cat "$T/reg")" || ok
  out=$(run "$guard" SessionStart skill-router/hooks/compact-capsule.sh "$(pay SessionStart '{"source":"compact"}')")
  case "$out" in *'registered task-runner run'*) ok ;; *) bad "the compaction note finds the run" "$out" ;; esac
  mkdir -p .cc-artifacts/task-runner/rv
  out=$(bash "$work/parts/task-runner/scripts/review-skip.sh" --card 05 --exempt no-reviewer-installed 2>&1 </dev/null); rc=$?
  [ "$rc" -eq 4 ] && ok || bad "review-skip refuses while ccm-code can review" "rc=$rc $out"
else
  bad "register-run" "$(cat "$T/reg")"
fi

out=$(cd "$P" && bash "$work/parts/taskmaster/scripts/skills-stamp-lint.sh" --line ccm-code:laravel-best-practices --files app/x.php 2>&1 </dev/null)
case "$out" in *unreachable-skill*) bad "a card's ccm-code stamp is reachable" "$out" ;; *) ok ;; esac
out=$(cd "$P" && bash "$work/parts/taskmaster/scripts/skills-stamp-lint.sh" --line ccm-code:no-such-skill --files app/x.php 2>&1 </dev/null)
case "$out" in *unreachable-skill*) ok ;; *) bad "control: an unknown stamp is named" "$out" ;; esac

miss=""
for g in "$work"/skills/*/references/*/guide.md "$code"/skills/*/references/*/guide.md "$design"/skills/*/references/*/guide.md; do
  s=${g%/guide.md}; s=${s##*/}; o=${g%/skills/*}; o=${o%/*}; o=${o##*/}
  for stamp in "$s" "$o:$s"; do
    out=$(cd "$P" && bash "$work/parts/taskmaster/scripts/skills-stamp-lint.sh" --line "$stamp" --files app/x.php 2>&1 </dev/null); case "$out" in *unreachable-skill*) miss="$miss $stamp" ;; esac
  done
  [ "$(cd "$P" && bash "$work/parts/overseer/scripts/skill-path.sh" "$o" "$s" 2>/dev/null)" = "$g" ] || miss="$miss path:$s"
done
[ -z "$miss" ] && ok || bad "all folded stamps are reachable" "$miss"

# dispatch-prompts.md and program.sh name the same preamble, and it ships.
f=$(grep -oE 'skills/delegation-contracts/references/[a-z-]+\.md' "$work/skills/overseer/references/dispatch-prompts.md" | head -1)
[ -n "$f" ] && [ -f "$work/$f" ] && grep -qF "$f" "$work/parts/overseer/scripts/program.sh" && ok || bad "the preamble the page names ships" "$f"
# A program whose scan lists only old plugins still owes its skills; one gated on the old plugins' paths is paid.
old_program() { # old_program <pinned path>...: accept's own words
  local r="$T/prog$RANDOM" s; s="$r/.cc-artifacts/overseer"; mkdir -p "$r"; git init -q -b main "$r"
  printf '{"require":{"laravel/framework":"^12.0"}}\n' > "$r/composer.json"; git -C "$r" add -A; git -C "$r" -c user.email=t@example.org -c user.name=t commit -qm i
  (cd "$r" && export OVERSEER_ROOT="$r" && p() { bash "$work/parts/overseer/scripts/program.sh" "$@"; }
    p init --goal g --slug g; p milestone add --id m1 --title T --branch main --kind library --size S
    printf 'phase\tinstalled\tmissing\tfallback\nbuild\tlaravel,web-dev,testing\t-\t-\n' > "$s/capabilities.tsv"
    mkdir -p "$s/milestones/m1"
    { printf 'Milestone: m1\nVerify: range\n\n## Acceptance\n- x\n\n## Scope\n- y\n\nRead %s\n' "$code/skills/api-design/SKILL.md"; printf 'Read %s\n' "$@"; } > "$s/milestones/m1/brief.md"
    p dispatch check "$s/milestones/m1/brief.md" --kind brief --milestone m1
    p milestone set --id m1 --status briefed; p milestone set --id m1 --status building
    for k in tests run-log; do printf 'ok\n' > "$r/$k.txt"; p evidence add --id m1 --kind $k --note n --file "$r/$k.txt"; done
    printf 'ACCEPT\n'; p accept --id m1; printf 'rc=%s\n' $?; printf 'CLOSE\n'; p close) 2>&1
}
out=$(old_program); case "${out#*ACCEPT}" in *'NOT accepted'*stack*testing-best-practices*rc=2*) ok ;; *) bad "an old scan does not switch the skill check off" "$out" ;; esac
mkdir -p "$T/vendor/.claude/skills/testing-best-practices"; printf x > "$T/vendor/.claude/skills/testing-best-practices/SKILL.md"
out=$(old_program "$code/skills/laravel-best-practices/SKILL.md" "$T/vendor/.claude/skills/testing-best-practices/SKILL.md")
case "${out#*ACCEPT}" in *'NOT accepted'*testing-best-practices*rc=2*) ok ;; *) bad "a project's own skill of the same name is no pin" "$out" ;; esac
for o in laravel:laravel-best-practices testing:testing-best-practices; do d="$CLAUDE_CONFIG_DIR/plugins/cache/cc-plugins-marketplace/${o%%:*}/1.0.0/skills/${o#*:}"; mkdir -p "$d"; printf x > "$d/SKILL.md"; done
c="$CLAUDE_CONFIG_DIR/plugins/cache/cc-plugins-marketplace"
out=$(old_program "$c/laravel/1.0.0/skills/laravel-best-practices/SKILL.md" "$c/testing/1.0.0/skills/testing-best-practices/SKILL.md")
case "${out#*ACCEPT}" in *rc=0*'skills pinned: api-design laravel-best-practices testing-best-practices'*) ok ;; *) bad "old pins still count" "$out" ;; esac
rm -rf "$c/laravel" "$c/testing"

# A data-model milestone owes a SQL rule: the MariaDB guide pays it, a prompt with no pin does not.
O="$T/over"; mkdir -p "$O"; git init -q "$O"; prog="$work/parts/overseer/scripts/program.sh"
groups() { (dir="$O/none"; root="$O"; eval "$(sed -n '/^KINDS_FILE=/p; /^kind_required()/,/^}/p; /^pins_in()/,/^}/p; /^plugin_installed()/,/^}/p; /^pinned_groups_status()/,/^}/p' "$prog" | sed "s#\$(dirname \"\$0\")#$(dirname "$prog")#")"; pinned_groups_status "$@"); }
printf 'Read %s\n' "$code/skills/sql-best-practices/references/mariadb-best-practices/guide.md" > "$O/pin.md"; printf 'Read nothing\n' > "$O/nopin.md"
a=$(groups data-model "$O/pin.md" | grep sql-best); b=$(groups data-model "$O/nopin.md" | grep sql-best)
case "$a|$b" in "ok "*"|missing "*) ok ;; *) bad "a pinned guide satisfies its group" "$a | $b" ;; esac

mkdir -p .cc-artifacts/overseer; printf '{}\n' > .cc-artifacts/overseer/program.json
out=$(run "$work" PreToolUse overseer/hooks/model-gate.sh "$(pay PreToolUse '{"tool_name":"Agent","tool_input":{"prompt":"MODEL: opus\nx","subagent_type":"ccm-code:code-reviewer"}}')")
case "$out" in *'could not be read'*) bad "model-gate reads a ccm-code agent" "$out" ;; *) ok ;; esac

out=$(bash "$guard/parts/candor/scripts/level.sh" --sources 2>&1 </dev/null)
case "$out" in *'ccm-guard@cc-plugins-marketplace'* | *'none saved'*) ok ;; *) bad "level.sh knows its plugin id" "$out" ;; esac

for s in "$design/skills/design/assets/board-shell.html" "$design/skills/slides/assets/deck-shell.html" "$work/skills/visual-decisions/assets/serve.py"; do [ -f "$s" ] && ok || bad "page template" "$s is missing"; done
printf '# Demo\n\n## One\n\n- a\n' > "$P/outline.md"
out=$(cd "$P" && python3 "$design/parts/design-kit/scripts/deck-build.py" outline.md 2>&1) && ok || bad "a deck builds" "$out"
mkdir -p "$P/mock"; printf '<p>x</p>\n' > "$P/mock/current.html"
out=$(cd "$P" && bash "$work/parts/taskmaster/scripts/preview.sh" --docroot "$P/mock" --port 0 2>&1 </dev/null); case "$out" in *'serve.py not found'*) bad "the mockup server is found" "$out" ;; *) ok ;; esac
(cd "$P" && bash "$work/parts/taskmaster/scripts/preview.sh" --docroot "$P/mock" --stop >/dev/null 2>&1 </dev/null)

cd "$R" || exit 2
}

[ "$arm" = move ] || (install_arm; printf '%s %s\n' "$pass" "$fail" > "$T/install") || :
[ "$arm" = install ] || move_arm
if [ "$arm" != move ]; then
  read -r p f < "$T/install" 2>/dev/null || { p=0; f=1; echo "FAIL install: the arm ended early"; }
  pass=$((pass + p)); fail=$((fail + f))
fi
printf '\n%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
