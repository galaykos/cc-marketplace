#!/usr/bin/env bash
# Author-time tests for all-plugins.sh — the install-every-leaf mechanism behind
# /all-plugins:install and :uninstall. Picked up by the CI step globbing
# plugins/*/scripts/__tests__/*.test.sh.
#
# WHAT IS ASSERTED. The script's whole contract is the sequence of `claude plugin`
# calls it makes and its exit code, so every case reads both: a shim `claude` on
# PATH answers the two read commands from fixtures and appends every mutating call
# to a log. Asserted: every plugin in marketplace.json is touched, in sorted order, at
# the requested scope; installed/disabled/absent each take their own branch;
# projectPath must match this project (an entry for another project is NOT
# installed here); one failing plugin never stops the walk and still exits 1;
# `uninstall` keeps all-plugins unless --self, and with --self removes it LAST;
# --dry-run and list mutate nothing; every usage and prerequisite error exits 2
# with the fix on stderr; `main "$@"` is the script's last line, which is what
# makes self-uninstall safe; and the listing-budget step: install leaves the key
# alone unless --budget, and with it raises
# skillListingBudgetFraction in the SCOPE's settings file to the 0.01 step that
# covers the leaves' entry cost (pc_listing_entry_cost's rule) plus room for skills
# from elsewhere, or the host's cached server minimum when that is larger, never lowers a
# higher value, keeps every other key, and uninstall removes only the value install
# sets — a foreign value, invalid JSON and --no-budget all leave the file alone.
#
# hooks/notice.sh (section 12) is driven with host-shaped UserPromptSubmit payloads; there the real CLI
# runs when one is on PATH, against fake settings, and the shim serves the same list when none is.
#
# WHAT IS NOT COVERED. all-plugins.sh never meets the real CLI here: whether `claude plugin
# install` accepts these flags on the installed version, what `--json` actually
# returns, and whether a project-scope install lands in .claude/settings.json are
# the host's behaviour, and this harness proves only that the script drives it as
# the contract says. A real-CLI drift shows up as a FAIL line at runtime, not here.
set -u

ROOT="$(cd "$(dirname "$0")/../../../.." && pwd)"
SCRIPT="$ROOT/plugins/all-plugins/scripts/all-plugins.sh"
MK_NAME="cc-plugins-marketplace"

command -v jq >/dev/null 2>&1 || { echo "SKIP: jq not available"; exit 0; }
# A CLAUDE_CONFIG_DIR from the caller's shell would point the user-scope cases at a real config dir.
unset CLAUDE_CONFIG_DIR
[ -x "$SCRIPT" ] || { echo "FAIL: script not executable at $SCRIPT"; exit 1; }

pass=0; fail=0
ok()  { pass=$((pass+1)); printf 'PASS  %s\n' "$1"; }
bad() { fail=$((fail+1)); printf 'FAIL  %s\n      %s\n' "$1" "$2"; }

WS="$(mktemp -d)"; trap 'rm -rf "$WS"' EXIT
BIN="$WS/bin"; MK="$WS/mk"; PROJ="$WS/proj"
mkdir -p "$BIN" "$MK/.claude-plugin" "$PROJ/sub"
git -C "$PROJ" init -q 2>/dev/null || true
PROJ_PHYS="$(cd "$PROJ" && pwd -P)"
# The budget step reads the host's cached server minimum from ~/.claude.json; the caller's real one would move every expected fraction.
export HOME="$WS/home"; mkdir -p "$HOME"

# ---- the fixture marketplace: three plugins, deliberately unsorted ----------------------
# It carried a fourth, a bundle with a `dependencies` array, until 2026-09-26: the script
# skipped any such plugin, and that filter went when the suites were retired and the
# repo's validate.sh started failing the key. Every plugin listed is now in scope.
for p in beta all-plugins alpha; do
  mkdir -p "$MK/plugins/$p/.claude-plugin"
  printf '{"name":"%s","version":"1.0.0"}\n' "$p" > "$MK/plugins/$p/.claude-plugin/plugin.json"
done
jq -n '{name:"cc-plugins-marketplace",plugins:[
  {name:"beta",source:"./plugins/beta"},
  {name:"all-plugins",source:"./plugins/all-plugins"},
  {name:"alpha",source:"./plugins/alpha"},
  {name:"ccm-work",source:{source:"git-subdir",url:"https://github.com/x/y.git",path:"ccm-work",ref:"ccm"}}]}' > "$MK/.claude-plugin/marketplace.json"  # never installed: every calls_are below would show it

# Six 1,500-char descriptions on alpha: (8+4+1500)x6 = 9,072 chars, x1.05 + 18,000 kept for skills from
# elsewhere = 27,526 / 600,000 = 0.0459, so the budget step must land on 0.05 — above the 0.01 default
# and below a 0.5 someone set.
mkdir -p "$MK/plugins/alpha/commands"
BIG=$(printf 'x%.0s' $(seq 1 1500))
for c in c1 c2 c3 c4 c5 c6; do printf -- '---\ndescription: %s\n---\nbody\n' "$BIG" > "$MK/plugins/alpha/commands/$c.md"; done
SETTINGS="$PROJ_PHYS/.claude/settings.local.json"   # the script prints git's physical toplevel
fraction() { jq -r '.skillListingBudgetFraction // "absent"' "$1" 2>/dev/null || printf 'unreadable'; }

