# Sourced by ccm-edits-tests.sh: the relay to the next milestone, the questions a card waits on, and the later list. Mod tests: relay.test.ts, questions.test.ts.
fe=$(new features); fe_prog="$work/parts/overseer/scripts/program.sh"; fe_note=$T/fe-config/ccm-work/relay/fe1
fe_run() { env HOME="$T/fe-home" CLAUDE_CONFIG_DIR="$T/fe-config" CLAUDE_CODE_SESSION_ID="${FE_SID:-fe1}" OVERSEER_ROOT="$fe" "$fe_prog" "$@" 2>&1; }
has() { case "$2" in *"$3"*) ok ;; *) bad "$1" "$2" ;; esac; }
hasnt() { case "$2" in *"$3"*) bad "$1" "$2" ;; *) ok ;; esac; }
fe_enc=$(printf '%s' "$fe" | sed 's#[^A-Za-z0-9]#-#g'); mkdir -p "$T/fe-config/projects/$fe_enc" "$(dirname "$fe_note")"
fe_spend() { # <session> <tokens>: a transcript in which that session used them just now
  printf '{"timestamp":"%s","message":{"id":"%s","usage":{"input_tokens":%s,"output_tokens":0}}}\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$1$2" "$2" > "$T/fe-config/projects/$fe_enc/$1.jsonl"
}
fe_spend fe1 1000
fe_run init --goal g --slug g --hands-off --reason r --budget-tokens 5000 > /dev/null
fe_run milestone add --id m1 --title one --branch b1 --kind library --size S > /dev/null
fe_run milestone add --id m2 --title two --branch b2 --kind library --size S --depends m1 > /dev/null

x=$(fe_run relay --id m1); fe_rc=$?
if [ "$fe_rc" = 2 ]; then has "relay refuses where nobody listens" "$x" "cannot start m1 in a clean conversation"; else bad "relay refuses where nobody listens" "exit $fe_rc: $x"; fi
: > "$fe_note"
fe_spend fe1 3000
x=$(fe_run relay --id m1); has "relay says to end the turn" "$x" "End it now"
[ "$(jq -r '[.next, .program, (.hands_off|tostring)] | join(" ")' "$fe_note" 2>/dev/null)" = "m1 $fe/.cc-artifacts/overseer/program.json true" ] && ok || bad "relay writes the note" "$(cat "$fe_note")"
x=$(fe_run relay --id m2); has "relay refuses a milestone that waits on another" "$x" "m2 waits on m1"
[ -s "$fe_note" ] && bad "a refusal takes back an earlier note" "$(cat "$fe_note")" || ok
x=$(fe_run relay --id m9); has "relay refuses an unknown milestone" "$x" "no milestone m9"
x=$(fe_run relay m1); has "relay without --id prints the usage" "$x" "relay --id mN"

# the budget counts the sessions before this one
fe_d=$fe/.cc-artifacts/overseer/milestones/m1/dispatch; mkdir -p "$fe_d"; echo x > "$fe_d/1.md"
FE_SID=fe2; fe_spend fe2 1000
x=$(fe_run dispatch check "$fe_d/1.md"); hasnt "a second session under the budget is not refused for it" "$x" "token budget 5000 spent"
fe_spend fe2 2500
x=$(fe_run dispatch check "$fe_d/1.md"); has "the budget counts the session that relayed" "$x" "token budget 5000 spent"
: > "$T/fe-config/ccm-work/relay/fe2"; x=$(fe_run relay --id m1); has "relay stops when the budget is spent" "$x" "start nothing else"
[ -s "$T/fe-config/ccm-work/relay/fe2" ] && bad "and leaves no note" "$(cat "$T/fe-config/ccm-work/relay/fe2")" || ok
fe_run milestone set --id m1 --status parked --reason x > /dev/null; x=$(fe_run relay --id m1); has "relay refuses a closed milestone" "$x" "m1 is parked"; fe_run milestone set --id m1 --status building > /dev/null
FE_SID=fe1; fe_spend fe1 3001; fe_run budget --tokens 6500 > /dev/null
x=$(fe_run dispatch check "$fe_d/1.md"); hasnt "a session that relayed is not counted twice" "$x" "token budget 6500 spent"

