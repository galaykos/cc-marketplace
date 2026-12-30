#!/usr/bin/env bash
# Harness for update-all.sh and session-start.sh: a shim `claude` logs every call; asserted are which installs get `claude plugin update` (the current folder's local-scope installs by default, other scopes under --scope, every folder under --all) or, under --prune, `claude plugin uninstall`, from which folder, one at a time, never -y, the summary, exit codes, the lock, and the detached session-start run.
# Not covered: the real CLI's JSON (the shim answers from fixtures), how it resolves a folder to an install, and the host's handling of a hook's detached child.
# Why, limits, history: rationale/derivations/plugin-plugin-updater.md § plugins/plugin-updater/scripts/__tests__/update-all.test.sh
set -u

ROOT="$(cd "$(dirname "$0")/../../../.." && pwd)"
SCRIPT="$ROOT/plugins/plugin-updater/scripts/update-all.sh"
HOOK="$ROOT/plugins/plugin-updater/hooks/session-start.sh"
command -v python3 >/dev/null 2>&1 || { echo "SKIP: python3 not available"; exit 0; }
[ -x "$SCRIPT" ] && [ -x "$HOOK" ] || { echo "FAIL: script or hook not executable"; exit 1; }

pass=0; fail=0
ok()  { pass=$((pass+1)); printf 'PASS  %s\n' "$1"; }
bad() { fail=$((fail+1)); printf 'FAIL  %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | sed 's/^/      /'; }
has()   { if grep -qF -- "$2" <<<"$3"; then ok "$1"; else bad "$1" "missing: $2"$'\n'"$3"; fi; }
lacks() { if grep -qF -- "$2" <<<"$3"; then bad "$1" "unexpected: $2"; else ok "$1"; fi; }
eq()    { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1" "want [$2] got [$3]"; fi; }

T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
H="$T/home"; P="$T/cfg/plugins"; MK="$P/marketplaces/mk"; BIN="$T/bin"
mkdir -p "$H" "$BIN" "$MK/.claude-plugin" "$T/proj1/sub" "$T/proj2" "$T/wt" "$T/none"
printf 'gitdir: %s/main/.git/worktrees/wt\n' "$T" > "$T/wt/.git"
for pv in alpha:2.0.0 beta:1.5.0 both:1.0.0 cmdp:2.0.0 mism:2.0.0; do
  mkdir -p "$MK/plugins/${pv%%:*}/.claude-plugin"
  printf '{"name":"%s","version":"%s"}\n' "${pv%%:*}" "${pv#*:}" > "$MK/plugins/${pv%%:*}/.claude-plugin/plugin.json"
done
cat > "$MK/.claude-plugin/marketplace.json" <<'EOF'
{"name":"mk","metadata":{"pluginRoot":"./plugins"},"renames":{"gone":null,"old":"alpha","older":"old"},"plugins":[
 {"name":"alpha","source":"./plugins/alpha"},
 {"name":"beta","source":"beta"},
 {"name":"gamma","source":{"source":"github","repo":"x/y"},"version":"3.0.0"},
 {"name":"delta","source":{"source":"github","repo":"x/z"}},
 {"name":"both","source":"./plugins/both","version":"9.9.9"},
 {"name":"cmdp","source":"./plugins/cmdp"},
 {"name":"mism","source":"./plugins/mism"}]}
EOF
printf '{"mk":{"installLocation":"%s"}}\n' "$MK" > "$P/known_marketplaces.json"

# id version scope projectPath — one install per row; "-" is no projectPath.
rows="alpha@mk 1.0.0 user -
alpha@mk 2.0.0 local $T/proj1
alpha@mk 1.0.0 local $T/gone
alpha@mk 1.0.0 local $T/wt
alpha@mk 1.0.0 managed -
beta@mk 1.0.0 local $T/proj1
gamma@mk 3.0.0 project $T/proj2
delta@mk abc123 local $T/proj1
lost@mk 0.1.0 local $T/proj1
both@mk 1.0.0 local $T/proj2
cmdp@mk 1.0.0 local $T/proj2
mism@mk 1.0.0 local $T/proj2"
ROWS="$rows" python3 -I - "$T/list.json" "$P/installed_plugins.json" <<'PY'
import json, os, sys
lst, inst = [], {}
for line in os.environ["ROWS"].splitlines():
    pid, ver, scope, pp = line.split()
    e = {"id": pid, "version": ver, "scope": scope}
    if pp != "-":
        e["projectPath"] = pp
    lst.append(e)
    inst.setdefault(pid, []).append({k: v for k, v in e.items() if k != "id"})
json.dump(lst, open(sys.argv[1], "w"))
json.dump({"version": 2, "plugins": inst}, open(sys.argv[2], "w"))
PY

cat > "$BIN/claude" <<'EOF'
#!/usr/bin/env bash
printf '%s\t%s\n' "$PWD" "$*" >> "$FAKE_LOG"
case "$1 $2" in
  "plugin list") cat "$FAKE_LIST"; exit 0 ;;
  "plugin marketplace") sleep "${FAKE_SLOW:-0}"; exit 0 ;;
  "plugin update") ;;
  "plugin uninstall")
    [ -t 0 ] && echo "TTY-STDIN" >> "$FAKE_LOG"
    if [ -n "${FAKE_UNINSTALL_FAIL:-}" ]; then
      echo '{"command":"uninstall","outcome":"failed","plugin":"'"$3"'","message":"boom","failureCode":"not_installed"}'; exit 1
    fi
    [ -n "${FAKE_UNINSTALL_NOOP:-}" ] || python3 -I -c 'import json,os,sys