MARKETS="$WS/marketplaces.json"; MARKETS_NONE="$WS/marketplaces-none.json"
jq -n --arg loc "$MK" '[{name:"other",source:"github",repo:"x/y",installLocation:"/nowhere"},
                        {name:"cc-plugins-marketplace",source:"github",repo:"galaykos/cc-marketplace",installLocation:$loc}]' > "$MARKETS"
jq -n '[{name:"other",source:"github",repo:"x/y",installLocation:"/nowhere"}]' > "$MARKETS_NONE"

# ---- the shim: canned JSON for the two reads, a log line for everything else ----------
cat > "$BIN/claude" <<'SH'
#!/usr/bin/env bash
case "$*" in
  "plugin marketplace list --json") cat "$SHIM_MARKETPLACES" ;;
  "plugin list --json") cat "$SHIM_INSTALLED" ;;
  *)
    printf '%s\n' "$*" >> "$SHIM_LOG"
    name="${3%%@*}"
    if [ "${SHIM_FAIL:-}" = "$name" ]; then printf 'Error: %s refused by shim\n' "$name" >&2; exit 1; fi
    printf 'Installed %s\n' "$name" ;;
esac
SH
chmod +x "$BIN/claude"

INSTALLED="$WS/installed.json"; LOG="$WS/calls.log"
export SHIM_MARKETPLACES="$MARKETS" SHIM_INSTALLED="$INSTALLED" SHIM_LOG="$LOG"

entry() { # entry <name> <scope> <enabled> [projectPath]
  jq -cn --arg id "$1@$MK_NAME" --arg s "$2" --argjson e "$3" --arg p "${4:-}" \
    '{id:$id,version:"1.0.0",scope:$s,enabled:$e,installPath:"/cache/x"} + (if $p != "" then {projectPath:$p} else {} end)'
}
installed() { printf '%s\n' "$@" | jq -s '.' > "$INSTALLED"; }   # installed [entry...]

OUT=""; ERR=""; RC=0; CALLS=""
run() { # run [cwd=PROJ] -- args...   (SHIM_FAIL is read from the environment)
  local cwd="$PROJ"
  if [ "${1:-}" != "--" ]; then cwd="$1"; shift; fi
  shift
  : > "$LOG"
  OUT=$(cd "$cwd" && PATH="$BIN:$PATH" bash "$SCRIPT" "$@" 2>"$WS/err"); RC=$?
  ERR=$(cat "$WS/err"); CALLS=$(cat "$LOG")
}
has()     { case "$1" in *"$2"*) return 0 ;; *) return 1 ;; esac; }
rc_is()   { if [ "$RC" -eq "$2" ]; then ok "$1"; else bad "$1" "rc=$RC want $2; stderr: ${ERR:-<none>}"; fi; }
out_has() { if has "$OUT" "$2"; then ok "$1"; else bad "$1" "stdout missing '$2' — got: $OUT"; fi; }
out_not() { if has "$OUT" "$2"; then bad "$1" "stdout should not contain '$2' — got: $OUT"; else ok "$1"; fi; }
err_has() { if has "$ERR" "$2"; then ok "$1"; else bad "$1" "stderr missing '$2' — got: ${ERR:-<none>}"; fi; }
calls_are() { # calls_are <label> <expected log, newline-separated>
  if [ "$CALLS" = "$2" ]; then ok "$1"; else bad "$1" "calls were:"$'\n'"${CALLS:-<none>}"$'\n'"      want:"$'\n'"$2"; fi
}

# ---- 1. fresh install: leaves only, sorted, at -s local ---------------------------------
installed
run -- install
rc_is "fresh install exits 0" 0
calls_are "installs every listed plugin in sorted order" \
"plugin install all-plugins@$MK_NAME -s local
plugin install alpha@$MK_NAME -s local
plugin install beta@$MK_NAME -s local"
out_has "summary counts a fresh install" "installed 3, enabled 0, skipped 0, failed 0 of 3 leaves at scope local"
out_has "reload hint after an install" "Run /reload-plugins — nothing installed this run is active until you do."

# ---- 2. mixed state: skip the installed, enable the disabled, install the absent --------
installed "$(entry alpha local true "$PROJ")" "$(entry beta local false "$PROJ")"
run -- install
rc_is "mixed install exits 0" 0
calls_are "enable for disabled, install for absent, nothing for installed" \
"plugin install all-plugins@$MK_NAME -s local
plugin enable beta@$MK_NAME -s local"
out_has "installed row says skip" "skip (installed)"
out_has "enabled row says enabled" "enabled"
out_has "mixed summary" "installed 1, enabled 1, skipped 1, failed 0 of 3 leaves at scope local"

# ---- 3. idempotent: the second run is all skips and says nothing about reloading --------
installed "$(entry alpha local true "$PROJ")" "$(entry beta local true "$PROJ")" "$(entry all-plugins local true "$PROJ")"
run -- install
rc_is "all-installed run exits 0" 0
calls_are "all-installed run makes no calls" ""
out_has "all-installed summary" "installed 0, enabled 0, skipped 3, failed 0 of 3 leaves at scope local"
out_not "no reload hint when nothing changed" "/reload-plugins"

