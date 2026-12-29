#!/usr/bin/env bash
# Tests for skills-stamp-lint.sh — the framework-card stamp lint.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
lint="$here/../skills-stamp-lint.sh"
[ -x "$lint" ] || { printf 'FAIL: lint not executable at %s\n' "$lint"; exit 1; }

pass=0; fail=0
run_case() {
  desc="$1"; exp_rc="$2"; exp_sub="$3"; shift 3
  set +e; out=$("$lint" "$@" 2>&1); rc=$?; set -e
  ok=1
  [ "$rc" = "$exp_rc" ] || ok=0
  [ -n "$exp_sub" ] && { grep -q -- "$exp_sub" <<< "$out" || ok=0; }
  if [ "$ok" = 1 ]; then printf 'PASS: %s (rc=%s)\n' "$desc" "$rc"; pass=$((pass+1))
  else printf 'FAIL: %s (rc=%s want=%s; out=<%s>)\n' "$desc" "$rc" "$exp_rc" "$out"; fail=$((fail+1)); fi
}

# --- parts form: framework source signals ---
run_case ".php + none detected -> block" 2 "framework-card-no-skill" \
  --line 'none detected' --files 'src/Http/Controllers/UserController.php'
run_case ".php + laravel skill -> ok" 0 "" \
  --line 'laravel-best-practices' --files 'src/Http/Controllers/UserController.php'
run_case ".blade.php + none -> block" 2 "framework-card-no-skill" \
  --line 'none' --files 'resources/views/user/edit.blade.php'
run_case ".vue + none detected -> block" 2 "framework-card-no-skill" \
  --line 'none detected' --files 'resources/js/components/Modal.vue'
run_case ".tsx + react skill -> ok" 0 "" \
  --line 'react-best-practices' --files 'src/components/Modal.tsx'
run_case "empty stamp on framework card -> block" 2 "framework-card-no-skill" \
  --line '' --files 'app/Models/User.php'

# --- parts form: NON-framework cards must NOT false-positive ---
run_case ".ts generic + none detected -> ok (no false positive)" 0 "" \
  --line 'none detected' --files 'src/config/env.ts'
run_case ".py + none detected -> ok (no python plugin here)" 0 "" \
  --line 'none detected' --files 'scripts/migrate.py'
run_case ".md/.json docs + none -> ok" 0 "" \
  --line 'none detected' --files 'README.md package.json'

# --- --card extraction ---
tmp_fw=$(mktemp); tmp_ok=$(mktemp); tmp_nostamp=$(mktemp)
# One trap for every temp file and dir made below: a later trap would replace this one and leak what it did not name.
rec=$(mktemp -d); export CC_CARDLINT_DIR="$rec"   # run records stay out of $TMPDIR
trap 'rm -rf "$rec"; rm -f "$tmp_fw" "$tmp_ok" "$tmp_nostamp" "${tmp_mn:-}" "${tmp_mn_fw:-}" "${tmp_ind:-}" "${tmp_ind_none:-}" "${tmp_t_none:-}" "${tmp_t_ok:-}" "${tmp_t_two:-}" "${tmp_t_absent:-}"; rm -rf "${cache:-}"' EXIT
printf '# 04 — add policy\n\n**Context:**\n- Files: `app/Policies/PostPolicy.php`\n\n**Skills to apply:** none detected\n' > "$tmp_fw"
printf '# 04 — add policy\n\n**Context:**\n- Files: `app/Policies/PostPolicy.php`\n\n**Skills to apply:** laravel-best-practices\n' > "$tmp_ok"
printf '# 04 — add policy\n\n**Context:**\n- Files: `app/Policies/PostPolicy.php`\n\n**Agent:** backend\n' > "$tmp_nostamp"
run_case "card: framework file + none detected -> block" 2 "framework-card-no-skill" --card "$tmp_fw"
run_case "card: framework file + laravel skill -> ok"   0 ""                        --card "$tmp_ok"
run_case "card: missing stamp line -> block"            2 "missing-stamp"           --card "$tmp_nostamp"

