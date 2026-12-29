#!/usr/bin/env bash
# ccm-updater: the local-scope installs of the open project and nothing else, at every session start, one run at a time. claude is a stub that logs its calls.
. "$(dirname "$0")/setup.sh"

U=$T/up; C=$U/cfg; mkdir -p "$U/bin" "$C/plugins/data" "$P/up-a" "$P/up-b"; git -C "$P/up-a" init -q; git -C "$P/up-b" init -q
cat > "$U/bin/claude" <<'EOF_C'
#!/bin/bash
printf '%s|%s\n' "$PWD" "$*" >> "$UP_LOG"
[ ! -e "${UP_LOG%/*}/slow" ] || sleep 3
case "$*" in
  'plugin list --json') cat "$UP_LIST" ;;
  'plugin update '*) case "$3" in
      odd@m2) printf '{"outcome":"error","failureCode":"needs-confirm","shownCommand":{"sha256":"x"},"message":"command changed"}\n' ;;
      *) printf '{"outcome":"ok","updateOutcome":"updated","oldVersion":"1","newVersion":"2"}\n' ;; esac ;;
esac
EOF_C
chmod +x "$U/bin/claude"
jq -n --arg a "$P/up-a" --arg b "$P/up-b" '[{id:"one@m1",version:"1",scope:"local",projectPath:$a},{id:"odd@m2",version:"1",scope:"local",projectPath:$a},{id:"one@m1",version:"1",scope:"local",projectPath:$b},{id:"shared@m1",version:"1",scope:"user"},{id:"team@m1",version:"1",scope:"project",projectPath:$a},{id:"x@builtin",version:"1",scope:"user"}]' > "$U/list.json"
jq '{version:2,plugins:(map(select(.id | endswith("@builtin") | not)) | group_by(.id) | map({key:.[0].id,value:map({scope,version,projectPath} | with_entries(select(.value != null)))}) | from_entries)}' "$U/list.json" > "$C/plugins/installed_plugins.json"
up() { (cd "$1" && shift && env -u CC_PLUGIN_UPDATER_AUTO -u CC_PLUGIN_UPDATER_INTERVAL -u CC_PLUGIN_UPDATER_HINT PATH="$U/bin:$PATH" UP_LOG="$U/log" UP_LIST="$U/list.json" CLAUDE_CONFIG_DIR="$C" CLAUDE_PLUGIN_DATA="$C/plugins/data/ccm-updater-m" "$@" 2>&1); }
start() { up "$1" env ${2:+"$2"} bash "$updater/parts/plugin-updater/hooks/session-start.sh" <<<"$(jq -cn --arg d "$1" '{hook_event_name:"SessionStart",source:"startup",cwd:$d}')"; }
settle() { for _ in $(seq 60); do ls -d "$C"/plugins/data/ccm-updater-m/project-*/run.lock >/dev/null 2>&1 || return 0; sleep 0.5; done; }
updates() { grep -c 'plugin update ' "$U/log" 2>/dev/null; }

