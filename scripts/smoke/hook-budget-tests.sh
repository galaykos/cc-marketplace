#!/usr/bin/env bash
# Smoke tests for pc_hook_timeout (every hooks.json entry declares a timeout),
# pc_skill_budget's byte edge (16,000 B; no line cap since 2026-11-16) and the
# pc_plugin_refs report, in scripts/lib/plugin-checks.sh.
#
# EACH IS DEMONSTRATED FAILING ON PURPOSE, for the reason lanes-tests.sh states:
# a gate nobody has watched fail is indistinguishable from one that returns 0
# unconditionally.
#
# Two more checks joined them on 2026-09-22 and are exercised the same way:
# pc_hook_shebang (a registered hook must start `#!/bin/bash`) and
# pc_command_arg_hint (a command reading `$ARGUMENTS` must declare the hint the
# host shows in the slash menu). The shebang one has 11 live offenders and is
# WARN-tier in validate.sh until they land, so these fixtures are the only place
# its FAIL path is executed at all.
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT" || exit 2
. "$ROOT/scripts/lib/plugin-checks.sh" || exit 2
rc=0
pass() { echo "PASS: $1"; }
bad()  { echo "FAIL: $1"; rc=1; }

FIX=$(mktemp -d) || exit 2
trap 'rm -rf "$FIX"' EXIT INT TERM HUP

run()   { out=$("$@" 2>&1); grc=$?; }
fails() { if [ "$grc" -ne 0 ] && printf '%s\n' "$out" | grep -qF "$2"; then pass "$1"
          else bad "$1 (rc=$grc, output: $out)"; fi }
clean() { if [ "$grc" -eq 0 ] && [ -z "$out" ]; then pass "$1"
          else bad "$1 (rc=$grc, output: $out)"; fi }

# ---------------------------------------------------------------- pc_hook_timeout
mkdir -p "$FIX/ht/foo/hooks" "$FIX/ht/bar/hooks" "$FIX/ht/nohooks"

cat > "$FIX/ht/foo/hooks/hooks.json" <<'EOF'
{"hooks":{"UserPromptSubmit":[{"hooks":[
  {"type":"command","command":"${CLAUDE_PLUGIN_ROOT}/hooks/remind.sh","timeout":10}]}]}}
EOF
run pc_hook_timeout "$FIX/ht"
clean "timeout declared — passes"

cat > "$FIX/ht/bar/hooks/hooks.json" <<'EOF'
{"hooks":{"PostToolUse":[{"matcher":"Edit","hooks":[
  {"type":"command","command":"${CLAUDE_PLUGIN_ROOT}/hooks/scan.sh"}]}]}}
EOF
run pc_hook_timeout "$FIX/ht"
fails "timeout missing — fails" "hook-timeout bar:PostToolUse:scan.sh"

# A plugin with several entries must report EVERY undeclared one, not just the
# first: a per-plugin early exit would hide the second hook in the same file.
cat > "$FIX/ht/bar/hooks/hooks.json" <<'EOF'
{"hooks":{"PostToolUse":[{"matcher":"Edit","hooks":[
  {"type":"command","command":"${CLAUDE_PLUGIN_ROOT}/hooks/a.sh"},
  {"type":"command","command":"${CLAUDE_PLUGIN_ROOT}/hooks/b.sh","timeout":5}]}],
 "Stop":[{"hooks":[{"type":"command","command":"${CLAUDE_PLUGIN_ROOT}/hooks/c.sh"}]}]}}
EOF
run pc_hook_timeout "$FIX/ht"
if [ "$grc" -ne 0 ] \
   && printf '%s\n' "$out" | grep -qF 'hook-timeout bar:PostToolUse:a.sh' \
   && printf '%s\n' "$out" | grep -qF 'hook-timeout bar:Stop:c.sh' \
   && ! printf '%s\n' "$out" | grep -qF 'b.sh'; then
  pass "reports every undeclared entry, and only those"
else bad "multi-entry reporting (rc=$grc, output: $out)"; fi

rm -f "$FIX/ht/bar/hooks/hooks.json"
run pc_hook_timeout "$FIX/ht"
clean "plugin with no hooks.json is not a violation"

# --------------------------------------------------------------- pc_skill_budget
# mkskill <dir> <body_lines> <chars_per_line>: the body is the text AFTER the second '---'.
mkskill() {
  mkdir -p "$FIX/sb/$1"
  { printf -- '---\nname: %s\n---\n' "$1"
    for i in $(seq "$2"); do head -c "$(( $3 - 1 ))" /dev/zero | tr '\0' 'x'; echo; done; } > "$FIX/sb/$1/SKILL.md"
}
# 160 lines of 100 bytes = exactly 16,000 B: the cap is inclusive.
mkskill at-cap 160 100
run pc_skill_budget "$FIX/sb/at-cap/SKILL.md"
clean "a 16,000 B body passes"
# One more line puts the body over.
mkskill over-cap 161 100
run pc_skill_budget "$FIX/sb/over-cap/SKILL.md"
fails "a 16,100 B body fails on bytes" "bytes 16100"
# 400 short lines: the line count is not gated, so this must stay clean. A re-added
# line cap would turn this red, which is the point of keeping it.
mkskill many-short 400 20
run pc_skill_budget "$FIX/sb/many-short/SKILL.md"
clean "400 lines of 8,000 B pass: no line cap"

