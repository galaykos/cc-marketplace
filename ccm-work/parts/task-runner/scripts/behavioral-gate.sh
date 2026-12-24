#!/usr/bin/env bash
# behavioral-gate.sh — completion gate: maps touched files to test runners, runs the artifact's own tests under a cap with per-runner empty-detection, FAILs a red suite (failing-suite) and a needs-coverage run with no runnable own-test, smokes --entrypoint (never in place of a suite) and --differential flags. Exit 0 covered or no-executable-surface, 2 fail, 3 usage (an empty-output regex grep -E cannot read, or one matching an empty line and ordinary text, included) or refusal to run.
# Misses: a wrapper (a package.json script, --runner, --runner-for) exiting 0 over a red run reads covered when no line is a runner's own red summary (wrapped_red's list): jest's FAIL <file> line or a bare "1 failed", a shell harness's count, a line prefix other than docker compose's, a [tag], a:b: or pnpm's, parallel jobs' lines mixed inside a form of two lines (mocha, rspec, bun, Playwright), a red pytest -q run before a green pytest -q -s; a runner the gate starts itself that exits 0 over one (Surefire's testFailureIgnore, Gradle's ignoreFailures) reads covered, pytest and PHPUnit excepted; a green run reads failing-suite when a test prints such a whole line, a wrapper (or Gradle's test-retry) reruns a red run to green, vitest is told to ignore unhandled errors, or pytest echoes a pytester session run under another --basetemp or (py runner only) with -q; an opaque file (a .sh) beside a resolved runner is never run itself; --isolate tests HEAD (not uncommitted edits) and links vendor/ and node_modules/ from the live tree, so a suite writing there and Composer-autoloaded app classes are live; a --runner empty-output regex that never matches an empty run reads it green, and a broad one that misses an empty line (.) reads every run empty-suite; green Gradle prints no count; pytest's stats reader loses a red part on a voided line, and a red count before a two-word kind, which reads covered unless an F letter or a FAILED/ERROR line names it; a non-zero exit after every test passed (a coverage threshold, a chained linter) reads failing-suite, logged as naming no failing test.
# Why, limits, history: rationale/derivations/plugin-task-runner.md § plugins/task-runner/scripts/behavioral-gate.sh

set -euo pipefail
# Under pipefail a reader that stops early (grep -q, head, an awk exit) never reads a pipe of runner output: past a pipe buffer the writer dies of SIGPIPE (141) and the test reads false. Test captured text with text_grep, a pipe whose reader drains the rest: no SIGPIPE, no temp file (a here-string) and no /dev/fd (a process substitution).
text_grep() { local t="$1"; shift; printf '%s\n' "$t" 2>/dev/null | { r=0; grep "$@" || r=$?; cat > /dev/null; exit "$r"; }; } # text_grep <text> <grep args...>

PROG=behavioral-gate
BG_RECORD_DIR=
log()   { printf '%s: %s\n' "$PROG" "$*" >&2; }
usage() { printf '%s: usage error: %s\n' "$PROG" "$1" >&2; exit 3; }
# Plugins before 2026-11-14 kept run state in .claude/task-runner/: copied once while the new dir is absent, never iso/ (git worktrees), the old dir left as it was.
tr_state_dir() {
  local new="$1/.cc-artifacts/task-runner" old="$1/.claude/task-runner" tmp="$1/.cc-artifacts/.task-runner.$$" e
  if [ ! -d "$new" ] && [ -d "$old" ] && mkdir -p "$tmp" 2>/dev/null; then
    for e in "$old"/* "$old"/.[!.]*; do
      [ -e "$e" ] && [ "${e##*/}" != iso ] || continue
      cp -Rp "$e" "$tmp/" 2>/dev/null || :
    done
    [ -d "$new" ] || mv "$tmp" "$new" 2>/dev/null || :
    rm -rf "$tmp"
  fi
  printf '%s\n' "$new"
}

# bg_record: what this script concluded for HEAD, which ccm-guard's Stop gate checks gate-pass.json against; armed by the bg dir existing, written on every exit path, never fatal.
bg_record() { # bg_record <verdict-label> [runners]
  # --record-dir names the live repo's bg dir; the default is the git toplevel, never $(pwd) (a disposable checkout, a subdirectory).
  bg_dir="${BG_RECORD_DIR:-${live_top:-$(pwd)}/.cc-artifacts/task-runner/bg}"
  [ -d "$bg_dir" ] && [ -w "$bg_dir" ] || return 0
  command -v git >/dev/null 2>&1 || return 0
  bg_head=$(git rev-parse HEAD 2>/dev/null) || return 0
  printf '{"head":"%s","verdict":"%s","runners":"%s"}\n' \
    "$bg_head" "$1" "${2:-}" > "$bg_dir/bg-$bg_head.json" 2>/dev/null || true
  return 0
}

