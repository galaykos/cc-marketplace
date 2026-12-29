#!/usr/bin/env bash
# WA: overseer program.sh
. "$(dirname "$0")/setup.sh"

wa=$T/wa wa_prog=$work/parts/overseer/scripts/program.sh
mkdir -p "$wa/home/.claude/projects" "$wa/home/.claude/plugins/cache/m/ccm-design" "$wa/app" && git init -q "$wa/app" 2>/dev/null
ln -sfn "$design" "$wa/home/.claude/plugins/cache/m/ccm-design/1.0.0"
wa_run() { env -u CLAUDE_CODE_SESSION_ID HOME="$wa/home" OVERSEER_ROOT="$wa/app" "$wa_prog" "$@" 2>&1; }
wa_init() { # <transcript folder>: program.sh init from a session whose transcript is there
  mkdir -p "$wa/home/.claude/projects/$1" && echo '{}' > "$wa/home/.claude/projects/$1/wa$2.jsonl"
  env HOME="$wa/home" OVERSEER_ROOT="$wa/app" CLAUDE_CODE_SESSION_ID="wa$2" "$wa_prog" init --goal g --slug g 2>&1
}
wa_enc=$(printf '%s' "$wa/app" | sed 's#[^A-Za-z0-9]#-#g')

# a session started in another project is still refused
if x=$(wa_init "-elsewhere" 1); then bad "WA-04 init refuses a foreign session" "$x"; else ok; fi
if x=$(wa_init "$wa_enc-frontend" 2); then ok; else bad "WA-04 init from a folder inside the project" "$x"; fi

wa_run init --goal g --slug g > /dev/null
x=$(wa_run milestone add --id m1 --title t --branch b --kind crud --size S && wa_run milestone set --id m1 --rigour lean --reason r && wa_run log)
case "$x" in *"m1	re-scored rigour lean"*"m1	status → queued"* | *"m1	status → queued"*"m1	re-scored rigour lean"*) ok ;; *) bad "WA-11 log names a re-scored row" "$x" ;; esac

wa_worker() { # <clauses>: a worker prompt that is complete but for them
  printf '%s\n' "$1" "You implement one card in $wa/app." "MODEL: opus" "TOUCH ONLY: src/a.ts." \
    "READ FIRST: $code/skills/vite-best-practices/SKILL.md." "VERIFY: npm test" "RETURN: a table."
}
wa_d=$wa/app/.cc-artifacts/overseer/milestones/m1
wa_worker "$(for i in 1 2 3 4 5 6 7 8 9; do echo "$i. invented clause $i"; done)" > "$wa_d/dispatch/1.md"
wa_worker "$(cat "$work/skills/delegation-contracts/references/discipline-preamble.md")" > "$wa_d/dispatch/2.md"
x=$(wa_run dispatch check "$wa_d/dispatch/1.md"); wa_rc=$?
if [ "$wa_rc" = 2 ]; then ok; else bad "WA-13 nine invented clauses are not the preamble" "exit $wa_rc: $x"; fi
if x=$(wa_run dispatch check "$wa_d/dispatch/2.md"); then ok; else bad "WA-13 the shipped preamble passes" "$x"; fi

wa_brief() { # <guide or skill file under ccm-design/skills>: what the brief check still misses
  printf '%s\n' "# m1" "## Acceptance" "- x" "## Scope" "a" "$design/skills/$1" "Verify: range" "Milestone: m1" > "$wa_d/brief.md"
  wa_run dispatch check "$wa_d/brief.md" --kind brief
}
x=$(wa_brief component-libraries/references/mui-best-practices/guide.md)
case "$x" in *component-libraries*) bad "WA-14 a guide counts as its skill's pin" "$x" ;; *"brief ok"*) ok ;; *) bad "WA-14 the brief check ran" "$x" ;; esac
x=$(wa_brief a11y-audit/SKILL.md)
case "$x" in *component-libraries*) ok ;; *) bad "WA-14 an unrelated pin does not count" "$x" ;; esac

finish