# --------------------------------------------------------------- pc_plugin_refs
# A report behind a WARN, so it always returns 0. Generated files and runtime assets do not count.
mkref() { # mkref <plugin> <skill> <file> <bytes> [generated]
  mkdir -p "$FIX/pcx/$1/skills/$2/references"
  { [ -n "${5:-}" ] && printf '<!-- generated -->\n'
    head -c "$4" /dev/zero | tr '\0' 'x'; } > "$FIX/pcx/$1/skills/$2/references/$3"
}
mkref big s1 heavy.md 170000
run pc_plugin_refs "$FIX/pcx"
printf '%s\n' "$out" | grep -qF 'big (170000 B of references)' \
  && pass "pc_plugin_refs names the plugin with heavy references" || bad "heavy references not reported: $out"
[ "$grc" = 0 ] && pass "pc_plugin_refs is a report: status 0" || bad "pc_plugin_refs returned $grc"

rm -f "$FIX/pcx/big/skills/s1/references/heavy.md"
mkref big s1 catalog.md 170000 gen
run pc_plugin_refs "$FIX/pcx"
[ -z "$out" ] && pass "a generated reference of the same size is not reported" || bad "generated reference reported: $out"

# Runtime assets are code the plugin RUNS, not prose the model READS.
rm -f "$FIX/pcx/big/skills/s1/references/catalog.md"
mkdir -p "$FIX/pcx/big/skills/s1/assets"
head -c 170000 /dev/zero | tr '\0' 'x' > "$FIX/pcx/big/skills/s1/assets/shell.html"
run pc_plugin_refs "$FIX/pcx"
[ -z "$out" ] && pass "a runtime .html is not reported as a reference" || bad "runtime asset reported: $out"

# --------------------------------------------------------------- pc_hook_shebang
# Only a script a hooks.json REGISTERS is in scope, so the fixtures must go through
# a real hooks.json — a loose .sh in hooks/ must not be read at all.
HSOK="$FIX/hsok"; HSBAD="$FIX/hsbad"; HSMARK="$FIX/hsmark"
mkdir -p "$HSOK/good/hooks" "$HSBAD/bad/hooks" "$HSMARK/blessed/hooks"
hooksjson() { cat > "$1" <<EOF
{"hooks":{"UserPromptSubmit":[{"hooks":[
  {"type":"command","command":"\${CLAUDE_PLUGIN_ROOT}/hooks/h.sh","timeout":5}]}]}}
EOF
}
hooksjson "$HSOK/good/hooks/hooks.json"
hooksjson "$HSBAD/bad/hooks/hooks.json"
hooksjson "$HSMARK/blessed/hooks/hooks.json"
printf '#!/bin/bash\nexit 0\n' > "$HSOK/good/hooks/h.sh"
run pc_hook_shebang "$HSOK"
clean "absolute shebang — passes"

printf '#!/usr/bin/env bash\nexit 0\n' > "$HSBAD/bad/hooks/h.sh"
run pc_hook_shebang "$HSBAD"
fails "env shebang on a registered hook — fails" "hook-shebang bad:h.sh"

printf '#!/usr/bin/env bash\n# env-shebang-ok: NixOS image has no /bin/bash\nexit 0\n' > "$HSMARK/blessed/hooks/h.sh"
run pc_hook_shebang "$HSMARK"
clean "the env-shebang-ok marker clears it"

# An UNREGISTERED script with the wrong shebang is out of scope by design.
printf '#!/usr/bin/env bash\nexit 0\n' > "$HSOK/good/hooks/helper.sh"
run pc_hook_shebang "$HSOK"
clean "an unregistered hooks/*.sh is not read"

# ------------------------------------------------------------ pc_command_arg_hint
AHOK="$FIX/ahok"; AHBAD="$FIX/ahbad"; AHNONE="$FIX/ahnone"
mkdir -p "$AHOK/good/commands" "$AHBAD/bad/commands" "$AHNONE/noargs/commands"
printf -- '---\ndescription: d\nargument-hint: [path]\n---\n\nReview $ARGUMENTS.\n' > "$AHOK/good/commands/c.md"
run pc_command_arg_hint "$AHOK"
clean "\$ARGUMENTS with a hint — passes"

printf -- '---\ndescription: d\n---\n\nReview $ARGUMENTS.\n' > "$AHBAD/bad/commands/c.md"
run pc_command_arg_hint "$AHBAD"
fails "\$ARGUMENTS with no hint — fails" "command-arg-hint bad:c"

printf -- '---\ndescription: d\n---\n\nRun the audit over the working tree.\n' > "$AHNONE/noargs/commands/c.md"
run pc_command_arg_hint "$AHNONE"
clean "a command taking no arguments needs no hint"

# `argument-hint` in the BODY is not a declaration — the host reads frontmatter.
printf -- '---\ndescription: d\n---\n\nSet argument-hint: [path] one day. Review $ARGUMENTS.\n' > "$AHBAD/bad/commands/c.md"
run pc_command_arg_hint "$AHBAD"
fails "the key in the body does not count" "command-arg-hint bad:c"

# ------------------------------------------------------------------ live tree
run pc_hook_timeout plugins
clean "shipped tree: every hook entry declares a timeout"
run pc_command_arg_hint plugins
clean "shipped tree: every \$ARGUMENTS command declares an argument-hint"

exit $rc