# ---- 4. scope propagates; user scope ignores projectPath ---------------------------------
installed
run -- install --scope project
calls_are "--scope project reaches -s project" \
"plugin install all-plugins@$MK_NAME -s project
plugin install alpha@$MK_NAME -s project
plugin install beta@$MK_NAME -s project"
installed "$(entry alpha user true)" "$(entry beta user false)"
run -- install --scope user
calls_are "--scope user: no projectPath needed, -s user on every call" \
"plugin install all-plugins@$MK_NAME -s user
plugin enable beta@$MK_NAME -s user"
run -- install --scope=user
calls_are "--scope=user form is accepted" \
"plugin install all-plugins@$MK_NAME -s user
plugin enable beta@$MK_NAME -s user"

# ---- 5. projectPath: another project's entry is not this project's -----------------------
installed "$(entry alpha local true "/somewhere/else")" "$(entry beta local true "$PROJ")"
run -- install
calls_are "an entry for a different projectPath does not count as installed" \
"plugin install all-plugins@$MK_NAME -s local
plugin install alpha@$MK_NAME -s local"
# The CLI records the project root; the user may run this from a subdirectory.
installed "$(entry alpha local true "$PROJ_PHYS")" "$(entry beta local true "$PROJ_PHYS")" "$(entry all-plugins local true "$PROJ_PHYS")"
run "$PROJ/sub" -- install
calls_are "projectPath equal to the git toplevel counts from a subdirectory" ""
# An entry at another scope is not this scope's, even in this project.
installed "$(entry alpha project true "$PROJ")"
run -- install
if has "$CALLS" "plugin install alpha@"; then ok "a project-scope entry does not satisfy a local-scope install"
else bad "a project-scope entry does not satisfy a local-scope install" "calls: $CALLS"; fi

# ---- 6. one failure: the walk continues, the line names it, exit 1 -----------------------
installed
SHIM_FAIL=beta run -- install
rc_is "a failing plugin exits 1" 1
calls_are "the other leaves are still attempted after a failure" \
"plugin install all-plugins@$MK_NAME -s local
plugin install alpha@$MK_NAME -s local
plugin install beta@$MK_NAME -s local"
out_has "FAIL row names the plugin and the stderr line" "FAIL (Error: beta refused by shim)"
out_has "summary counts the failure" "installed 2, enabled 0, skipped 0, failed 1 of 3 leaves at scope local"
err_has "failures are repeated on stderr at the end" "beta: Error: beta refused by shim"

# ---- 7. uninstall: all-plugins kept unless --self, and last with it ----------------------
installed "$(entry alpha local true "$PROJ")" "$(entry beta local false "$PROJ")" "$(entry all-plugins local true "$PROJ")"
run -- uninstall
rc_is "uninstall exits 0" 0
calls_are "uninstall without --self never touches all-plugins" \
"plugin uninstall alpha@$MK_NAME -s local
plugin uninstall beta@$MK_NAME -s local"
out_has "uninstall summary excludes all-plugins from the count" "uninstalled 2, skipped 0, failed 0 of 2 leaves at scope local"
out_has "keep line names the exact removal command" "all-plugins itself kept; remove it with: claude plugin uninstall all-plugins@$MK_NAME -s local"
run -- uninstall --self
rc_is "uninstall --self exits 0" 0
calls_are "--self uninstalls all-plugins LAST" \
"plugin uninstall alpha@$MK_NAME -s local
plugin uninstall beta@$MK_NAME -s local
plugin uninstall all-plugins@$MK_NAME -s local"
out_not "no keep line under --self" "itself kept"
installed
run -- uninstall
rc_is "uninstall with nothing installed exits 0" 0
calls_are "nothing installed: no calls" ""
out_has "not-installed rows say so" "skip (not installed)"
out_not "no keep line when all-plugins is not installed" "itself kept"
installed "$(entry alpha local true "$PROJ")" "$(entry beta local true "$PROJ")"
SHIM_FAIL=alpha run -- uninstall
rc_is "a failing uninstall exits 1" 1
calls_are "the walk continues past a failed uninstall" \
"plugin uninstall alpha@$MK_NAME -s local
plugin uninstall beta@$MK_NAME -s local"
out_has "uninstall summary counts the failure" "uninstalled 1, skipped 0, failed 1 of 2 leaves at scope local"

# ---- 8. --dry-run and list mutate nothing ------------------------------------------------
installed "$(entry beta local false "$PROJ")"
run -- install --dry-run
rc_is "dry-run install exits 0" 0
calls_are "dry-run install makes no calls" ""
out_has "dry-run prints the install it would run" "DRY  claude plugin install alpha@$MK_NAME -s local"
out_has "dry-run prints the enable it would run" "DRY  claude plugin enable beta@$MK_NAME -s local"
out_not "dry-run does not claim a reload is needed" "/reload-plugins"
installed "$(entry alpha local true "$PROJ")" "$(entry all-plugins local true "$PROJ")"
run -- uninstall --dry-run --self
calls_are "dry-run uninstall --self makes no calls" ""
out_has "dry-run prints the self-uninstall it would run" "DRY  claude plugin uninstall all-plugins@$MK_NAME -s local"
installed "$(entry alpha local true "$PROJ")" "$(entry beta local false "$PROJ")"
run -- list
rc_is "list exits 0" 0
calls_are "list makes no calls" ""
out_has "list: installed" "alpha        installed  (local)"
out_has "list: disabled"  "beta         disabled   (local)"
out_has "list: absent"    "all-plugins  absent     (local)"
out_has "list summary" "installed 1, disabled 1, absent 1 of 3 leaves at scope local"

