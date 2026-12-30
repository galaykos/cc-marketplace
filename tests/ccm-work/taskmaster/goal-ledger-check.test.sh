#!/usr/bin/env bash
# Tests for goal-ledger-check.sh — the goal-mode audit-precondition gate.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
check="$here/../goal-ledger-check.sh"
[ -x "$check" ] || { printf 'FAIL: check not executable at %s\n' "$check"; exit 1; }

tmp=$(cd "$(mktemp -d)" && pwd -P); trap 'rm -rf "$tmp"' EXIT
export GOAL_LEDGER_DIR="$tmp/ledgers"

pass=0; fail=0
run_case() {
  desc="$1"; exp_rc="$2"; exp_sub="$3"; shift 3
  set +e; out=$("$check" "$@" 2>&1); rc=$?; set -e
  ok=1
  [ "$rc" = "$exp_rc" ] || ok=0
  [ -n "$exp_sub" ] && { grep -q -- "$exp_sub" <<< "$out" || ok=0; }
  if [ "$ok" = 1 ]; then printf 'PASS: %s (rc=%s)\n' "$desc" "$rc"; pass=$((pass+1))
  else printf 'FAIL: %s (rc=%s want=%s; out=<%s>)\n' "$desc" "$rc" "$exp_rc" "$out"; fail=$((fail+1)); fi
}

# 1) missing ledger blocks the stamp
run_case "missing ledger -> no-ledger" 2 "no-ledger" --slug csv-export

# 2) --init creates it and verifies writability
run_case "--init creates + probes" 0 "" --init --slug csv-export
[ -f "$GOAL_LEDGER_DIR/goal-ledger-csv-export.md" ] \
  && { printf 'PASS: init created the ledger file\n'; pass=$((pass+1)); } \
  || { printf 'FAIL: init created the ledger file\n'; fail=$((fail+1)); }

# 3) header-only ledger (no decision entries) still blocks the stamp
run_case "header-only ledger -> no-entries" 2 "no-entries" --slug csv-export

# 4) ledger with a decision entry passes
printf -- '- decision: visual consent -> Full mockups (auto)\n' >> "$GOAL_LEDGER_DIR/goal-ledger-csv-export.md"
run_case "ledger with entry -> ok" 0 "" --slug csv-export

# 5) empty file blocks
: > "$GOAL_LEDGER_DIR/goal-ledger-empty.md"
run_case "empty ledger -> empty-ledger" 2 "empty-ledger" --slug empty

# 6) usage errors
run_case "no slug -> usage" 3 "usage"
run_case "path-traversal slug -> usage" 3 "usage" --slug '../etc'

# 7) default dir, a project whose ledger predates 2026-11-14 (.claude/taskmaster/): read, copied once on --init, never touched
proj="$tmp/proj"; mkdir -p "$proj/.claude/taskmaster"; git -C "$proj" init -q
printf '# Goal ledger — legacy\n\n- decision: old entry\n' > "$proj/.claude/taskmaster/goal-ledger-legacy.md"
before=$(cksum < "$proj/.claude/taskmaster/goal-ledger-legacy.md")
cd "$proj"; unset GOAL_LEDGER_DIR
run_case "old-path ledger only -> ok" 0 "" --slug legacy
run_case "old-path ledger only, --init -> ok" 0 "" --init --slug legacy
cd "$here"
grep -q 'old entry' "$proj/.cc-artifacts/taskmaster/goal-ledger-legacy.md" 2>/dev/null \
  && { printf 'PASS: --init copies the old ledger to .cc-artifacts/taskmaster/\n'; pass=$((pass+1)); } \
  || { printf 'FAIL: --init copies the old ledger to .cc-artifacts/taskmaster/\n'; fail=$((fail+1)); }
[ "$(cksum < "$proj/.claude/taskmaster/goal-ledger-legacy.md")" = "$before" ] \
  && { printf 'PASS: the old ledger is left untouched\n'; pass=$((pass+1)); } \
  || { printf 'FAIL: the old ledger is left untouched\n'; fail=$((fail+1)); }
if git -C "$proj" check-ignore -q .cc-artifacts/taskmaster/goal-ledger-legacy.md \
   && ! git -C "$proj" check-ignore -q .cc-artifacts/taskmaster/specs/2026-11-14-x.md; then
  printf 'PASS: the ledger is git-ignored, a spec beside it is not\n'; pass=$((pass+1))
else printf 'FAIL: the ledger is git-ignored, a spec beside it is not\n'; fail=$((fail+1)); fi

# 8) N16 (review 2026-12-06): from a subdirectory the ledger belongs at the project root, not nested under the cwd
mkdir -p "$proj/sub/deeper"; cd "$proj/sub/deeper"
run_case "N16: --init from a subdirectory succeeds" 0 "" --init --slug nested
cd "$here"
[ -f "$proj/.cc-artifacts/taskmaster/goal-ledger-nested.md" ] && [ ! -e "$proj/sub/deeper/.cc-artifacts" ] \
  && { printf 'PASS: N16: the ledger sits at the project root, nothing nested under the cwd\n'; pass=$((pass+1)); } \
  || { printf 'FAIL: N16: the ledger sits at the project root, nothing nested under the cwd\n'; fail=$((fail+1)); }