# --- N14 (review 2026-12-06): a framework file named only under <must-not> is a file the card must NOT touch ---
tmp_mn=$(mktemp); tmp_mn_fw=$(mktemp)
printf '# 05 — env loader\n\n<card id="05">\n<goal>g</goal>\n<facts>\n<file path="src/config/env.ts" line="3" mode="edit">x</file>\n</facts>\n<must>\n<change>c</change>\n<skill name="none"/>\n</must>\n<must-not>\n<file path="app/Models/User.php" reason="card 06 owns the model"/>\n</must-not>\n<proof>\n<criterion>c</criterion>\n<verify>npm test -- env.test.ts</verify>\n</proof>\n<depends-on>none</depends-on>\n<agent>generic</agent>\n</card>\n' > "$tmp_mn"
sed 's|<file path="src/config/env.ts" line="3" mode="edit">x</file>|<file path="app/Models/User.php" line="3" mode="edit">x</file>|' "$tmp_mn" > "$tmp_mn_fw"
run_case "N14: a .php file only under <must-not>, stamp none -> ok" 0 "" --card "$tmp_mn"
run_case "N14 twin: the same .php file under <facts>, stamp none -> block" 2 "framework-card-no-skill" --card "$tmp_mn_fw"

# --- #330 review: an indented <skill> stamp is a stamp (card-shape-lint accepts indented tags) ---
tmp_ind=$(mktemp); tmp_ind_none=$(mktemp)
printf '# 04\n<card id="04">\n  <facts>\n    <file path="app/Policies/PostPolicy.php" line="3" mode="edit">x</file>\n  </facts>\n  <must>\n    <skill name="laravel-best-practices"/>\n  </must>\n</card>\n' > "$tmp_ind"
sed 's|laravel-best-practices|none|' "$tmp_ind" > "$tmp_ind_none"
run_case "R8: an indented, stamped <skill> -> ok"                     0 ""                        --card "$tmp_ind"
run_case "R8 twin: an indented name=none on a framework file -> block" 2 "framework-card-no-skill" --card "$tmp_ind_none"

# --- --card extraction, role-tagged shape ---
tmp_t_none=$(mktemp); tmp_t_ok=$(mktemp); tmp_t_two=$(mktemp); tmp_t_absent=$(mktemp)
printf '# 04\n<card id="04">\n<facts>\n<file path="app/Policies/PostPolicy.php" line="3" mode="edit">x</file>\n</facts>\n<must>\n<skill name="none"/>\n</must>\n</card>\n' > "$tmp_t_none"
printf '# 04\n<card id="04">\n<facts>\n<file path="app/Policies/PostPolicy.php" line="3" mode="edit">x</file>\n</facts>\n<must>\n<skill name="laravel-best-practices"/>\n</must>\n</card>\n' > "$tmp_t_ok"
printf '# 04\n<card id="04">\n<facts>\n<file path="resources/js/Modal.vue" mode="create"/>\n</facts>\n<must>\n<skill name="vue-best-practices"/>\n<skill name="inertia-best-practices"/>\n</must>\n</card>\n' > "$tmp_t_two"
printf '# 04\n<card id="04">\n<facts>\n<file path="app/Policies/PostPolicy.php" line="3" mode="edit">x</file>\n</facts>\n<must>\n<change>y</change>\n</must>\n</card>\n' > "$tmp_t_absent"
run_case "tagged: framework file + name=none -> block"  2 "framework-card-no-skill" --card "$tmp_t_none"
run_case "tagged: framework file + laravel -> ok"       0 ""                        --card "$tmp_t_ok"
run_case "tagged: two <skill> elements -> ok"           0 ""                        --card "$tmp_t_two"
run_case "tagged: no <skill> element -> missing-stamp"  2 "missing-stamp"           --card "$tmp_t_absent"