# 1800 s turns a hang into a verdict, it does not bound a healthy suite; entrypoint probes keep 60 s: a hung --help is a crash.
TIMEOUT_SECS="${BEHAVIORAL_GATE_TIMEOUT:-1800}"
case "${TIMEOUT_SECS%[smhd]}" in '' | *[!0-9]*) usage "BEHAVIORAL_GATE_TIMEOUT must be whole seconds, or with an s, m, h or d suffix (got: $TIMEOUT_SECS)" ;; esac
case "$TIMEOUT_SECS" in
  *m) TIMEOUT_SECS=$((10#${TIMEOUT_SECS%m} * 60)) ;;
  *h) TIMEOUT_SECS=$((10#${TIMEOUT_SECS%h} * 3600)) ;;
  *d) TIMEOUT_SECS=$((10#${TIMEOUT_SECS%d} * 86400)) ;;
  *)  TIMEOUT_SECS=$((10#${TIMEOUT_SECS%s})) ;;
esac
PROBE_SECS=60
[ "$TIMEOUT_SECS" -lt "$PROBE_SECS" ] && PROBE_SECS="$TIMEOUT_SECS"
# Whole-gate cap inside the host's 2 h stop of a background Bash call, which leaves no verdict. SECONDS reset: an inherited value starts the clock early; 10#: a leading zero reads as octal.
SECONDS=0
TOTAL_SECS="${BEHAVIORAL_GATE_TOTAL:-6600}"
case "$TOTAL_SECS" in '' | *[!0-9]*) usage "BEHAVIORAL_GATE_TOTAL must be whole seconds (got: $TOTAL_SECS)" ;; esac
TOTAL_SECS=$((10#$TOTAL_SECS))

run_with_timeout() {
  local secs="$1" bin rc t0=$SECONDS; shift
  for bin in timeout gtimeout; do
    command -v "$bin" >/dev/null 2>&1 || continue
    # -k: a suite ignoring TERM holds timeout past its cap; the KILL exits 137, a timeout when it lands at the cap.
    if "$bin" -k 1 1 true >/dev/null 2>&1; then "$bin" -k 10 "$secs" "$@"; else "$bin" "$secs" "$@"; fi
    rc=$?
    [ "$rc" = 137 ] && [ $((SECONDS - t0)) -ge "$secs" ] && rc=124
    return "$rc"
  done
  if command -v perl >/dev/null 2>&1; then
    perl -e '
      my $s = shift @ARGV;
      my $pid = fork();
      defined $pid or exit 127;
      if ($pid == 0) { exec @ARGV or exit 127; }
      local $SIG{ALRM} = sub { kill "TERM", $pid; sleep 1; kill "KILL", $pid; exit 124; };
      alarm $s; waitpid($pid, 0); my $st = $?; alarm 0;
      exit($st & 127 ? 128 + ($st & 127) : $st >> 8);
    ' "$secs" "$@"; return $?
  fi
  log "no timeout facility (timeout/gtimeout/perl) — running WITHOUT a hard cap"
  "$@"; return $?
}

CHANGED=()
ENTRYPOINTS=()
DIFFERENTIALS=()
CUSTOM_RUNNERS=()
ISOLATE=0; IN_PLACE=0
# A path-list file expands to its lines: read as one changed .txt it would classify as doc and record no-executable-surface with nothing run.
list_file() { # list_file <tok>: 0 when tok is a path-list file
  local l n=0 hit=0
  [ -f "$1" ] || return 1
  case "$1" in *.txt|*.lst|*.list) : ;; *) return 1 ;; esac
  git ls-files --error-unmatch -- "$1" >/dev/null 2>&1 && return 1
  while IFS= read -r l || [ -n "$l" ]; do
    [ -n "$l" ] || continue
    case "$l" in *[[:space:]]*) return 1 ;; esac
    n=$((n + 1)); [ -e "$l" ] && hit=1
  done < "$1"
  [ "$n" -gt 0 ] && [ "$hit" = 1 ]
}
add_changed() {
  local raw="$1" tok l _o="$IFS"
  set -f; IFS=$' \t\n'
  for tok in $raw; do
    [ -n "$tok" ] || continue
    if [ "${tok#@}" != "$tok" ] && [ ! -e "$tok" ]; then
      [ -f "${tok#@}" ] || usage "--changed $tok: no such list file"; tok=${tok#@}
    elif ! list_file "$tok"; then
      CHANGED+=("$tok"); continue
    fi
    while IFS= read -r l || [ -n "$l" ]; do [ -n "$l" ] && CHANGED+=("$l"); done < "$tok"
    log "changed: read paths from list file $tok"
  done
  IFS="$_o"; set +f
}
check_spec() { # check_spec <flag> <spec>
  local re="${2#*::}" rc=0
  case "$2" in *"::"*) : ;; *) usage "$1 must be '<cmd>::<empty-output-regex>' (got: $2)" ;; esac
  [ -n "${2%%::*}" ] || usage "$1 command must be non-empty (got: $2)"
  [ -n "$re" ]        || usage "$1 empty-output regex must be non-empty (got: $2)"
  # grep exits 2 on a regex it cannot read, which a match test takes for no match: an empty run would read covered.
  text_grep '' -Eq -- "$re" 2>/dev/null || rc=$?
  [ "$rc" -le 1 ] || usage "$1 empty-output regex is not one grep -E can read (got: $re)"
  if [ "$rc" = 0 ] && text_grep 'zq behavioral-gate probe' -Eq -- "$re" 2>/dev/null; then
    usage "$1 empty-output regex matches an empty line and ordinary text, so almost every run would read empty-suite (got: $re)"
  fi
}
# --runner-for replaces the language's built-in runner (--runner only adds one); RF_<lang>: bash 3.2 has no assoc arrays.
set_runner_for() { # set_runner_for <lang> <spec>
  case "$1" in py|js|go|php|rs|rb|java) : ;; *) usage "--runner-for language must be one of py js go php rs rb java (got: $1)" ;; esac
  check_spec "--runner-for $1" "$2"
  printf -v "RF_$1" '%s' "$2"
}
# Only the flag sets RF_*: one inherited from the environment would replace a runner unasked.
unset ${!RF_@}
while [ $# -gt 0 ]; do
  case "$1" in
    --record-dir)     shift; [ $# -gt 0 ] || usage "--record-dir requires a value"; BG_RECORD_DIR="$1"; shift ;;
    --changed)        shift; [ $# -gt 0 ] || usage "--changed requires a value"; add_changed "$1"; shift ;;
    --changed=*)      add_changed "${1#--changed=}"; shift ;;
    --entrypoint)     shift; [ $# -gt 0 ] || usage "--entrypoint requires a value"; ENTRYPOINTS+=("$1"); shift ;;
    --entrypoint=*)   ENTRYPOINTS+=("${1#--entrypoint=}"); shift ;;
    --differential)   shift; [ $# -gt 0 ] || usage "--differential requires a value"; DIFFERENTIALS+=("$1"); shift ;;
    --differential=*) DIFFERENTIALS+=("${1#--differential=}"); shift ;;
    --runner)         shift; [ $# -gt 0 ] || usage "--runner requires a value"; check_spec --runner "$1"; CUSTOM_RUNNERS+=("$1"); shift ;;
    --runner=*)       check_spec --runner "${1#--runner=}"; CUSTOM_RUNNERS+=("${1#--runner=}"); shift ;;
    --runner-for)     shift; [ $# -ge 2 ] || usage "--runner-for requires <lang> '<cmd>::<empty-output-regex>'"; set_runner_for "$1" "$2"; shift 2 ;;
    --isolate)        ISOLATE=1; shift ;;
    --in-place)       IN_PLACE=1; shift ;;
    -h|--help)   printf 'usage: %s (--isolate | --in-place) --changed <file-or-list-or-@listfile> [--changed <more>] [--entrypoint <bin>] [--differential '\''flag::with::without'\''] [--runner '\''<cmd>::<empty-regex>'\''] [--runner-for <py|js|go|php|rs|rb|java> '\''<cmd>::<empty-regex>'\''] [--record-dir <live-repo>/.cc-artifacts/task-runner/bg]\n' "$PROG" >&2
                 printf '  --runner adds a runner; --runner-for replaces that language'\''s built-in one.\n  BEHAVIORAL_GATE_TIMEOUT=<seconds> caps each suite run (default 1800; entrypoint probes: 60).\n  BEHAVIORAL_GATE_TOTAL=<seconds> caps the whole gate (default 6600); a run it cuts short is unverifiable-suite.\n  Where the host sets no limit (CLI 2.1.288+ outside -p, SDK, CI and cloud), raise it for a long suite set,\n  e.g. BEHAVIORAL_GATE_TOTAL=14400; 0 is not "no total", it cuts every run.\n  Run the gate in background Bash with timeout 7200000: a foreground call ends by 10 minutes, a background one\n  by 30 unless its timeout says more (2 h max), with no verdict.\n  --isolate works in <repo>/.cc-artifacts/task-runner/iso/ and exports BG_TREE_REL (its path from the repo root).\n' >&2; exit 3 ;;
    --*)         usage "unknown flag: $1" ;;
    *)           add_changed "$1"; shift ;;
  esac
done
[ "${#CHANGED[@]}" -gt 0 ] || usage "no --changed files given (want --changed <file-or-list>)"
[ "$ISOLATE" = 1 ] && [ "$IN_PLACE" = 1 ] && usage "--isolate and --in-place are mutually exclusive"

# Every isolation step that can fail refuses (exit 3) before anything runs; one cleanup function, as a second `trap … EXIT` replaces the first.
ISO_LIVE=""; ISO_DIR=""; ISO_TREE=""
iso_cleanup() {
  [ -n "$ISO_DIR" ] || return 0
  if [ -n "$ISO_TREE" ] && [ -n "$ISO_LIVE" ]; then
    git -C "$ISO_LIVE" worktree remove --force "$ISO_TREE" >/dev/null 2>&1 || true
  fi
  rm -rf "$ISO_DIR" 2>/dev/null || true
  [ -n "$ISO_LIVE" ] && git -C "$ISO_LIVE" worktree prune >/dev/null 2>&1
  return 0
}
iso_refuse() { log "--isolate: $1 — refusing; nothing was run"; exit 3; }

live_top=""
command -v git >/dev/null 2>&1 && live_top=$(git rev-parse --show-toplevel 2>/dev/null || true)
[ -z "$live_top" ] || tr_state_dir "$live_top" >/dev/null