# ---- 9. usage and prerequisites: exit 2, fix on stderr -----------------------------------
run -- install --scope global
rc_is "bad scope exits 2" 2
err_has "bad scope names the valid ones" "local, project or user"
run -- frobnicate
rc_is "unknown subcommand exits 2" 2
run --
rc_is "no subcommand exits 2" 2
err_has "no subcommand prints usage" "usage: all-plugins.sh"
run -- install --bogus
rc_is "unknown flag exits 2" 2
SHIM_MARKETPLACES="$MARKETS_NONE" run -- install
rc_is "unregistered marketplace exits 2" 2
err_has "unregistered marketplace names the add command" "claude plugin marketplace add galaykos/cc-marketplace"
calls_are "unregistered marketplace makes no calls" ""
run -- list --marketplace other
rc_is "--marketplace selects by name (other is registered, its clone dir is missing)" 2
err_has "a registered marketplace with no clone names the update command" "claude plugin marketplace update other"
# Another marketplace's git-sourced plugins still count; only the ccm-* rebuilds are left out.
MK2="$WS/mk2"; mkdir -p "$MK2/.claude-plugin"
jq -n '{name:"team",plugins:[{name:"tool",source:{source:"github",repo:"x/tool"}}]}' > "$MK2/.claude-plugin/marketplace.json"
jq -n --arg loc "$MK2" '[{name:"team",source:"github",repo:"x/y",installLocation:$loc}]' > "$WS/marketplaces-team.json"
SHIM_MARKETPLACES="$WS/marketplaces-team.json" run -- install --marketplace team
calls_are "a git-sourced plugin of another marketplace installs" "plugin install tool@team -s local"
run -- list --marketplace nope
rc_is "an unregistered non-default marketplace exits 2" 2
err_has "a non-default marketplace gets the generic add shape" "claude plugin marketplace add <owner/repo of nope>"
# A sandbox PATH: bash and the shim only, so `command -v` sees exactly what we put there.
SAND="$WS/sand"; mkdir -p "$SAND"; ln -s "$(command -v bash)" "$SAND/bash"
OUT=$(cd "$PROJ" && PATH="$SAND" bash "$SCRIPT" install 2>"$WS/err"); RC=$?; ERR=$(cat "$WS/err")
rc_is "no claude on PATH exits 2" 2
err_has "no claude names the fix" "'claude' is not on PATH"
ln -s "$BIN/claude" "$SAND/claude"
OUT=$(cd "$PROJ" && PATH="$SAND" bash "$SCRIPT" install 2>"$WS/err"); RC=$?; ERR=$(cat "$WS/err")
rc_is "no jq on PATH exits 2" 2
err_has "no jq names the fix" "'jq' is not on PATH"
# Unreadable manifest: root reads anything, so skip rather than assert a falsehood.
chmod 000 "$MK/.claude-plugin/marketplace.json"
if [ -r "$MK/.claude-plugin/marketplace.json" ]; then
  printf 'SKIP  unreadable marketplace.json (running as root)\n'
else
  run -- list
  rc_is "unreadable marketplace.json exits 2" 2
  err_has "unreadable marketplace.json names the update command" "claude plugin marketplace update $MK_NAME"
fi
chmod 644 "$MK/.claude-plugin/marketplace.json"

# ---- 11. the listing-budget step ---------------------------------------------------------
rm -rf "$PROJ/.claude"
installed
run -- install
if [ ! -e "$SETTINGS" ]; then ok "install without --budget writes no settings"; else bad "install without --budget writes no settings" "$(cat "$SETTINGS")"; fi
out_not "install without --budget says nothing about the budget" "skillListingBudgetFraction"

run -- install --budget
if [ "$(fraction "$SETTINGS")" = "0.05" ]; then ok "install writes the covering fraction to the local settings file"
else bad "install writes the covering fraction to the local settings file" "got $(fraction "$SETTINGS")"; fi
out_has "install reports the raise with the listing size" "skillListingBudgetFraction 0.01 -> 0.05 in $SETTINGS: the listing is 9072 chars"

jq -n '{enabledPlugins:{"keep@x":true},skillListingBudgetFraction:0.5}' > "$SETTINGS"
run -- install --budget
out_has "a higher value already covers and is not lowered" "skillListingBudgetFraction 0.5 in $SETTINGS already covers the 9072-char listing"
if [ "$(fraction "$SETTINGS")" = "0.5" ]; then ok "higher value untouched"; else bad "higher value untouched" "got $(fraction "$SETTINGS")"; fi

jq -n '{enabledPlugins:{"keep@x":true},skillListingBudgetFraction:0.015}' > "$SETTINGS"
run -- install --budget
if [ "$(fraction "$SETTINGS")" = "0.05" ]; then ok "a lower value is raised"; else bad "a lower value is raised" "got $(fraction "$SETTINGS")"; fi
if jq -e '.enabledPlugins["keep@x"] == true' "$SETTINGS" >/dev/null; then ok "other settings keys survive the raise"
else bad "other settings keys survive the raise" "$(cat "$SETTINGS")"; fi