# --- usage ---
run_case "usage: no args" 3 "usage"

# --- reachability probe (WARN-only, CLAUDE_PLUGIN_ROOT-gated) ---
cache=$(mktemp -d)
mkdir -p "$cache/ccm-work/parts/taskmaster" "$cache/ccm-code/skills/laravel-best-practices"
printf -- '---\nname: laravel-best-practices\n---\n' > "$cache/ccm-code/skills/laravel-best-practices/SKILL.md"

# reachable skill: no warning, exit 0
set +e
out=$(CLAUDE_PLUGIN_ROOT="$cache/ccm-work/parts/taskmaster" "$lint" --line 'laravel-best-practices' --files 'app/Models/User.php' 2>&1); rc=$?
set -e
if [ "$rc" = 0 ] && ! grep -q unreachable-skill <<< "$out"; then
  printf 'PASS: reachable skill emits no warning (rc=%s)\n' "$rc"; pass=$((pass+1))
else
  printf 'FAIL: reachable skill emits no warning (rc=%s out=<%s>)\n' "$rc" "$out"; fail=$((fail+1))
fi

# unreachable skill: warning on stderr, exit STILL 0 (warn-only)
set +e
out=$(CLAUDE_PLUGIN_ROOT="$cache/ccm-work/parts/taskmaster" "$lint" --line 'vue3-best-practices' --files 'resources/js/App.vue' 2>&1); rc=$?
set -e
if [ "$rc" = 0 ] && grep -q 'unreachable-skill: "vue3-best-practices"' <<< "$out"; then
  printf 'PASS: unreachable skill warns but exits 0 (rc=%s)\n' "$rc"; pass=$((pass+1))
else
  printf 'FAIL: unreachable skill warns but exits 0 (rc=%s out=<%s>)\n' "$rc" "$out"; fail=$((fail+1))
fi

# no CLAUDE_PLUGIN_ROOT (a Bash call by path): the probe resolves from the script's own
# plugin. A copy of the lint inside the fixture cache, so its siblings are the fixture's.
mkdir -p "$cache/ccm-work/parts/taskmaster/scripts"
cp "$lint" "$here/../card-lint-record.sh" "$cache/ccm-work/parts/taskmaster/scripts/"
bypath="$cache/ccm-work/parts/taskmaster/scripts/skills-stamp-lint.sh"
for c in "unreachable|vue3-best-practices|resources/js/App.vue|1" \
         "reachable|laravel-best-practices|app/Models/User.php|0" \
         "none|none|src/util.py|0"; do
  IFS='|' read -r d st fl want <<EOF2
$c
EOF2
  set +e
  out=$(env -u CLAUDE_PLUGIN_ROOT "$bypath" --line "$st" --files "$fl" 2>&1); rc=$?
  set -e
  hit=0; grep -q unreachable-skill <<< "$out" && hit=1
  if [ "$rc" = 0 ] && [ "$hit" = "$want" ]; then
    printf 'PASS: no CLAUDE_PLUGIN_ROOT, %s stamp: probe from the script location (warned=%s)\n' "$d" "$hit"; pass=$((pass+1))
  else
    printf 'FAIL: no CLAUDE_PLUGIN_ROOT, %s stamp (rc=%s warned=%s want=%s out=<%s>)\n' "$d" "$rc" "$hit" "$want" "$out"; fail=$((fail+1))
  fi
done

# --- framework-card-no-skill names a qualified example ---
run_case "no-skill message suggests the plugin:skill form" 2 "e.g. ccm-code:laravel-best-practices" \
  --line 'none' --files 'app/Models/User.php'