if [ "$ISOLATE" = 1 ]; then
  [ -n "$live_top" ] || iso_refuse "$(pwd) is not inside a git work tree, so there is no HEAD to check out"
  ISO_LIVE=$(cd "$live_top" && pwd -P) || iso_refuse "cannot resolve the live toplevel $live_top"
  trap 'iso_cleanup' EXIT INT TERM
  ISO_ROOT="$ISO_LIVE/.cc-artifacts/task-runner/iso"
  mkdir -p "$ISO_ROOT" 2>/dev/null || iso_refuse "cannot create $ISO_ROOT"
  [ -e "$ISO_ROOT/.gitignore" ] || printf '*\n' > "$ISO_ROOT/.gitignore" || iso_refuse "cannot write $ISO_ROOT/.gitignore"
  # A tree older than a day is a dead gate's: a suite exhausting memory kills the gate before its trap runs.
  find "$ISO_ROOT" -mindepth 1 -maxdepth 1 -type d -name 'bg.*' -mtime +0 2>/dev/null | while IFS= read -r old; do
    git -C "$ISO_LIVE" worktree remove --force "$old/tree" >/dev/null 2>&1 || true
    rm -rf "$old" 2>/dev/null || true
  done
  ISO_DIR=$(mktemp -d "$ISO_ROOT/bg.XXXXXX" 2>/dev/null) || iso_refuse "mktemp -d under $ISO_ROOT failed"
  ISO_DIR=$(cd "$ISO_DIR" && pwd -P) || iso_refuse "cannot resolve the temp dir"
  git -C "$ISO_LIVE" worktree add --detach -q "$ISO_DIR/tree" HEAD >/dev/null 2>&1 \
    || iso_refuse "git worktree add $ISO_DIR/tree HEAD failed"
  ISO_TREE="$ISO_DIR/tree"
  # Verified, not assumed: a tree resolving to the live repo is the incident --isolate exists for.
  [ -d "$ISO_TREE" ] || iso_refuse "$ISO_TREE does not exist after worktree add"
  iso_top=$(git -C "$ISO_TREE" rev-parse --show-toplevel 2>/dev/null) || iso_refuse "$ISO_TREE is not a git work tree"
  iso_top=$(cd "$iso_top" && pwd -P) || iso_refuse "cannot resolve $iso_top"
  [ "$iso_top" = "$ISO_TREE" ] || iso_refuse "$ISO_TREE resolves to toplevel $iso_top, not itself"
  [ "$iso_top" != "$ISO_LIVE" ] || iso_refuse "the isolated tree resolves to the live repo $ISO_LIVE"

  if [ -n "$(git -C "$ISO_LIVE" status --porcelain --untracked-files=no 2>/dev/null)" ]; then
    log "WARN: the live tree has uncommitted changes to tracked files; the --isolate tree is HEAD $(git -C "$ISO_LIVE" rev-parse --short HEAD 2>/dev/null) without them, except PHP classes Composer autoloads, which load from the live tree through the vendor link — commit them first"
  fi
  # Relative links when the tree is at the expected depth: an absolute host path dangles in a container mounting the repo elsewhere.
  BG_TREE_REL=${ISO_TREE#"$ISO_LIVE"/}; export BG_TREE_REL
  dep_up="$ISO_LIVE"
  case "$BG_TREE_REL" in .cc-artifacts/task-runner/iso/*/tree) dep_up=../../../../.. ;; esac
  for dep in vendor node_modules; do
    if [ -d "$ISO_LIVE/$dep" ] && [ ! -e "$ISO_TREE/$dep" ]; then
      ln -s "$dep_up/$dep" "$ISO_TREE/$dep" && [ -d "$ISO_TREE/$dep" ] || iso_refuse "cannot link $dep into $ISO_TREE"
    fi
  done
  # Never the live .env (credentials). .env.dist too: Symfony's Dotenv reads it only while .env is absent.
  env_src=""
  for f in .env.example .env.dist .env.sample; do [ -f "$ISO_TREE/$f" ] && { env_src=$f; break; }; done
  if [ -n "$env_src" ] && [ ! -e "$ISO_TREE/.env" ]; then
    cp "$ISO_TREE/$env_src" "$ISO_TREE/.env" || iso_refuse "cannot write $ISO_TREE/.env"
  fi
  # An empty .env at the tree root stops a loader walking up for one (python-dotenv's find_dotenv) before the live repo's.
  if [ -e "$ISO_LIVE/.env" ] && [ ! -e "$ISO_TREE/.env" ]; then
    : > "$ISO_TREE/.env" || iso_refuse "cannot write $ISO_TREE/.env"
  fi
  # Exported, never `artisan key:generate`: it writes a .env, the command that destroyed a live key.
  if [ -f "$ISO_TREE/artisan" ] && [ -z "${APP_KEY:-}" ]; then
    APP_KEY="base64:$(head -c 32 /dev/urandom | base64 | tr -d '\n')"; export APP_KEY
  fi
  # The record belongs to the live repo, not the tree about to be deleted.
  : "${BG_RECORD_DIR:=$ISO_LIVE/.cc-artifacts/task-runner/bg}"
  # Keep the caller's position: `--changed` paths are relative to it.
  iso_rel=$(pwd -P); iso_rel=${iso_rel#"$ISO_LIVE"}
  if [ -d "$ISO_TREE$iso_rel" ]; then cd "$ISO_TREE$iso_rel"; else cd "$ISO_TREE"; fi
  log "isolate: running in $(pwd) (worktree of HEAD $(git rev-parse --short HEAD 2>/dev/null)); removed on exit"
elif [ "$IN_PLACE" = 0 ] && [ -n "$live_top" ] && [ -e "$live_top/.cc-artifacts/task-runner/active-run.json" ]; then
  log "refusing to run in $live_top: it is a registered task-runner run's LIVE tree, and a suite run here can mutate it"
  log "re-run with --isolate (the gate builds and removes its own worktree), or --in-place if cwd is already a disposable copy"
  exit 3
fi

# bg/running.pid (PID, HEAD, deadline) lets ccm-guard's Stop gate tell a running gate from none; only where bg/ exists, removed only while it names this process; a SIGKILL leaves it.
deadline=$(date +%s 2>/dev/null) || deadline=""
case "$deadline" in '' | *[!0-9]*) deadline="" ;; *) deadline=$((deadline - SECONDS + TOTAL_SECS + 60)) ;; esac
PID_FILE=""
pid_cleanup() {
  [ -n "$PID_FILE" ] && [ "$(head -n 1 "$PID_FILE" 2>/dev/null)" = "$$" ] && rm -f "$PID_FILE"
  return 0
}
pid_dir="${BG_RECORD_DIR:-${live_top:-$(pwd)}/.cc-artifacts/task-runner/bg}"
if [ -d "$pid_dir" ] && [ -w "$pid_dir" ] && [ -w "$(dirname "$pid_dir")" ]; then
  if printf '%s\n%s\n%s\n' "$$" "$(git rev-parse HEAD 2>/dev/null)" "$deadline" > "$pid_dir/running.pid" 2>/dev/null; then
    PID_FILE="$pid_dir/running.pid"
    trap 'pid_cleanup; iso_cleanup' EXIT INT TERM
  fi
fi

HAS_PY=0; HAS_JS=0; HAS_GO=0; HAS_PHP=0; HAS_RS=0; HAS_RB=0; HAS_JAVA=0; HAS_DOC=0; HAS_OPAQUE=0
for f in "${CHANGED[@]}"; do
  base="${f##*/}"; ext="${base##*.}"; [ "$ext" = "$base" ] && ext=""
  case "$ext" in
    py)                        HAS_PY=1 ;;
    js|mjs|cjs|jsx|ts|tsx)     HAS_JS=1 ;;
    go)                        HAS_GO=1 ;;
    php)                       HAS_PHP=1 ;;
    rs)                        HAS_RS=1 ;;
    rb)                        HAS_RB=1 ;;
    java|kt)                   HAS_JAVA=1 ;;
    md|json|txt|yml|yaml|tmpl) HAS_DOC=1 ;; # .tmpl: prose templates; a .sh is opaque, so a diff whose only code is shell needs a --runner
    *)                         HAS_OPAQUE=1 ;;
  esac
done
log "classify: py=$HAS_PY js=$HAS_JS go=$HAS_GO php=$HAS_PHP rs=$HAS_RS rb=$HAS_RB java=$HAS_JAVA doc=$HAS_DOC opaque=$HAS_OPAQUE (files=${#CHANGED[@]})"

runners=()
[ "$HAS_PY" = 1 ] && runners+=("py")
[ "$HAS_JS" = 1 ] && runners+=("js")
[ "$HAS_GO" = 1 ] && runners+=("go")
[ "$HAS_PHP" = 1 ] && runners+=("php")
[ "$HAS_RS" = 1 ] && runners+=("rs")
[ "$HAS_RB" = 1 ] && runners+=("rb")
[ "$HAS_JAVA" = 1 ] && runners+=("java")
# A --runner satisfies an opaque surface: the caller names the command and the output meaning it ran nothing.
ci=0
for _cr in ${CUSTOM_RUNNERS[@]+"${CUSTOM_RUNNERS[@]}"}; do
  ci=$((ci + 1)); runners+=("custom$ci")
done

if [ "${#runners[@]}" -eq 0 ]; then
  if [ "$HAS_OPAQUE" = 1 ]; then
    log "needs behavioral coverage but NO test runner resolves for the touched types"
    log "declare one with --runner '<cmd>::<empty-output-regex>' if this stack has a suite"
    log "VERDICT: no-behavioral-coverage"
    bg_record no-behavioral-coverage
    exit 2
  fi
  log "only non-executable/doc types touched (.md/.json/.txt/.yml/.yaml/.tmpl); no runner resolvable"
  log "VERDICT: no-executable-surface (honest lint-only; nothing to run)"
  bg_record no-executable-surface
  exit 0
fi

# has_file <find args>: 0 when find prints a path. Its output decides, never its exit status, which an unreadable directory before the match makes non-zero.
has_file() { [ -n "$(find "$@" -print -quit 2>/dev/null)" ]; }
py_has_tests() { has_file . -type f \( -name 'test_*.py' -o -name '*_test.py' \); }
js_has_tests() {
  has_file . -type d -name node_modules -prune -o -type f \
    \( -name '*.test.js' -o -name '*.test.mjs' -o -name '*.test.cjs' -o -name '*.test.ts' \
       -o -name '*.spec.js' -o -name '*-test.js' -o -name '*_test.js' \)
}
go_has_tests() { has_file . -type f -name '*_test.go'; }
php_has_tests() {
  has_file . -type d -name vendor -prune -o -type f \
    \( -name '*Test.php' -o -name '*_test.php' -o -path './tests/*.php' \)
}
# Loose on purpose (any #[…test…] attribute, never #[cfg(test)]): over-matching costs a cargo run, under-matching a false no-behavioral-coverage.
rs_has_tests() {
  has_file . -type d -name target -prune -o -type f -path './tests/*.rs' && return 0
  grep -rqm1 --include='*.rs' --exclude-dir=target -E '#\[[a-z_:]*test' . 2>/dev/null
}
rb_has_tests() { has_file . -type f \( -name '*_spec.rb' -o -name '*_test.rb' \); }
java_has_tests() {
  has_file . -type d \( -name build -o -name target -o -name .gradle \) -prune -o -type f \
    \( -name '*Test.java'  -o -name '*Tests.java'  -o -name '*TestCase.java' \
    -o -name '*Test.kt'    -o -name '*Tests.kt'    -o -name '*Spec.kt' \)
}