installed "$(entry alpha local true "$PROJ")" "$(entry beta local true "$PROJ")" "$(entry all-plugins local true "$PROJ")"
jq -n '{}' > "$SETTINGS"
run -- install --budget
out_has "an all-skips run still covers the listing" "skillListingBudgetFraction 0.01 -> 0.05"

rm -rf "$PROJ/.claude"; installed
run -- install --no-budget
if [ ! -e "$SETTINGS" ]; then ok "--no-budget writes nothing"; else bad "--no-budget writes nothing" "$(cat "$SETTINGS")"; fi
out_not "--no-budget says nothing about the budget" "skillListingBudgetFraction"

run -- install --budget --dry-run
if [ ! -e "$SETTINGS" ]; then ok "--dry-run writes no settings"; else bad "--dry-run writes no settings" "$(cat "$SETTINGS")"; fi
out_has "--dry-run prints the raise it would make" "DRY  set skillListingBudgetFraction 0.01 -> 0.05 in $SETTINGS"

mkdir -p "$WS/home"
HOME="$WS/home" run -- install --budget --scope user
if [ "$(fraction "$WS/home/.claude/settings.json")" = "0.05" ]; then ok "--scope user writes ~/.claude/settings.json"
else bad "--scope user writes ~/.claude/settings.json" "got $(fraction "$WS/home/.claude/settings.json")"; fi
if [ ! -e "$SETTINGS" ]; then ok "--scope user leaves the project file alone"; else bad "--scope user leaves the project file alone" "$(cat "$SETTINGS")"; fi
# 0.7.10: the CLI keeps user settings under CLAUDE_CONFIG_DIR when it is set, as hooks/hint.sh reads them.
rm -rf "$WS/home/.claude"; mkdir -p "$WS/cfgdir"
CLAUDE_CONFIG_DIR="$WS/cfgdir" HOME="$WS/home" run -- install --budget --scope user
if [ "$(fraction "$WS/cfgdir/settings.json")" = "0.05" ]; then ok "--scope user writes \$CLAUDE_CONFIG_DIR/settings.json when it is set"
else bad "--scope user writes \$CLAUDE_CONFIG_DIR/settings.json when it is set" "got $(fraction "$WS/cfgdir/settings.json")"; fi
if [ ! -e "$WS/home/.claude/settings.json" ]; then ok "--scope user under CLAUDE_CONFIG_DIR leaves ~/.claude alone"
else bad "--scope user under CLAUDE_CONFIG_DIR leaves ~/.claude alone" "$(cat "$WS/home/.claude/settings.json")"; fi
installed "$(entry alpha user true)" "$(entry beta user true)" "$(entry all-plugins user true)"
CLAUDE_CONFIG_DIR="$WS/cfgdir" HOME="$WS/home" run -- uninstall --scope user
if [ "$(fraction "$WS/cfgdir/settings.json")" = "absent" ]; then ok "uninstall --scope user reverts the CLAUDE_CONFIG_DIR file"
else bad "uninstall --scope user reverts the CLAUDE_CONFIG_DIR file" "got $(fraction "$WS/cfgdir/settings.json")"; fi
installed

run "$PROJ/sub" -- install --budget --scope project
if [ "$(fraction "$PROJ/.claude/settings.json")" = "0.05" ]; then ok "--scope project from a subdir writes the toplevel .claude/settings.json"
else bad "--scope project from a subdir writes the toplevel .claude/settings.json" "got $(fraction "$PROJ/.claude/settings.json")"; fi
rm -f "$PROJ/.claude/settings.json"

mkdir -p "$PROJ/.claude"; printf '{ not json' > "$SETTINGS"
run -- install --budget
rc_is "invalid settings JSON does not change the exit code" 0
err_has "invalid settings JSON is named on stderr with the value to set" "$SETTINGS is not valid JSON — skillListingBudgetFraction left untouched; set it to 0.05 by hand"
if [ "$(cat "$SETTINGS")" = '{ not json' ]; then ok "invalid settings JSON is not clobbered"; else bad "invalid settings JSON is not clobbered" "$(cat "$SETTINGS")"; fi

# The host's server-set minimum, read from its cached flags: a written fraction switches it off, so it never buys less.
frac_is() { awk -v a="$1" -v b="$2" 'BEGIN { exit !(a + 0 == b + 0) }'; }
rm -rf "$PROJ/.claude"; installed
jq -n '{cachedGrowthBookFeatures:{tengu_typed_pebble:60000}}' > "$HOME/.claude.json"
run -- install --budget
if frac_is "$(fraction "$SETTINGS")" 0.10; then ok "a cached 60,000-char server minimum lifts the fraction to 0.10"
else bad "a cached 60,000-char server minimum lifts the fraction to 0.10" "got $(fraction "$SETTINGS")"; fi
out_has "the report names the server minimum as the default it replaces" "against a 60000-char default budget at 200k"
installed "$(entry alpha local true "$PROJ")" "$(entry beta local true "$PROJ")" "$(entry all-plugins local true "$PROJ")"
run -- uninstall
if [ "$(fraction "$SETTINGS")" = "absent" ]; then ok "uninstall removes the floor-lifted value it set"
else bad "uninstall removes the floor-lifted value it set" "got $(fraction "$SETTINGS")"; fi