printf -- '- decision: x\n' >> "$proj/.cc-artifacts/taskmaster/goal-ledger-nested.md"
cd "$proj/sub"
run_case "N16: the check run from another subdirectory finds that ledger" 0 "" --slug nested
cd "$here"

# 8b) outside any repo, CLAUDE_PROJECT_DIR is the root when the cwd is under it
mkdir -p "$tmp/nogit/sub"; cd "$tmp/nogit/sub"
CLAUDE_PROJECT_DIR="$tmp/nogit" run_case "N16: no repo, cwd under CLAUDE_PROJECT_DIR -> --init ok" 0 "" --init --slug p
cd "$here"
[ -f "$tmp/nogit/.cc-artifacts/taskmaster/goal-ledger-p.md" ] && [ ! -e "$tmp/nogit/sub/.cc-artifacts" ] \
  && { printf 'PASS: N16: the ledger sits under CLAUDE_PROJECT_DIR\n'; pass=$((pass+1)); } \
  || { printf 'FAIL: N16: the ledger sits under CLAUDE_PROJECT_DIR\n'; fail=$((fail+1)); }

# 8c) #330 review: a project that is a subdirectory of the repo. --init prints the path to append to; an entry appended at the cwd-relative path is still found.
mkdir -p "$proj/packages/app"; cd "$proj/packages/app"
set +e; out=$("$check" --init --slug mono 2>&1); rc=$?; set -e
if [ "$rc" = 0 ] && grep -qF "ledger: $proj/.cc-artifacts/taskmaster/goal-ledger-mono.md" <<< "$out"; then printf 'PASS: R6: --init prints the resolved ledger path\n'; pass=$((pass+1))
else printf 'FAIL: R6: --init prints the resolved ledger path (rc=%s out=<%s>)\n' "$rc" "$out"; fail=$((fail+1)); fi
touch -t 202001010000 "$proj/.cc-artifacts/taskmaster/goal-ledger-mono.md"
mkdir -p .cc-artifacts/taskmaster; printf -- '- decision: x\n' >> .cc-artifacts/taskmaster/goal-ledger-mono.md
run_case "R6: an entry appended at the cwd-relative path counts" 0 "" --slug mono
touch -t 201901010000 .cc-artifacts/taskmaster/goal-ledger-mono.md
run_case "R6 twin: a cwd-relative ledger older than the project-root one is stale" 2 "no-entries" --slug mono
# The same inside one second, which bash 3.2 reads -nt to: the order within it decides, and a tie is stale. Times pinned with python3.
# pin_ns <ns> <file>...: atime and mtime to <ns> since the epoch; status 1 without python3 or on a filesystem that keeps less.
pin_ns() { command -v python3 >/dev/null 2>&1 && python3 -c 'import os, sys
n = int(sys.argv[1])
for f in sys.argv[2:]:
    os.utime(f, ns=(n, n))
    if os.stat(f).st_mtime_ns != n: sys.exit(1)' "$@" 2>/dev/null; }
sec_of() { python3 -c 'import os, sys; print(os.stat(sys.argv[1]).st_mtime_ns // 10**9)' "$1" 2>/dev/null; } # <file>: its mtime's whole second
NSEC=1000000000
hl=.cc-artifacts/taskmaster/goal-ledger-mono.md; rl="$proj/.cc-artifacts/taskmaster/goal-ledger-mono.md"
if SEC=$(sec_of "$rl") && pin_ns $((SEC * NSEC + 100000000)) "$rl" && pin_ns $((SEC * NSEC + 900000000)) "$hl"; then
  run_case "same second: a cwd-relative entry written after --init counts" 0 "" --slug mono
  pin_ns $((SEC * NSEC + 900000000)) "$rl"; pin_ns $((SEC * NSEC + 100000000)) "$hl"
  run_case "same second: a cwd-relative ledger older than --init is stale" 2 "no-entries" --slug mono
  # A link made later is dated by the file it names.
  mv "$hl" "$tmp/real-ledger.md"; ln -s "$tmp/real-ledger.md" "$hl"
  run_case "same second: a link made after --init to a ledger older than it is stale" 2 "no-entries" --slug mono
  rm "$hl"; mv "$tmp/real-ledger.md" "$hl"
else
  printf 'SKIP: same-second ledger cases: no python3, or whole-second mtimes\n'
fi
touch -r "$rl" "$hl"
run_case "a cwd-relative ledger of the project-root one's own time is stale" 2 "no-entries" --slug mono
rm -r "$proj/packages/app/.cc-artifacts"
run_case "R6 twin: header-only project-root ledger, nothing at the cwd path -> no-entries" 2 "no-entries" --slug mono
cd "$here"
# #335 round-2 review: with no project-root ledger (--init never ran there), a cwd-relative one does not count
mkdir -p "$proj/packages/solo/.cc-artifacts/taskmaster"; cd "$proj/packages/solo"
printf -- '- decision: x\n' > .cc-artifacts/taskmaster/goal-ledger-solo.md
run_case "R6 twin: no project-root ledger, a cwd-relative one with an entry -> no-ledger" 2 "no-ledger" --slug solo
cd "$here"

# 8d) the root is cc_state_root's (templates/blocks/state-root.md), an absolute path: a CDPATH holding a .cc-artifacts/taskmaster of its
#     own does not move the printed path.
mkdir -p "$tmp/cdp/.cc-artifacts/taskmaster"; cd "$proj"
set +e; out=$(CDPATH="$tmp/cdp" "$check" --init --slug cdp 2>&1); rc=$?; set -e
cd "$here"
if [ "$rc" = 0 ] && [ "$out" = "ledger: $proj/.cc-artifacts/taskmaster/goal-ledger-cdp.md" ]; then printf 'PASS: a CDPATH does not move the printed ledger path\n'; pass=$((pass+1))
else printf 'FAIL: a CDPATH does not move the printed ledger path (rc=%s out=<%s>)\n' "$rc" "$out"; fail=$((fail+1)); fi
# 8e) a cwd that is a symlink into a package of the repo: the ledger is the repo's, not one above it; outside any repo, a symlinked CLAUDE_PROJECT_DIR holds it
mkdir -p "$tmp/outer/repo/packages/app"; git -C "$tmp/outer/repo" init -q; ln -s packages/app "$tmp/outer/repo/current"; cd "$tmp/outer/repo/current"
run_case "--init from a symlinked package succeeds" 0 "ledger: $tmp/outer/repo/.cc-artifacts/taskmaster/goal-ledger-link.md" --init --slug link
cd "$here"
[ -f "$tmp/outer/repo/.cc-artifacts/taskmaster/goal-ledger-link.md" ] && [ ! -e "$tmp/outer/.cc-artifacts" ] \
  && { printf 'PASS: from a symlinked package the ledger sits in the repo\n'; pass=$((pass+1)); } \
  || { printf 'FAIL: from a symlinked package the ledger sits in the repo\n'; fail=$((fail+1)); }
ln -s nogit "$tmp/nogit-link"; cd "$tmp/nogit-link/sub"
CLAUDE_PROJECT_DIR="$tmp/nogit-link" run_case "no repo, under a symlinked CLAUDE_PROJECT_DIR: --init ok" 0 "" --init --slug cpd
cd "$here"
[ -f "$tmp/nogit/.cc-artifacts/taskmaster/goal-ledger-cpd.md" ] && [ ! -e "$tmp/nogit/sub/.cc-artifacts" ] \
  && { printf 'PASS: no repo, a symlinked CLAUDE_PROJECT_DIR holds the ledger\n'; pass=$((pass+1)); } \
  || { printf 'FAIL: no repo, a symlinked CLAUDE_PROJECT_DIR holds the ledger\n'; fail=$((fail+1)); }
out=$("$check" --help)
case "$out" in *"Shared block"*) printf 'FAIL: --help prints the shared block header\n'; fail=$((fail+1)) ;;
  *"--slug <slug>"*"Exit codes:"*) printf 'PASS: --help prints the header alone\n'; pass=$((pass+1)) ;;
  *) printf 'FAIL: --help (out=<%s>)\n' "$out"; fail=$((fail+1)) ;; esac