pkg_test_script() {
  [ -f package.json ] || { printf ''; return 0; }
  if command -v jq >/dev/null 2>&1; then
    jq -r '.scripts.test // empty' package.json 2>/dev/null
  elif command -v node >/dev/null 2>&1; then
    node -e 'try{const p=require("./package.json");process.stdout.write((p.scripts&&p.scripts.test)||"")}catch(e){}' 2>/dev/null
  else
    printf ''
  fi
}

# One temp dir under the EXIT trap; the $(verdict_*) subshells inherit WORKTMP but not the trap.
CAP=""; RUN_RC=0; RAW_CAP=""; TOTAL_CUT=""; WRAPPED="" # WRAPPED: set where the gate runs a command the project or the caller wrote
WORKTMP=$(mktemp -d) || { log "cannot create temp workspace (mktemp -d failed)"; exit 3; }
trap 'rm -rf "$WORKTMP"; pid_cleanup; iso_cleanup' EXIT INT TERM
run_capture() {
  local secs="$TIMEOUT_SECS" left=$((TOTAL_SECS - SECONDS))
  TOTAL_CUT=""
  if [ "$left" -lt "$secs" ]; then secs=$left; TOTAL_CUT=1; fi
  if [ "$secs" -le 0 ]; then
    log "BEHAVIORAL_GATE_TOTAL (${TOTAL_SECS}s) is spent — not starting: $*"
    CAP=""; RUN_RC=124; return 0
  fi
  [ -z "$TOTAL_CUT" ] || log "cap cut to ${secs}s: what is left of BEHAVIORAL_GATE_TOTAL (${TOTAL_SECS}s)"
  set +e
  run_with_timeout "$secs" "$@" >"$WORKTMP/cap" 2>&1
  RUN_RC=$?
  set -e
  # ANSI codes off: Pest, jest and vitest colour a file too, splitting `Tests` from its count. Probes compare raw output.
  if [ -n "${RAW_CAP:-}" ]; then CAP=$(cat "$WORKTMP/cap")
  else
    CAP=$(sed $'s/\033\\[[0-9;?]*[A-Za-z]//g' "$WORKTMP/cap")
    case "$CAP" in *'test session starts'*/pytest-of-*) CAP=$(printf '%s\n' "$CAP" | own_sessions) ;; esac
  fi
}

# A suite that ran tests and exited non-zero is red whatever its count shows, so never `covered` (TR-Q3, 2026-12-06). So is one whose wrapper exits 0 over the runner's red summary; the exit 0 of a runner the gate started itself stands, but for the red pytest's and PHPUnit's parsers read.
covered_or_red() { # covered_or_red <runner label> <kind for red_named>: reads RUN_RC from the run_capture before it
  local hit
  if [ "$RUN_RC" = 0 ]; then
    if [ -n "$WRAPPED" ] && hit=$(wrapped_red); then
      log "$1: suite RED — the wrapper exited 0 over a red run; it says: $(printf '%s\n' "$hit" | cut -c1-200)"; printf 'failing-suite\n'; return
    fi
    printf 'covered\n'; return
  fi
  if red_named "$2"; then log "$1: suite RED (exit $RUN_RC) — tests ran and at least one failed"
  else log "$1: suite RED (exit $RUN_RC) — the runner exited $RUN_RC with no failing test named; it says: $(cause_line)"; fi
  printf 'failing-suite\n'
}
# red_named <py|node|js|go|php|rs|rb|java|custom>: 0 when CAP names a failing or erroring test as that runner reports one. A coverage threshold or a linter chained after the suite names none.
red_named() {
  local re
  case "$1" in
    py)   return 1 ;; # parse_py logs a named red itself, before covered_or_red
    node) re='(^|[^[:alnum:]_])fail[[:space:]]+[1-9]|^not ok ' ;;
    js)   re='Tests:.*[1-9][0-9]*[[:space:]]+failed|Tests[[:space:]]+[1-9][0-9]*[[:space:]]+failed|[1-9][0-9]*[[:space:]]+failing|^[[:space:]]*[1-9][0-9]*[[:space:]]+fail(ed)?([^[:alpha:]]|$)|(^|[^[:alnum:]_])fail[[:space:]]+[1-9]|^not ok |^[[:space:]]*FAIL[[:space:]]' ;;
    go)   re='^[[:space:]]*--- FAIL:|^panic: test timed out|DONE [0-9]+ tests?.*[1-9][0-9]* failures?' ;;
    php)  re='Tests:.*[1-9][0-9]*[[:space:]]+failed|(Failures|Errors): [1-9]' ;;
    rs)   re='test result: FAILED|[1-9][0-9]* failed' ;;
    rb)   re='(^|[^0-9])[1-9][0-9]* (failures?|errors?)([^[:alpha:]]|$)' ;;
    java) re='(Failures|Errors): [1-9]|tests completed, [1-9][0-9]* failed|^[^>[:space:]][^>]* > .* FAILED$' ;;
    *)    re='(^|[^0-9])[1-9][0-9]* (failed|failing|failures?)([^[:alpha:]]|$)|^[[:space:]]*--- FAIL|^not ok |FAILURES!|ERRORS!|test result: FAILED' ;;
  esac
  text_grep "$CAP" -Eq -- "$re"
}
# cause_line: the last line naming fail, error or a threshold (a zero count of failures or errors is no cause), else the last line; 200 characters.
cause_line() {
  printf '%s\n' "$CAP" 2>/dev/null | awk '
    NF { l = $0; t = tolower($0)
         gsub(/(^|[^0-9])0 [a-z]*(fail|error)[a-z]*/, " ", t); gsub(/(fail|error)[a-z]*: *0([^0-9]|$)/, " ", t)
         if (t ~ /fail|error|threshold/) f = $0 }
    END { x = (f != "") ? f : l; if (x == "") print "(none)"; else print substr(x, 1, 200) }'
}