# --- shadow probe (WARN-only): a bare stamp a project skill shadows ---
check_warn() { # desc present|absent substring cmd...
  local desc=$1 want=$2 sub=$3 out rc hit=0; shift 3
  set +e; out=$("$@" 2>&1); rc=$?; set -e
  grep -qF -- "$sub" <<< "$out" && hit=1
  if [ "$rc" = 0 ] && { { [ "$want" = present ] && [ "$hit" = 1 ]; } || { [ "$want" = absent ] && [ "$hit" = 0 ]; }; }; then
    printf 'PASS: %s (rc=%s)\n' "$desc" "$rc"; pass=$((pass+1))
  else
    printf 'FAIL: %s (rc=%s out=<%s>)\n' "$desc" "$rc" "$out"; fail=$((fail+1))
  fi
}
proj="$cache/proj"   # a project carrying Boost-style skills; inside $cache so the trap clears it
for s in laravel-best-practices inertia-react-development tailwindcss-development house-rules; do
  mkdir -p "$proj/.claude/skills/$s"; printf -- '---\nname: %s\n---\n' "$s" > "$proj/.claude/skills/$s/SKILL.md"
done
bare=(env CLAUDE_PLUGIN_ROOT="$cache/ccm-work/parts/taskmaster" CLAUDE_PROJECT_DIR="$proj" "$lint")
check_warn "shadowed bare stamp warns with the qualified name" present \
  'shadowed-skill: "laravel-best-practices" resolves to the project copy .claude/skills/laravel-best-practices/SKILL.md, not the marketplace skill — stamp "ccm-code:laravel-best-practices"' \
  "${bare[@]}" --line 'laravel-best-practices' --files 'app/Models/User.php'
check_warn "qualified stamp is not shadowed" absent shadowed-skill \
  "${bare[@]}" --line 'ccm-code:laravel-best-practices' --files 'app/Models/User.php'
check_warn "known twin maps inertia-react-development" present 'stamp "ccm-code:inertia-best-practices"' \
  "${bare[@]}" --line 'inertia-react-development' --files 'resources/js/Pages/Index.tsx'
check_warn "known twin maps tailwindcss-development" present 'stamp "ccm-design:tailwind-best-practices"' \
  "${bare[@]}" --line 'ccm-code:laravel-best-practices, tailwindcss-development' --files 'resources/js/Pages/Index.tsx'
check_warn "a project-only skill no plugin ships is not a shadow" absent shadowed-skill \
  "${bare[@]}" --line 'house-rules' --files 'app/Models/User.php'
check_warn "no project copy, no shadow warning" absent shadowed-skill \
  env CLAUDE_PLUGIN_ROOT="$cache/ccm-work/parts/taskmaster" CLAUDE_PROJECT_DIR="$cache/ccm-work/parts/taskmaster" "$lint" --line 'laravel-best-practices' --files 'app/Models/User.php'

# the installed cache nests a version dir: <marketplace>/<plugin>/<version>/
mkdir -p "$cache/mkt/ccm-work/1.0.0/parts/taskmaster" "$cache/mkt/ccm-code/1.0.0/skills/laravel-best-practices"
printf -- '---\nname: laravel-best-practices\n---\n' > "$cache/mkt/ccm-code/1.0.0/skills/laravel-best-practices/SKILL.md"
check_warn "cache layout: the shadow names the plugin, not a version" present 'stamp "ccm-code:laravel-best-practices"' \
  env CLAUDE_PLUGIN_ROOT="$cache/mkt/ccm-work/1.0.0/parts/taskmaster" CLAUDE_PROJECT_DIR="$proj" "$lint" --line 'laravel-best-practices' --files 'app/Models/User.php'
check_warn "cache layout: a cached sibling skill is reachable" absent unreachable-skill \
  env CLAUDE_PLUGIN_ROOT="$cache/mkt/ccm-work/1.0.0/parts/taskmaster" CLAUDE_PROJECT_DIR="$proj" "$lint" --line 'laravel-best-practices' --files 'app/Models/User.php'