p, pid, cwd = sys.argv[1:]
keep = [i for i in json.load(open(p)) if (i["id"], os.path.realpath(i.get("projectPath") or "/")) != (pid, os.path.realpath(cwd))]
json.dump(keep, open(p, "w"))' "$FAKE_LIST" "$3" "$PWD"
    echo '{"command":"uninstall","outcome":"ok","plugin":"'"$3"'"}'; exit 0 ;;
  *) exit 9 ;;
esac
[ -t 0 ] && echo "TTY-STDIN" >> "$FAKE_LOG"
mkdir "$T/lock" 2>/dev/null || echo "PARALLEL" >> "$FAKE_LOG"
sleep 0.05; rmdir "$T/lock" 2>/dev/null
case "$3" in
  alpha@mk) echo '{"outcome":"ok","updateOutcome":"updated","oldVersion":"1.0.0","newVersion":"2.0.0"}' ;;
  beta@mk)  echo 'progress noise'; echo '{"outcome":"ok","updateOutcome":"updated","oldVersion":"1.0.0","newVersion":"1.5.0"}' ;;
  delta@mk) echo '{"outcome":"ok","updateOutcome":"up_to_date","oldVersion":"abc123","newVersion":"abc123"}' ;;
  lost@mk)  echo '{"outcome":"failed","failureCode":"not_found","message":"Plugin \"lost\" not found"}'; exit 1 ;;
  cmdp@mk)  echo '{"outcome":"failed","failureCode":"command_changed","message":"install command changed","shownCommand":{"sha256":"ab"}}'; exit 1 ;;
  mism@mk)  echo '{"outcome":"ok","updateOutcome":"up_to_date","oldVersion":"2.0.0","newVersion":"2.0.0"}' ;;
  *) echo "unexpected update $3" >&2; exit 3 ;;
esac
EOF
chmod +x "$BIN/claude"

D="$T/data"
clean_env=(env -u CC_PLUGIN_UPDATER_AUTO -u CC_PLUGIN_UPDATER_INTERVAL
  -u CLAUDE_PLUGIN_OPTION_CC_PLUGIN_UPDATER_AUTO -u CLAUDE_PLUGIN_OPTION_CC_PLUGIN_UPDATER_INTERVAL
  HOME="$H" CLAUDE_CONFIG_DIR="$T/cfg" CLAUDE_PLUGIN_DATA="$D" FAKE_LOG="$T/log" T="$T" PATH="$BIN:$PATH")
# Each run reads its own copy of the list, so the shim's uninstall can drop an entry the way the CLI does.
run() { : > "$T/log"; cp "${LIST:-$T/list.json}" "$T/live.json"; out=$(cd "${CWD:-$T/proj1}" && "${clean_env[@]}" FAKE_LIST="$T/live.json" bash "$SCRIPT" "$@" 2>&1); rc=$?; log=$(cat "$T/log"); }
updates() { grep -c $'\tplugin update ' <<<"$log"; }
every=(--scope user --scope project --scope local)
# D1, set after the first real run, is proj1's own folder under the data folder: its lock, log and state.
state() { python3 -I -c 'import json,sys; d=json.load(open(sys.argv[1])); print(" ".join(f"{k}={d.get(k)}" for k in sys.argv[2:]))' "$D1/last-run.json" "$@" 2>/dev/null; }

run --dry-run --all "${every[@]}"
eq  "dry-run: exit 0" 0 "$rc"
eq  "dry-run: no plugin update call" 0 "$(updates)"
has "dry-run: refreshes the marketplaces" $'\tplugin marketplace update' "$log"
has "dry-run: says it changed nothing" "Dry run: nothing was updated." "$out"
lacks "dry-run: no nothing-to-update line beside installs to update" "Nothing to update" "$out"
has "dry-run: six installs need a call" 'Would run `claude plugin update` for 6 install(s)' "$out"
has "pluginRoot bare source resolves (beta 1.0.0 -> 1.5.0)" "beta@mk  $T/proj1 (local)  1.0.0 → 1.5.0" "$out"
lacks "plugin.json wins over the entry's version (both is current)" "both@mk" "$out"
has "entry version for a remote source (gamma current)" "3 current" "$out"
has "a plugin the marketplace never mentions is checked" "0.1.0: not in the marketplace manifest" "$out"
has "remote source with no entry version reads as unreadable" "abc123: remote source, its version is not readable locally" "$out"
has "missing folder skipped as orphaned" "$T/gone  orphaned entry: folder no longer exists" "$out"
has "linked worktree skipped" "$T/wt  linked git worktree" "$out"
lacks "no --scope reaches a managed install" "managed" "$out"
has "dry-run: names the scopes it covers" "Folders: every project folder, user and project and local scope." "$out"
eq  "dry-run: writes no run state" "" "$(ls "$D" 2>/dev/null)"