# wrapped_red: prints the first line of CAP that is a runner's own red summary, 1 with none. Any runner's, whatever the language: a wrapper runs more than one. A verdict rests on it, so each form is the whole line that runner prints, never red_named's looser words, which a test's name or its own output can hold.
wrapped_red() {
  local hit
  hit=$(printf '%s\n' "$CAP" 2>/dev/null | PY_RED_RE="$PY_RED_RE" awk '
    function red() { if (hit == "") hit = line }
    { sub(/[ \t\r]+$/, ""); line = $0
      # the prefix a wrapper puts on each line: docker compose, a task runner (web:test: ) or pnpm -r, then a bracketed tag (Maven, concurrently)
      if (!sub(/^[^ \t|]+ +\| /, "") && !sub(/^[^ \t]*[:\/][^ \t]*: /, "")) sub(/^[^ \t]*\/[^ \t:]* [^ \t]+: /, "")
      sub(/^\[[^]]+\] /, "")
      if ($0 != "") last = $0 }
    # jest: its Tests or Test Suites total
    /^(Tests|Test Suites): +([0-9]+ [a-z]+, )*[1-9][0-9]* failed, ([0-9]+ [a-z]+, )*([0-9]+ of )?[0-9]+ total$/ { red() }
    # vitest: the same, indented, and its count of errors outside a test
    /^ +(Test Files|Tests)  +[1-9][0-9]* failed( \| [0-9]+ [a-z ]+)* \([0-9]+\)$/ || /^ +Errors  +[1-9][0-9]* errors?$/ { red() }
    # mocha, Cypress: N failing right under N passing or N pending
    /^ +[1-9][0-9]* failing$/ && mocha { red() }
    { mocha = ($0 ~ /^ +[0-9]+ passing( \([^)]*\))?$/ || (mocha && $0 ~ /^ +[0-9]+ pending$/)) }
    # node --test, tape: the fail (or timed-out) total
    /^(ℹ|#) (fail|cancelled) +[1-9][0-9]*$/ || /^[ \t]*<!-- (fail|cancelled) [1-9][0-9]* -->$/ { red() }
    # TAP: a top-level not ok that is no todo or skip, in output with a plan
    /^(TAP version |1\.\.[0-9])/ { plan = 1 }
    /^not ok( |$)/ && tolower($0) !~ /# *(todo|skip)/ { if (tap == "") tap = line }
    # bun: the fail total above Ran N tests across, or its --bail line
    /^ [0-9]+ fail$/ { bun = ($1 > 0) ? line : "" }
    /^Ran [0-9]+ tests? across / { if (bun != "" && hit == "") hit = bun; bun = "" }
    /^Bailed out after [0-9]+ failures?$/ { red() }
    # Playwright: N failed, then the failed tests by name; or errors outside a test
    (pw && /^    / && index($0, "›")) || /^  [1-9][0-9]* errors? (was|were) not a part of any test/ { red() }
    { pw = ($0 ~ /^  [1-9][0-9]* failed$/) }
    # go: the package line; a --- FAIL: with no === RUN, which -v prints and a test can print under; a last line FAIL
    /^FAIL[ \t]+[^ \t]+[ \t]+([0-9.]+s|\(cached\)|\[[a-z ]+\])$/ { if (go == "") go = line }
    /^--- FAIL: [^ ]+ \([0-9.]+s\)$/ { if (gofail == "") gofail = line }
    /^=== RUN / { gorun = 1 }
    /^=== FAIL: .* \(re-run [0-9]+\)/ { n = $0; sub(/.*\(re-run /, "", n); rerun[n + 0] = line }
    # gotestsum: its DONE line, held while a rerun may follow; after one, only the failures of the last run count
    /^DONE [0-9]+ tests?[ ,]/ {
      if (held != "" && hit == "") hit = held
      held = (/[ ,][1-9][0-9]* (failures?|errors?)( |$)/) ? line : "" }
    /^DONE [0-9]+ runs, / { if (($2 - 1) in rerun) red(); held = go = gofail = ""; for (k in rerun) delete rerun[k] }
    # Pest: its Tests total; Pest 1 prints it without assertions, over its Time line
    /^ *Tests: +([0-9]+ [a-z]+, )*[1-9][0-9]* failed(, [0-9]+ [a-z]+)* \([0-9]+ assertions?\)$/ { red() }
    pest != "" && /^  Time: / { if (hit == "") hit = pest }
    { pest = ($0 ~ /^  Tests: +[1-9][0-9]* failed(, [0-9]+ [a-z]+)*$/) ? line : "" }
    # PHPUnit
    /^(FAILURES!|ERRORS!)$/ || /^Tests: [0-9]+, Assertions: [0-9]+,.* (Errors|Failures): [1-9][0-9]*[,.]/ { red() }
    # cargo test (a binary that aborts prints only the error line); nextest, which can print that total for the first try of a retried test
    /^test result: FAILED\. [0-9]+ passed; [0-9]+ failed; [0-9]+ ignored;/ { if (cargo == "") cargo = line }
    /^error: ((doc)?test failed, to rerun pass |[0-9]+ targets? failed:)/ { red() }
    /^ *Summary \[/ { nextest = 1 }
    /^ *(Summary \[[^]]*\] +)?[0-9]+(\/[0-9]+)? tests? run: [0-9]+ passed( \([^)]*\))?,( [0-9]+ [a-z ]+,)* [1-9][0-9]* (failed|timed out)/ { red() }
    # rspec: the line under Finished in; alone (| tail -1) when the output has no Finished in
    /^[0-9]+ examples?, [0-9]+ failures?(, [0-9]+ pending)?(, [0-9]+ errors? occurred outside of examples)?$/ && /[ ,][1-9][0-9]* (failures?|errors?)/ {
      if (fin) red(); else if (rspec == "") rspec = line }
    { fin = ($0 ~ /^Finished in [0-9].* \(files took /); if (fin) timed = 1 }
    # minitest, test-unit
    /^[0-9]+ (runs|tests), [0-9]+ assertions, ([1-9][0-9]* failures, [0-9]+ errors|0 failures, [1-9][0-9]* errors)/ { red() }
    # Surefire total, JUnit 4 textui (a class line ends in its time and may be a flaky first try); Gradle
    /^Tests run: [0-9]+, +Failures: [0-9]+(, Errors: [0-9]+)?(, Skipped: [0-9]+)?(, Flakes: [0-9]+)?$/ && /(Failures|Errors): [1-9]/ { red() }
    /^[0-9]+ tests? completed, [1-9][0-9]* failed(, [0-9]+ skipped)?$/ { red() }
    # pytest: its framed total
    /^=+ ([0-9]+ (subtests )?[a-z]+, )*[1-9][0-9]* (subtests )?(failed|errors?)(, [0-9]+ (subtests )?[a-z]+)* in [0-9]+(\.[0-9]+)?(s| seconds)( \([0-9:]+\))? =+$/ { red() }
    # pytest -q: the bare total; a green one after it with no progress line between is a run echoing a pytester session
    /\[ *[0-9]+%\]$/ { progress = 1 }
    $0 ~ ENVIRON["PY_RED_RE"] { if (py == "") py = line }
    /^([0-9]+ (subtests )?[a-z]+, )*[1-9][0-9]* (subtests )?(failed|errors?)(, [0-9]+ (subtests )?[a-z]+)* in [0-9]+(\.[0-9]+)?(s| seconds)( \([0-9:]+\))?$/ { if (py == "") py = line; ended = 1; progress = 0 }
    ended && /^[0-9]+ passed(, [0-9]+ (subtests )?[a-z]+)* in [0-9]/ && !/ (failed|errors?)[ ,]/ { if (progress && hit == "") hit = py; py = ""; ended = 0 }
    END {
      if (hit == "" && plan) hit = tap
      if (hit == "") hit = held
      if (hit == "") hit = go
      if (hit == "" && !gorun) hit = gofail
      if (hit == "" && last == "FAIL") hit = last
      if (hit == "" && !nextest) hit = cargo
      if (hit == "" && !timed) hit = rspec
      if (hit == "") hit = py
      if (hit != "") print hit
    }')
  [ -n "$hit" ] || return 1
  printf '%s\n' "$hit"
}
# all_red <label>: 0 when wrapped_red finds mocha's, cargo's or nextest's own red summary in CAP: a `0 passing` or `0 passed` beside it is an all-red run, not an empty one.
all_red() {
  local hit; hit=$(wrapped_red) || return 1
  case "$hit" in *[0-9]' failing' | *'test result: FAILED.'* | *'test failed, to rerun pass '* | *' target failed:' | *' targets failed:' | *' run: 0 passed, '*) ;; *) return 1 ;; esac
  log "$1: suite RED (exit $RUN_RC) — a red run, not an empty one; it says: $(printf '%s\n' "$hit" | cut -c1-200)"
}
# own_sessions: CAP on stdin without the sessions pytest's pytester runs inside a test, which -s and -rP echo: header to closing total, their rootdir under pytest's own temp dir. Dropped only when the outer session's own total follows: an inner session killed before its closing total would take the outer's for it.
own_sessions() {
  awk '
    function add(x) { buf[++n] = $0; inner[n] = x }
    function flush(drop,  i) { for (i = 1; i <= n; i++) if (!drop || !inner[i]) print buf[i]; n = mode = 0 }
    /=+ test session starts =+[ \t\r]*$/ { mode = 1; add(1); next }
    mode == 1 && /(^|[|:] |\] )rootdir: / { if ($0 ~ /\/pytest-of-[^\/]+\/pytest-[0-9]+\//) mode = 2; else flush(0) }
    mode == 2 && /(^|[|:] |\] )=+ .* in [0-9]+(\.[0-9]+)?(s| seconds).* =+[ \t\r]*$/ { add(1); mode = 3; next }
    mode == 3 && /(^|[|:] |\] )(=+ )?[0-9]+ [a-z]+.* in [0-9]+(\.[0-9]+)?(s| seconds)( \([0-9:]+\))?( =+)?[ \t\r]*$/ { flush(1) }
    mode { add(mode < 3); next }
    { print }
    END { flush(0) }'
}

verdict_py() {
  if ! py_has_tests; then
    log "pytest: no test_*.py / *_test.py present — no runnable own-test"; printf 'no-behavioral-coverage\n'; return
  fi
  if ! command -v pytest >/dev/null 2>&1; then
    log "pytest: tests present but 'pytest' not installed — cannot verify (fail-closed)"; printf 'unverifiable-suite\n'; return
  fi
  log "pytest: running 'pytest -q -p no:cacheprovider' (timeout ${TIMEOUT_SECS}s)"
  run_capture pytest -q -p no:cacheprovider
  log "pytest: exit=$RUN_RC"
  if [ "$RUN_RC" = 124 ]; then log "pytest: TIMED OUT"; printf 'unverifiable-suite\n'; return; fi
  parse_py
}