# --card: the project is the card's git toplevel, wherever the lint runs from
if command -v git >/dev/null 2>&1; then
  git init -q "$proj" 2>/dev/null
  mkdir -p "$proj/.cc-artifacts/taskmaster/tasks/demo"
  cp "$tmp_t_ok" "$proj/.cc-artifacts/taskmaster/tasks/demo/04-add-policy.md"
  check_warn "card: shadow found from the card's git toplevel" present 'shadowed-skill: "laravel-best-practices"' \
    env -u CLAUDE_PROJECT_DIR CLAUDE_PLUGIN_ROOT="$cache/ccm-work/parts/taskmaster" "$lint" --card "$proj/.cc-artifacts/taskmaster/tasks/demo/04-add-policy.md"
fi

# no CLAUDE_PLUGIN_ROOT (the model runs the script by path): siblings come from the
# script's own location, so the ccm-code beside this ccm-work answers
check_warn "no CLAUDE_PLUGIN_ROOT: siblings from the script's location" present 'stamp "ccm-code:laravel-best-practices"' \
  env -u CLAUDE_PLUGIN_ROOT CLAUDE_PROJECT_DIR="$proj" "$lint" --line 'laravel-best-practices' --files 'app/Models/User.php'

# --- reachability of a qualified plugin:skill stamp: probed in the named plugin alone ---
repo_tm=$(cd "$here/../.." && pwd)
check_warn "qualified: an absent plugin warns unreachable-skill" present 'unreachable-skill: "ghost:ghost-best-practices"' \
  env CLAUDE_PLUGIN_ROOT="$repo_tm" "$lint" --line 'ghost:ghost-best-practices' --files 'app/Models/User.php'
check_warn "qualified: a plugin in this checkout is reachable" absent unreachable-skill \
  env CLAUDE_PLUGIN_ROOT="$repo_tm" "$lint" --line 'ccm-code:laravel-best-practices' --files 'app/Models/User.php'
check_warn "qualified: another plugin shipping the skill does not count" present 'unreachable-skill: "ghost:laravel-best-practices"' \
  env CLAUDE_PLUGIN_ROOT="$cache/ccm-work/parts/taskmaster" "$lint" --line 'ghost:laravel-best-practices' --files 'app/Models/User.php'
check_warn "qualified: the plugin present without that skill warns" present 'unreachable-skill: "ccm-code:vue3-best-practices"' \
  env CLAUDE_PLUGIN_ROOT="$cache/ccm-work/parts/taskmaster" "$lint" --line 'ccm-code:vue3-best-practices' --files 'resources/js/App.vue'
check_warn "qualified, cache layout: a cached plugin is reachable" absent unreachable-skill \
  env CLAUDE_PLUGIN_ROOT="$cache/mkt/ccm-work/1.0.0/parts/taskmaster" "$lint" --line 'ccm-code:laravel-best-practices' --files 'app/Models/User.php'
check_warn "qualified, cache layout: an absent plugin warns" present 'unreachable-skill: "ghost:ghost-best-practices"' \
  env CLAUDE_PLUGIN_ROOT="$cache/mkt/ccm-work/1.0.0/parts/taskmaster" "$lint" --line 'ghost:ghost-best-practices' --files 'app/Models/User.php'
check_warn "qualified, no CLAUDE_PLUGIN_ROOT: an absent plugin still warns" present 'unreachable-skill: "ghost:ghost-best-practices"' \
  env -u CLAUDE_PLUGIN_ROOT "$lint" --line 'ghost:ghost-best-practices' --files 'app/Models/User.php'

