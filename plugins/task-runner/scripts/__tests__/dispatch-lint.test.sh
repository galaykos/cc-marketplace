#!/usr/bin/env bash
# Fixture tests for dispatch-lint.sh — the four string-checkable prompt-contract
# elements must each be detected present and missing.
set -u
LINT="$(cd "$(dirname "$0")/.." && pwd)/dispatch-lint.sh"
pass=0; fail=0

check() { # check <name> <expected-exit> <expect-grep-or-empty>
  local name="$1" want="$2" grepfor="$3" out rc
  out=$(bash "$LINT" /dev/stdin 2>&1); rc=$?
  if [[ $rc -ne $want ]]; then
    echo "FAIL $name: exit $rc, wanted $want"; echo "$out" | sed 's/^/    /'; fail=$((fail+1)); return
  fi
  if [[ -n "$grepfor" ]] && ! grep -q "$grepfor" <<<"$out"; then
    echo "FAIL $name: output missing '$grepfor'"; echo "$out" | sed 's/^/    /'; fail=$((fail+1)); return
  fi
  pass=$((pass+1))
}

check "full contract passes" 0 "" <<'EOF'
Fix the null-total bug in /Users/dev/app/src/services/OrderService.js.
Do not modify tests or any other file — only edit that one file.
Return at most 5 lines: file:line — what changed — verify output tail.
Your final message is data for the orchestrator, not prose for a human.
EOF

check "no absolute path is flagged" 1 "missing absolute path" <<'EOF'
Fix the parser in src/parse.py. Do not modify tests or any other file.
Return at most 5 lines, one line each.
Your final message is data for the orchestrator, not prose for a human.
EOF

check "no scope lock is flagged" 1 "missing scope lock" <<'EOF'
Fix the parser in /Users/dev/app/src/parse.py.
Return at most 5 lines, one line each.
Your final message is data for the orchestrator, not prose for a human.
EOF

check "no return shape is flagged" 1 "missing return shape" <<'EOF'
Fix the parser in /Users/dev/app/src/parse.py. Do not modify any other file.
Your final message is data for the orchestrator, not prose for a human.
EOF

check "no closing data instruction is flagged" 1 "missing closing data instruction" <<'EOF'
Fix the parser in /Users/dev/app/src/parse.py. Do not modify any other file.
Return at most 5 lines, one line each.
EOF

check "bare 'fix the parser' fails all four" 1 "missing absolute path" <<'EOF'
Fix the parser.
EOF

# v1's own phrasing (Acme, 2026-12-19) counts: the old regexes flagged both parts on every one of these prompts.
FX="$(cd "$(dirname "$0")" && pwd)/fixtures"
absent() { # absent <name> <fixture> <pattern>...: none of the patterns in the lint's output
  local name="$1" fx="$2" out p; shift 2
  out=$(bash "$LINT" "$FX/$fx" 2>&1)
  for p in "$@"; do
    if grep -q "$p" <<<"$out"; then echo "FAIL $name: output has '$p'"; echo "$out" | sed 's/^/    /'; fail=$((fail+1)); return; fi
  done
  pass=$((pass+1))
}
absent "'Write ONLY that file' locks scope, 'Report back in under 120 words' shapes the return" \
  v1-exploded.txt "missing scope lock" "missing return shape"
absent "'Do not write files' locks scope, 'the source URL after each fact' shapes the return" \
  v1-research-heroku.txt "missing scope lock" "missing return shape"

# An engineering dispatch on a design surface is not design work: --intent stays silent, so the hook's one deny is not spent on it.
out=$(printf '%s\n' 'Write Playwright tests for the landing page hero animation' | bash "$LINT" --intent 2>&1); rc=$?
if [[ $rc -eq 0 && -z "$out" ]]; then pass=$((pass+1)); else
  echo "FAIL 'Write Playwright tests for the landing page hero animation' is not design work: exit $rc"; echo "$out" | sed 's/^/    /'; fail=$((fail+1)); fi

# A fix on a design surface is engineering: the first sentence names it, so --intent stays silent and the hook's one deny is kept.
out=$(printf '%s\n' 'Fix the hero animation jank on Safari. Make the change in /app/src/Hero.tsx only.' | bash "$LINT" --intent 2>&1); rc=$?
if [[ $rc -eq 0 && -z "$out" ]]; then pass=$((pass+1)); else
  echo "FAIL 'Fix the hero animation jank on Safari' is not design work: exit $rc"; echo "$out" | sed 's/^/    /'; fail=$((fail+1)); fi