# 9) N18: the precondition's purpose — a ledger that cannot be created or written must stop the run (exit 2), not pass
if [ "$(id -u)" = 0 ]; then printf 'SKIP: N18 permission cases (root ignores modes)\n'
else
  : > "$tmp/afile"
  GOAL_LEDGER_DIR="$tmp/afile/sub" run_case "N18: state dir cannot be created -> init-failed" 2 "init-failed: cannot create" --init --slug x
  mkdir -p "$tmp/ro"; chmod 555 "$tmp/ro"
  GOAL_LEDGER_DIR="$tmp/ro" run_case "N18: ledger cannot be created in a read-only dir -> init-failed" 2 "init-failed: cannot create" --init --slug x
  chmod 755 "$tmp/ro"
  mkdir -p "$tmp/rw"; printf '# Goal ledger — w\n' > "$tmp/rw/goal-ledger-w.md"; chmod 444 "$tmp/rw/goal-ledger-w.md"
  GOAL_LEDGER_DIR="$tmp/rw" run_case "N18: an existing read-only ledger -> not-writable" 2 "not-writable" --init --slug w
  chmod 644 "$tmp/rw/goal-ledger-w.md"
  GOAL_LEDGER_DIR="$tmp/rw" run_case "N18 twin: the same ledger, writable again -> ok" 0 "" --init --slug w
fi

printf -- '---- %s passed, %s failed ----\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