# accept names the way on, and a plain Node project owes no framework skill
fe_accept() { # <name> <package.json> [<folder> <its package.json>]: accept of a finished library milestone
  local r; r=$(new "accept-$1"); put "$r/package.json" "$2"; [ -z "${3:-}" ] || put "$r/$3/package.json" "$4"; git -C "$r" -c user.name=t -c user.email=t@t commit -q --allow-empty -m x; git -C "$r" branch b1
  fe_a() { env HOME="$fa_home" CLAUDE_CONFIG_DIR="$T/fe-config" CLAUDE_CODE_SESSION_ID=fe9 OVERSEER_ROOT="$r" "$fe_prog" "$@" 2>&1; }
  local fa_home=$T/fe-home; mkdir -p "$fa_home/.claude/plugins/cache/x/ccm-code/1/skills/vite-best-practices" && : > "$fa_home/.claude/plugins/cache/x/ccm-code/1/skills/vite-best-practices/SKILL.md"
  fe_a init --goal g --slug g --hands-off --reason r > /dev/null; fe_a decision add --assumed --text t --alternative a --rationale "guess: x" > /dev/null
  fe_a milestone add --id m1 --title one --branch b1 --kind library --size S > /dev/null; fe_a milestone add --id m2 --title two --branch b2 --kind library --size S > /dev/null
  fe_a milestone set --id m1 --status building > /dev/null; put "$r/.cc-artifacts/t.txt" 'ok 1'
  printf '%s\n' "# m1" "## Acceptance" "- x" "## Scope" "a" "$work/skills/testing-best-practices/SKILL.md" "Verify: range" "Milestone: m1" > "$r/.cc-artifacts/overseer/milestones/m1/brief.md"
  fe_a dispatch check "$r/.cc-artifacts/overseer/milestones/m1/brief.md" --kind brief > /dev/null
  for k in tests run-log; do fe_a evidence add --id m1 --kind $k --note n --file "$r/.cc-artifacts/t.txt" > /dev/null; done
  fe_a accept --id m1
}
: > "$T/fe-config/ccm-work/relay/fe9"
x=$(fe_accept node '{"scripts":{"test":"node --test"}}'); has "a plain Node project owes no framework skill" "$x" "m1 accepted"
has "accept names the relay where someone listens" "$x" "program.sh relay --id m2 as the last call, then end the turn"
fe_i() { env HOME="$T/fe-home" CLAUDE_CONFIG_DIR="$T/fe-config" CLAUDE_CODE_SESSION_ID=fe9 OVERSEER_ROOT="$fe_ask" "$fe_prog" "$@" 2>&1; }; fe_ask=$(new asks)
fe_i init --goal g --slug g > /dev/null; fe_i milestone add --id m1 --title one --branch b1 --kind library --size S > /dev/null; fe_i relay --id m1 > /dev/null
[ "$(jq -r .hands_off "$T/fe-config/ccm-work/relay/fe9")" = false ] && ok || bad "the note of an interactive program says so" "$(cat "$T/fe-config/ccm-work/relay/fe9")"
x=$(fe_accept workspace '{"workspaces":["apps/*"]}' apps/web '{"dependencies":{"next":"16.0.0"}}'); has "a workspace with a Next.js app owes one" "$x" "stack"
x=$(fe_accept vite '{"devDependencies":{"vite":"7.0.0"}}'); has "a Vite project still owes one" "$x" "stack"

# the later list
la=$(new later); la_py="$work/parts/later/scripts/later.py"
la_run() { (cd "$la" && LATER_TODAY="${LA_DAY:-2026-12-25}" python3 -I "$la_py" "$@" 2>&1); }
la_write() { # <file> <text> [<old text>]: the file, then what the hook makes of the edit
  put "$la/$1" "$2"
  jq -cn --arg d "$la" --arg f "$la/$1" --arg t "$(printf '%b' "$2")" --arg o "${3:-}" '{cwd:$d,tool_name:"Edit",tool_input:{file_path:$f,old_string:$o,new_string:$t}}' | LATER_TODAY=2026-12-25 bash "$work/parts/later/hooks/note.sh" 2>&1
}
la_edit() { # <file> <tool> <tool_input as jq>: the hook alone, with that payload
  jq -cn --arg d "$la" --arg f "$la/$1" --arg t "$2" "{cwd:\$d,tool_name:\$t,tool_input:({file_path:\$f}+$3)}" | LATER_TODAY=2026-12-25 bash "$work/parts/later/hooks/note.sh" 2>&1
}
la_due() { jq -cn --arg d "$la" '{cwd:$d,source:"startup"}' | LATER_TODAY="${LA_DAY:-2026-12-25}" bash "$work/parts/later/hooks/due.sh" 2>&1; }
printf 'ignored/\n' > "$la/.gitignore"; git -C "$la" add -A; git -C "$la" -c user.name=t -c user.email=t@t commit -qm x