rm -rf "$PROJ/.claude"; installed
jq -n '{cachedFeatureFlags:{tengu_typed_pebble:250000}}' > "$HOME/.claude.json"
run -- install --budget
if frac_is "$(fraction "$SETTINGS")" 0.17; then ok "a server minimum past the host's 100,000-char cap counts as 100,000"
else bad "a server minimum past the host's 100,000-char cap counts as 100,000" "got $(fraction "$SETTINGS")"; fi

rm -rf "$PROJ/.claude"; installed
jq -n '{cachedGrowthBookFeatures:{tengu_typed_pebble:"60000"}}' > "$HOME/.claude.json"
run -- install --budget
if frac_is "$(fraction "$SETTINGS")" 0.05; then ok "a non-integer cached minimum is ignored, as the host ignores it"
else bad "a non-integer cached minimum is ignored, as the host ignores it" "got $(fraction "$SETTINGS")"; fi
rm -f "$HOME/.claude.json"; mkdir -p "$PROJ/.claude"

# uninstall: remove the value install sets, keep anything else
installed "$(entry alpha local true "$PROJ")" "$(entry beta local true "$PROJ")" "$(entry all-plugins local true "$PROJ")"
jq -n '{enabledPlugins:{"keep@x":true},skillListingBudgetFraction:0.05}' > "$SETTINGS"
run -- uninstall
out_has "uninstall removes the fraction it set" "skillListingBudgetFraction 0.05 removed from $SETTINGS"
if [ "$(fraction "$SETTINGS")" = "absent" ] && jq -e '.enabledPlugins["keep@x"] == true' "$SETTINGS" >/dev/null; then ok "key gone, other keys kept"
else bad "key gone, other keys kept" "$(cat "$SETTINGS")"; fi

jq -n '{skillListingBudgetFraction:0.5}' > "$SETTINGS"
run -- uninstall
out_has "uninstall leaves a foreign value alone and says so" "skillListingBudgetFraction 0.5 in $SETTINGS left alone — not the value this script sets (0.05)"
if [ "$(fraction "$SETTINGS")" = "0.5" ]; then ok "foreign value untouched"; else bad "foreign value untouched" "got $(fraction "$SETTINGS")"; fi

jq -n '{skillListingBudgetFraction:0.05}' > "$SETTINGS"
run -- uninstall --dry-run
out_has "uninstall --dry-run prints the removal" "DRY  remove skillListingBudgetFraction 0.05 from $SETTINGS"
if [ "$(fraction "$SETTINGS")" = "0.05" ]; then ok "uninstall --dry-run removes nothing"; else bad "uninstall --dry-run removes nothing" "got $(fraction "$SETTINGS")"; fi

run -- uninstall --no-budget
if [ "$(fraction "$SETTINGS")" = "0.05" ]; then ok "uninstall --no-budget removes nothing"; else bad "uninstall --no-budget removes nothing" "got $(fraction "$SETTINGS")"; fi

jq -n '{enabledPlugins:{}}' > "$SETTINGS"
run -- uninstall
out_not "uninstall with no key says nothing about the budget" "skillListingBudgetFraction"
rm -rf "$PROJ/.claude"

# ---- 10. the structural property that makes --self safe ---------------------------------
if [ "$(tail -n 1 "$SCRIPT")" = 'main "$@"' ]; then ok 'main "$@" is the last line of the script'
else bad 'main "$@" is the last line of the script' "got: $(tail -n 1 "$SCRIPT")"; fi
if ! grep -qE '(^|[^-])-y( |$)|--yes' "$SCRIPT"; then ok "the script never passes -y"
else bad "the script never passes -y" "$(grep -nE '(^|[^-])-y( |$)|--yes' "$SCRIPT")"; fi

# ---- 11. hooks/hint.sh: a startup line only while all-plugins is the marketplace's sole enabled plugin --------
HINT="$ROOT/plugins/all-plugins/hooks/hint.sh"
HH="$WS/hint-home"; HP="$WS/hint-proj"; mkdir -p "$HH/.claude" "$HP/.claude"
hint() { # hint <source> [env...] -> stdout of the hook
  local src="$1"; shift
  printf '{"hook_event_name":"SessionStart","source":"%s","cwd":"%s"}' "$src" "$HP" \
    | env -u CLAUDE_CONFIG_DIR HOME="$HH" CLAUDE_PROJECT_DIR="$HP" "$@" bash "$HINT" 2>/dev/null
}
hint_case() { # desc speaks|silent out
  if [ "$2" = speaks ]; then
    if printf '%s' "$3" | jq -e '.systemMessage | test("only cc-plugins-marketplace plugin enabled") and test("/all-plugins:install")' >/dev/null 2>&1
    then ok "hint: $1"; else bad "hint: $1" "wanted the systemMessage line, got: [$3]"; fi
  elif [ -z "$3" ]; then ok "hint: $1"; else bad "hint: $1" "wanted silence, got: $3"; fi
}
jq -n '{enabledPlugins:{"all-plugins@cc-plugins-marketplace":true,"tool@other-marketplace":true}}' > "$HH/.claude/settings.json"
hint_case "all-plugins alone (another marketplace's plugin does not count)" speaks "$(hint startup)"
hint_case "a resume or compaction stays silent" silent "$(hint resume)"
hint_case "CC_ALL_PLUGINS_HINT=off" silent "$(hint startup CC_ALL_PLUGINS_HINT=off)"
for w in OFF false False 0 no NO ' off '; do hint_case "CC_ALL_PLUGINS_HINT='$w'" silent "$(hint startup "CC_ALL_PLUGINS_HINT=$w")"; done
for w in on 1 nope; do hint_case "CC_ALL_PLUGINS_HINT=$w" speaks "$(hint startup "CC_ALL_PLUGINS_HINT=$w")"; done
jq -n '{enabledPlugins:{"alpha@cc-plugins-marketplace":true}}' > "$HP/.claude/settings.local.json"
hint_case "a leaf enabled at local scope silences it" silent "$(hint startup)"
jq -n '{enabledPlugins:{"alpha@cc-plugins-marketplace":false}}' > "$HP/.claude/settings.local.json"
hint_case "a leaf disabled at local scope does not count" speaks "$(hint startup)"
rm -f "$HP/.claude/settings.local.json"
jq -n '{enabledPlugins:{"beta@cc-plugins-marketplace":true}}' > "$HP/.claude/settings.json"
hint_case "a leaf enabled at project scope silences it" silent "$(hint startup)"
jq -n '{enabledPlugins:{"all-plugins@cc-plugins-marketplace":false}}' > "$HP/.claude/settings.json"
hint_case "all-plugins disabled at project scope: silent" silent "$(hint startup)"
rm -f "$HP/.claude/settings.json" "$HH/.claude/settings.json"
hint_case "no settings at all: silent" silent "$(hint startup)"
printf 'not json\n' > "$HH/.claude/settings.json"
hint_case "unreadable settings: silent" silent "$(hint startup)"

