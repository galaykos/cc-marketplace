#!/usr/bin/env bash
# command-rules.test.sh — pins when /ccm-design:craft-audit may offer a fix round, the content-source value for copy the user ordered invented, the Tailwind v4 `@source not` rule, and that no path a skill, command or agent names is one an install lacks.
#   A text pin: it fails when a rule leaves the file, and cannot tell whether a model follows it.
# Why, limits, history: rationale/derivations/plugin-craft-layer.md § plugins/craft-layer/scripts/__tests__/command-rules.test.sh
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"  # the part: its skills/, commands/ and agents/ hold links into the plugin
PLUGIN="$(cd "$ROOT/../.." && pwd -P)"
pass=0; fail=0
ok()  { pass=$((pass+1)); echo "PASS  $1"; }
bad() { fail=$((fail+1)); echo "FAIL  $1"; }
flat() { tr -s '[:space:]' ' ' < "$ROOT/$1"; }  # one line, so a re-wrap is not a change
has() { # name, file, literal text
  if flat "$2" | grep -qF -- "$3"; then ok "$1"; else bad "$1: '$3' is not in $2"; fi
}
lacks() { # name, file, literal text
  if flat "$2" | grep -qF -- "$3"; then bad "$1: '$3' is in $2"; else ok "$1"; fi
}
before() { # name, file, text A, text B — A's first occurrence comes before B's
  local f a b; f=$(flat "$2"); a=${f%%"$3"*}; b=${f%%"$4"*}
  if [ "$a" != "$f" ] && [ "$b" != "$f" ] && [ "${#a}" -lt "${#b}" ]; then ok "$1"; else bad "$1: '$3' does not come before '$4' in $2"; fi
}

A=commands/audit.md; C=commands/craft.md; REF=skills/creative-direction/references
has    "audit: a request that rules fixes out draws no question" "$A" "**The user ruled fixes out**: their request, or a brief it told you to follow, says report only, change nothing or no fix round. Report only, ask nothing."
has    "audit: only a hands-off mode typed or passed on skips the question, and it waives nothing" "$A" "**A hands-off mode was typed in this request, or passed on by the command that called this one** (never read from the contract's \`Mode\` row): dispatch below for every finding that holds, build no added feature, waive nothing"
has    "audit: the delegates leave the one offer to step 10" "$A" "Neither delegate asks its own fix question"
before "audit: the ruled-out case is read before the hands-off one" "$A" "**The user ruled fixes out**" "**A hands-off mode was typed in this request"
before "audit: the case with nobody there is read before the offer" "$A" "**Nobody there to answer**: report only" "**Otherwise** ask which findings to fix, with AskUserQuestion \`multiSelect\`"
before "audit: fixes the user asked for are not refused when nobody is there" "$A" "**The user already asked for the fixes**: no question about fixing, dispatch below." "**Nobody there to answer**: report only"
has    "craft: a ruled-out fix round leaves the failed gates open" "$C" "List every other failed gate as open, also when the user ruled a fix round out."
has    "audit: the offer goes finding by finding, each recommendation with its reason, and can be declined" "$A" "mark the ones you would fix (Recommended) with why, and give each question a \`None of these\` option"
lacks  "audit: no option takes a whole fix round at once" "$A" "Fix the craft findings now"
has    "audit: the suite's packages are asked for before they are installed" "$A" "When they are missing and a server is reachable, ask before installing"
has    "audit: the suite's packages are named as its own" "$A" "a later review reads it as a dead dependency"

has "content source: the template lists the value" "$REF/content-source.md" "source: located | partial | none-located | invented-by-request"
has "content source: the value needs the user's words" "$REF/content-source.md" "**No quote, no value**"
has "content source: none-located still means looked for and not found" "$REF/content-source.md" "\`source: none-located\` with page copy that reads as authored marketing prose is a finding"
for f in agents/craft-reviewer.md "$REF/concept-deck.md" "$C"; do has "content source: $f accepts the value" "$f" invented-by-request; done
has "content source: an order for one section does not cover the page" "$REF/content-source.md" "marks only those rows of the gaps table \`invented-by-request\`"
has "content source: the reviewer flags words put in a real person's mouth" agents/craft-reviewer.md "endorsement or figure credited to a real person or company"
has "content source: the reviewer still fails prose under none-located" agents/craft-reviewer.md "no authored marketing prose under \`source: none-located\`"