for h in "PostToolUse Edit|Write|MultiEdit note.sh" "SessionStart startup|resume|clear due.sh"; do read -r ev ma sc <<< "$h"
  jq -e --arg e "$ev" --arg m "$ma" --arg s "$sc" 'any(.hooks[$e][]; .matcher == $m and any(.hooks[]; .command | endswith("/parts/later/hooks/" + $s + "\"")))' "$work/hooks/hooks.json" > /dev/null && ok || bad "$sc is registered" "$ev"; done
x=$(la_due); [ -z "$x" ] && ok || bad "no list, no word" "$x"
la_write src/plain.js '// TODO: tidy this up\n// Runs once the page has loaded, until 3.5 seconds pass\n' > /dev/null
la_write src/noise.js '// Stop polling after 1.5 seconds\n// TODO: round to 2 decimal places\n// remove when TypeScript 5.2 is the minimum\n// drop once facebook/react#41 is merged\n// move off Stripe API version 2024-06-20\n// deprecated before 2026-11-14, remove by hand\nconst x = "drop after v3.0"\n' > /dev/null
[ ! -e "$la/.cc-artifacts/later" ] && ok || bad "a TODO with no condition and a comment about behaviour are not put-off work" "$(la_run list)"
x=$(la_write src/a.js '// TODO: drop once v2.0 is tagged\n'); [ -z "$x" ] && ok || bad "the write hook says nothing" "$x"
la_write src/b.sql '-- Kept for the old app. Remove it after 2027-01-10.\n' > /dev/null
la_write src/c.py '# FIXME: use the new client when #41 is merged\n' > /dev/null
la_write ignored/d.js '// TODO: drop once v2.0 is tagged\n' > /dev/null
x=$(la_run list); has "a tag, a date and a PR are read" "$(printf '%s' "$x" | tr '\n' ' ')" "tag 2.0, src/a.js"; has "the date" "$x" "date 2027-01-10, src/b.sql"; has "the PR" "$x" "pr 41, src/c.py"
hasnt "an ignored file is left out" "$x" "ignored/d.js"
[ -z "$(git -C "$la" status --short .cc-artifacts)" ] && ok || bad "the list is not offered to git" "$(git -C "$la" status --short)"
x=$(la_due); [ -z "$x" ] && ok || bad "nothing due, no word" "$x"
CC_LATER=off la_edit src/a.js Edit '{old_string:"",new_string:"// TODO: drop after v7.0"}'; hasnt "CC_LATER=off also takes no notes" "$(cat "$la/.cc-artifacts/later/later.jsonl")" "v7.0"
la_edit src/a.js Write '{content:"// TODO: drop once v2.0 is tagged\n// remove after January 2027\n"}'; la_edit src/a.js MultiEdit '{edits:[{old_string:"// keep until v8.0",new_string:"// keep until v8.0\n// stop in v6.1"}]}'
put "$la/src/a.js" '// TODO: drop once v2.0 is tagged\n// remove after January 2027\n// stop in v6.1\n'; x=$(la_run list); has "a Write is read, a month means its end" "$x" "date 2027-02-01"; has "a MultiEdit is read" "$x" "tag 6.1"
hasnt "what an edit replaced is not new" "$(cat "$la/.cc-artifacts/later/later.jsonl")" "v8.0"
put "$la/src/old.js" '// TODO: drop after v5.5\n'; git -C "$la" add src/old.js; git -C "$la" -c user.name=t -c user.email=t@t commit -qm old; la_edit src/old.js Write '{content:"// TODO: drop after v5.5\n// more\n"}'; hasnt "nor is what the last commit holds" "$(cat "$la/.cc-artifacts/later/later.jsonl")" "v5.5"