run --dry-run --all --no-refresh
has "--all alone: every folder, local scope only" "Folders: every project folder, local scope." "$out"
has "--all alone: the five local installs" 'Would run `claude plugin update` for 5 install(s)' "$out"
lacks "--all alone: the user install is not listed" "~ (user)" "$out"

run --dry-run --no-refresh
lacks "--no-refresh: no marketplace update" "marketplace update" "$log"
has "default: names the folder it covers" "Folder: $T/proj1, local scope." "$out"
has "default: the folder's three local installs" 'Would run `claude plugin update` for 3 install(s)' "$out"
lacks "default: the user install is not listed" "~ (user)" "$out"
lacks "default: another folder's installs are not listed" "$T/proj2" "$out"
lacks "default: another folder's orphaned entry is not listed" "$T/gone" "$out"
lacks "default: the managed install is not listed" "managed" "$out"

run --no-refresh
D1=$(ls -d "$D"/project-*)
[ -d "$D1" ] && ok "default run: one state folder, the project's own" || { bad "default run: one state folder, the project's own" "$D1"; exit 1; }
eq  "default run: three update calls" 3 "$(updates)"
lacks "default run: no call from another folder" "$T/proj2"$'\t' "$log"
lacks "default run: user scope is not updated" "--scope user" "$log"
eq  "default run: state names the folder" "folder=$T/proj1" "$(state folder)"
CWD="$T/proj1/sub" run --no-refresh
has "default run from a subfolder: the enclosing project folder" "$T/proj1"$'\tplugin update beta@mk --scope local --json' "$log"
CWD="$T/none" run --no-refresh
eq  "default run from a folder with no installs: no update call" 0 "$(updates)"
CWD="$T/wt" run --no-refresh
eq  "default run from a linked worktree: no update call" 0 "$(updates)"
has "default run from a linked worktree: its install is skipped" "$T/wt  linked git worktree" "$out"

run --all "${every[@]}"
eq  "run: exit 1 on a failure or a changed command" 1 "$rc"
eq  "run: one update call per needed install" 6 "$(updates)"
lacks "run: never -y" " -y" "$log"
lacks "run: never --accept-command" "--accept-command" "$log"
lacks "run: stdin is never a terminal" "TTY-STDIN" "$log"
lacks "run: one update at a time" "PARALLEL" "$log"
has "run: user scope runs from home" "$H"$'\tplugin update alpha@mk --scope user --json' "$log"
has "run: local scope runs from its project folder" "$T/proj1"$'\tplugin update beta@mk --scope local --json' "$log"
lacks "run: no call for a missing folder" "$T/gone"$'\t' "$log"
lacks "run: no call for a worktree" "$T/wt"$'\t' "$log"
has "summary: updated" "updated          2" "$out"
has "summary: already current" "already current  4" "$out"
has "summary: skipped" "skipped          3" "$out"
has "summary: failed" "failed           1" "$out"
has "summary: need you" "need you         1" "$out"
has "a really missing plugin is reported as failed" 'lost@mk  '"$T/proj1"' (local)  not_found: Plugin "lost" not found' "$out"
lacks "run without --prune: never uninstalls" $'\tplugin uninstall' "$log"
has "up_to_date for another install is skipped, not failed" "mism@mk  $T/proj2 (local)  not updatable from its folder: the CLI checked another install of mism@mk (it reports 2.0.0, this one records 1.0.0)" "$out"
has "changed command is left to the person" "cd $T/proj2 && claude plugin update cmdp@mk --scope local" "$out"
has "restart reminder" "Restart running Claude Code sessions" "$out"
eq  "run: state records the counts, reported (a foreground run)" "completed=True reported=True updated=2 failed=1 needs_you=1 orphaned=1 worktree=1" \
    "$(state completed reported updated failed needs_you orphaned worktree)"
eq  "run: lock released" "" "$(ls "$D1/run.lock" 2>/dev/null)"

run --all --plugin beta --no-refresh
eq "--plugin: only beta" "$T/proj1"$'\tplugin update beta@mk --scope local --json' "$(grep $'\tplugin update ' <<<"$log")"
eq "--plugin: exit 0 when all succeed" 0 "$rc"
run --all --scope user --no-refresh
eq "--scope user: only the user install" 1 "$(updates)"
run --project "$T/proj2" --no-refresh
eq "--project: only that folder's two" 2 "$(updates)"
run --scope bogus
eq "bad flag: exit 2" 2 "$rc"
printf 'not json' > "$T/bad.json"; LIST="$T/bad.json" run --no-refresh
eq "unreadable plugin list: exit 2" 2 "$rc"
eq "unreadable plugin list: state says not completed" "completed=False rc=2" "$(state completed rc)"