# --- pipefail race (taskmaster 0.68.4): `printf "$files" | grep -Eiq` stopped at the first framework path, printf died of SIGPIPE, and
#     pipefail read 141 as "no framework file", so a card stamped none passed. 280 KiB after the path is past twice any pipe buffer
#     (64 KiB on Linux and macOS), so the old form failed every run. ---
big_fw="$cache/race-fw.md"
{ printf '# 04\n<card id="04">\n<facts>\n<file path="app/Policies/PostPolicy.php" line="3" mode="edit">x</file>\n'
  awk 'BEGIN { x = sprintf("%2000s", ""); gsub(/ /, "x", x); for (i = 1; i <= 140; i++) printf "filler %03d %s\n", i, x }'
  printf '</facts>\n<must>\n<skill name="none"/>\n</must>\n</card>\n'; } > "$big_fw"
run_case "race: a framework file, then 280 KiB of card, stamp none -> block" 2 "framework-card-no-skill" --card "$big_fw"
sed 's|<skill name="none"/>|<skill name="laravel-best-practices"/>|' "$big_fw" > "$cache/race-ok.md"
run_case "race twin: the same card stamped with a skill -> ok" 0 "" --card "$cache/race-ok.md"
# No temp file can be written (ulimit -f 0, SIGXFSZ ignored): a here-string is a temp file, so a test built on one fails there before its
# grep runs and reads false; a process substitution needs no file.
set +e; out=$( (trap '' XFSZ; ulimit -f 0; "$lint" --card "$big_fw") 2>&1 ); rc=$?; set -e
if [ "$rc" = 2 ] && grep -q framework-card-no-skill < <(printf '%s' "$out"); then printf 'PASS: no temp file: a framework file then 280 KiB of card, stamp none -> block (rc=2)\n'; pass=$((pass+1))
else printf 'FAIL: no temp file: a framework file then 280 KiB of card, stamp none (rc=%s want=2; out=<%.300s>)\n' "$rc" "$out"; fail=$((fail+1)); fi

# A <skill> element with no name="…" is an empty stamp: grep -Eo finds no name there, which under set -e would end the lint with exit 1
# instead of a verdict.
printf '# 12 legacy\n\n- Files: `app/Http/Refund.php`\n<skill>laravel-best-practices</skill>\n\n**Verify:** `vendor/bin/pest --filter=refund`\n' > "$cache/noname-fw.md"
run_case "card: a nameless <skill> on a framework card -> framework-card-no-skill" 2 "framework-card-no-skill" --card "$cache/noname-fw.md"
printf '# 13 legacy\n\n- Files: `src/refund.py`\n<skill/>\n\n**Verify:** `pytest tests/test_refund.py::test_x`\n' > "$cache/noname-py.md"
run_case "card: a nameless <skill/> on a non-framework card -> ok" 0 "" --card "$cache/noname-py.md"

# A Latin-1 byte on a <file> line: in a UTF-8 locale GNU grep drops the line as binary, so the framework file would go unseen. Only where that hazard exists.
if [ "$(printf 'Caf\351\n' | LC_ALL=C.UTF-8 grep -v NOMATCH 2>/dev/null)" != "$(printf 'Caf\351')" ]; then
  printf '# 14\n<card id="14">\n<facts>\n<file path="app/Http/Caf\351.php" mode="create"/>\n</facts>\n<must>\n<skill name="none"/>\n</must>\n</card>\n' > "$cache/latin1.md"
  set +e; out=$(LC_ALL=C.UTF-8 "$lint" --card "$cache/latin1.md" 2>&1); rc=$?; set -e
  if [ "$rc" = 2 ] && grep -q framework-card-no-skill < <(printf '%s' "$out"); then printf 'PASS: a Latin-1 <file> line is read in a UTF-8 locale (rc=2)\n'; pass=$((pass+1))
  else printf 'FAIL: a Latin-1 <file> line in a UTF-8 locale (rc=%s want=2; out=<%s>)\n' "$rc" "$out"; fail=$((fail+1)); fi
else printf 'SKIP: Latin-1 <file> line: grep keeps the line under C.UTF-8 here, so the hazard is absent\n'; fi

printf -- '---- %s passed, %s failed ----\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