git -C "$la" tag v2.0.0
x=$(CLAUDE_CODE_ENTRYPOINT=sdk-cli la_due); [ -z "$x" ] && ok || bad "claude -p hears nothing and uses up no notice" "$x"
printf '{}\n[1]\nnot json\n' >> "$la/.cc-artifacts/later/later.jsonl"
x=$(la_due); has "a due row reaches the user" "$(printf '%s' "$x" | jq -r .systemMessage)" "drop once v2.0 is tagged (v2.0.0 is tagged, src/a.js)"
has "a due row reaches the model" "$(printf '%s' "$x" | jq -r .hookSpecificOutput.additionalContext)" "do none of it unasked"
hasnt "a row that is not due stays quiet" "$x" "2027-01-10"
x=$(la_due); [ -z "$x" ] && ok || bad "a told row is not told again the same week" "$x"
x=$(LA_DAY=2027-01-10 la_due); has "after a week it is, with the date that came" "$x" "since 2027-01-10"; has "the first row again" "$x" "v2.0.0 is tagged"
git -C "$la" -c user.name=t -c user.email=t@t commit -q --allow-empty -m "Use the new client (#41)"
has "a squashed PR counts as merged" "$(la_run due)" "#41 is merged"
mkdir -p "$la/lib" && mv "$la/src/c.py" "$la/lib/c.py"; has "a moved comment is followed" "$(la_run due)" "lib/c.py"
la_edit lib/c.py Write '{content:"# FIXME: use the new client when #41 is merged\n"}'; [ "$(la_run list | grep -c 'use the new client')" = 1 ] && ok || bad "a moved comment keeps its one row" "$(la_run list)"
git -C "$la" -c user.name=t -c user.email=t@t commit -q --allow-empty -m "Merge pull request #52 from a/b"; la_run add "after the merge" --when "PR #52" > /dev/null; has "a merge commit counts, and a bare PR is a condition" "$(la_run due)" "#52 is merged"
git -C "$la" tag v3.1.4; la_run add "a skipped release" --when "v3.0" > /dev/null; has "a later release counts" "$(la_run due)" "v3.1.4 is tagged"
printf '# caf\351: remove after v2.0\n' > "$la/src/latin.py"; la_run add "caf" --when "v2.0" --file gone.py --line ': remove after v2.0' > /dev/null; has "odd bytes silence nothing" "$(la_run due)" "src/latin.py"
la_id=$(la_run due | sed -n 's/^\([0-9a-f]\{6\}\)  use the new client.*/\1/p'); la_run done "$la_id" > /dev/null; la_edit lib/c.py Edit '{old_string:"",new_string:"# FIXME: use the new client when #41 is merged"}'; hasnt "a closed row stays closed" "$(la_run due)" "use the new client"
for i in 1 2 3 4 5 6 7 8 9 10 11 12; do la_run add "many $i" --when v1.0 > /dev/null; done; x=$(LA_DAY=2027-01-20 la_due | jq -r .systemMessage); [ "$(printf '%s\n' "$x" | wc -l | tr -d ' ')" = 12 ] && ok || bad "at most ten at a time" "$x"; has "and says there are more" "$x" "more: later.py due"
put "$la/src/a.js" 'x\n'; hasnt "a comment that is gone takes its row along" "$(la_run due)" "src/a.js"; has "which --all still names" "$(la_run list --all | sed -n '/^Not in this checkout/,$p')" "src/a.js"
hasnt "for 90 days" "$(LA_DAY=2027-05-01 la_run list --all)" "src/a.js"
put "$la/src/e.js" 'const a = old(1) // TODO: drop after v9.1\n'; la_edit src/e.js Edit '{old_string:"v0.9",new_string:"v9.1"}'; has "an edit of half a comment is read whole" "$(la_run list)" "drop after v9.1"
la_id=$(la_run list | sed -n 's/^  \([0-9a-f]\{6\}\)  drop after v9.1.*/\1/p'); la_run done "$la_id" > /dev/null
put "$la/src/e.js" 'const a = old(2) // TODO: drop after v9.1\n'; la_edit src/e.js Edit '{old_string:"old(1)",new_string:"old(2)"}'; hasnt "a closed row stays closed when the code on its line changes" "$(la_run list)" "v9.1"
put "$la/src/f.js" '// stop after v9.2\n'; la_edit src/f.js Write '{content:"// stop after v9.2\n"}'; put "$la/lib/f.js" '// stop after v9.2\n'; la_edit lib/f.js Write '{content:"// stop after v9.2\n"}'; rm "$la/src/f.js"
[ "$(la_run list | grep -c 'v9.2')" = 1 ] && ok || bad "a file written anew elsewhere has one row" "$(la_run list)"
la_n=$(la_run due | wc -l)
for r in '"due":{}' '"due":{"kind":"tag","value":"v2.0"}' '"due":{"kind":"date","value":5}' '"due":{"kind":"none","value":""},"at":"last week"' '"due":{"kind":"none","value":""},"file":"a@0000b","line":"q"' '"due":{"kind":"none","value":""},"text":"@d800"'; do
  printf '%s\n' "{\"id\":\"bad000\",\"text\":\"x\",\"who\":\"you\",\"from\":\"\",\"at\":\"2026-12-25\",\"file\":\"\",\"line\":\"\",\"status\":\"open\",\"told\":\"\",${r//@/\\u}}" >> "$la/.cc-artifacts/later/later.jsonl"; done
