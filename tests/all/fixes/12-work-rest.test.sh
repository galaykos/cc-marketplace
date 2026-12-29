#!/usr/bin/env bash
# WC: the library nudge, the brain messages and combine-branches.sh.
. "$(dirname "$0")/setup.sh"

wc_say() { jq -cn --arg p "$1" --arg d "$P" '{prompt:$p,cwd:$d,session_id:"wc",hook_event_name:"UserPromptSubmit"}' | CLAUDE_PLUGIN_ROOT="$work/parts/approaches" bash "$work/parts/approaches/hooks/remind.sh" 2>&1; }
# No taskmaster verb in the prompt, so the taskmaster reminder cannot outrank this one.
out=$(wc_say "hand-roll a parser for the import file")
case "$out" in *'(/ccm-work:approach-deliberation, its build-vs-buy guide)'*) ok ;; *) bad "the library nudge names its guide" "$out" ;; esac
out=$(wc_say "hand-roll a parser for our existing payment gateway"); [ -z "$out" ] && ok || bad "a vendor already chosen draws no library nudge" "$out"

wc_git() { git -C "$1" -c user.email=t@example.org -c user.name=t "${@:2}"; }
wc_repo() { mkdir -p "$1" && git init -q -b main "$1" && printf 'a\n' > "$1/a.txt" && wc_git "$1" add -A && wc_git "$1" commit -qm init; }
wc_brain() { jq -cn --arg d "$1" '{source:"startup",cwd:$d,session_id:"wc",hook_event_name:"SessionStart"}' | CLAUDE_PROJECT_DIR="$1" CLAUDE_PLUGIN_ROOT="$work/parts/brain" bash "$work/parts/brain/hooks/inject.sh" 2>&1; }
B="$T/wc-brain"; wc_repo "$B"
[ -z "$(wc_brain "$B")" ] && ok || bad "a small repository without a map stays silent" "$(wc_brain "$B")"
seq 1 200 | while read -r n; do : > "$B/f$n"; done; wc_git "$B" add -A; wc_git "$B" commit -qm files
none=$(wc_brain "$B")
mkdir -p "$B/.cc-artifacts/brain"; printf 'built: %s\n' "$(git -C "$B" rev-parse --short HEAD~1)" > "$B/.cc-artifacts/brain/INDEX.md"; far=$(wc_brain "$B")
printf 'built: %s\n' "$(git -C "$B" rev-parse --short HEAD)" > "$B/.cc-artifacts/brain/INDEX.md"; printf 'b\n' > "$B/a.txt"; wc_git "$B" commit -qam one; near=$(wc_brain "$B")
miss=""; for o in "$none" "$far" "$near"; do case "$o" in *'/ccm-work:brain index'*) ;; *) miss="$miss | $o" ;; esac; done
[ -z "$miss" ] && ok || bad "every brain message names the full command" "$miss"

C="$T/wc-combine"; wc_repo "$C"
for b in one two; do git -C "$C" switch -q -c "$b" main; printf '%s\n' "$b" > "$C/$b.txt"; wc_git "$C" add -A; wc_git "$C" commit -qm "$b"; done; git -C "$C" switch -q main
wc_combine() { (cd "$C" && GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@example.org GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@example.org bash "$work/parts/git-workflow/scripts/combine-branches.sh" --base main --into "$1" one two 2>&1); }
mkdir -p "$C/.cc-artifacts/approaches"; printf '{}\n' > "$C/.cc-artifacts/approaches/deliberated.json"
printf 'x\n' > "$C/mine.txt"; out=$(wc_combine wc-mine); rc=$?
case "$rc:$out" in 3:*mine.txt*) ok ;; *) bad "combine-branches still refuses an untracked file" "rc=$rc $out" ;; esac
rm -f "$C/mine.txt"; out=$(wc_combine wc-all); rc=$?
[ "$rc" -eq 0 ] && [ -f "$C/one.txt" ] && [ -f "$C/two.txt" ] && [ -f "$C/.cc-artifacts/approaches/deliberated.json" ] && ok || bad "combine-branches ignores the plugins' own untracked files" "rc=$rc $out"
# A map the team tracks is work: an uncommitted change to it still stops the merge.
wc_git "$C" add -f .cc-artifacts; wc_git "$C" commit -qm map; printf 'x\n' >> "$C/.cc-artifacts/approaches/deliberated.json"; out=$(wc_combine wc-map); rc=$?
case "$rc:$out" in 3:*deliberated.json*) ok ;; *) bad "combine-branches still refuses a changed tracked map" "rc=$rc $out" ;; esac

finish