# pytest's own counts: the stats part of a line (a kind is any one word, a plugin's after pytest's own), never the prose around it, or the 'Results (Ns):' block of
# pytest-sugar and -pretty; a part right after a count item no part could start from ('job_1 failed, ') voids its line.
py_stats() {
  local s
  s=$(printf '%s\n' "$CAP" 2>/dev/null | awk '
    /^Results \([0-9]+(\.[0-9]+)?s\):[[:space:]]*$/ { b = 1; next }
    b && /^[[:space:]]+- / { next }
    b && /^[[:space:]]+[0-9]+ [a-z]+[[:space:]]*$/ { print; next }
    { b = 0; line = $0; p = 1; out = ""; skip = 0
      while (match(substr(line, p), /[0-9]+ (subtests )?[^ ,]+(, [0-9]+ (subtests )?[^ ,]+)* in [0-9]+(\.[0-9]+)?( seconds|s)/)) {
        st = p + RSTART - 1; en = st + RLENGTH; p = st + 1
        if ((st > 1 && substr(line, st - 1, 1) ~ /[A-Za-z0-9_]/) || substr(line, en, 1) ~ /[A-Za-z0-9]/) continue
        if (substr(line, 1, st - 1) ~ /[0-9]+ [^ ,]+, $/) { skip = 1; break }
        out = out substr(line, st, en - st) "\n"; p = en
      }
      if (skip) print "unreadable-count-item"; else printf "%s", out }')
  [ -n "$s" ] && printf '%s\n' "$s"
}
py_red_stats() {
  local stats
  stats=$(py_stats) || return 1
  text_grep "$stats" -Eq '(^|[^0-9])[1-9][0-9]* (subtests )?(failed|errors?)([^[:alpha:]]|$)'
}
# pytest -qq prints no stats line, so an F or E progress letter (R: a rerun) or a FAILED/ERROR line naming a test (path.py::name) is its red count; unittest prints 'FAILED (<kind>=N'.
PY_RED_RE='^[.FEsxXR]*[FE][.FEsxXR]*[[:space:]]*\[[[:space:]]*[0-9]+(%|/[0-9]+)\]|^(FAILED|ERROR) [^[:space:]]+\.py::|^FAILED \([a-z ]+=[0-9]+'
py_red_named() { text_grep "$CAP" -Eq "$PY_RED_RE"; }
# A wrapper's exit code may be its own: a count on the stats line, unittest's 'Ran N tests' or a -qq progress line shows a suite ran.
py_ran() {
  local stats; stats=$(py_stats || :)
  text_grep "$stats" -Eq '(^|[^0-9])[1-9][0-9]* (subtests )?(passed|failed)' ||
    { ! text_grep "$stats" -Fxq unreadable-count-item && text_grep "$CAP" -Eq '^Ran [1-9][0-9]* tests?|^[.FEsxXR]*[.F][.FEsxXR]*[[:space:]]*\[[[:space:]]*[0-9]+(%|/[0-9]+)\]'; }
}

# parse_<lang>: CAP and RUN_RC -> verdict, shared with --runner-for, so a replacement must show the count the built-in would (`docker exec` into a stopped container exits 1 with none).
parse_py() { # parse_py [wrapped]: a wrapper's exit code may be its own, so a count must show too
  # `pytest -qq` prints no stats line: a pass or fail letter in its progress line (`....F  [100%]`) is the count, an F or E a red test.
  case "$RUN_RC" in
    5)   printf 'empty-suite\n' ;;                                             # exit 5 = no tests collected
    0|1)
      # A wrapper can exit 0 over pytest's red summary: the stats line says red too.
      if py_red_stats; then
        log "pytest: summary reports failed tests or errors (exit $RUN_RC) — suite RED"; printf 'failing-suite\n'
      elif py_red_named; then
        log "pytest: a red test is named (exit $RUN_RC) — suite RED: $(text_grep "$CAP" -m1 -E "$PY_RED_RE" | cut -c1-200)"; printf 'failing-suite\n'
      elif [ -n "${1:-}" ] && ! py_ran; then
        log "pytest: exit $RUN_RC but no 'N passed/failed' stats line, 'Ran N tests' or progress line — cannot confirm a suite ran (fail-closed)"
        printf 'unverifiable-suite\n'
      else covered_or_red pytest py; fi ;;                                      # exit 1 with no red named: covered_or_red logs that
    *)   log "pytest: abnormal exit $RUN_RC — cannot confirm a suite ran (fail-closed)"; printf 'unverifiable-suite\n' ;;
  esac
}

verdict_js() {
  local script; script=$(pkg_test_script)
  if [ -n "$script" ]; then verdict_pkg "$script"; return; fi
  if ! js_has_tests; then
    log "node --test: no *.test.* / *_test.* present — no runnable own-test"; printf 'no-behavioral-coverage\n'; return
  fi
  if ! command -v node >/dev/null 2>&1; then
    log "node --test: tests present but 'node' not installed (fail-closed)"; printf 'unverifiable-suite\n'; return
  fi
  log "node --test: running (auto-discovery, timeout ${TIMEOUT_SECS}s)"
  run_capture node --test
  log "node --test: exit=$RUN_RC"
  if [ "$RUN_RC" = 124 ]; then log "node --test: TIMED OUT"; printf 'unverifiable-suite\n'; return; fi
  # Some node versions count an empty or skip-only file as 'tests 1': pass+fail+todo decides.
  local n_pass n_fail n_todo n_exec
  n_pass=$(printf '%s\n' "$CAP" | grep -oE 'pass[[:space:]]+[0-9]+' | grep -oE '[0-9]+$' | tail -1) || true
  n_fail=$(printf '%s\n' "$CAP" | grep -oE 'fail[[:space:]]+[0-9]+' | grep -oE '[0-9]+$' | tail -1) || true
  n_todo=$(printf '%s\n' "$CAP" | grep -oE 'todo[[:space:]]+[0-9]+' | grep -oE '[0-9]+$' | tail -1) || true
  if [ -n "$n_pass" ] || [ -n "$n_fail" ] || [ -n "$n_todo" ]; then
    n_exec=$(( ${n_pass:-0} + ${n_fail:-0} + ${n_todo:-0} ))
    if [ "$n_exec" -eq 0 ]; then
      log "node --test: pass+fail+todo=0 — suite executed nothing (empty) despite any 'tests N'"
      printf 'empty-suite\n'; return
    fi
    log "node --test: pass+fail+todo=$n_exec (>0) — coverage present"
    covered_or_red "node --test" node; return
  fi
  # Fallback when node emitted no count summary at all: the 'tests N' heuristic.
  if text_grep "$CAP" -Eq 'tests[[:space:]]+0([^0-9]|$)'; then printf 'empty-suite\n'; return; fi
  if text_grep "$CAP" -Eq 'tests[[:space:]]+[1-9][0-9]*'; then covered_or_red "node --test" node; return; fi
  log "node --test: no parseable 'tests N' summary (exit=$RUN_RC) — cannot confirm (fail-closed)"
  printf 'unverifiable-suite\n'
}

verdict_pkg() {
  local script="$1"
  # --passWithNoTests makes jest print a green "Test Suites: 1 passed" over zero tests: fail closed.
  case "$script" in
    *--passWithNoTests*)
      log "package.json test: script uses --passWithNoTests — that flag masks empty suites (fail-closed)"
      log "VERDICT: unverifiable-suite"
      printf 'unverifiable-suite\n'; return ;;
  esac
  WRAPPED=1
  log "package.json test script: [$script] — running via 'sh -c' (timeout ${TIMEOUT_SECS}s)"
  run_capture sh -c "$script"
  log "package.json test: exit=$RUN_RC"
  if [ "$RUN_RC" = 124 ]; then log "package.json test: TIMED OUT"; printf 'unverifiable-suite\n'; return; fi
  parse_js
}

parse_js() { # the package.json script's parse; a --runner-for js command is a script too
  # The count must follow jest's own 'Tests:' label: "Test Suites: 1 passed" is printed by an empty run too.
  if text_grep "$CAP" -Eiq \
      'tests[[:space:]]+[1-9]|[1-9][0-9]*[[:space:]]+passing|(^|[^A-Za-z])Tests:[[:space:]]+([0-9]+[[:space:]]+[a-z]+,[[:space:]]+)*[1-9][0-9]*[[:space:]]+(passed|failed)|^[[:space:]]*[1-9][0-9]*[[:space:]]+(pass|fail)(ed)?([^[:alpha:]]|$)|Ran [1-9][0-9]* tests?'; then
    covered_or_red js js; return
  fi
  # Anchored to jest's own 'Tests:' label: jest prints "Snapshots:   0 total" on every run.
  if text_grep "$CAP" -Eiq 'No tests found|tests[[:space:]]+0([^0-9]|$)|Tests:[[:space:]]+0[[:space:]]+total|0[[:space:]]+passing'; then
    if all_red js; then printf 'failing-suite\n'; else printf 'empty-suite\n'; fi; return
  fi
  log "js: no parseable test count in output — refusing to assume coverage (fail-closed)"
  printf 'unverifiable-suite\n'
}