# The user's own turns include a prompt sent beside a pasted image (a list of blocks) and one typed in an IDE (context first):
# a typeface named there is the user's, not an over-constraint; a transcript that never names it still draws the finding.
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
DESIGN='Design the hero for the Kiln landing page: the headline in Fraunces, the palette from the brand colours.'
jq -cn '{type:"user", message:{role:"user", content:[{type:"image", source:{type:"base64", media_type:"image/png", data:"iVBORw0KGgo="}}, {type:"text", text:"Use Fraunces for the headline, like this screenshot."}]}}' > "$T/image.jsonl"
jq -cn '{type:"user", message:{role:"user", content:"<ide_selection>The user selected the lines 1 to 2 from /app/src/Hero.tsx:\nexport const Hero = () => null;\n</ide_selection>\nUse Fraunces for the headline."}}' > "$T/ide.jsonl"
jq -cn '{type:"user", message:{role:"user", content:"Make the landing page hero feel premium."}}' > "$T/none.jsonl"
for x in image ide none; do
  out=$(printf '%s\n' "$DESIGN" | bash "$LINT" --intent --transcript "$T/$x.jsonl" 2>&1)
  if grep -q 'typeface Fraunces' <<<"$out"; then got=flagged; else got=clean; fi
  want=clean; [ "$x" = none ] && want=flagged
  if [ "$got" = "$want" ]; then pass=$((pass+1)); else
    echo "FAIL Fraunces with the user's $x turn: $got, wanted $want"; echo "$out" | sed 's/^/    /'; fail=$((fail+1)); fi
done

# A brief in a file is the user's words: attached with @, named in the attached text, or picked in a dialog a script opened. A source file is not.
P="$T/proj"; mkdir -p "$P"; printf 'Render it in Blender. "We keep your address to tell you when it ships."\n' > "$P/TASK.md"
SAID='Draft the hero and the page copy. The user said: "Build the landing page described here for them." It is for visitors who work from home. Inspired by example.com. Done when a reviewer can name the product.'
att() { jq -cn --arg f "$1" --arg c "$2" '{type:"attachment",attachment:{type:"file",filename:$f,content:{type:"text",file:{filePath:$f,content:$c}}}}'; }
{ jq -cn '{type:"user",message:{role:"user",content:"@PROMPT.md"}}'; att "$P/PROMPT.md" 'Build the landing page described here for them. See TASK.md.'; } > "$T/att.jsonl"
{ jq -cn '{type:"user",message:{role:"user",content:"@hero.tsx"}}'; att "$P/hero.tsx" '// rendered in Blender'; } > "$T/src.jsonl"
jq -cn '{type:"user",message:{role:"user",content:[{type:"tool_result",tool_use_id:"x",content:""}]},toolUseResult:{questions:[{question:"Q",options:[{label:"Launch news (Recommended)",description:"\"We keep your address to tell you when it ships.\""},{label:"Nothing",description:"\"No promise of news at all here.\""}]}],answers:{Q:"Launch news (Recommended)"}}}' > "$T/pick.jsonl"
lint_t() { # <name> <transcript> <extra prompt text> <grep> <yes|no>
  local out; out=$(printf '%s %s\n' "$SAID" "$3" | CLAUDE_PROJECT_DIR="$P" bash "$LINT" --intent --transcript "$T/$2.jsonl" 2>&1)
  if { grep -qF -- "$4" <<<"$out" && [ "$5" = yes ]; } || { ! grep -qF -- "$4" <<<"$out" && [ "$5" = no ]; }; then pass=$((pass+1))
  else echo "FAIL $1"; echo "$out" | sed 's/^/    /'; fail=$((fail+1)); fi
}
lint_t "a medium named in a file the attached prompt names" att 'Render it in Blender.' 'medium blender' no
lint_t "copy quoted from that file" att 'Button note "We keep your address to tell you when it ships."' 'fixed copy "We keep' no
lint_t "a medium only a source file names" src 'Render it in Blender.' 'medium blender' yes
lint_t "copy from the option the user picked" pick 'Button note "We keep your address to tell you when it ships."' 'fixed copy "We keep' no
lint_t "copy from the option the user did not pick" pick 'Button note "No promise of news at all here."' 'fixed copy "No promise' yes

echo "dispatch-lint tests: $pass passed, $fail failed"
exit $((fail > 0))
