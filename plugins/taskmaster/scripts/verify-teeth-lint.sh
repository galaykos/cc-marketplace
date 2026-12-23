#!/usr/bin/env bash
# verify-teeth-lint.sh — author-time DENYLIST lint for taskmaster Verify lines: blocks known-weak SYNTACTIC forms; a pass means "not obviously toothless", never "proven to have teeth".
# Misses: a runner in the word list of a loop that opens with a grep for that word, an empty suite, a vacuous assertion, whether a named test exercises the behavior (runtime gates); a build command such as `mvn package` is blocked under the bare-suite-pass name; the runner list is closed, so an unlisted runner passes, and so is the suite-word list, so an unlisted suite after make test-/nox -s reads as a named test; a runner or pipe inside a quoted string (bash -c "…"); the match-anything, pass-through and setup-word lists are closed; False FAIL: a runner piped into a pass-through filter whose status a pipefail set outside the line keeps, and a later segment the setup-word list misreads as no check; ui-static-only's static-command list is a closed heuristic, and legacy **Verify:** cards carry no <file> to check.
# Why, limits, history: rationale/derivations/plugin-taskmaster.md § plugins/taskmaster/scripts/verify-teeth-lint.sh (marketplace repository)

# Blocked weak forms (each -> exit 2, `verify-teeth: <reason>` on stderr, the
# reason names the matched pattern):
#   existence-only  : `test -f/-e/-d`, `[ -f ... ]`, or `ls ` as the whole check
#   always-true     : `|| true`, `; true`, or `|| :` anywhere, incl. when
#                     followed by `;`/`)`/`"` (neuters the exit status); `|| exit 0`,
#                     `|| echo`, a closing `; echo`; a named runner piped into a
#                     pass-through filter (cat, tee, head, tail, sort, …) or a grep that
#                     cannot fail, with no later check (`pytest -k x | tail`)
#   empty-verify    : a <verify></verify> element holding no command (--card mode)
#   require-only    : `node -e "require(...)"`  with no assertion following
#   import-only     : `python -c "import ..."`  with no assertion following
#   compile-only    : `tsc --noEmit`, `-fsyntax-only`, or `go build` as the whole check
#                     (plus a NOTE when the root tsconfig is `"files": []` + `"references"`: there it checks nothing)
#   migration-run-only : a migration command (artisan migrate / alembic upgrade /
#                     db:migrate / flyway / goose / prisma migrate deploy) whose whole
#                     check is that it ran.
#   bare-suite-pass : a test runner (npm test / pytest / jest / go test / cargo test /
#                     rspec / pest / phpunit / php artisan test / composer test /
#                     ./gradlew / mvn / ./mvnw / dotnet test / sbt test / bazel test /
#                     ctest ...) with NO named test/assertion token (no
#                     -k/-t/--tests/-Dtest=/--filter/named file) AND no trailing
#                     `asserts <x>` / `including <x>` clause.
# Anything else (a line naming a specific new test / assertion / observable)
# passes with exit 0.
#
# Non-blocking WARN (exit stays 0, `verify-teeth: WARN <reason>` on stderr, run record
# verdict `warn`), --card mode only, checked only on a line that cleared every block:
#   ui-static-only  : a <file mode="edit|create"> in the card is a UI component or view
#                     (.tsx/.jsx/.vue/.svelte/.blade.php under a views/, pages/ or
#                     components/ directory, any case; *.test.* / *.spec.* / __tests__/
#                     excluded), and every command segment of the line (split on && || ; |
#                     after quoted strings are dropped) is a type-check, lint, build, grep
#                     or existence command, with no test runner and no browser test.
#                     The message says whether the card has a <walk> line.
#
# CLI:
#   verify-teeth-lint.sh --line "<verify text>"
#   verify-teeth-lint.sh --card <card.md>     # lints the card's <verify> element, or its legacy **Verify:** line
# Exit codes:
#   0  teeth OK (no known-weak form matched)
#   2  weak form matched (reason on stderr)
#   3  usage error (Honest limitation law: .claude/skills/authoring-skills/SKILL.md (in the marketplace repository) "The four laws".)
set -euo pipefail
# Bytes, not characters: in a UTF-8 locale GNU grep drops a line holding a Latin-1 byte as binary, so a card's <verify> would read as absent.
export LC_ALL=C
# Under pipefail a reader that can stop early (grep -q, head, an awk exit) never sits after a pipe of two or more lines: the writer would die of SIGPIPE and fail the pipe at random. Capture the text, then test it: case, grep < <(printf …) or ${v%%$'\n'*}. Not a here-string: it is a temp file, and where none can be written bash skips the test. A one-line pipe is safe.