has "tailwind: v4.1+ keeps .cc-artifacts out of the scan" "$C" '@source not "<path from that CSS file to .cc-artifacts>";'
has "tailwind: an ignored folder needs no line" "$C" 'git check-ignore -q .cc-artifacts/x'
has "tailwind: v3 and v4.0 get no line" "$C" "nothing on v3 (\`@tailwind\` directives or a \`content\` list; it has no \`@source\`), on an import whose \`source(…)\` leaves that folder out, or on v4.0, where the line fails the build"

# An install has no plugins/ folder: a path a skill, command or agent tells the reader to open is relative to the file holding it, or names the skill
# find -L: grep -r passes over a link
repo_paths() { find -L "$@" -type f -exec grep -hE '`(plugins/)?(ccm-[a-z]+|craft-layer|ui-ux|ui-libraries|design-kit)/(skills|template|commands|agents|scripts|hooks|parts)/[^`]*`' {} + | grep -v "marketplace repository" | wc -l | tr -d ' '; }
n=$(repo_paths "$ROOT/skills" "$ROOT/commands" "$ROOT/agents")
[ "$n" = 0 ] && ok "paths: no skill, command or agent line sends the reader to plugins/..." || bad "paths: $n line(s) send the reader to plugins/..., which an install does not have"
probe=$(mktemp -d)
printf 'read `plugins/ccm-design/skills/x.md`\n' > "$probe/a.md"
mkdir "$probe/real" "$probe/links"; printf 'read `craft-layer/skills/x.md`\n' > "$probe/real/c.md"; ln -s "$probe/real" "$probe/links/c"
printf 'from `plugins/ccm-design/skills/x.md` (a marketplace repository citation)\n' > "$probe/b.md"
[ "$(repo_paths "$probe/a.md" "$probe/b.md" "$probe/links")" = 2 ] && ok "paths: the check finds a planted path, with or without plugins/ and behind a link, and passes a labelled citation" || bad "paths: the check missed a planted path, or counted a labelled citation"
rm -rf "$probe"
broken=""; read=0
while IFS= read -r f; do
  sd=$(dirname "$f"); read=$((read+1))
  for p in $(grep -oE '`\.\./[^` <>*]+`' "$f" | tr -d '`'); do
    # resolved, and inside this plugin: in an install the folder above it is a version, not the other plugins
    abs=$(cd "$sd/$(dirname "$p")" 2>/dev/null && pwd -P)/$(basename "$p")
    case "$abs" in "$PLUGIN"/*) [ -e "$abs" ] ;; *) false ;; esac || broken="$broken ${f#"$PLUGIN"/}:$p"
  done
done <<EOF
$(for s in "$ROOT"/skills/*/; do find "$(cd "$s" && pwd -P)" -name '*.md'; done)
EOF
[ "$read" -gt 20 ] && [ -z "$broken" ] && ok "paths: every ../ path resolves from its file, inside this plugin" || bad "paths: of $read pages read, these do not resolve from their file inside this plugin:$broken"
# A command or agent body is read from the user's project; the host expands the plugin root in it, so a plugin path carries that, and another plugin's file is named by its skill
cited='`(skills/|references/|[a-z0-9-]+/references/|\.\.\.?/)'
named=$(cd "$ROOT" && find -L commands agents -type f -name '*.md')
bare=$(cd "$ROOT" && grep -nE "$cited" $named /dev/null | sed -E "s/\`[a-z0-9-]+:[a-z0-9-]+\`('s)? \`references\/[^\`]*\`//g" | grep -E "$cited" | cut -d: -f1,2 | tr '\n' ' ')
[ -n "$named" ] && [ -z "$bare" ] && ok "paths: a command or agent names a plugin file by \${CLAUDE_PLUGIN_ROOT}, never a bare skills/, references/ or .../ path" || bad "paths: these resolve from the user's project, not the plugin: $bare"
missing=""
paths=$(cd "$ROOT" && grep -hoE '\$\{CLAUDE_PLUGIN_ROOT\}/[^`" <>*]+' $named | sort -u)
for p in $paths; do
  [ -e "$PLUGIN/${p#*\}/}" ] || missing="$missing $p"
done
[ -n "$paths" ] && [ -z "$missing" ] && ok "paths: every \${CLAUDE_PLUGIN_ROOT} path a command or agent names exists" || bad "paths: these name no file in this plugin:$missing"

echo "command-rules: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