mkdir -p "$D1/run.lock"; echo $$ > "$D1/run.lock/pid"; touch -d '-5 minutes' "$D1/run.lock"
run --all --no-refresh
eq  "live lock: a second run exits 2" 2 "$rc"
has "live lock: says a run is in progress" "another update run is in progress (pid $$" "$out"
eq  "live lock: no update call" 0 "$(updates)"
CWD="$T/proj2" run --no-refresh
eq  "live lock: another project's run is not held" 2 "$(updates)"
sh -c 'exit 0' & dead=$!; wait "$dead"; echo "$dead" > "$D1/run.lock/pid"; touch -d '-5 minutes' "$D1/run.lock"
run --all --no-refresh
eq  "dead pid lock: taken over, the run proceeds" 1 "$rc"

# A plugin the marketplace renamed or removed: an update can only fail, so it is skipped with its new name and never counts as failed.
cat > "$T/list-moved.json" <<EOF
[{"id":"old@mk","version":"0.1.0","scope":"local","projectPath":"$T/proj1","enabled":false},
 {"id":"older@mk","version":"0.1.0","scope":"local","projectPath":"$T/proj1","enabled":true},
 {"id":"gone@mk","version":"0.1.0","scope":"local","projectPath":"$T/proj1","enabled":false}]
EOF
LIST="$T/list-moved.json" run --no-refresh
eq  "moved: exit 0" 0 "$rc"
eq  "moved: no update call" 0 "$(updates)"
has "moved: three skipped, none failed" $'skipped          3\n  failed           0' "$out"
has "renamed-off: named with its successor" "old@mk  $T/proj1 (local)  renamed to alpha, switched off here" "$out"
has "renamed-on: the end of the chain, and who moves it" "older@mk  $T/proj1 (local)  renamed to alpha; Claude Code moves it at a session start" "$out"
has "removed: the uninstall command and --prune" "gone@mk  $T/proj1 (local)  removed from the marketplace; uninstall it: cd $T/proj1 && claude plugin uninstall gone@mk --scope local, or run again with --prune" "$out"
lacks "moved without --prune: never uninstalls" $'\tplugin uninstall' "$log"
LIST="$T/list-moved.json" run --dry-run --no-refresh
has "moved, dry run: nothing to update" "Nothing to update: 0 current, 3 skipped." "$out"

# --prune: an install whose marketplace removed the plugin (renames -> null) is uninstalled, not updated.
cat > "$T/list-prune.json" <<EOF
[{"id":"gone@mk","version":"0.1.0","scope":"local","projectPath":"$T/proj1"},
 {"id":"gone@mk","version":"0.1.0","scope":"local","projectPath":"$T/proj2"},
 {"id":"gone@mk","version":"0.1.0","scope":"local","projectPath":"$T/wt"},
 {"id":"older@mk","version":"0.1.0","scope":"local","projectPath":"$T/proj1","enabled":true},
 {"id":"alpha@mk","version":"1.0.0","scope":"user"}]