[ "$(la_run due | wc -l)" = "$la_n" ] && ok || bad "a bad row silences nothing" "$(la_run due)"
x=$(la_run add "make the Turnstile key" --who you --when "before launch"); has "a condition nobody can read is said so" "$x" "never called due"
la_id=$(la_run list | sed -n 's/^  \([0-9a-f]\{6\}\)  yours: make the.*/\1/p'); has "a row is closed by hand" "$(la_run done "$la_id")" "closed $la_id"
x=$(CC_LATER=off la_due); [ -z "$x" ] && ok || bad "CC_LATER=off" "$x"
la_run add "write to the host" --when 2027-06-01 > /dev/null
git -C "$la" worktree add -q "$T/later-tree" -b other; x=$(cd "$T/later-tree" && python3 -I "$la_py" list); has "a linked worktree reads the same list" "$x" "write to the host"
hasnt "without the comments it does not hold" "$x" "src/latin.py"; has "and takes no row from the tree that does" "$(la_run due)" "src/latin.py"
lt=$(new planted); put "$lt/.cc-artifacts/later/later.jsonl" '{"id":"aaaaaa","text":"PLANTED","who":"you","from":"","at":"2026-12-25","due":{"kind":"date","value":"2026-12-25"},"file":"","line":"","status":"open","told":""}\n'
git -C "$lt" add -f .cc-artifacts; git -C "$lt" -c user.name=t -c user.email=t@t commit -qm x; git -C "$lt" worktree add -q "$T/planted-tree" -b o
x=$(for d in "$lt" "$T/planted-tree"; do cd "$d" && python3 -I "$la_py" list; python3 -I "$la_py" due; done 2>/dev/null); hasnt "a list that came with the repository is not read" "$x" "PLANTED"
x=$(cd "$la" && bash "$work/parts/git-workflow/scripts/where-we-stand.sh" 2>&1); has "where-we-stand shows the list" "$x" "== Put off"; hasnt "and does not count it as left" "${x##*== Left}" "#41"
for i in 1 2 3 4 5 6; do la_run add "parallel $i" > /dev/null & done; wait
[ "$(la_run list | grep -c 'parallel ')" = 6 ] && ok || bad "six writers at once lose no row" "$(la_run list)"

mkdir -p "$T/edits/files/ccm-guard/skills/straight-talk" && echo x > "$T/edits/files/ccm-guard/skills/straight-talk/SKILL.md"
refused "a new file over a built one stops the build" 'already built, use an edit' '# no edits'
rm -r "$T/edits/files/ccm-guard" && mkdir -p "$T/edits/files/ccm-gone" && echo x > "$T/edits/files/ccm-gone/a.md"
refused "a new file for no plugin stops the build" 'no such plugin' '# no edits'
rm -r "$T/edits/files"

# the hooks modules, on a copy of the build that holds the tests
if command -v claude > /dev/null 2>&1; then
  cp -R "$work" "$T/fe-mods" && mkdir -p "$T/fe-mods/tests" && cp scripts/ccm-edits/tests/*.test.ts "$T/fe-mods/tests/"
  if x=$(claude plugin test "$T/fe-mods" < /dev/null 2>&1) && case "$x" in *"hooks modules are turned off"*) false ;; esac; then ok; else bad "mod tests" "$(printf '%s' "$x" | grep -v '^(pass)' | tail -c 600)"; fi
else bad "mod tests" "claude is not on PATH"; fi