# ---- 12. hooks/notice.sh: the first product-build prompt names the planning and design plugins that are off --------
# The host's verdict comes from `claude plugin list --json` run in the project. With a real claude on PATH the fixtures
# below are fed to it (fake CLAUDE_CONFIG_DIR and project settings) and its rows must equal the list written next to
# them; without one, as in CI, the shim serves that list, so the list is what a local run checks against the host.
NOTICE="$ROOT/plugins/all-plugins/hooks/notice.sh"
NC="$WS/notice-cfg"; NP="$WS/notice-proj"; NT="$WS/notice-tmp"; NL="$WS/notice-list.json"
mkdir -p "$NC/plugins" "$NP/.claude" "$NT"
REAL_CLAUDE=$(command -v claude 2>/dev/null || true)
FIVE='["taskmaster","craft-layer","design-kit","code-architecture","approaches"]'
jq -n --argjson five "$FIVE" '{version:2, plugins:([["all-plugins","ccm-design","ccm-work","stack-scan","plugin-updater"] + $five | .[]
  | {key:(. + "@cc-plugins-marketplace"), value:[{scope:"user",installPath:"/cache/x",version:"1.0.0"}]}] | from_entries)}' \
  > "$NC/plugins/installed_plugins.json"
notice_settings() { # notice_settings <user-enabled json array> <project-enabled json array>: both settings files and the list the CLI owes
  jq -n --argjson u "$1" '{enabledPlugins:([$u[] | {key:(. + "@cc-plugins-marketplace"), value:true}] | from_entries)}' > "$NC/settings.json"
  jq -n --argjson p "$2" '{enabledPlugins:([$p[] | {key:(. + "@cc-plugins-marketplace"), value:true}] | from_entries)}' > "$NP/.claude/settings.json"
  jq -n --argjson u "$1" --argjson p "$2" --argjson five "$FIVE" '($u + $p) as $on | [["all-plugins","ccm-design","ccm-work","stack-scan","plugin-updater"] + $five | sort[]
    | {id:(. + "@cc-plugins-marketplace"), enabled:(. as $n | $on | index($n) != null)}]' > "$NL"
  [ -n "$REAL_CLAUDE" ] || return 0
  local got
  got=$(cd "$NP" && env -u CLAUDE_PROJECT_DIR CLAUDE_CONFIG_DIR="$NC" DISABLE_AUTOUPDATER=1 CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1 \
        claude plugin list --json 2>/dev/null </dev/null | jq -c '[.[] | select(.id | endswith("@cc-plugins-marketplace")) | {id, enabled}] | sort_by(.id)')
  if [ "$got" = "$(jq -c . "$NL")" ]; then ok "notice: the real CLI's rows match the fixture list ($1 + $2)"
  else bad "notice: the real CLI's rows match the fixture list ($1 + $2)" "got: $got"; fi
}
notice() { # notice <session> <prompt> [env...] -> stdout of the hook, payload shaped as the host sends it
  local sid="$1" p="$2"; shift 2
  jq -nc --arg s "$sid" --arg p "$p" --arg cwd "$NP" '{session_id:$s, transcript_path:("/home/u/.claude/projects/-notice-proj/" + $s + ".jsonl"),
    cwd:$cwd, permission_mode:"default", hook_event_name:"UserPromptSubmit", prompt:$p}' \
    | if [ -n "$REAL_CLAUDE" ]; then env CLAUDE_CONFIG_DIR="$NC" CLAUDE_PROJECT_DIR="$NP" TMPDIR="$NT" "$@" bash "$NOTICE"
      else env PATH="$BIN:$PATH" SHIM_INSTALLED="$NL" CLAUDE_CONFIG_DIR="$NC" CLAUDE_PROJECT_DIR="$NP" TMPDIR="$NT" "$@" bash "$NOTICE"; fi 2>/dev/null
}
notice_case() { # desc speaks|silent out
  if [ "$2" = speaks ]; then
    if printf '%s' "$3" | jq -e '.hookSpecificOutput.hookEventName == "UserPromptSubmit" and (.hookSpecificOutput.additionalContext
         | test("not enabled in this session: taskmaster, craft-layer, design-kit, code-architecture, approaches\\.") and test("/plugin turns them on") and test("/stack-scan:plugin-scout")
         and test("after any Reading line") and (test("Open your reply") | not))' >/dev/null 2>&1
    then ok "notice: $1"; else bad "notice: $1" "wanted the five named, got: [$3]"; fi
  elif [ -z "$3" ]; then ok "notice: $1"; else bad "notice: $1" "wanted silence, got: $3"; fi
}
# Acme v1's first prompt, verbatim (2026-12-18): the five were installed, not enabled, and nothing said so.
V1=$(cat <<'P'
This is a fresh folder that will be the Website for acme.example our app that we work on at 
app-repo folder, look at milestones to see what type of app it is. we also worked on logo design for it by /design 

theme files for app are at metronic.

We want to achieve couple of things.

1. Create a unified design for both website and later on to the app itself when we finish
2. System design / Design language


So lets first talk about the website, keep in mind the app will be at domain app.acme.example so it is separate. we want the website to be built with SSR, and it will be hosted via Cloudflare workers so mainly static. with robots.txt, seo taken into account etc..

Lets plan accordingly
P
)
if jq -e '.hooks.UserPromptSubmit[]?.hooks[]? | select(.command | test("hooks/notice\\.sh")) | .timeout > 0' "$ROOT/plugins/all-plugins/hooks/hooks.json" >/dev/null 2>&1
then ok "notice: hooks.json registers notice.sh on UserPromptSubmit"; else bad "notice: hooks.json registers notice.sh on UserPromptSubmit" "no entry"; fi
for n in $(jq -r '.[]' <<<"$FIVE"); do
  grep -qF "\"$n\"" "$NOTICE" 2>/dev/null && [ -f "$ROOT/plugins/$n/.claude-plugin/plugin.json" ] \
    && ok "notice: names $n, a plugin of this marketplace" || bad "notice: names $n, a plugin of this marketplace" "missing in notice.sh or plugins/"