EOF
LIST="$T/list-prune.json" run --prune --dry-run --all --no-refresh
eq  "prune dry-run: exit 0" 0 "$rc"
has "prune dry-run: lists the three uninstalls" 'Would run `claude plugin uninstall` for 3 install(s) whose plugin left its marketplace' "$out"
lacks "prune dry-run: no uninstall call" $'\tplugin uninstall' "$log"
lacks "prune dry-run: a removed plugin is not an update job" "check     gone@mk" "$out"
has "prune dry-run: the worktree install is one of them" "remove    gone@mk  $T/wt (local)" "$out"
LIST="$T/list-prune.json" run --prune --scope user --scope local --no-refresh
eq  "prune: exit 0" 0 "$rc"
eq  "prune: the folder's install is uninstalled from its folder, data kept for the others" "$T/proj1"$'\tplugin uninstall gone@mk --scope local --json --keep-data' "$(grep $'\tplugin uninstall' <<<"$log")"
lacks "prune: a renamed plugin is not uninstalled" "plugin uninstall older@mk" "$log"
lacks "prune: a removed plugin gets no update call" "plugin update gone@mk" "$log"
has "prune: the user install still updates" "$H"$'\tplugin update alpha@mk --scope user --json' "$log"
has "prune: summary counts it" "uninstalled      1" "$out"
has "prune: listed under Uninstalled" "Uninstalled (1): their plugin left its marketplace." "$out"
has "prune: restart reminder" "Restart running Claude Code sessions" "$out"
eq  "prune: state records it" "removed=1 failed=0" "$(state removed failed)"
LIST="$T/list-prune.json" run --prune --all --no-refresh --plugin gone
eq  "prune --all: one uninstall per folder, the worktree's included" 3 "$(grep -c $'\tplugin uninstall' <<<"$log")"
lacks "prune --all: no update call from the worktree" "$T/wt"$'\tplugin update' "$log"
lacks "prune --all: never -y" " -y" "$log"
lacks "prune --all: stdin is never a terminal" "TTY-STDIN" "$log"
has "prune --all: data kept while the worktree install still uses it" "$T/proj2"$'\tplugin uninstall gone@mk --scope local --json --keep-data' "$log"
eq  "prune --all: the worktree's, last, runs from the worktree" "$T/wt"$'\tplugin uninstall gone@mk --scope local --json' "$(grep $'\tplugin uninstall' <<<"$log" | tail -n 1)"
printf '[{"id":"gone@mk","version":"0.1.0","scope":"local","projectPath":"%s"}]\n' "$T/proj1" > "$T/list-last.json"
LIST="$T/list-last.json" run --prune --no-refresh
eq  "prune: the last install also removes the plugin's data" "$T/proj1"$'\tplugin uninstall gone@mk --scope local --json' "$(grep $'\tplugin uninstall' <<<"$log")"
LIST="$T/list-last.json" FAKE_UNINSTALL_FAIL=1 run --prune --no-refresh
eq  "prune: a failed uninstall exits 1" 1 "$rc"
has "prune: the failure names the CLI's message" "uninstall failed (exit 1): boom" "$out"
LIST="$T/list-last.json" FAKE_UNINSTALL_NOOP=1 run --prune --no-refresh
eq  "prune: an install still listed after a reported uninstall exits 1" 1 "$rc"
has "prune: and is reported as failed" "the CLI reported it uninstalled, but still lists this install" "$out"
eq  "prune: and is not counted as removed" "removed=0 failed=1" "$(state removed failed)"

# A worktree of the folder: /plugin's marketplace update counts its installs as the main checkout's, so a removed plugin there fails it.
mkdir -p "$T/main" "$T/wt2" "$T/wt3"
printf 'gitdir: %s/other/.git/worktrees/wt2\n' "$T" > "$T/wt2/.git"
printf 'gitdir: ../main/.git/worktrees/wt3\n' > "$T/wt3/.git"
cat > "$T/list-wt.json" <<EOF
[{"id":"alpha@mk","version":"1.0.0","scope":"local","projectPath":"$T/wt"},
 {"id":"gone@mk","version":"0.1.0","scope":"local","projectPath":"$T/wt"},
 {"id":"gone@mk","version":"0.1.0","scope":"local","projectPath":"$T/wt2"},
 {"id":"gone@mk","version":"0.1.0","scope":"local","projectPath":"$T/wt3"},
 {"id":"gone@mk","version":"0.1.0","scope":"local","projectPath":"$T/proj2"}]
EOF
LIST="$T/list-wt.json" CWD="$T/main" run --prune --no-refresh
eq  "prune, worktrees: exit 0" 0 "$rc"
eq  "prune, worktrees: the folder's two, an absolute and a relative gitdir" "$T/wt $T/wt3" "$(grep $'\tplugin uninstall' <<<"$log" | cut -f1 | tr '\n' ' ' | sed 's/ $//')"
lacks "prune, worktrees: another repository's worktree is not touched" "$T/wt2"$'\t' "$log"
lacks "prune, worktrees: another folder is not touched" "$T/proj2"$'\t' "$log"
eq  "prune, worktrees: a worktree's other installs get no update" 0 "$(updates)"
lacks "prune, worktrees: nor are they listed" "alpha@mk" "$out"
LIST="$T/list-wt.json" CWD="$T/main" run --no-refresh
eq  "no --prune: a worktree's removed plugin is left alone" "" "$(grep -E 'plugin (update|uninstall) ' <<<"$log")"
LIST="$T/list-wt.json" run --prune --project "$T/main" --no-refresh
eq  "prune --project: that folder's two worktrees" 2 "$(grep -c $'\tplugin uninstall' <<<"$log")"

# A CLI built-in (<name>@builtin, version "unknown", user scope) is skipped under its own reason where --scope user reaches it: never updated, never pruned, never a failure.
cat > "$T/list-builtin.json" <<'EOF'
[{"id":"cc-plugin-verbs@builtin","version":"unknown","scope":"user"},
 {"id":"cc-plugin-easel@builtin","version":"unknown","scope":"user"},
 {"id":"cc-plugin-privacy@builtin","version":"unknown","scope":"user"},
 {"id":"cc-plugin-agents-md@builtin","version":"unknown","scope":"user"},
 {"id":"cc-plugin-telemetry@builtin","version":"unknown","scope":"user"}]