: > "$U/log"; out=$(up "$P/up-a" bash "$updater/parts/plugin-updater/scripts/update-all.sh" --dry-run); [ "$(updates)" = 0 ] && case "$out" in *one@m1*odd@m2* | *odd@m2*one@m1*) ok ;; *) bad "the dry run lists the project's local installs" "$out" ;; esac || bad "a dry run updates nothing" "$(cat "$U/log")"
case "$out" in *"up-a, local scope."*) ok ;; *) bad "the run says its scope" "$out" ;; esac
case "$out" in *shared@m1* | *team@m1* | *up-b* | *builtin*) bad "nothing outside local scope is listed" "$out" ;; *) ok ;; esac
: > "$U/log"; out=$(up "$P/up-a" bash "$updater/parts/plugin-updater/scripts/update-all.sh"); rc=$?
[ "$(grep 'plugin update ' "$U/log" | sort)" = "$(printf '%s|plugin update %s --scope local --json\n' "$P/up-a" odd@m2 "$P/up-a" one@m1)" ] && ok || bad "a run updates the two local installs from their folder" "$(cat "$U/log")"
[ "$rc" = 1 ] && case "$out" in *'Need you (1)'*odd@m2*) ok ;; *) bad "a changed command is left to the user" "$out" ;; esac || bad "a changed command exits 1" "$rc"
grep -qE -- '(^| )(-y|--yes|--accept-command)( |$)' "$U/log" && bad "no command is accepted" "$(cat "$U/log")" || ok
# Every session start, not once a day; the next start reports it.
: > "$U/log"; start "$P/up-a" >/dev/null; settle; [ "$(updates)" = 2 ] && ok || bad "a session start updates the project" "$(cat "$U/log")"
out=$(start "$P/up-a"); settle; case "$out" in *systemMessage*'ccm-updater, background run in '*'/up-a: updated 1'*'need you 1'*) ok ;; *) bad "the next start says what changed" "$out" ;; esac
[ "$(updates)" = 4 ] && ok || bad "the next start updates again" "$(cat "$U/log")"
: > "$U/log"; mkdir -p "$P/up-c"; start "$P/up-c" >/dev/null; settle; [ ! -s "$U/log" ] && ok || bad "a project with no local plugin starts nothing" "$(cat "$U/log")"
for v in off false 0 OFF; do : > "$U/log"; start "$P/up-a" "CC_PLUGIN_UPDATER_AUTO=$v" >/dev/null; settle; [ "$(updates)" = 0 ] && ok || bad "CC_PLUGIN_UPDATER_AUTO=$v" "$(cat "$U/log")"; done
: > "$U/log"; start "$P/up-a" CC_PLUGIN_UPDATER_INTERVAL=24 >/dev/null; settle; [ "$(updates)" = 0 ] && ok || bad "CC_PLUGIN_UPDATER_INTERVAL=24 after a run just now" "$(cat "$U/log")"
# Two projects opened together both update, each in its own run and with its own report; one project never runs twice at once.
start "$P/up-a" >/dev/null; settle; : > "$U/log"; start "$P/up-a" > "$U/ra" & start "$P/up-b" > "$U/rb" & wait; settle
[ "$(grep -c "^$P/up-a|plugin update " "$U/log")" = 2 ] && [ "$(grep -c "^$P/up-b|plugin update " "$U/log")" = 1 ] && ok || bad "both projects update" "$(cat "$U/log")"
out=$(start "$P/up-b"); settle; case "$out" in *'/up-b: updated 1.'*) ok ;; *) bad "a project hears its own result" "$out" ;; esac
touch "$U/slow"; : > "$U/log"; start "$P/up-a" >/dev/null; start "$P/up-a" >/dev/null; out=$(up "$P/up-a" bash "$updater/parts/plugin-updater/scripts/update-all.sh"); rc=$?; rm -f "$U/slow"; settle
[ "$(updates)" = 2 ] && [ "$rc" = 2 ] && ok || bad "one run at a time in a project" "rc $rc $(cat "$U/log")"
# Another project's plugins stay out of it: a repository inside a folder that has installs, and a worktree of one.
jq -c --arg h "$P" --arg w "$P/up-w" '. + [{id:"home@m1",version:"1",scope:"local",projectPath:$h},{id:"one@m1",version:"1",scope:"local",projectPath:$w}]' "$U/list.json" > "$U/l2" && mv "$U/l2" "$U/list.json"
jq --arg h "$P" --arg w "$P/up-w" '.plugins["home@m1"]=[{scope:"local",version:"1",projectPath:$h}] | .plugins["one@m1"] += [{scope:"local",version:"1",projectPath:$w}]' "$C/plugins/installed_plugins.json" > "$U/i2" && mv "$U/i2" "$C/plugins/installed_plugins.json"
mkdir -p "$P/up-d"; git -C "$P/up-d" init -q; : > "$U/log"; start "$P/up-d" >/dev/null; settle; [ ! -s "$U/log" ] && ok || bad "a repository takes nothing from the folder above it" "$(cat "$U/log")"
git -C "$P/up-a" -c user.name=t -c user.email=t@t commit -q --allow-empty -m i; git -C "$P/up-a" worktree add -q "$P/up-w" -b w; : > "$U/log"; start "$P/up-w" >/dev/null; settle; [ ! -s "$U/log" ] && ok || bad "a worktree starts no run" "$(cat "$U/log")"
# A result that repeats itself with nothing updated is said once.
sed -i.bak 's/"updateOutcome":"updated"/"updateOutcome":"up_to_date"/' "$U/bin/claude"; start "$P/up-a" >/dev/null; settle; out=$(start "$P/up-a"); settle; o2=$(start "$P/up-a"); settle
case "$out|$o2" in *'need you 1'*'|') ok ;; *) bad "a repeated result stays quiet" "$out | $o2" ;; esac
# The plugin is this and no more; ccm-guard keeps the guard on accept flags and lost the updater.
[ "$(jq -c '[.hooks | to_entries[] | [.key, (.value[] | .matcher), ([.value[].hooks[]] | length)]]' "$updater/hooks/hooks.json")" = '[["SessionStart","startup|resume",1]]' ] && ok || bad "one session-start hook" "$(jq -c .hooks "$updater/hooks/hooks.json")"
grep -q 'plugin-updater/hooks/accept-guard.sh' "$guard/hooks/hooks.json" && ! grep -q 'plugin-updater/hooks/session-start.sh' "$guard/hooks/hooks.json" && [ ! -e "$guard/skills/update-plugins" ] && ! grep -q cc_plugin_updater "$guard/.claude-plugin/plugin.json" && grep -q "^ccm-guard:accept-guard" "$guard/parts/plugin-updater/lane.tsv" && ! grep -q accept-guard "$updater/parts/plugin-updater/lane.tsv" && ok || bad "ccm-guard no longer updates" "$(grep -n updater "$guard/hooks/hooks.json")"
out=$(jq -cn '{hook_event_name:"PreToolUse",tool_name:"Bash",tool_input:{command:"claude plugin update x@y --yes"}}' | CLAUDE_PLUGIN_ROOT="$guard/parts/plugin-updater" bash "$guard/parts/plugin-updater/hooks/accept-guard.sh" 2>&1); case "$out" in *deny*'ccm-guard: blocked'*) ok ;; *) bad "the accept guard still refuses" "$out" ;; esac

finish
