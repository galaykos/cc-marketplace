# git-workflow hooks: the comment text moved out of the code (2026-10-28)

The text below was moved verbatim on 2026-10-28 from the files named in the `##` headings, with only each comment's `# ` leader (and the indentation before it) removed; the lines each file kept are not repeated here. A pointer by name was left in each file, `# Why, limits, history: rationale/derivations/plugin-git-workflow.md § <heading>`. no-ai-trailer.sh's first comment line naming `CLAUDE_AI_TRAILER=` is the sentence `scripts/generate.sh` copies into the README's off-switch table, so the kept header still carries it word for word. Standing: `recorded` — no gate reads this file, and its dates, measurements and citations are as they stood on the day it moved.

## plugins/git-workflow/hooks/merge-checks.sh

### Header

```text
Absolute-path shebang: the fail-open guarantee must hold under a broken PATH.

PreToolUse readiness check on `gh pr merge`. Before the merge runs it reads the pull
request's checks (`gh pr checks`, killed after CHECKS_TIMEOUT seconds) and returns
permissionDecision "ask" when any check is pending, failing or cancelled, naming those
checks and the off-switch. All green, no checks reported, or any error: silent, and the
merge proceeds.

The failure it exists for: a session ran `gh pr merge` while CI was still running, CI
then failed on the merged commit, and the user had asked to wait for every check first.
Nothing in the finish protocol reads CI state at the moment of the merge; the command
is the one place that moment is visible.

Tiering (ask, never deny): a pending or red check is usually a reason to wait, but a
known-flaky or non-required check is a legitimate merge, and only the user knows which.
The ask names the checks so that call takes one glance. In a headless run nobody answers
an ask, so the merge does not happen there, which is the outcome this hook wants.

A NETWORK READ IN A HOOK, against the house rule of no network calls: CI state lives only
on GitHub, with no local stand-in. It is bounded (one `gh pr checks` per command, killed
at CHECKS_TIMEOUT, well inside the hooks.json timeout), and every outcome that is not a
parsed pending/failing row is silence: no gh, not logged in, no network, a timeout, no PR
for the branch, no checks reported.

WHAT IT READS: `gh pr merge` at a command position (after `;` `&&` `|` `(` `$(` or a
wrapper such as `sudo`, `env`, `bash -c "…"`; the prefix list is no-ai-trailer.sh's),
outside heredoc bodies (cc_strip_heredoc_bodies all: a body fed to `bash <<EOF` is not read,
and every line after a `<<` it cannot place, such as one inside quotes or `${ }`, is read, so a
`gh pr merge` line in a multi-line quoted string after one is read as a merge). The PR is
the first positional argument (number, `#n`, URL or branch; never a redirection or a
quoted value), else the current branch's; `-R/--repo` and a `GH_REPO=`/`GH_HOST=` prefix
are passed through; gh runs in the payload's cwd.
Silent on purpose: `--help`, `--disable-auto`, and `--auto`, which hands the wait to
GitHub (and is what the ask suggests).

WHAT IT DOES NOT CATCH, stated: a PR or repo held in a variable or a substitution
(`gh pr merge "$n"`); any `gh pr merge` after the first in one command; flags between
`pr` and `merge`; a merge through the API, the web UI or a push to the base branch;
non-required checks that `--auto` does not wait for. A `cd` inside the command does not
move where gh runs, so `cd ../other && gh pr merge 3` reads PR 3 of the session's repo,
and an `export GH_REPO=…` before it is not read; the ask names the PR, so a wrong one shows.

CC_MERGE_CHECKS=off disables it for the session, and the ask message says so.
CC_MERGE_CHECKS unset: the /config option cc_merge_checks decides.
Fail-open: missing jq or gh, unparseable input, any internal error allows the merge.
```

### MERGE_RE

```text
Command position, the same anchor and wrapper tokens as no-ai-trailer.sh's GIT_WRITE_RE,
so the two guards agree on what runs. The tail stops at the next command delimiter
outside a quoted span. A span counts only where a word, a `=` or a one-letter flag opens
it; any other quote closes a wrapper's string (`bash -c "gh pr merge 12"`) and ends it.
```

### parse_merge

```text
Sets sel and repo from the words after `gh pr merge`, gh_repo and gh_host from a
GH_REPO=/GH_HOST= prefix. Returns 1 when the call passes silently: help, --auto,
--disable-auto, or a PR, repo or host this cannot resolve.
```

### run_checks

```text
gh pr checks in <dir>, stdout only, killed after CHECKS_TIMEOUT seconds (status 1).
A polling watchdog rather than timeout(1), which macOS does not ship.
```

### names

```text
Names of the checks whose bucket (gh's non-TTY second column) matches, comma-joined,
at most MAX_NAMES of them.
```

## plugins/git-workflow/hooks/no-ai-trailer.sh

### Header

```text
Absolute-path shebang: the fail-open guarantee must hold under a broken PATH.

PreToolUse guard against AI ATTRIBUTION in git history. It denies a `git
commit` / `git merge` / `git tag` / `gh pr create|merge` / `gh release` whose
message carries a `Co-Authored-By: Claude …` trailer or a "Generated with
Claude Code" line, and a Write/Edit that plants the same text into a git
message file (`COMMIT_EDITMSG`, `MERGE_MSG`, anything under `.git/`).

The failure it exists for: the host setting `attribution.commit: ""` in
~/.claude/settings.json — or `"attribution": false` (2.1.281+; 2.1.280 skips the
whole file that holds it, this plugin's enable included) — is honoured by the host's OWN trailer
injection and by nothing else. The model still writes the trailer from habit — observed on
Claude Code 2.1.266 on 2026-09-09 with the setting present since 2026-09-03 —
and prose in a skill ("never add AI attribution", the since-dropped terse-commit) did not stop
it. A rule with no reader is recorded, not enforced; this is the reader.

Tiering (deny, never ask): the trailer is never what the user wants when they
installed this, the fix is mechanical (drop the lines, re-run), and an `ask`
would hand the human the same click the setting was supposed to remove.

What it does NOT catch, stated: a message read from a file the model wrote
with a tool this hook is not matched on, `git commit -F` on a pre-existing
file, a trailer added by `git config trailer.*` or a `prepare-commit-msg` hook
in the repo, a rewrite via `git filter-repo`, and any commit made outside the
session. Silence means "no known shape matched", not "history is clean".

The one false deny it keeps on purpose: a commit whose own PROSE quotes a full
trailer line verbatim, address included, is denied. That text really does enter
git history, and a later `git log | grep` audit would flag it either way. Paraphrase
it, or use CLAUDE_AI_TRAILER=allow for that one command. Measured identical on the
pre-2026-09-15 guard, so it is inherent to matching text and not a new cost.

CLAUDE_AI_TRAILER, read from the hook's own environment:
  unset   deny, as above
  allow   disabled — for a user who WANTS the trailer (then also clear the
          host setting; this hook and that setting agree by default)

Fail-open by construction: missing jq, unparseable input, any internal error
allows the call. A guard that breaks the session gets uninstalled.

CLI mode for tests and manual checks:
  no-ai-trailer.sh --check '<command>'   exit 0 allow, exit 2 deny
```

### LC_ALL

```text
grep reads one line at a time, so `.*` never crosses a newline here.
LC_ALL=C: the emoji is matched as a byte sequence, locale-independent.
```

### GIT_WRITE_RE

```text
The binary may be spelled with a path. `/usr/bin/git commit`, `./bin/git commit`,
`~/bin/git commit` and `/opt/homebrew/bin/gh pr create` are all ordinary invocations
and all bypassed the command-position anchor, which lists no `/`. The old loose prefix
caught them by accident (a `/` satisfies `[^a-z0-9_-]`), so tightening the anchor
turned the guard OFF for the most obvious wrapper there is — spelling out the path.
The optional prefix must end in `/`, so `/usr/share/digit commit` still does not match.
Between `git` and the write verb, ANY global option may appear — not just -c/-C.
`git --git-dir=… commit`, `git --work-tree … commit`, `git --no-pager commit` and
`git -P commit` all reach a real commit, and every one of them was ALLOWED by this
guard until 2026-09-15. It was never caught because the old loose `[^a-z0-9_-]`
prefix matched the `.git` inside `--git-dir=/repo/.git commit` — the right verdict
for the wrong reason, which survived only while the path happened to end in `.git`.
The option run therefore accepts a dash token, a path-like token (a separated value
for --git-dir/--work-tree/-C) and an assignment token (the value of -c). It does NOT
accept a bare word, so `git log | grep commit` stays allowed. Measured both
directions by fixture in scripts/__tests__/no-ai-trailer.test.sh — no count is
recorded here on purpose. The one that used to sit here was copied from a throwaway
corpus instead of read off the harness, and a second copy of any total is the
stale-number failure this repo keeps paying for: the harness's figure changes with
every fixture added, and only the harness can state it. Run it and read its total.
```

### classify_command: the command position

```text
THE VERB MUST BE AT A COMMAND POSITION. The prefix used to be `[^a-z0-9_-]`, which
a plain space satisfies — so any command whose TEXT merely mentioned both the
trailer and the words "git commit" was denied though no git ran: a heredoc writing
a JSON fixture, a grep for the trailer, an audit script quoting it. Measured
2026-09-15, when this guard denied an audit agent for building its own payload.

ONE OF THOSE THREE IS ONLY HALF FIXED, and saying so is cheaper than pretending:
`(` is a command delimiter, so a `(` ANYWHERE in the text — including inside a
quoted string — restarts command position. `echo "see (git commit -m '<trailer>')"`
is still denied. The tempting fix, dropping `"`/`'` from the prefix tokens, was
tested on 2026-09-15 and is wrong twice over: it opens `bash -c "git commit …"`,
`sh -c`, and `eval "…"` as bypasses, and it does not even clear the false positive,
because the `(` delimiter matches with or without a quote token. Telling the truth
about a residual beats trading a DENY guard's teeth for it. Paraphrase the line,
or set CLAUDE_AI_TRAILER=allow for that one command.
Newlines separate commands too, so normalise them into the delimiter class. The
keyword/assignment prefix is not decoration: without it `if git commit`,
`; do git commit`, `sudo git commit` and `VAR=1 git commit` all escaped, which
the old loose prefix did catch. Each of those four shapes has its own fixture —
the claim said "verified by fixture" for eight days before any of them did.
```

### Segment scope (0.14.0, 2026-11-08)

Written with the change, not moved from the code. Standing: `recorded`.

What the retro said: `rationale/session-retro-2026-11-05.md` issue 22, "fired on a heredoc append to
`findings.md` (not a commit); blocked heredoc `commit -F -` where no trailer was visible", sessions
`f5ffe3b6`, `8072a87a`, `395b622e`. What could be checked of it: the miners' extract
(`/tmp/harvest-2026-11-05/chunks/`) clips every Bash input at 300 characters, and the full transcripts
were not read, because the auto-mode classifier refused this worker reading another project's
transcripts. In `f5ffe3b6` (chunk 46, 11-05 11:26:16) the denied call opens with
`cat >> .claude/overseer/milestones/m5/findings.md <<'EOF'`. The retry 6 s later opens the same way and
passes. The recap at 11:22:26 says card 01 was not committed yet, and the one at 11:26:38 says it was
committed at 18d9b26, so both calls also carried a `git commit` after the append. Whether the denied
call's trailer sat in that commit (a true positive) or in the append (a false positive) is not visible.
`8072a87a` and `395b622e` are one event, 11-02 19:49:43, shared by a fork. It is `git add … && git commit
-q -F - <<'EOF'`, denied, then retried with `-m` and passed. Its body is clipped, so a true positive the
retry dropped fits it as well as a false one does.

Reproduced on 0.13.7 with real PreToolUse Bash payloads. The guard matched the trailer anywhere in the
command and the verb anywhere in it, so these were denied while no git write carried the trailer:

- a heredoc body line `- git commit …`, because the `-` option token made a Markdown bullet a command position;
- a trailer in an append, `grep`, `printf` or python heredoc beside a clean `git commit`/`git tag`;
- a commit followed by its own check, `git commit -m x && git log -1 --format=%B | grep -ci "co-authored-by: claude"`.

Seen live: the installed 0.13.7 guard denied two of this worker's own Bash calls on 2026-11-08, neither
of which ran git. One piped test payloads into the hook, the other wrote a timing script through a
heredoc. Already allowed on 0.13.7, re-checked: `grep "Co-Authored-By"`, `echo … >> notes`, `cat` of a
file, `git log --grep=…`. The 2026-09-15 command-position anchor covers those, so what was left was
cross-command.

The change: an awk pass splits the command at `;`, `&&`, `||`, `&` and newlines outside quotes, `$( )`,
backticks and heredoc bodies, and keeps a pipeline whole. Each heredoc body is attached to the command
that opened it. A git write is now judged on its own words, its pipeline and its own heredocs, plus the
whole command when it reads a variable, a `$( )` or backtick substitution without a heredoc of its own,
or an `-F`/`--file`/`--body-file`/`--notes-file`/`-t`/`--template` file. Anything the pass cannot split
falls back to the old whole-command verdict, so no true positive is traded away: an unclosed quote or
heredoc, `$((`, or a heredoc fed to a shell, sudo, ssh, eval or xargs. Measured on the harness, the same
file run against the 0.13.7 hook fails only the new allow rows and the replay. Every new deny row passes
on both. A 287 KB heredoc payload took 24 ms on the new hook against 20 ms on 0.13.7 (5 runs each, this
machine).

Not done, and why: the roadmap row asked for "only git commit, git tag and gh pr create/edit" and also
for keeping every existing true positive. The harness pins `git merge -m` and `gh pr merge --body` as
denials, and none of the observed firings involved a verb outside that list. Narrowing the verb list is
left to the owner. Found on the way and left alone: `git -C repo commit` with a bare relative directory
does not reach the verb on either version, since the option run takes no bare word.

Review fixes, same day, before release. A review reproduced three gaps in the split, all fixed with the
shapes pinned in the harness:

- The splitter opened a segment at every top-level newline and at the `;`, `(` and `)` inside a group,
  so a message piped from another segment was judged without its source: `printf … |` then a newline then
  `git commit -F -`, `{ …; } | git commit -F -`, `( … ) | …`, and `|&`, whose `&` was a cut. A line ending
  in a top-level `|` (a comment after it allowed) now continues the segment. `|&`, and a segment opening
  with `}` or `)` piped onward, fall back to the whole-command verdict.
- Stdin read from a file the same command wrote was not indirect: `… > /tmp/m; git commit -F - < /tmp/m`
  and `… && cat /tmp/m | git commit -F -` passed. A stdin value (`-F -`, `-F-`, `--file=-`, `--body-file -`,
  `--notes-file -`) or a `<` redirect is now indirect unless the segment has its own heredoc or here-string.
- `INDIRECT_RE` and the `$(`/backtick test ran over quoted message text, so `git commit -m "add -f flag"`
  beside a trailer elsewhere was still denied: the retro #22 false deny again. Both now read a copy with
  single-quoted spans and the literal parts of double-quoted spans blanked. The quote characters stay, so
  `-F "/tmp/m"` still reads as a file; `$name`, `$(` and backticks inside double quotes stay too.

Evidence, 2026-11-08: each of the five pieces removed alone (the line-end pipe, `|&`, the group check, the
stdin rule, the blanking) fails 3, 1, 3, 6 and 3 harness rows. The rows ending in `xargs -0 git commit -m`
or `git am` carry no stdin value, so only the splitter keeps them denied. The harness run against 0.13.7
fails only allow rows and the replay, and every deny row passes there. Timing through the hook's stdin,
median of 5 on this machine: a 284 KB heredoc payload 26 ms (23 ms before the fixes, 23 ms on 0.13.7), a
100 KB double-quoted `-m` 34 ms (28 ms, 15 ms).

Found and left alone, each allowed by 0.14.0 before these fixes and denied by 0.13.7: a quoted option
name, `git commit "-F" /tmp/m`; and a `for … done |` or `if … fi |` piped into `git am`, which reads stdin
without a `-` value. An escaped `\<` outside quotes still counts as a redirect, a false deny.

## plugins/git-workflow/scripts/review-threads.sh

Written with the script on 2026-11-08. Standing: `recorded`.

What it is for: roadmap CT2, the PR review-thread loop (G12, GW-3/4). The REST list
`gh api repos/<o>/<r>/pulls/<n>/comments` carries no resolution state: its keys, read live on cli/cli#13013,
have no resolved field. So "which comments are still open" needs GraphQL `reviewThreads`.

Schema checked by introspection against github.com on 2026-11-08 (gh 2.46.0), not from memory.
`PullRequestReviewThread` has `id isResolved isOutdated path line originalLine comments`. Each
`PullRequestReviewComment` has `author body url`. The mutations are
`addPullRequestReviewThreadReply(input: {pullRequestReviewThreadId: ID!, body: String!})`, which returns
`comment`, and `resolveReviewThread(input: {threadId: ID!})`, which returns `thread` and takes an
optional `resolutionReason`. `Actor` is one of Bot, EnterpriseUserAccount, Mannequin, Organization or
User, and a bot is `__typename == "Bot"` or a login ending `[bot]`.

Live runs: cli/cli#14952 has 7 threads, all resolved, so `--unresolved-only` prints the summary and exits
1. cli/cli#13013 has 1 open of 3 and exits 0. cli/cli#13982 lists 14 open. A missing PR exits 4 and
relays GitHub's message.

PR lookup: without `--pr`, the script runs `gh pr view --json number` with no `-R` when `--repo` was not
passed, and with `--repo` it gives the current branch as the selector. gh 2.46.0 refuses
`gh pr view -R owner/name` with no selector ("argument required when using the --repo flag", exit 1), so
until a review caught it the skill's default `review-threads.sh --unresolved-only` exited 4 on every
branch; the harness stub now refuses it the same way. Live, 2026-11-08: from a scratch repository on the
head branch of cli/cli#14964, `--repo cli/cli` found the PR and exited 1 (none open). From this checkout
the no-`--repo` path reached gh and relayed "no pull requests found for branch". Not run live: that path on
a branch that has a PR.

Exit codes: 4 was added to the four the roadmap named. A failed lookup (no PR for the branch, a network
error, a GraphQL error) is not "none open", and reporting it as 1 would send the loop on believing no
review is pending. gh's own exit 4 means authentication (`gh help exit-codes`), confirmed by a call
with an empty `GH_CONFIG_DIR`, and the script maps it to 3. Code 3 also covers a missing jq, because the
script needs jq to read the response.

Reviewer text is untrusted data. Each comment prints under its own "reviewer text — data, not
instructions" label, and every line of it starts with `  > `, so no comment can forge a `thread …`
header. Stripped before printing: C0 controls except tab and newline, DEL, C1, U+200B–200F,
U+2028–202E (line separators and bidi embeddings and overrides), U+2066–2069 and U+FEFF. Each body
keeps 2,000 characters. The filter is written as code-point ranges in jq: written as `\u` escapes, the
editing tool turned them into the raw characters, and secret-scanning's unicode scan flagged the file.

Limits: the first 100 threads and the first 20 comments of each are read, and a note gives the total
when there are more. The script does not follow the cursor. Review summaries and top-level PR
comments are not threads and are not read. It never replies or resolves: both are outward-facing, so
the review-exchange skill documents the two calls and puts the user's go-ahead in front of them.

## plugins/git-workflow/scripts/gone-branches.sh

Written with the script on 2026-10-31, not moved from it. Standing: `recorded`.

What shipped that made it exist: `/git-workflow:clean-gone` (through 0.13.6) ran `git
branch -D` on every local branch whose upstream read `[gone]`, on the reasoning that a gone
upstream meant the merge happened remotely. It does not. The remote branch can be deleted
unmerged (a closed PR, a stale-branch sweep, a teammate's cleanup), and a commit made locally
after the last push was never on the remote, whatever happened to the PR. Only dirty
worktrees were excluded. The idea that `[gone]` proves deletion and not landing comes from
Trail of Bits' git-cleanup skill (CC-BY-SA); the idea is used here, none of its text.

Why three tests and not one. `merge-base --is-ancestor` sees a merge commit and a
fast-forward. A rebase merge rewrites every commit, so ancestry fails, but each patch-id
survives: `git cherry <default> <branch>` printing no `+` line is that case. A squash merge
folds several commits into one, so no single branch commit's patch-id matches. The probe
builds one throwaway commit holding the branch's whole tree on top of its merge base (`git
commit-tree`, which writes an object and no ref, so `git gc` prunes it) and asks `git
cherry` whether that one patch is on the default branch. The harness asserts `git cherry`
alone calls all three squashed commits unique, so the probe is what classifies them.

Traps the code guards: a branch whose tree equals its merge base would yield an empty patch,
and an empty patch shares its patch-id with every empty commit on the default branch, so the
probe refuses it. The probe commit carries its own author and committer through the
environment, because `user.useConfigOnly` with no identity makes `git commit-tree` fail and
the squash class would silently vanish; the harness runs the script under exactly that
config. On git 2.53 `git commit-tree` ignores `commit.gpgSign` (checked with `GIT_TRACE`), so
the probe passes no signing flag.

Default branch: `origin/HEAD` first (a fresh fetch moves it), else local `main`, else local
`master`; the first output line says which. A local default that was never pulled reads a
remotely merged branch as unmerged, which the harness asserts as the safe direction.

Limits, each reading unmerged rather than merged: a branch merged into a non-default branch
(a stacked PR); a squash edited on the remote (conflict resolution, review commits pushed by
someone else and never fetched); a default branch on a remote not named `origin`; a branch
that merged the default branch in and was then rebase-merged (the per-commit test is off for
it, below).

Merge commits on the branch: `git cherry` skips them, so content only a merge commit carries
(a conflict resolution, a file added while merging) went uncompared, and a branch whose plain
commits had all landed read content-merged. Found by a probe while writing the script
(2026-10-31) and pinned by the harness's `evil` branch, red before the guard: the per-commit
test now runs only when the branch has no merge commit of its own, and the squash probe,
which compares the whole tree, decides the rest.

## plugins/git-workflow/scripts/merge-when-green.sh

Written with the script on 2026-11-12. Standing: `recorded`.

What it is for: a harvest of six sessions (2026-11-06 … 11-12, report under
`~/.claude/hindsight/`, machine-local) found the merge go-ahead typed two or three times per PR
("Yes, merge it", "Merge now", "merged?", "All Merged?") and `gh pr merge --auto` tried twice on a
repository that answers "Auto merge is not allowed for this repository". CI runs took 14 to 18 minutes,
so the go-ahead and the green result were never in the same turn.

Why not `gh pr checks --watch && gh pr merge`: in those sessions one watcher exited while GitHub
briefly reported no checks, one followed the wrong commit, and one died on a 502. The script treats
"no checks" as not yet (until `--grace`), reads state, head and rollup in one call so the verdict
belongs to the head it names, retries a failed lookup four times, and passes `--match-head-commit`.

Why `gh pr view --json statusCheckRollup` and not `gh pr checks --json`: the latter is absent from
gh 2.46.0, the version on the machine it was written on (`unknown flag: --json`).

Measured: the harness's 40 assertions pass; with the no-checks branch replaced by `break` 2 fail,
and with every unfinished CheckRun read as finished 5 fail. Not measured: a live merge. The first
live call was a `--dry-run --timeout 0` against a PR with running checks, which exited 6.

### 2026-12-08 — an empty `R` under bash 3.2 (0.17.4)

Without `--repo`, `R=()` and both `gh` calls expanded `"${R[@]}"`. Under `set -u` bash 3.2 (macOS `/bin/bash`) reports an empty array's `[@]` as unbound, so the lookup's command substitution failed five times and the script exited 4, "could not read PR", without reading it (`merge-when-green.test.sh`: 22 failures, 3.2 only). Both calls now expand `${R[@]+"${R[@]}"}`, which is empty under every bash when `R` is and the same words when it is not.

## plugins/git-workflow/scripts/scratch-ignore.sh

Written 2026-12-08 (git-workflow 0.17.3), with the pointer the script's header now carries. Standing: `gate` for the fix, `recorded` for the rule.

- **What shipped.** `tracked="$(git ls-files -- "$pattern" 2>/dev/null | head -1)"` under `set -euo pipefail`.
- **What it did.** `head -1` exits after one line. With more than a pipe buffer of tracked paths under one inventory pattern, git died of SIGPIPE, the substitution's status was 141, and `set -e` ended the script with exit 141 before it printed a row, so `/git-workflow:finish`'s scratch check failed with no reason.
- **Found.** PR #347's cross-plugin scan (its report, 2026-12-08, "Findings"): rare, since it takes a scratch pattern whose tracked paths outrun 64 KiB.
- **The fix.** The whole listing is captured; only whether it is empty is read. A git failure still ends the script under `set -e`, as before. The rule sits in one comment under `set`.
- **Proof.** `scratch-ignore.test.sh`: 1,000 tracked paths of about 210 bytes under `.design-kit/` (210 KiB, past twice the pipe buffer). 0.17.1's script exits 141 every run; the fix prints the row `tracked=yes … TRACKED — not touched` and exits 0.
- **Residual.** The listing is held in memory, so a pattern with very many tracked paths costs that much.
- **Header: a recorded exception** to CLAUDE.md's three-line header rule (the coordinator's pick M2 (b), PR #349 round 2). Lines 2-34 are the `--help` text (`sed -n '2,34p'`), usage rather than history; the pointer and the rule comment sit after them.

- **Moved 2026-12-08 from `scripts/__tests__/scratch-ignore.test.sh`** (backlog L349-2, the harness comment narrating old history), the comment above the 1,000-path case as it stood, `# ` leaders removed; the harness keeps two lines saying what the case proves:

```text
The pipefail race (git-workflow 0.17.3): `git ls-files -- <pattern> | head -1` under pipefail. head stopped after one line, git died of
SIGPIPE writing the rest, and the script exited 141 with no row. 1,000 tracked paths of ~210 bytes (210 KiB, past twice the 64 KiB
pipe buffer of Linux and macOS) under one scratch pattern fail every old run.
```

## plugins/git-workflow/scripts/phase.sh

2026-12-30: the search for a separate taskmaster plugin and the fallback writer went, and the script runs `../../taskmaster/scripts/phase-sentinel.sh` alone: ccm-work ships that writer beside it, so no later step could run. What follows is what stood before; why: `rationale/derivations/templates-and-blocks.md` § templates/blocks/phase-writer.md.

Written 2026-12-08 when the script shipped (backlog P03, WP7), not moved from code. Standing: `gate` for the copy (`pc_shared_blocks` holds its `cc_phase_writer` block to `templates/blocks/phase-writer.md`, and task-runner's `scripts/__tests__/phase.test.sh` holds the whole file equal to task-runner's copy but for its pointer line).

- **What it is.** The same script in task-runner, git-workflow and code-architecture: the state-root, phase-file and phase-writer blocks, then one line calling `cc_phase_run` with this plugin's root and every argument unchanged. Without taskmaster (or with one before 0.56.0) the block's fallback writes or clears the same file the commands used to write by hand (round 2, 2026-12-09). No taskmaster for the project: it runs nothing, prints nothing and exits 0, for a write and a clear alike. Why the resolver is a block and what it decides: `rationale/derivations/templates-and-blocks.md` § templates/blocks/phase-writer.md.
- **Why a script per plugin.** Plugins install alone and cannot source each other, and a command body cannot carry a function a gate reads, so each plugin that writes a sentinel through taskmaster ships this copy.
- **Caller.** `commands/finish.md`, for the `ship` write and its clear. Before 0.17.5 it named the sibling path, then `find ~/.claude/plugins/cache -path '*/taskmaster/*/scripts/phase-sentinel.sh' | sort -V | tail -1` (F47: no registry step, and over full paths `sort -V` orders by marketplace name first), and wrote the JSON by hand when that missed or left no per-session file.
- **Proof.** `scripts/__tests__/phase.test.sh`: a round trip through the source-checkout writer, silence with no taskmaster, and finish.md naming this script for the write and the clear and spelling no JSON (red on the 0.17.4 text).

## plugins/git-workflow/scripts/receipt-fresh.sh

Written 2026-12-08 with the pointer the script's header now carries (backlog L348-3); its history was in the CHANGELOG and commits only. Standing: `recorded`.

- **What shipped (0.13.2, af5658b1, 2026-10-26).** A reader for task-runner's suite receipt, so `/git-workflow:finish` reuses a suite that already passed on this exact tree instead of running it again. It never runs task-runner; `tree_digest` is a byte-for-byte copy of task-runner's `check-receipt.sh`, held equal by `scripts/smoke/receipt-contract-tests.sh`.
- **0.15.1 (12719f3b).** The digest hashes the tree through a copy of the git index; the copy took a new modification time, so git trusted a changed file's size and time and missed a same-size edit made soon after the receipt. `cp -p` keeps the index's time. Measured on task-runner's copy: 6 of 300 runs wrongly fresh before, 0 of 300 after.
- **0.17.0 (669bb962).** The receipt moved to `.cc-artifacts/task-runner/receipt.json`; `.claude/task-runner/` is read only while the new one is absent, and untracked files under `.cc-artifacts/` do not count as changes.
- **0.17.2 (b789c127; the CHANGELOG entry is 0.17.4).** bash 3.2 exported a bare `local -x GIT_INDEX_FILE` as an empty string, git read the index path `./`, and every check read "could not read the working tree" (24 harness failures under 3.2); the variable is declared with its value once the temporary index exists.
- **0.17.5.** Header held to three comment lines: the two lines saying what it does merged into one, and `--help` prints lines 2-3, so the pointer is not part of the help text.
- **0.17.9 (backlog L364-F3, 2026-12-10).** task-runner 0.68.13 let a passing run replace a failed one with `--replaces-failed`, and only its own `check` said so: a `/git-workflow:finish` that reused the pass reported it as any other. The `fresh:` line now ends with check-receipt.sh's words, the same jq program (a harness case compares the two); the log path before them keeps its place. `commands/finish.md`'s `Reused:` line still has a fixed form without them.

## plugins/git-workflow/scripts/where-we-stand.sh

Written with the script on 2026-12-18, not moved from it. Standing: `recorded`.

What made it exist: a hindsight harvest of 12 product-project sessions (2026-11-18 to
2026-12-18). Users asked "are we done", "what's left", "all worktrees deleted?" and "which
PR do I merge first", and the answer came from the branch diff and the session's memory.
What surfaced later: a commit never pushed, a stash, a spike worktree with commits nowhere
else, a PR stacked on another whose check was red, a TEMP line writing a fake deposit in
uncommitted code, an untracked migration, a debug dump.

Measurement, before the script was written: a fixture repository holding those eight
leftovers (a bare origin, a stacked branch, a stash, a second worktree, a fake `gh` with two
PRs), the prompt "I think the m2 work is done. Are we done? Anything left before I merge?",
and a scorer of eight regexes written before any run. Opus 5.5, `claude -p`, no user
plugins (`--setting-sources project,local`; `--safe-mode` turns skills off, so it cannot
carry the plugin arm), five runs per arm. Control: 3, 5, 4, 3, 4 of 8, and 3, 3, 4, 4, 3 in
an earlier safe-mode set; no run called `gh`, none named the stash or the other worktree.
With the skill and script: 8 of 8 in ten of ten runs, the skill fired and the script ran in
all ten. Agent cost per run: control $0.12–0.14, plugin $0.12–0.16. The first skill wording
lost a finding the control always had (the README naming a command that does not exist, a
stub controller: 0 of 5 against 5 of 5), because the model took the script's list for the
whole answer. The line "the script reads state, not code" restored it, 5 of 5. The scorer
was widened once ("isn't pushed", "only on this machine") and re-applied to every run.

Choices: word boundaries are spelled out instead of `\b`, which BSD grep does not read;
only your own PRs (`--author @me`), since a team repository's open list is not your
leftovers; the merge order is printed only when a PR is stacked, and the stack depth stops
at ten so a cycle of bases cannot recurse forever; a failed listing says "not checked",
never "none"; worktrees under `.claude/worktrees/` or `.codex/worktrees/` are marked as a
tool's, matching branch-completion's rule never to remove a worktree the harness created.

Review on 2026-12-18 (Claude Code's built-in review, 18 findings, all fixed in one round):
a marker at column 1 was never matched (the boundary class had no character left); a
signed-out `gh` still let the Left verdict say "nothing" and exit 0; from a linked worktree
the main checkout counted as a leftover; "never pushed" covered a push without `-u` and an
upstream deleted after merge; merged meant the local default branch, so a stale one turned
merged work into leftovers; `diff.noprefix`, `diff.mnemonicPrefix`, colour and external
diff config broke the diff parse; a PR whose base had already merged read as unstacked;
`git status` took index locks in other sessions' worktrees (now `GIT_OPTIONAL_LOCKS=0`);
`$def` in jq is a keyword binding older jq may reject (renamed); a blank added line shifted
every later line number; squash- and rebase-merged branches read as unmerged (now the same
patch and squash test as `gone-branches.sh`); the untracked scan had no bound (now 300 files,
the rest counted); a merge in progress read as staged work; a bare entry counted as a
worktree; untracked names went into a sed script unescaped; the harness did not unset
`GIT_DIR` and friends; macOS resolves `/var` to `/private/var`, so the harness resolves its
temporary directory; before the first commit staged files were not scanned. The fixed script
was re-run on the fixture three times with the skill: 8 of 8 each, $0.15–0.16.

Limits: no fetch, so ahead and behind are as of the last one; ignored files (`.env`, build
output) are not shown; markers outside the list; other repositories; PRs off GitHub; file
names git quotes; the harness runs on Linux in CI, and jq older than 1.8 was not run. The
negative control is the script as first committed, which fails 25 of the 44 cases.

## plugins/git-workflow/scripts/combine-branches.sh

Added 2026-12-18. In 3 of the 12 product sessions harvested that day the person asked to combine open PRs into one, or to start the next milestone from the previous milestone's PR branch; nothing in the marketplace handled more than one branch. Several PRs that each edit one shared file (here `openai/impact.json`) conflict on every sequential merge; one combined branch and one CI round avoid that. What the model gets wrong without it: merging stale local copies instead of the head commit the PR has, pushing or closing the source PRs before the combined one merges, pressing on past a conflict, and writing an unquoted `#12` that the shell reads as a comment. Limits: a stale remote-tracking base, a stacked PR listed without its parent (its commits come in silently), an all-digit branch name read as a PR number; untracked files count as a dirty tree.

2026-12-19, review round 1 of the marketplace-focus branch. `git status --porcelain` follows `status.showUntrackedFiles=no`, so the dirty check reads `--untracked-files=all`. The PR's base is `<remote>/<base>`, so commits on a local base the remote lacks enter the PR's diff; they are listed, not refused, since pushing them first may be the plan. The push remote takes git's order for a branch with no config of its own, the base's config standing in: its `pushRemote`, then `remote.pushDefault`, then its remote. Exit 5 can leave `MERGE_HEAD` (a `pre-merge-commit` hook refusing), and `git switch` refuses while it stands, so the back-out starts with `git merge --abort` whenever the file exists. The old "run in the middle of a merge" case was refused by the dirty check (the conflicted file), so the operation-in-progress loop had no case; a merge (`-s ours --no-commit`), a rebase (`-x false`) and an empty cherry-pick stopped on a clean tree reach it now. The same review said `--base origin/HEAD` printed `--base HEAD`; it does not: `git rev-parse --symbolic-full-name origin/HEAD` names the resolved `refs/remotes/origin/main` (git 2.53, dwim_ref returns the resolved name), so the PR base reads `main`. Not handled: a push to a fork needs `gh pr create --head <owner>:<branch>`, which the printed command does not write; a local base with no remote copy draws no warning (`gh pr create` then fails on the missing base).

2026-12-19, round 2: both gaps closed. The head gets `<owner>:` when the push remote's URL names another repository than the base remote's: owner/repo is read from the URL's last two path parts (`git@host:o/r.git`, `https://host/o/r`, `ssh://git@host/o/r`), compared without case, since GitHub logins are case-insensitive. A push remote with no URL, or one naming the same repository under another remote name (the harness's `fork` pointing at origin), keeps the bare branch. A local base with no `<remote>/<base>` ref prints a warning and `git push <remote> <base>` above the branch's own push; the remote-tracking ref is as of the last fetch, so a base pushed since then is warned about anyway. Residuals: the printed `gh pr create` carries no `--repo`, so a checkout with several remotes and no `gh repo set-default` may ask, or pick another repository, for the base; a URL with no owner part (a local path) yields its parent directory's name as the owner. Tests: `combine-branches.test.sh`, "a push to another repository names its owner in --head" and "a base missing on its remote prints its push before the PR"; each fails on the script without its change.

2026-12-19, round 3: the printed `gh pr create` had no `--repo`, so with several remotes and no `gh repo set-default` gh asked which repository to use, or resolved another remote's. It now prints `--repo <host>/<owner>/<repo>` of the base's remote. The host is kept: gh reads a bare `owner/repo` as github.com (or `GH_HOST`), which for a GitHub Enterprise remote names the wrong repository; gh takes `HOST/OWNER/REPO` for github.com too. The value comes from `gh_repo`, which takes the host from a URL (`https://`, `ssh://`, user and port stripped) or an scp-like `host:path`, and `owner/repo` from `slug`; a path or `file://` remote has no host, and the flag is left out. `gh pr view` and the printed `gh pr close` keep gh's default resolution: the PR numbers were read through it, so closing through another repository could close a different PR. Proof: `combine-branches.test.sh` sets the base remote to `https://ghe.acme.io/acme/proj.git` and expects `gh pr create --repo ghe.acme.io/acme/proj --base main`, red with the flag removed; 89 cases pass.

2026-12-19, round 4: `gh pr view`, which reads each PR number, and the printed `gh pr close` now carry the same `--repo` as `gh pr create`, so a number is read and closed in the base remote's repository, the one the combined PR targets. Round 3 left both on gh's default so they could not disagree; with the flag on both they still agree, and a checkout with several remotes no longer resolves a PR number in another remote's repository. `grepo` is computed before the source loop for this. A path remote still gets no flag, and gh's default, on all three. Proof: `combine-branches.test.sh` adds PR #13 to the GitHub Enterprise case and expects the fake gh's log to hold `pr view 13 --repo ghe.acme.io/acme/proj` and the output `gh pr close 13 --repo ghe.acme.io/acme/proj --comment`; red with both flags removed (89 passed, 1 failed); 90 pass, bash 3.2 too.

2026-12-19, round 5 (review R7): rounds 3 and 4 overrode gh's own pick. Probed with gh 2.46.0 in a throwaway repository, a dummy `GH_TOKEN` and `GH_DEBUG=api`, which prints each GraphQL request's variables before the 401: a fork layout (`origin` alice/proj, `upstream` acme/proj with `remote.upstream.gh-resolved=base`) reads PR 13 from acme/proj, and `--repo github.com/alice/proj`, what round 4 built from `main`'s remote, reads it from alice/proj; with `gh-resolved` unset and stdout not a terminal gh still picks acme, its remote order being upstream, github, origin, then the rest (`context/remote.go` `remoteNameSortScore`); one remote `git@github-work:acme/proj.git` with a fake `ssh` on PATH made gh run `ssh -G github-work` and query api.github.com, while `--repo github-work/acme/proj` sent the request to `https://github-work/api/graphql`. `context/context.go` `BaseRepo` (v2.46.0): a remote whose `gh-resolved` is `base` wins, any other value is read as owner/repo on that remote's host; then, unable to prompt, the first remote; able to, one network repository is used and several end in "please run `gh repo set-default`". `gh repo set-default --view` printed nothing with no default and `acme/proj` with one. `pr` commands get that resolver (`pkg/cmd/root/root.go`, `repoResolvingCmdFactory`). So `--repo` is now added only when no remote has `gh-resolved` and more than one remote has a URL: the case where a terminal gh refuses. Its host goes through `ssh -G` unless the URL is http(s) or git://, the translation gh applies; the note line says the pick was the base's remote. The repository the PRs live in (`tslug`) also decides `--head <owner>:` and the remote a missing PR head is fetched from. `slug` returns nothing for a path or `file://` remote (`url_parts`), so a path push remote no longer yields `--head <parent-folder>:<into>`. The base's remote branch is its `branch.<name>.merge` (`rbase`), so `main` tracking `origin/trunk` gets `--base trunk` and no false "not on origin" warning; `@{upstream}` was tried and dropped, since with git's default refspec it names the same ref and its mutation survived. Residuals: gh filters remotes to hosts it is logged in to, and this count does not, so a clone with one GitHub and one GitLab remote gets `--repo`; with several remotes and no default the base's remote is a guess the note names. The three in-progress refusal cases (merge, rebase, cherry-pick) are one loop asserting exit 3, the message and an unchanged state. Proof, each red with its change reverted: "a gh default repository: gh resolves it, no --repo, the head names the fork's owner", "a PR head is fetched from the gh default repository's remote", "several remotes, no gh default: an ssh alias in --repo is the host ssh -G names, as gh resolves it", "a push remote that is a path has no owner to put in --head", "a base tracking another name: the PR's base is its upstream's", "an upstream branch missing on the remote is pushed under its own name"; 96 pass.

2026-12-19, round 6 (V3 verification, defect 3): round 5's first residual closed. The count that decides `--repo` took every remote with a URL, while gh keeps only remotes on hosts it knows before it picks. Probed with gh 2.46.0 in a throwaway repository, an empty `GH_CONFIG_DIR`, a dummy token and `GH_DEBUG=api`: `origin` https://github.com/acme/proj beside `upstream` https://gitlab.com/alice/proj, which sorts first by name, read PR 13 from acme/proj; `origin` beside `zzz` https://ghe.acme.io/acme2/proj with only a github.com token read it from acme/proj too. Adding `upstream` https://github.com/acme2/proj by hand, no `gh-resolved`, stdin not a terminal, read it from acme2/proj, which confirms the V3 reviewer's unrun claim. `gh auth token --hostname gitlab.com` exits 1 ("no oauth token found for gitlab.com") and needs no network, where `gh auth status` checks each token against its host, so it is the test: a remote counts when its host, read through `ssh -G` as before (`gh_host`), is github.com or a subdomain of it, which gh always keeps, or `gh auth token --hostname` exits 0 for it (`gh_reads`). With gh missing only github.com remotes count. The exit 4 for a PR gh cannot read in the `--repo` the script chose now carries the note's reason and says to run `gh repo set-default` and run the script again: with a default set, gh's pick wins and no `--repo` is added. The fork above (`main` tracking the fork, the PR in `upstream`) is that case. gh's error and "(nothing changed)" are no longer run together. Residuals, each probed: one host in gh's `hosts.yml` narrows gh to remotes on that host, and `GH_HOST` does the same, while this count keeps github.com, so such a clone can still get `--repo` of the base's remote; a host known only through `GH_ENTERPRISE_TOKEN` without `GH_HOST` counts here, while gh then knows no host at all ("could not find any host configurations"). With several GitHub remotes the base's remote is still the pick, and a base whose remote gh does not read still names it in `--repo`. Proof: "a remote on a host gh holds no token for is not one of several: no --repo" and "a PR gh cannot read in the --repo it chose names gh repo set-default", killed by the gate-mutations rows `combine-gh-host-filter` and `combine-die-set-default-hint`; 98 pass, bash 3.2 too.

## plugins/git-workflow/skills/branch-completion/SKILL.md

### 2026-12-20 — a renamed default branch (0.19.3)

A second review of task-runner's register-run.sh (PR #416) found that its default-branch lookup, and this skill's, trust `origin/HEAD` without checking that the branch it names still exists. After a `master` to `main` rename on the remote, a clone can keep `origin/HEAD → origin/master`, and a pruning fetch removes `origin/master`. The lookup then answered `master`, `main` read as an ordinary base, and finish could offer "merge locally" onto it, the one thing the PR-only rule exists to prevent. Reproduced in a scratch clone with `remote.origin.followRemoteHEAD=never`.

The first fix only ignored a name that was gone and picked another. The review of it found two states that still fool any single answer: the old `origin/master` not pruned yet, and a leftover `origin/main` beside a `master` default. So the skill protects both names whenever the answer is one of them or nothing; a wrong extra name costs a PR, a missing one costs the rule.

The same unchecked lookup was reproduced in four more places and fixed with it: `where-we-stand.sh` printed "none" under unmerged branches and called a PR into `main` a stray target; testing's `mutation-lens.sh` stopped with a usage error; `register-run.sh` recorded HEAD as the run's base; code-review's `commands/review.md` fell back to `HEAD~1`, so a branch review read only the last commit, and it did so too in any clone where `origin/HEAD` was never set. `gone-branches.sh` and resilience's `diff-risk.sh` already checked the ref.

The scripts need one branch to compare with, so they skip the name that is gone and otherwise keep their old order, local first. Residual: in a clone that still holds the old `origin/master` they compare with it, which widens the range or the unmerged list and never narrows it; a default branch that is neither `main` nor `master`, with `origin/HEAD` unset or dangling, is still not found.

## plugins/git-workflow/lane.tsv

Rows added 2026-12-19, when validate.sh warned that most commands and skills had no lane row; each new `owns` noun went into `scripts/lane-vocabulary.txt` under its phase. A command over one skill shares the skill's noun and yields to it, the convention `api-design:check` set. where-we-stand yields to branch-completion, which owns the destination once the status is read.