EOF
LIST="$T/list-builtin.json" run --scope user --no-refresh
eq  "built-ins only: exit 0" 0 "$rc"
eq  "built-ins only: no update call" 0 "$(updates)"
has "built-ins only: failed 0" "failed           0" "$out"
has "built-ins only: all five skipped" "skipped          5" "$out"
has "built-ins only: one grouped row, own reason, names listed" "built into the CLI: no marketplace to update from, nothing to uninstall (5 install(s): cc-plugin-agents-md@builtin, cc-plugin-easel@builtin, cc-plugin-privacy@builtin, cc-plugin-telemetry@builtin, cc-plugin-verbs@builtin)" "$out"
eq  "built-ins only: the reason prints once" 1 "$(grep -c 'built into the CLI' <<<"$out")"
LIST="$T/list-builtin.json" run --all --prune --scope user --no-refresh
eq  "built-ins under --prune --all: exit 0" 0 "$rc"
lacks "built-ins under --prune --all: no uninstall or update call" $'\tplugin u' "$log"
has "built-ins under --prune --all: failed 0" "failed           0" "$out"
LIST="$T/list-builtin.json" run --dry-run --prune --scope user --no-refresh
has "built-ins dry run: all five counted as skipped, none to update or uninstall" "Installs: 5 matched; 0 current, 0 to update or check, 0 to uninstall, 5 skipped." "$out"
lacks "built-ins dry run: never reads as a missing clone" "no local clone" "$out"
lacks "built-ins dry run: nothing would run" "Would run" "$out"
has "built-ins dry run: listed as skipped" "(5 install(s): cc-plugin-agents-md@builtin" "$out"
LIST="$T/list-builtin.json" run --scope user --plugin cc-plugin-verbs --no-refresh
eq  "built-in named by --plugin: still no call" 0 "$(updates)"
python3 -I -c 'import json,sys; a=json.load(open(sys.argv[1])); b=json.load(open(sys.argv[2])); json.dump(b+a[:1], open(sys.argv[3], "w"))' "$T/list.json" "$T/list-builtin.json" "$T/list-mixed.json"
LIST="$T/list-mixed.json" run --scope user --no-refresh
eq  "built-ins beside a real install: only the real one updates" "$H"$'\tplugin update alpha@mk --scope user --json' "$(grep $'\tplugin update ' <<<"$log")"
eq  "built-ins beside a real install: exit 0" 0 "$rc"
printf '[{"id":"cc-plugin-easel@builtin","version":"unknown","scope":"user"},{"id":"cc-plugin-easel@builtin","version":"unknown","scope":"user"}]\n' > "$T/list-twice.json"
LIST="$T/list-twice.json" run --dry-run --scope user --no-refresh
has "built-in listed twice: the Skipped header counts two" "Skipped (2):" "$out"
has "built-in listed twice: its row counts two as well" "(2 install(s): cc-plugin-easel@builtin)" "$out"
printf '[{"id":"builtin","version":"1.0.0","scope":"user"},{"id":"alpha@builtin-tools","version":"1.0.0","scope":"user"}]\n' > "$T/list-bare.json"
LIST="$T/list-bare.json" run --dry-run --scope user --no-refresh
has "an id of just builtin, no @, is not a built-in" "check     builtin  ~ (user)" "$out"
has "a marketplace whose name starts with builtin is not a built-in" "check     alpha@builtin-tools  ~ (user)" "$out"

# --project and --scope project|local reach no user-scope install, built-ins included.
python3 -I -c 'import json,sys; a=json.load(open(sys.argv[1])); b=json.load(open(sys.argv[2])); json.dump(a+b, open(sys.argv[3], "w"))' "$T/list.json" "$T/list-builtin.json" "$T/list-both.json"
LIST="$T/list-both.json" run --project "$T/proj2" --no-refresh
has "built-ins under --project: not counted, mism's is the one skip" "skipped          1" "$out"
lacks "built-ins under --project: no row for them" "built into the CLI" "$out"
eq  "built-ins under --project: the user scope gets no call" "" "$(grep -- '--scope user' <<<"$log")"
eq  "built-ins under --project: only that folder's two updates" 2 "$(updates)"
for sn in project:0 local:1; do
  s=${sn%:*}
  LIST="$T/list-both.json" CWD="$T/proj2" run --scope "$s" --no-refresh
  has "built-ins under --scope $s: not counted, ${sn#*:} skipped in all" "skipped          ${sn#*:}" "$out"
  eq  "built-ins under --scope $s: the user scope gets no call" "" "$(grep -- '--scope user' <<<"$log")"
done
LIST="$T/list-both.json" CWD="$T/proj2" run --dry-run --scope user --scope project --plugin gamma --plugin cc-plugin-verbs --no-refresh
has "dry run with skips: the line counts them" "Nothing to update: 1 current, 1 skipped." "$out"
lacks "dry run with skips: never says every install is current" "Every matched install is current." "$out"
lacks "--plugin: a built-in it does not name is not listed" "cc-plugin-easel" "$out"
LIST="$T/list-both.json" run --dry-run --project "$T/none" --no-refresh
has "built-ins under --project PATH with no installs: 0 matched, 0 skipped" "Installs: 0 matched; 0 current, 0 to update or check, 0 skipped." "$out"
LIST="$T/list-both.json" run --dry-run --project "$T/proj2" --plugin both --no-refresh
has "dry run without skips: every install is current" "Every matched install is current." "$out"