# Run record (card-lint-record.sh), written on every outcome: the lint ran and what it said, never that the card is good.
_cardlint_target=""
. "$(dirname "$0")/card-lint-record.sh" 2>/dev/null || true
record_run() { # $1 = verdict. No-op in --line mode: no file to key the record on.
  [ -n "$_cardlint_target" ] || return 0
  command -v cardlint_write >/dev/null 2>&1 || return 0
  cardlint_write verify-teeth "$_cardlint_target" "$1"
}

die_usage() {
  printf 'verify-teeth: usage error: %s\n' "$1" >&2
  exit 3
}

weak() {
  record_run block
  printf 'verify-teeth: %s\n' "$1" >&2
  exit 2
}

mode=""
value=""
while [ $# -gt 0 ]; do
  case "$1" in
    --line)
      [ $# -ge 2 ] || die_usage "--line needs an argument"
      mode="line"; value="$2"; shift 2 ;;
    --card)
      [ $# -ge 2 ] || die_usage "--card needs an argument"
      mode="card"; value="$2"; shift 2 ;;
    -h|--help)
      grep -E '^#' "$0" | sed 's/^# \{0,1\}//'
      exit 0 ;;
    *)
      die_usage "unknown argument: $1" ;;
  esac
done

[ -n "$mode" ] || die_usage "need --line \"<verify text>\" or --card <file>"