verdict_go() {
  if ! go_has_tests; then
    log "go test: no *_test.go present — no runnable own-test"; printf 'no-behavioral-coverage\n'; return
  fi
  if ! command -v go >/dev/null 2>&1; then
    log "go test: tests present but 'go' not installed (fail-closed)"; printf 'unverifiable-suite\n'; return
  fi
  log "go test: running 'go test ./...' (timeout ${TIMEOUT_SECS}s)"
  run_capture go test ./...
  log "go test: exit=$RUN_RC"
  if [ "$RUN_RC" = 124 ]; then log "go test: TIMED OUT"; printf 'unverifiable-suite\n'; return; fi
  parse_go
}

parse_go() {
  # A build failure runs zero tests yet prints 'FAIL pkg [build failed]': unverifiable before the covered check.
  if text_grep "$CAP" -Eq '\[(build|setup) failed\]'; then
    log "go test: package failed to build/setup — no tests executed (fail-closed)"
    printf 'unverifiable-suite\n'; return
  fi
  # Covered before empty (one package's 'ok' beside another's '[no test files]'); result lines only: a wrapper's "--- :go:" banner is none.
  if text_grep "$CAP" -Eq \
      '^(ok|FAIL)[[:space:]]+[^[:space:]]+|^--- (PASS|FAIL|SKIP):|^(PASS|FAIL)$|^DONE [1-9][0-9]* tests?'; then
    covered_or_red "go test" go; return
  fi
  if text_grep "$CAP" -Eq 'no test files'; then printf 'empty-suite\n'; return; fi
  log "go test: no parseable result — fail-closed"; printf 'unverifiable-suite\n'
}

# Adding a language: no own test -> no-behavioral-coverage; absent runner binary -> unverifiable-suite, never a silent pass; empty checked before covered unless the runner is multi-target; unparseable output -> unverifiable-suite. skills/behavioral-gate/references/runners.md mirrors these verdicts; this script is the source of truth.

verdict_php() {
  if ! php_has_tests; then
    log "php: no *Test.php / *_test.php / tests/*.php present — no runnable own-test"; printf 'no-behavioral-coverage\n'; return
  fi
  local bin=""
  if   [ -x ./vendor/bin/pest ];     then bin=./vendor/bin/pest
  elif [ -x ./vendor/bin/phpunit ];  then bin=./vendor/bin/phpunit
  elif command -v pest    >/dev/null 2>&1; then bin=pest
  elif command -v phpunit >/dev/null 2>&1; then bin=phpunit
  fi
  if [ -z "$bin" ]; then
    log "php: tests present but neither vendor/bin/pest nor vendor/bin/phpunit is executable (fail-closed)"; printf 'unverifiable-suite\n'; return
  fi
  log "php: running '$bin' (timeout ${TIMEOUT_SECS}s)"
  run_capture "$bin"
  log "php: exit=$RUN_RC"
  if [ "$RUN_RC" = 124 ]; then log "php: TIMED OUT"; printf 'unverifiable-suite\n'; return; fi
  parse_php
}

parse_php() {
  # PHPUnit's empty signal is "No tests executed!"; Pest's is "No tests found".
  if text_grep "$CAP" -Eq 'No tests executed|No tests found'; then printf 'empty-suite\n'; return; fi
  # PHPUnit prints FAILURES! / ERRORS! only on a red run, so a wrapper's exit 0 cannot turn it green.
  if text_grep "$CAP" -Eq 'FAILURES!|ERRORS!'; then log "php: FAILURES!/ERRORS! (exit $RUN_RC) — suite RED"; printf 'failing-suite\n'; return; fi
  if text_grep "$CAP" -Eq 'OK \([1-9][0-9]* test|Tests:[[:space:]]+[1-9]'; then covered_or_red php php; return; fi
  log "php: no parseable test count in output — refusing to assume coverage (fail-closed)"
  printf 'unverifiable-suite\n'
}

verdict_rs() {
  if ! rs_has_tests; then
    log "cargo test: no tests/*.rs and no #[test] attribute present — no runnable own-test"; printf 'no-behavioral-coverage\n'; return
  fi
  if ! command -v cargo >/dev/null 2>&1; then
    log "cargo test: tests present but 'cargo' not installed (fail-closed)"; printf 'unverifiable-suite\n'; return
  fi
  log "cargo test: running 'cargo test' (timeout ${TIMEOUT_SECS}s)"
  run_capture cargo test
  log "cargo test: exit=$RUN_RC"
  if [ "$RUN_RC" = 124 ]; then log "cargo test: TIMED OUT"; printf 'unverifiable-suite\n'; return; fi
  parse_rs
}

parse_rs() {
  # A compile error runs zero tests: unverifiable before anything else, like go's '[build failed]'.
  if text_grep "$CAP" -Eq 'error\[E[0-9]+\]|error: could not compile|^error: aborting'; then
    log "cargo test: crate failed to compile — no tests executed (fail-closed)"
    printf 'unverifiable-suite\n'; return
  fi
  # Covered before empty: one 'test result:' line per target, so a 0-passed line sits beside a real one.
  if text_grep "$CAP" -Eq 'test result:.*[1-9][0-9]* passed|[1-9][0-9]* tests? run:'; then covered_or_red "cargo test" rs; return; fi
  if text_grep "$CAP" -Eq 'test result:.*\b0 passed'; then
    if all_red "cargo test"; then printf 'failing-suite\n'; else printf 'empty-suite\n'; fi; return
  fi
  log "cargo test: no parseable 'test result:' line — fail-closed"; printf 'unverifiable-suite\n'
}

verdict_rb() {
  if ! rb_has_tests; then
    log "rspec: no *_spec.rb / *_test.rb present — no runnable own-test"; printf 'no-behavioral-coverage\n'; return
  fi
  local -a cmd=()
  if   [ -f Gemfile ] && command -v bundle >/dev/null 2>&1; then cmd=(bundle exec rspec)
  elif command -v rspec >/dev/null 2>&1;                    then cmd=(rspec)
  fi
  if [ "${#cmd[@]}" -eq 0 ]; then
    log "rspec: specs present but neither 'bundle exec rspec' nor 'rspec' is available (fail-closed)"; printf 'unverifiable-suite\n'; return
  fi
  log "rspec: running '${cmd[*]}' (timeout ${TIMEOUT_SECS}s)"
  run_capture "${cmd[@]}"
  log "rspec: exit=$RUN_RC"
  if [ "$RUN_RC" = 124 ]; then log "rspec: TIMED OUT"; printf 'unverifiable-suite\n'; return; fi
  parse_rb
}

parse_rb() {
  # rspec prints one summary line per run, so '0 examples' is unambiguous and checked first.
  if text_grep "$CAP" -Eq '(^|[^0-9])0 examples'; then printf 'empty-suite\n'; return; fi
  if text_grep "$CAP" -Eq '[1-9][0-9]* examples?|[1-9][0-9]* runs?, '; then covered_or_red rspec rb; return; fi
  log "rspec: no parseable 'N examples' summary — fail-closed"; printf 'unverifiable-suite\n'
}

verdict_java() {
  if ! java_has_tests; then
    log "java/kotlin: no *Test(s).java / *Test(s).kt / *Spec.kt present — no runnable own-test"; printf 'no-behavioral-coverage\n'; return
  fi
  # --rerun-tasks: on a built tree `:test UP-TO-DATE` runs nothing. Wrappers first: a ./mvnw project is Maven whatever gradle is on PATH.
  local -a cmd=()
  if   [ -x ./gradlew ];                    then cmd=(./gradlew test --rerun-tasks)
  elif [ -x ./mvnw ];                       then cmd=(./mvnw test)
  elif command -v gradle >/dev/null 2>&1;   then cmd=(gradle test --rerun-tasks)
  elif command -v mvn >/dev/null 2>&1;      then cmd=(mvn test)
  fi
  if [ "${#cmd[@]}" -eq 0 ]; then
    log "java/kotlin: tests present but no gradlew/gradle/mvnw/mvn available (fail-closed)"; printf 'unverifiable-suite\n'; return
  fi
  log "java/kotlin: running '${cmd[*]}' (timeout ${TIMEOUT_SECS}s)"
  run_capture "${cmd[@]}"
  log "java/kotlin: exit=$RUN_RC"
  if [ "$RUN_RC" = 124 ]; then log "java/kotlin: TIMED OUT"; printf 'unverifiable-suite\n'; return; fi
  parse_java
}