# Every install skipped, one per reason; the managed one is outside every --scope.
cat > "$T/list-skips.json" <<EOF
[{"id":"alpha@mk","version":"1.0.0","scope":"local","projectPath":"$T/gone"},
 {"id":"alpha@mk","version":"1.0.0","scope":"local","projectPath":"$T/wt"},
 {"id":"alpha@mk","version":"1.0.0","scope":"managed"},
 {"id":"cc-plugin-verbs@builtin","version":"unknown","scope":"user"}]
EOF
LIST="$T/list-skips.json" run --dry-run --all "${every[@]}" --no-refresh
has "all skipped, dry run: the line counts them" "Nothing to update: 0 current, 3 skipped." "$out"
lacks "all skipped, dry run: never says every install is current" "Every matched install is current." "$out"
LIST="$T/list-skips.json" run --all "${every[@]}" --no-refresh
eq  "all skipped: exit 0" 0 "$rc"
eq  "all skipped: no update call" 0 "$(updates)"
has "all skipped: the summary counts them" "skipped          3" "$out"
eq  "all skipped: state completed, nothing failed" "completed=True failed=0 orphaned=1 worktree=1" "$(state completed failed orphaned worktree)"

# A folder with no .git of its own inside another repository: from there the CLI updates that repository's install, and uninstalling disables it.
mkdir -p "$T/repo/.git" "$T/repo/fixtures/app"
cat > "$T/list-nested.json" <<EOF
[{"id":"alpha@mk","version":"1.0.0","scope":"local","projectPath":"$T/repo/fixtures/app"},
 {"id":"gone@mk","version":"0.1.0","scope":"local","projectPath":"$T/repo/fixtures/app"}]
EOF
LIST="$T/list-nested.json" run --all --prune --no-refresh
eq  "nested folder: exit 0" 0 "$rc"
eq  "nested folder: no update or uninstall call, even under --prune" "" "$(grep -E 'plugin (update|uninstall) ' <<<"$log")"
has "nested folder: skipped as one folder row" "$T/repo/fixtures/app  inside another git repository: run from here, the CLI updates that repository's install instead (2 install(s): alpha@mk, gone@mk)" "$out"
eq  "nested folder: state counts it, nothing failed" "failed=0 nested=2" "$(state failed nested)"

rm -rf "$D"
hook() { : > "$T/log"; out=$(printf '{"source":"startup","cwd":"%s"}' "${CWD:-$T/proj1}" | "${clean_env[@]}" "$@" bash "$HOOK"); rc=$?; log=$(cat "$T/log"); }
# The hook takes the lock before it returns, so a lock that is gone means the run it started has ended.
settle() { for _ in $(seq 1 200); do ls -d "$D"/project-*/run.lock >/dev/null 2>&1 || return 0; sleep 0.1; done; return 1; }

hook FAKE_LIST="$T/list.json" CC_PLUGIN_UPDATER_AUTO=off; settle
eq  "auto off: prints nothing, though installs are outdated" "" "$out"
eq  "auto off: never calls the CLI" "" "$(cat "$T/log")"
CWD="$T/proj2" hook FAKE_LIST="$T/list.json" CC_PLUGIN_UPDATER_AUTO=off; settle
eq  "auto off: silent and still in another folder too" "" "$out$(cat "$T/log")"
hook FAKE_LIST="$T/list.json" CLAUDE_PLUGIN_OPTION_CC_PLUGIN_UPDATER_AUTO=false; settle
eq  "auto off through the plugin option (false)" "" "$out$(cat "$T/log")"
hook FAKE_LIST="$T/list.json" CC_PLUGIN_UPDATER_AUTO=No; settle
eq  "auto off spelled No" "" "$out$(cat "$T/log")"