element=0
if [ "$mode" = "card" ]; then
  [ -f "$value" ] || die_usage "card file not found: $value"
  _cardlint_target="$value"
  # The tagged <verify>…</verify> element first (a card carrying both is linted on it), else the legacy **Verify:** label.
  raw=$(grep -E -m1 '<verify>.*</verify>' "$value" 2>/dev/null || true)
  if [ -n "$raw" ]; then
    element=1
    line=$(printf '%s' "$raw" | sed -e 's/.*<verify>//' -e 's/<\/verify>.*//')
  else
    raw=$(grep -E -m1 '\*\*Verify:\*\*' "$value" 2>/dev/null || true)
    [ -n "$raw" ] || die_usage "no <verify> element or **Verify:** line in card: $value"
    line=${raw#*\*\*Verify:\*\*}
  fi
else
  line="$value"
fi

# Normalize: trim, then strip one surrounding layer of backticks, then trim again.
line=$(printf '%s' "$line" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')
line=$(printf '%s' "$line" | sed -e 's/^`//' -e 's/`$//')
line=$(printf '%s' "$line" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')

# The words a `for w in "a" "b"; do grep "$w" file` loop looks for are data: "npm test" there runs nothing. card-read.sh cuts the same words.
line=$(printf '%s' "$line" | sed -E "s/(for[[:space:]]+([A-Za-z_][A-Za-z0-9_]*)[[:space:]]+in)(([[:space:]]+(\"[^\"]*\"|'[^']*'))+)([[:space:]]*;[[:space:]]*do[[:space:]]+(![[:space:]]+)?grep([[:space:]]+-[A-Za-z0-9-]+)*[[:space:]]+\"?\\$\{?\\2\}?\"?[[:space:]])/\\1 words\\6/g")

# An empty element is a finished card that can never be checked, not a half-written one (no element yet: usage, above).
[ -n "$line" ] || [ "$element" = 0 ] || weak "empty-verify: the <verify> element holds no command, so nothing can ever check the card — write the command whose exit proves the criterion"
[ -n "$line" ] || die_usage "empty Verify line"

# has <extended-regex> : case-insensitive substring/regex test against $line; hascs is the case-sensitive twin (a short flag: `-T` is not `-t`).
has() { grep -Eiq -- "$1" < <(printf '%s' "$line"); }
hascs() { grep -Eq -- "$1" < <(printf '%s' "$line"); }
# noprefix: the line with every path-like token (one holding a /) dropped, so a word inside a directory name is not read as an assertion clause.
noprefix=$(printf '%s' "$line" | sed -E 's#[^[:space:]]*/[^[:space:]]*# #g')
has_np() { grep -Eiq -- "$1" < <(printf '%s' "$noprefix"); }

# qline: the line with quoted strings dropped in one quote-aware pass ($'…' opening a word read as '…', an unclosed quote kept as written); a quoted pattern
# made only of . ^ $ * + is kept bare and an empty one as @EMPTY@, so a match-anything pattern stays visible.
qline=$(printf '%s' "$line" | awk '{ s = $0; n = length(s); o = ""; q = ""; b = ""; ansi = 0
  for (i = 1; i <= n; i++) { c = substr(s, i, 1)
    if (q == "") {
      if (c == "\\") { o = o substr(s, i, 2); i++; continue }
      if (c == "$" && substr(s, i + 1, 1) == "\047" && (i == 1 || substr(s, i - 1, 1) ~ /[[:space:]]/)) { q = "\047"; b = ""; ansi = 1; i++; continue }
      if (c == "\"" || c == "\047") { q = c; b = ""; ansi = 0; continue }
      o = o c; continue }
    if (c == "\\" && (q == "\"" || ansi)) { b = b substr(s, i, 2); i++; continue }
    if (c == q) { if (b == "") o = o " @EMPTY@ "; else if (b ~ /^[.^$*+]+$/) o = o b; q = ""; continue }
    b = b c }
  if (q != "") o = o q b
  print o }')
hasq() { grep -Eiq -- "$1" < <(printf '%s' "$qline"); }
# qjoin: qline as one command line, a line break read as ";" unless the line ends in | && || or a backslash; hasj tests it.
qjoin=$(printf '%s\n' "$qline" | awk '{ l = $0; sub(/\\[[:space:]]*$/, "", l); if (NR > 1) o = o (p ~ /(\||&&|\\)[[:space:]]*$/ ? " " : "; "); o = o l; p = $0 } END { print o }')
hasj() { grep -Eiq -- "$1" < <(printf '%s' "$qjoin"); }
# qtop: qjoin with the inside of $(…), ${…} and backticks read as S, so an echo inside a substitution closes nothing; hastop tests it, case-sensitive.
qtop=$(printf '%s' "$qjoin" | awk '{ s = $0; n = length(s); o = ""; dep = 0; bt = 0
  for (i = 1; i <= n; i++) { c = substr(s, i, 1); d = substr(s, i, 2)
    if (bt) { if (c == "\140") bt = 0; continue }
    if (dep) { if (c == dopen) dep++; else if (c == dclose) dep--; continue }
    if (c == "\140") { bt = 1; o = o "S"; continue }
    if (d == "$(" || d == "${") { dep = 1; dopen = substr(d, 2, 1); dclose = (dopen == "(") ? ")" : "}"; o = o "$S"; i++; continue }
    o = o c }
  print o }')
hastop() { grep -Eq -- "$1" < <(printf '%s' "$qtop"); }
# A runner named inside a data file's name is none (`tee pytest.log`); a script that runs one keeps its name (`node_modules/jest/bin/jest.js`).
mask_file_tokens() { printf '%s\n' "$1" | awk '{ o = ""; n = split($0, w, /[[:space:]]+/)
  for (i = 1; i <= n; i++) { t = w[i]; b = t; gsub(/^["\047(<>]+|[;)"\047|&]+$/, "", b)
    if (b ~ /\.[A-Za-z][A-Za-z0-9]*$/ && b !~ /\.(js|mjs|cjs|ts|mts|cts|sh|bash|py|rb|php|phar|pl|cmd|bat|ps1|exe)$/) t = "file"
    o = o t " " }
  print o }'; }
# grep_can_fail (awk): the member is a grep, egrep, fgrep or rg that can exit 1: no -v, --invert…, or grep's -L/--files-without-match; options read up to --, an option's argument skipped;
# its pattern (the first operand, or -e/-f/--regexp) is not match-anything: @EMPTY@, ., .*, .+, ^, $, ^.*$ and their kin (^$ can fail), and under -x/--line-regexp only the .* forms.
awk_grep='function cmdword(m,    n, w, i, c) { gsub(/^[[:space:]({!]+/, "", m); n = split(m, w, /[[:space:]]+/)
  for (i = 1; i <= n; i++) { if (w[i] ~ /^[A-Za-z_][A-Za-z0-9_]*=/ || w[i] == "command" || w[i] == "env") continue; c = w[i]; sub(/.*\//, "", c); CW = i; return c }
  CW = n + 1; return "" }
function grep_can_fail(m,    n, w, i, j, c, k, inv, x, p, got, endo, rg, g) {
  g = cmdword(m); gsub(/^[[:space:]({!]+|[[:space:])}]+$/, "", m); n = split(m, w, /[[:space:]]+/)
  if (g !~ /^(grep|egrep|fgrep|rg|zgrep|zegrep|zfgrep|ggrep)$/) return 0
  rg = (g == "rg"); inv = 0; x = 0; p = ""; got = 0; endo = 0
  for (i = CW + 1; i <= n; i++) {
    if (w[i] == "") continue
    if (!endo && w[i] == "--") { endo = 1; continue }
    if (!endo && w[i] ~ /^--./) {
      if (w[i] ~ /^--inv/ || w[i] ~ /^--files-without/) inv = 1
      else if (w[i] ~ /^--line-r/) x = 1
      else if (w[i] ~ /^--(regexp|file)=/) { if (!got) { p = substr(w[i], index(w[i], "=") + 1); got = 1 } }
      else if (w[i] ~ /^--(regexp|file)$/) { i++; if (!got) { p = w[i]; got = 1 } }
      else if (w[i] ~ /^--(max-count|context|before-context|after-context|include|exclude|exclude-dir|exclude-from|label|glob|iglob|type|type-not|max-depth|max-columns|threads|replace)$/) i++
      continue }
    if (!endo && w[i] ~ /^-./) {
      for (j = 2; j <= length(w[i]); j++) { c = substr(w[i], j, 1)
        if (c == "v" || (c == "L" && !rg)) inv = 1
        else if (c == "x") x = 1
        else if (index("efABCmdD", c) || (rg && index("gtTMjr", c))) {
          k = substr(w[i], j + 1); if (k == "") { i++; k = w[i] }
          if ((c == "e" || c == "f") && !got) { p = k; got = 1 }
          break } }
      continue }
    if (!got) { p = w[i]; got = 1 } }
  if (inv) return 0
  if (!got || p == "") return 1
  if (p == "@EMPTY@") return x
  if (x) return p !~ /^\^?\.\*\$?$/
  return p == "^$" || p == "^.$" || p !~ /^\^?(\.[*+]?)?\$?$/ }'

# real_segment: true when a guarding segment is neither an existence check, a compile/type check nor a setup word. A segment joined by && or ; guards, and so does the first member of a pipeline whose last member is a grep that can fail (grep_can_fail; not a negated pipeline), an echo or printf head handing over to the next member that is no pass-through filter (cat, tee, sed, tr, head, tail, sort, uniq, cut, wc, awk, jq, a grep); no other pipeline member does, and no || fallback does, group included (the segments of (…) or {…} after || stay fallback). Read on qline.
real_segment() {
  local seg kind
  while IFS= read -r seg; do
    kind=${seg%%:*}; seg=${seg#*:}
    seg=$(printf '%s' "$seg" | sed -e 's/^[[:space:]({]*//' -e 's/[[:space:])}]*$//')
    [ -n "$seg" ] || continue
    case "$kind" in O|P|L) continue ;; esac   # A and G guard
    printf '%s' "$seg" | grep -Eiq -- '^(test[[:space:]]+-[fed]|\[[[:space:]]+-[fed]|ls|cd|pushd|popd|export|set|unset|source|\.|echo|printf|exit|return|true|false|:|go[[:space:]]+build)([[:space:]]|$)|tsc[^|;&]*--noemit|-fsyntax-only' || return 0
  done < <(printf '%s' "$qline" | awk "$awk_grep"'
    function passthru(s) { sub(/^[[:space:]({]+/, "", s); return s ~ /^(cat|tee|sed|tr|head|tail|sort|uniq|cut|wc|awk|jq|grep|egrep|fgrep|rg)([[:space:]]|$)/ }
    function endpipe() { if (pc == "A" && grep_can_fail(seg) && pf !~ /^[[:space:]({]*!/) print "G:" pf; pc = "" }
    { s = $0; n = length(s); t = "A"; seg = ""; grp = 0; i = 1; pc = ""; pf = ""
    # kinds: A guards; O a || fallback (a group opened right after || stays O until it closes); L left of a pipe; P right of a pipe;
    # G repeats the first member of a pipeline that opened in an A context and ends in grep or rg
    while (i <= n) { c = substr(s, i, 1); d = substr(s, i, 2)
      if (grp > 0 && (c == "(" || c == "{")) { grp++; i++ }
      else if (grp > 0 && (c == ")" || c == "}")) { grp--; i++ }
      else if (grp == 0 && t == "O" && (c == "(" || c == "{") && seg ~ /^[[:space:]]*$/) { grp = 1; i++ }
      else if (d == "&&" || d == "||" || c == ";" || c == "|") {
        p1 = (c == "|" && d != "||")
        k = grp > 0 ? "O" : (p1 ? "L" : t); print k ":" seg
        if (grp == 0 && p1 && t != "P") { pc = t; pf = seg }
        else if (grp == 0 && p1 && pf ~ /^[[:space:]({]*(echo|printf)([[:space:]]|$)/ && !passthru(seg)) pf = seg
        if (grp == 0 && !p1 && t == "P") endpipe()
        seg = ""
        if (grp == 0) t = (d == "&&" || c == ";") ? "A" : (d == "||" ? "O" : "P")
        i += (d == "&&" || d == "||") ? 2 : 1 }
      else { seg = seg c; i++ } }
    print (grp > 0 ? "O" : t) ":" seg
    if (grp == 0 && t == "P") endpipe() }')
  return 1
}

# A closed jest-matcher list, not `\.to[a-z]+`: the wildcard matched `.toString` and passed a bare `require(...).toString()`.
assert_re='assert|expect|throw|===|!==|\.to(Be|Equal|Contain|Match|Throw|Have|Strict|Return|Close|Greater|Less|Instance|Satisfy)|console\.assert|process\.exit\([[:space:]]*([^0)[:space:]]|0[[:space:]]*[^)[:space:]])|process\.exitCode[[:space:]]*=[[:space:]]*[1-9]|exit\([1-9]|==[[:space:]]*[0-9]|!=[[:space:]]|-eq[[:space:]]|[[:space:]]status[[:space:]]'
# A line is guarded when it asserts, or when some segment is a real command (real_segment); the old bare `&&` passed `test -f a && tsc --noEmit`.
guarded() { has 'assert|expect' || real_segment; }

# 1) always-true — the trailing boundary is any non-word char, so `cmd || true;`, `(cmd || true)` or `"npm test || true"` cannot slip past. `|| exit 0`, `; exit 0`, `|| return 0`, `|| echo …`
#    (no `false`, `exit N` or `return N` run after it, outside quotes) and a closing `; echo …` outside a substitution (the line exits with echo's 0, unless set -e, set -o errexit
#    or a failure exit — `exit N`, `return N`, `false` as a command — stops it first) neuter the status the same way.
if has '(\|\|[[:space:]]*((/usr)?(/bin/)?true|:)|;[[:space:]]*(true|:))([^[:alnum:]_]|$)' \
   || has '(\|\||;)[[:space:]]*(exit|return)[[:space:]]+0([^[:alnum:]_]|$)' \
   || { has '\|\|[[:space:]]*(echo|printf)([[:space:]]|$)' && ! hasq '(;|&&)[[:space:]]*(false|(exit|return)[[:space:]]+[1-9])([^[:alnum:]_]|$)'; } \
   || { hastop ';[[:space:]]*(echo|printf)([[:space:]][^;&|]*)?$' \
        && ! hastop '(^|[;&|{(![:space:]])(set|bash)[[:space:]]+(-[a-z]*e[a-z]*|-o[[:space:]]+errexit)([[:space:];]|$)' \
        && ! hastop '(^|[;&|{(!]|then|else|do)[[:space:]]*((exit|return)[[:space:]]+[1-9]|false([[:space:];&|)}]|$))'; }; then
  weak "always-true: '|| true' / '; true' / '|| :' / '|| exit 0' / '|| echo' / a closing '; echo' neuters the exit status"
fi

# 2) existence-only — `test -f/-e/-d`, `[ -f ]` or `ls` as the whole check, unless a real assertion (&&/grep) follows.
if has '^[[:space:]]*(test[[:space:]]+-[fed][[:space:]]|\[[[:space:]]+-[fed][[:space:]]|ls([[:space:]]|$))' \
   && ! guarded; then
  weak "existence-only: test -f/-e/-d, [ -f ], or ls proves a path exists, not that behavior works"
fi

# 3a) project-references NOTE, never a block (a guess from the current directory's tsconfig.json); before 3) so a compile-only line says why it is worse.
if has 'tsc[^|;&]*--noemit' && [ -f tsconfig.json ] \
   && grep -Eq '"files"[[:space:]]*:[[:space:]]*\[[[:space:]]*\]' tsconfig.json \
   && grep -Eq '"references"[[:space:]]*:' tsconfig.json; then
  printf 'verify-teeth: NOTE project-references root here (files: [] + references): `tsc --noEmit` type-checks NOTHING and exits 0 — use `tsc -b`\n' >&2
fi

# 3) compile-only — compiles/type-checks, as the whole check.
if has '(tsc[^|;&]*--noemit|-fsyntax-only|^[[:space:]]*go[[:space:]]+build([[:space:]]|$))' \
   && ! guarded; then
  weak "compile-only: compiles/type-checks but runs no assertion (on a files:[] + references root, nothing at all)"
fi

# 4) require-only / import-only — a bare load with nothing asserted.
if has 'node[[:space:]]+-e' && has 'require[[:space:]]*\(' && ! has "$assert_re"; then
  weak "require-only: require() loads a module but asserts nothing about behavior"
fi
if has 'python[0-9]?[[:space:]]+-c' && has '(^|[^._a-z])import[[:space:]]' && ! has "$assert_re"; then
  weak "import-only: import succeeds but asserts nothing about behavior"
fi

# 5) bare-suite-pass — a test runner with no named test and no assertion clause.
runner_re='npm[[:space:]]+(run[[:space:]]+)?test|yarn[[:space:]]+test|pnpm[[:space:]]+(run[[:space:]]+)?test|(^|[^a-z])pytest|(^|[^a-z])jest|(^|[^a-z])vitest|(^|[^a-z])mocha|go[[:space:]]+test|rspec|cargo[[:space:]]+test|(^|[^a-z])mvnw?([[:space:]]|$)|(^|[^a-z])gradlew?([[:space:]]|$)|dotnet[[:space:]]+test|sbt[[:space:]]+test|bazel[[:space:]]+test|(^|[^a-z])ctest([[:space:]]|$)|php[[:space:]]+artisan[[:space:]]+test|(^|[^a-z])pest|(^|[^a-z])phpunit|composer[[:space:]]+test|bun[[:space:]]+test|deno[[:space:]]+test|(^|[^a-z])nx[[:space:]]+(run[[:space:]]+[a-z0-9:_-]+:)?test|turbo[[:space:]]+(run[[:space:]]+)?test|rake[[:space:]]+test|rails[[:space:]]+test|mix[[:space:]]+test|swift[[:space:]]+test|(flutter|dart)[[:space:]]+test|make[[:space:]]+test|(^|[^a-z])(tox|nox|behat|phpspec|codecept)([[:space:]]|$)|playwright[[:space:]]+test|cypress[[:space:]]+run'
named_re='--grep|--tests[[:space:]=]|-dtest=|--filter[[:space:]=]|-run[[:space:]]|-run=|::[a-z_]|_test\.|\.test\.|\.spec\.|test_[a-z]|--spec[[:space:]=]|\.cy\.|\.feature|spec\.php|(dart|flutter)[[:space:]]+test.*--(plain-)?name[[:space:]=]'
# A short selector flag is case-sensitive: `docker exec -T` (no tty) is not `-t` (a test name), and `-E` is not `-e`; the name after -e may start in any case only when a quoted name closes before any `=` (`-e CI=true` and `-e "APP_ENV=testing"` are environment flags). Which text the flags are read in: flagline, below.
named_flag_re='(^|[[:space:]])(-k|-t|-g)[[:space:]]|(^|[[:space:]])-e[[:space:]]+(["'\''][A-Za-z][^"'\''=]*["'\'']|[a-z])'
clause_re='assert|including|expects?[[:space:]]|verif(y|ies|ying)|(^|[^[:alnum:]_])observ'
# make test-<x> and nox -s <x> name a test only when <x> is no suite word; a Codecept class ends in Cest/Cept (case-sensitive: "codecept" holds "ecept").
named_target() {
  local t p named=0
  t=$(printf '%s' "$line" | sed -nE 's/.*(make[[:space:]]+test[-_:.]|nox[[:space:]].*-s[[:space:]]+)([A-Za-z0-9_.:-]+).*/\2/p')
  t=${t%%$'\n'*}
  [ -n "$t" ] || return 1
  # any part of the target that is a suite word or a number (a version) makes it a suite, not a test;
  # an area or tool word (api, mypy) makes it one only when no other part names a test (make test-api-refund names one)
  for p in $(printf '%s' "$t" | tr 'A-Z' 'a-z' | tr '_.:-' '    '); do
    case "$p" in
      all|unit|units|integration|e2e|ci|full|test|tests|lint|check|fast|slow|default|coverage|cov|race|short|long|smoke|functional|acceptance|system|[0-9]*) return 1 ;;
      api|web|ui|frontend|backend|server|client|db|database|models|mypy|pyright|pytype|typecheck|types|typing|flake8|ruff|pylint|black|isort|format|fmt|docs|doc|build|style|security|bandit|safety|bench|benchmark|perf|regression|quick|local|py[0-9]*|pypy*|python[0-9]*) ;;
      *) named=1 ;;
    esac
  done
  [ "$named" = 1 ]
}
# Selector flags are read only in a segment (split on && || ;) that holds a runner, cut at its first pipe and read from the runner on: `| grep -e`, `&& sort -k` and
# `docker exec -t` belong to other commands, a runner inside a file name (`tee pytest.log`) is none, and tox and nox own their flags up to `--`. A quoted | ; or && splits nothing (rspec -e "a|b").
flagline=$(printf '%s' "$line" | awk '{ s = $0; n = length(s); seg = ""; q = ""; cut = 0
  for (i = 1; i <= n; i++) { c = substr(s, i, 1); d = substr(s, i, 2)
    if (q != "") { if (c == q) q = ""; if (!cut) seg = seg c; continue }
    if (c == "\"" || c == "\047") { q = c; if (!cut) seg = seg c; continue }
    if (d == "&&" || d == "||") { print seg; seg = ""; cut = 0; i++; continue }
    if (c == ";") { print seg; seg = ""; cut = 0; continue }
    if (c == "|") { cut = 1; continue }
    if (!cut) seg = seg c }
  print seg }' | while IFS= read -r seg; do
    b=$(mask_file_tokens "$seg"); low=$(printf '%s' "$b" | tr 'A-Z' 'a-z')
    pre=$(printf '%s' "$low" | sed -E "s/($runner_re).*//")
    [ "$pre" != "$low" ] || continue
    r=${b:${#pre}}
    if printf '%s' "$r" | grep -Eiq -- '^[^a-z]?(tox|nox)([[:space:]]|$)'; then
      case "$r" in (*' -- '*) r=${r#*' -- '} ;; (*) r="" ;; esac   # arms open with ( for bash 3.2, which reads a $(…) body as text
    fi
    printf '%s\n' "$r"
  done)
named() { has "$named_re" || grep -Eq -- "$named_flag_re" < <(printf '%s' "$flagline") || hascs '[A-Za-z0-9]Ce(st|pt)([^A-Za-z0-9]|$)' || named_target; }
# clause words are read outside path-like tokens: `./internal/observability/...` names a directory, not an observable.
if grep -Eiq -- "$runner_re" < <(mask_file_tokens "$line") && ! named && ! has_np "$clause_re"; then
  weak "bare-suite-pass: test runner with no named test (-k/-t/--tests/-Dtest=/file) or asserts/including clause"
fi

# 5b) always-true — a runner piped into a pass-through filter (cat, tee, head, tail, sort, uniq, cut, sed, tr, wc, …) or a grep that cannot fail: the pipeline
#     exits with that member's status, not the suite's. A (…) or {…} group is one member. Not when the last member can judge the output (jq -e, awk, a script),
#     the pipeline sits inside $(…), ${…} or backticks, a later && or ; segment checks something (no pass-through filter, setup word or grep that cannot fail), or the line
#     sets -o pipefail or reads PIPESTATUS. After bare-suite-pass, so a bare runner keeps that reason.
if ! has '-[A-Za-z]*o[[:space:]]+pipefail|PIPESTATUS\['; then
  while IFS='	' read -r before last; do
    if grep -Eiq -- "$runner_re" < <(mask_file_tokens "$before"); then
      weak "always-true: a test runner piped into '$last' exits with $last's status, not the suite's — drop the pipe, end it in a grep that can fail, or set -o pipefail"
    fi
  done < <(printf '%s' "$qjoin" | awk "$awk_grep"'
    function lastm(k,   t) { t = mem[k, nm[k]]; return t }
    function passw(w) { return w ~ /^(cat|tee|head|tail|sort|uniq|cut|sed|tr|wc|less|more|column|fold|paste|nl|rev|tac|fmt|expand|unexpand|strings|xxd|od)$/ }
    function isgrep(w) { return w ~ /^(grep|egrep|fgrep|rg|zgrep|zegrep|zfgrep|ggrep)$/ }
    function hides(k,   w) { if (nm[k] < 2) return 0; w = cmdword(lastm(k)); if (isgrep(w)) return !grep_can_fail(lastm(k)); return passw(w) }
    function setupseg(k,   m) { m = mem[k, 1]; sub(/^[[:space:]({!]+/, "", m)
      return m ~ /^(test[[:space:]]+-[fed]|\[[[:space:]]+-[fed]|(ls|cd|pushd|popd|export|set|unset|source|\.|echo|printf|exit|return|true|false|:|sleep)([[:space:]]|$))/ || tolower(m) ~ /tsc[^|;&]*--noemit/ }
    function checks(k,   w) { w = cmdword(lastm(k)); if (w == "") return 0; if (isgrep(w)) return grep_can_fail(lastm(k)); return !passw(w) && !(nm[k] == 1 && setupseg(k)) }
    { s = $0; n = length(s); ns = 1; nm[1] = 1; mem[1, 1] = ""; op[1] = ""; dep = 0; bt = 0; grp = 0
      for (i = 1; i <= n; i++) { c = substr(s, i, 1); d = substr(s, i, 2)
        if (bt) { if (c == "\140") bt = 0; continue }
        if (c == "\140") { bt = 1; continue }
        if (dep) { if (c == dopen) dep++; else if (c == dclose) dep--; continue }
        if (d == "$(" || d == "${") { dep = 1; dopen = substr(d, 2, 1); dclose = (dopen == "(") ? ")" : "}"; i++; continue }
        if (c == "(" || c == "{") grp++
        else if ((c == ")" || c == "}") && grp > 0) grp--
        else if (grp == 0 && (d == "&&" || d == "||" || c == ";")) { ns++; nm[ns] = 1; mem[ns, 1] = ""; op[ns] = (c == ";") ? ";" : d; if (c != ";") i++; continue }
        else if (grp == 0 && c == "|") { nm[ns]++; mem[ns, nm[ns]] = ""; if (substr(s, i + 1, 1) == "&") i++; continue }
        mem[ns, nm[ns]] = mem[ns, nm[ns]] c }
      for (k = 1; k <= ns; k++) {
        if (!hides(k)) continue
        guard = 0; for (j = k + 1; j <= ns; j++) if (op[j] != "||" && checks(j)) guard = 1
        if (guard) continue
        pre = ""; for (j = 1; j < nm[k]; j++) pre = pre mem[k, j] " | "
        printf "%s\t%s\n", pre, cmdword(lastm(k)) } }')
fi

# 6) migration-run-only — its own reason, since bare-suite-pass would misname a migration runner.
migrate_re='artisan[[:space:]]+migrate|alembic[[:space:]]+upgrade|db:migrate|migrate[[:space:]]+up|goose[[:space:]]+up|flyway[[:space:]]+migrate|knex[[:space:]]+migrate|prisma[[:space:]]+migrate[[:space:]]+deploy'
if has "$migrate_re" && ! named && ! has_np "$clause_re"; then
  weak "migration-run-only: migration command with no assertion about the resulting schema or data"
fi

# 7) ui-static-only — WARN, never a block: the lint cannot know whether the repo has a JS or browser test runner.
if [ "$mode" = "card" ]; then
  ui_path_re='(^|/)(views|pages|components)/(.*/)?[^/]+\.(tsx|jsx|vue|svelte|blade\.php)$'
  ui_file=$(grep -E '^[[:space:]]*<file[[:space:]].*mode="(edit|create)"' "$value" 2>/dev/null \
    | grep -Eo 'path="[^"]*"' | sed -e 's/^path="//' -e 's/"$//' \
    | grep -Eiv '(\.test|\.spec)\.|(^|/)__tests__/' | grep -Ei -- "$ui_path_re" || true)
  ui_file=${ui_file%%$'\n'*}
  browser_re='playwright|cypress|artisan[[:space:]]+dusk|webdriverio|(^|[^a-z])wdio|testcafe|nightwatch|test-storybook|--browser'
  if [ -n "$ui_file" ] && ! has "$runner_re" && ! has "$browser_re"; then
    static_head='^(cd|grep|egrep|rg|wc|test|\[|ls|cat|head|tail|echo|stat|find|diff|tsc|vue-tsc|svelte-check|eslint|biome|oxlint|stylelint|prettier|phpstan|psalm|pint|php-cs-fixer|rector)([[:space:]]|$)'
    static_framework='^(npx[[:space:]]+)?(vite|next|nuxt|nuxi|astro)[[:space:]]+(build|lint|typecheck|check)([[:space:]]|$)'
    static_script='^(npx|bunx|pnpm([[:space:]]+(exec|dlx|run))?|yarn([[:space:]]+run)?|npm[[:space:]]+run(-script)?|bun[[:space:]]+(run|x)|composer([[:space:]]+(run|run-script|exec))?|(\./)?vendor/bin/|(\./)?node_modules/\.bin/)[[:space:]]*[a-z0-9:_./-]*(type|lint|check|build|format|tsc|stan|psalm|pint|prettier|eslint|biome)[a-z0-9:_./-]*([[:space:]]|$)'
    all_static=1; segs=0
    while IFS= read -r seg; do
      seg=$(printf '%s' "$seg" | sed -e 's/^[[:space:](]*//' -e 's/[[:space:])]*$//')
      [ -n "$seg" ] || continue
      segs=$((segs + 1))
      printf '%s' "$seg" | grep -Eiq -- "$static_head|$static_framework|$static_script" || { all_static=0; break; }
    done < <(printf '%s' "$line" | sed -e "s/'[^']*'//g" -e 's/"[^"]*"//g' | awk '{ gsub(/&&|\|\||;|\|/, "\n"); print }')
    if [ "$all_static" = 1 ] && [ "$segs" -gt 0 ]; then
      walk_note="the card's <walk> line is the only look at it"
      grep -Eq '<walk([[:space:]>]|$)' "$value" 2>/dev/null || walk_note="add a <walk> line (surface, 1280/375, state) — this card has none"
      printf 'verify-teeth: WARN ui-static-only: %s is UI and this verify is type-check/lint/build/grep only — it proves the markup exists, not that it renders or behaves. Name a component or browser test if the repo has a runner; otherwise %s\n' "$ui_file" "$walk_note" >&2
      record_run warn
      exit 0
    fi
  fi
fi

# No known-weak form matched: the line names something specific enough to pass.
record_run pass
exit 0