parse_java() {
  if text_grep "$CAP" -Eq 'Tests run: 0|Task :[a-zA-Z:]*test NO-SOURCE|No tests found|There are no tests to run|did not discover any tests'; then
    printf 'empty-suite\n'; return
  fi
  # UP-TO-DATE ran nothing this invocation (a wrapper or init script can still skip the task): not a pass.
  if text_grep "$CAP" -Eq 'Task :[a-zA-Z:]*test UP-TO-DATE'; then
    log "java/kotlin: the test task was UP-TO-DATE — nothing executed this invocation (fail-closed)"
    printf 'unverifiable-suite\n'; return
  fi
  if text_grep "$CAP" -Eq 'Tests run: [1-9]|[1-9][0-9]* tests? completed'; then covered_or_red java/kotlin java; return; fi
  # Weak signal, stated: green Gradle prints no count, so test sources + BUILD SUCCESSFUL reads covered (runners.md names the ways past it); built-in run only.
  if [ -z "${1:-}" ] && text_grep "$CAP" -Eq 'BUILD SUCCESSFUL'; then
    log "java/kotlin: gradle printed no test counts; falling back to test-sources-exist + BUILD SUCCESSFUL (weak signal — see runners.md)"
    printf 'covered\n'; return
  fi
  [ -z "${1:-}" ] || log "java/kotlin: a --runner-for command must print a test count (Surefire's 'Tests run: N'; for Gradle, a test-logging summary line in that form)"
  log "java/kotlin: no parseable test count in output — refusing to assume coverage (fail-closed)"
  printf 'unverifiable-suite\n'
}

# The caller owns the empty signal: a regex that never matches reads an empty suite green. The gate still fails a command that never started or hung.
verdict_custom() { # verdict_custom <spec> [<lang>]
  local spec="$1" cmd="${1%%::*}" empty="${1#*::}"
  WRAPPED=1
  log "custom runner: running 'sh -c \"$cmd\"' (timeout ${TIMEOUT_SECS}s)"
  run_capture sh -c "$cmd"
  log "custom runner: exit=$RUN_RC"
  if [ "$RUN_RC" = 124 ]; then log "custom runner: TIMED OUT"; printf 'unverifiable-suite\n'; return; fi
  if [ "$RUN_RC" -eq 126 ] || [ "$RUN_RC" -eq 127 ] || [ "$RUN_RC" -ge 128 ]; then
    log "custom runner: did not start (exit $RUN_RC: not-executable/not-found/signal) — fail-closed"
    printf 'unverifiable-suite\n'; return
  fi
  if text_grep "$CAP" -Eq -- "$empty"; then
    if all_red "custom runner"; then printf 'failing-suite\n'; return; fi # `0 passing` as the regex matches an all-red run too
    log "custom runner: output matched the declared empty signal /$empty/"
    printf 'empty-suite\n'; return
  fi
  if [ -n "${2:-}" ]; then "parse_$2" wrapped; return; fi
  covered_or_red "custom runner" custom
}

verdicts=()
ci=0
for r in "${runners[@]}"; do
  rf="RF_$r"
  if [ -n "${!rf:-}" ]; then
    log "$r: --runner-for replaces the built-in runner"
    v=$(verdict_custom "${!rf}" "$r")
  else
    case "$r" in
      py) v=$(verdict_py) ;;
      js) v=$(verdict_js) ;;
      go) v=$(verdict_go) ;;
      php) v=$(verdict_php) ;;
      rs) v=$(verdict_rs) ;;
      rb) v=$(verdict_rb) ;;
      java) v=$(verdict_java) ;;
      custom*) ci=$((ci + 1)); v=$(verdict_custom "${CUSTOM_RUNNERS[$((ci - 1))]}") ;;
    esac
  fi
  verdicts+=("$r=$v")
  if [ "$v" = covered ]; then log "runner[$r]: covered"; else log "runner[$r]: FAIL ($v)"; fi
done

# Entrypoints: a --help smoke (a crash is entrypoint-error) and --differential with/without runs (no observable change is dead-affordance); a .md entrypoint is reported, never run.
SHELL_EPS=()
total_spent() { # a probe the gate total cut short proved nothing about the entrypoint: no crash label
  [ "$RUN_RC" = 124 ] && [ -n "$TOTAL_CUT" ] || return 0
  log "VERDICT: unverifiable-suite (BEHAVIORAL_GATE_TOTAL spent at $1)"
  bg_record unverifiable-suite "${verdicts[*]:-}"
  exit 2
}
smoke_entrypoints() {
  local TIMEOUT_SECS="$PROBE_SECS" RAW_CAP=1 # run_capture reads both; probes keep the short cap
  # nothing to smoke; a --differential with no shell entrypoint to run against is usage
  if [ "${#ENTRYPOINTS[@]}" -eq 0 ]; then
    [ "${#DIFFERENTIALS[@]}" -eq 0 ] || usage "--differential requires a shell --entrypoint to run against"
    return 0
  fi

  local ep
  for ep in "${ENTRYPOINTS[@]}"; do
    case "$ep" in
      *.md)
        log "entrypoint[$ep]: markdown prompt doc, not a shell binary — out of shell smoke"
        printf 'not-shell-smokable: %s -> routed to B2/review\n' "$ep" >&2
        continue
        ;;
    esac
    SHELL_EPS+=("$ep")
    log "entrypoint[$ep]: smoke probe '--help' (timeout ${TIMEOUT_SECS}s)"
    run_capture "$ep" --help
    total_spent "entrypoint[$ep]"
    log "entrypoint[$ep]: smoke exit=$RUN_RC"
    if [ "$RUN_RC" != 0 ]; then
      # A small non-zero exit that printed usage is a conventional usage exit, not a crash.
      if [ "$RUN_RC" -eq 124 ] || [ "$RUN_RC" -eq 126 ] || [ "$RUN_RC" -eq 127 ] || [ "$RUN_RC" -ge 128 ]; then
        log "entrypoint[$ep]: hard crash on invoke (exit $RUN_RC: signal/not-exec/not-found/timeout)"
        log "VERDICT: entrypoint-error ($ep)"
        bg_record entrypoint-error
        exit 2
      fi
      if text_grep "$CAP" -Eiq 'usage|help|option|--[a-z]'; then
        log "entrypoint[$ep]: exit $RUN_RC but printed usage/help — conventional usage exit, not a crash"
      else
        log "entrypoint[$ep]: errored on invoke (exit $RUN_RC) with no usage output — treating as crash"
        log "VERDICT: entrypoint-error ($ep)"
        bg_record entrypoint-error
        exit 2
      fi
    fi
  done

  [ "${#DIFFERENTIALS[@]}" -gt 0 ] || return 0
  if [ "${#SHELL_EPS[@]}" -eq 0 ]; then
    usage "--differential given but no shell (non-.md) --entrypoint to run against"
  fi

  local spec flag rest with without ep2 out_with out_without ok
  for spec in "${DIFFERENTIALS[@]}"; do
    case "$spec" in
      *"::"*"::"*) : ;;
      *) usage "--differential must be 'flag::observable-with::observable-without' (got: $spec)" ;;
    esac
    flag="${spec%%::*}"; rest="${spec#*::}"; with="${rest%%::*}"; without="${rest#*::}"
    # An empty marker makes grep -qF -- "" match every line, so an unwired flag would read observable.
    [ -n "$with" ] && [ -n "$without" ] || usage "--differential with/without markers must be non-empty (got: $spec)"
    for ep2 in "${SHELL_EPS[@]}"; do
      run_capture "$ep2" "$flag"; out_with="$CAP";    total_spent "entrypoint[$ep2] $flag"
      run_capture "$ep2";         out_without="$CAP"; total_spent "entrypoint[$ep2]"
      ok=1
      if ! text_grep "$out_with"    -qF -- "$with";    then ok=0; fi
      if   text_grep "$out_without" -qF -- "$with";    then ok=0; fi
      if ! text_grep "$out_without" -qF -- "$without"; then ok=0; fi
      if   text_grep "$out_with"    -qF -- "$without"; then ok=0; fi
      if [ "$out_with" = "$out_without" ]; then
        log "entrypoint[$ep2]: '$flag' produced IDENTICAL output with/without — no observable effect"
        ok=0
      fi
      if [ "$ok" != 1 ]; then
        log "entrypoint[$ep2]: differential FAILED for '$flag' (declared with='$with' without='$without')"
        log "VERDICT: dead-affordance ($ep2 $flag)"
        bg_record dead-affordance
        exit 2
      fi
      log "entrypoint[$ep2]: differential OK for '$flag' (observable differs as declared)"
    done
  done
}
smoke_entrypoints

FINAL=""
for e in "${verdicts[@]}"; do
  val="${e#*=}"
  [ "$val" = covered ] && continue
  FINAL="$val"; break
done

if [ -n "$FINAL" ]; then
  bg_record "$FINAL" "${verdicts[*]:-}"
  log "VERDICT: $FINAL (runners: ${verdicts[*]})"
  exit 2
fi
bg_record covered "${verdicts[*]:-}"
log "VERDICT: covered (runners: ${verdicts[*]})"
exit 0