t0=$(date +%s%N); hook FAKE_SLOW=3 FAKE_LIST="$T/list.json"; t1=$(date +%s%N)
eq  "auto: first session prints nothing" "" "$out"
if [ $(( (t1 - t0) / 1000000 )) -lt 2000 ]; then ok "auto: hook returns before the 3 s refresh ends"; else bad "auto: hook blocked $(( (t1 - t0) / 1000000 )) ms"; fi
if [ -d "$D1/run.lock" ] && settle; then ok "auto: background run finished and released the lock"; else bad "auto: background run did not finish"; fi
log=$(cat "$T/log")
eq  "auto: background run made the folder's three update calls" 3 "$(updates)"
lacks "auto: background run made no call from another folder" "$T/proj2"$'\t' "$log"
lacks "auto: background run made no call at user scope" "--scope user" "$log"
lacks "auto: background run never passes -y" " -y" "$log"
lacks "auto: background run never uninstalls" $'\tplugin uninstall' "$log"
eq  "auto: state unreported, background" "completed=True reported=False background=True" "$(state completed reported background)"
has "auto: log holds the summary" "Summary" "$(cat "$D1/last-run.log")"
hook FAKE_LIST="$T/list.json" CC_PLUGIN_UPDATER_INTERVAL=24
eq  "auto: next session reports the run once" '{"systemMessage": "ccm-updater, background run in '"$T"'/proj1: updated 1, failed 1. /ccm-updater:update-plugins --last shows the log. Restart running sessions to load the updates."}' "$out"
settle
eq  "auto: interval 24, not due, no new run" "" "$(cat "$T/log")"
hook FAKE_LIST="$T/list.json" CC_PLUGIN_UPDATER_INTERVAL=24
eq  "auto: third session is silent" "" "$out"
CWD="$T/proj2" hook FAKE_LIST="$T/list.json" CC_PLUGIN_UPDATER_INTERVAL=24
settle
eq  "auto: another folder is due on its own clock" 2 "$(grep -c $'\tplugin update ' "$T/log")"
has "auto: that run stayed in its folder" "$T/proj2"$'\tplugin update cmdp@mk --scope local --json' "$(cat "$T/log")"
hook FAKE_LIST="$T/list.json" CC_PLUGIN_UPDATER_INTERVAL=24; settle
lacks "auto: the first folder is still not due" "plugin update" "$(cat "$T/log")"
hook FAKE_LIST="$T/list.json"
settle
eq  "auto: with no interval set, every session starts a run" 3 "$(grep -c $'\tplugin update ' "$T/log")"
run --last
has "--last prints the background log" "Summary" "$out"
mkdir -p "$D1/run.lock"; echo $$ > "$D1/run.lock/pid"
hook FAKE_LIST="$T/list.json"
sleep 0.3
eq  "auto: a held lock starts no second run" "" "$(cat "$T/log")"
rm -rf "$D1/run.lock"
hook FAKE_LIST="$T/list.json" CC_PLUGIN_UPDATER_AUTO=off
has "a report a held lock deferred arrives at the next session" "background run" "$out"

cp "$P/installed_plugins.json" "$T/keep.json"; printf '{broken' > "$P/installed_plugins.json"
hook FAKE_LIST="$T/list.json"; settle
eq  "auto: a broken install record is silent and starts no run" "" "$out$(cat "$T/log")"
eq  "auto: a broken install record exits 0" 0 "$rc"
printf '{"version":2,"plugins":{"alpha@mk":[{"scope":"user","version":"1.0.0"}]}}' > "$P/installed_plugins.json"
hook FAKE_LIST="$T/list.json"; settle
eq  "auto: a user install alone is silent and starts no run" "" "$out$(cat "$T/log")"
cp "$T/keep.json" "$P/installed_plugins.json"
printf '{broken' > "$D1/last-run.json"
hook FAKE_LIST="$T/list.json"
eq  "auto: broken state file exits 0" 0 "$rc"
settle

# The run a startup line reported keeps its log for --last, though the next run starts in the same hook call (gap-hunt probe PU1)
rm -rf "$D"; mkdir -p "$D1"
echo 'FAILED ccm-code: needs a login' > "$D1/last-run.log"
run --last
has "--last before any report prints the newest log" "FAILED ccm-code" "$out"
has "--last before any report heads it with its time" "Last background run, log $D1/last-run.log (last written" "$out"
printf '{"completed":true,"failed":1,"reported":false,"background":true,"done":{"*":1}}' > "$D1/last-run.json"
touch -d "1 minute ago" "$D1/last-run.log" 2>/dev/null || touch -t "$(date -v-1M +%Y%m%d%H%M 2>/dev/null)" "$D1/last-run.log" 2>/dev/null
hook FAKE_LIST="$T/list.json"
has "the startup line points to --last" "--last shows the log" "$out"
settle
run --last
has "--last still holds the reported run after the next one ran" "FAILED ccm-code" "$out"
has "--last heads the reported run with its time" "Last reported background run, log $D1/reported-run.log (last written" "$out"
has "--last names the newer run in one line" "A newer run, not reported yet, last wrote $D1/last-run.log" "$out"
hook FAKE_LIST="$T/list.json"; settle
run --last
lacks "a later report replaces the kept log" "FAILED ccm-code" "$out"
# A report waits for the run lock: a run or another session's hook holding it means report next time, the state untouched
printf '{"completed":true,"failed":1,"reported":false,"background":true,"done":{"*":9999999999}}' > "$D1/last-run.json"
mkdir -p "$D1/run.lock"; echo $$ > "$D1/run.lock/pid"
hook FAKE_LIST="$T/list.json"
eq  "a held run lock defers the report" "" "$out"
eq  "and leaves the run unreported" "reported=False" "$(state reported)"
rm -rf "$D1/run.lock"
hook FAKE_LIST="$T/list.json"
has "once the lock is free the run is reported" "failed 1" "$out"
[ -d "$D1/run.lock" ] && bad "the reporting hook released the run lock" || ok "the reporting hook released the run lock"

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