done
notice_settings '["all-plugins","stack-scan","plugin-updater"]' '[]'
notice_case "v1's first prompt with only all-plugins, stack-scan and plugin-updater on" speaks "$(notice v1 "$V1")"
if ls -d "$NT"/cc-all-plugins-notice-* >/dev/null 2>&1; then ok "notice: the once-per-session marker is on disk"; else bad "notice: the once-per-session marker is on disk" "none under $NT"; fi
notice_case "a second build prompt in that session" silent "$(notice v1 "Build me a landing page for the clinic")"
notice_case "noun first, then 'build it'" speaks "$(notice s2 "Single page landing for a Blender render studio, build it")"
notice_case "want or need a new surface" speaks "$(notice s3 "We need a new website for the clinic")"
notice_case "a bug fix naming the website" silent "$(notice s4 "The waitlist form on the website returns a 500 after submit, fix it")"
notice_case "v1's 'Approve, build tokens': a making verb, no surface" silent "$(notice s5 "Approve, build tokens")"
notice_case "v1's 'Port it to the site': a surface, no making verb" silent "$(notice s6 "Port it to the site")"
notice_case "'the build' is a noun" silent "$(notice s7 "Fix the build for the website, CI is red")"
notice_case "a how-to question" silent "$(notice s8 "How do I build a dashboard in React?")"
notice_case "a slash command" silent "$(notice s9 "/craft-layer:craft build a landing page")"
notice_case "CC_ALL_PLUGINS_NOTICE=off" silent "$(notice s10 "$V1" CC_ALL_PLUGINS_NOTICE=off)"
notice_case "the cc_all_plugins_notice option set false" silent "$(notice s11 "$V1" CLAUDE_PLUGIN_OPTION_CC_ALL_PLUGINS_NOTICE=false)"
notice_settings '["stack-scan","plugin-updater"]' '[]'
notice_case "a list without all-plugins enabled is not this session's view" silent "$(notice s12 "$V1")"
notice_settings '["all-plugins","stack-scan","plugin-updater"]' "$FIVE"
notice_case "v1's first prompt with the five enabled at project scope" silent "$(notice s13 "$V1")"
notice_settings '["all-plugins","stack-scan","plugin-updater"]' '["ccm-work","ccm-design"]'
notice_case "v1's first prompt with ccm-work and ccm-design enabled" silent "$(notice s14 "$V1")"
notice_settings '["all-plugins","stack-scan","plugin-updater"]' '["ccm-work"]'
got=$(notice s15 "$V1" | jq -r '.hookSpecificOutput.additionalContext // empty')
case "$got" in *"in this session: craft-layer, design-kit."*) ok "notice: with ccm-work alone, only the design plugins are named" ;; *) bad "notice: with ccm-work alone, only the design plugins are named" "got: [$got]" ;; esac

if command -v shellcheck >/dev/null 2>&1; then
  if sc=$(shellcheck "$SCRIPT" 2>&1); then ok "shellcheck clean"; else bad "shellcheck clean" "$sc"; fi
else
  printf 'SKIP  shellcheck not installed\n'
fi

printf '\n%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
