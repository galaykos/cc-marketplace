# git-workflow

Git workflow discipline. Each feature branch gets an isolated worktree, in a location
proven to be git-ignored. Deps are installed and the baseline suite runs before any
change. Development branches end with a structured finish: verify, present options,
merge, PR or park, then clean up. Review-exchange rigor applies on both sides of a code
review. A guard keeps AI attribution out of git history. A check asks before
`gh pr merge` while the pull request's CI is not green. Before work is called done, one
script reads what is still open across the repository, not just the branch. Another combines
several branches or PRs into one, in order, and stops at the first conflict.

## Install

```bash
/plugin marketplace add galaykos/cc-marketplace
/plugin install git-workflow@cc-plugins-marketplace
```

## Commands

| Command | What it does |
|---------|--------------|
| `/git-workflow:finish [branch] [--to pr\|merge\|keep]` | Verify the full suite (reusing task-runner's receipt when it passed on this exact tree), run the installed review passes (`/code-review:review`, code-architecture's drift-review, `/secret-scanning:scan`), show branch state evidence (diffstat, ahead/behind, commits), ask PR / keep / discard (plus merge-locally only when the base is not the default branch — the default branch is reached via PR only), execute the choice including worktree and branch cleanup; `--to` (passed by task-runner's run handoff) answers only the destination question — every check still runs, and it never discards or merges onto the default branch |
| `/git-workflow:clean-gone [--dry-run]` | Fetch with prune, list every local branch whose upstream is `[gone]` with its worktree, sort them into merged (squash and rebase merges included) and unmerged with `scripts/gone-branches.sh`, skip the current branch and any dirty worktree, ask once, then remove worktrees and `-D` the picked branches; an unmerged one goes only when named and confirmed on its own, since a deleted remote branch is no proof that its commits were merged — the sweep for PRs merged and deleted somewhere other than `/git-workflow:finish` |

## Example

```bash
/git-workflow:finish                            # finish the current branch
/git-workflow:finish feature/orders-csv-export  # finish a named branch
```

The finish command never assumes a destination: a red suite stops it cold, a
green one gets state evidence and an explicit choice. The default branch is
PR-only — "merge locally" is offered only when the base is a non-default branch,
and committing straight onto the default branch routes you to a branch + PR
instead. Merges re-run the full suite on the merged result before any branch or
worktree is deleted; discards require typing the branch name back; headless runs
report options and touch nothing.

When a task-runner run already passed the same suite command at the branch's head on this
exact tree, finish does not run it again, says `Reused: suite passed at <head7> (<cmd>)` and
shows the receipt log as the suite output. `scripts/receipt-fresh.sh --name suite --root <worktree>
--cmd "<suite command>"` decides from task-runner's `.cc-artifacts/task-runner/receipt.json` (an older
task-runner's `.claude/task-runner/` one while that is absent): another
commit or command, a changed, staged or new file (outside `.claude/` state, `.cc-artifacts/` and `taskmaster-docs/`;
new `.claude/skills|agents|commands|hooks` files, `.claude/settings.json` and root `.env*` files
count), a failed run, a log task-runner did not write or that does not end `exit 0`, or an
unreadable receipt reads `stale:`, and the suite runs. The review passes and the post-merge suite
always run. Misses: skip-worktree/assume-unchanged files, other gitignored files, untracked files
inside submodules, nested non-submodule repos, a receipt written by hand.

Credit: in `branch-completion`, the no-template PR body's before/after evidence and
reversibility line adapt rules from mattpocock/skills v1.2.3 (MIT, © 2026 Matt Pocock),
and the merge protocol's conflict rule (resolve from each side's intent, never `--abort`
to dodge a hunk) comes from an earlier (2026-09-02) read of mattpocock/skills. Both are
rewritten here rather than copied.

## No AI attribution in git history

A `PreToolUse` hook, `hooks/no-ai-trailer.sh`, denies any history-writing git or
`gh` command whose message carries a `Co-Authored-By: Claude …` trailer or a
"Generated with Claude Code" line — `git commit`, `merge`, `tag`, `notes`,
`rebase`, `cherry-pick`, `am`, and `gh pr` / `gh release` / `gh repo`
`create|merge|edit|comment` — and any `Write`/`Edit` that plants the same text
into a git message file (`COMMIT_EDITMSG`, `MERGE_MSG`, `SQUASH_MSG`,
`TAG_EDITMSG`, anything under `.git/`). It matches at a command position, so a
wrapper (`sudo`, `bash -c`, `VAR=1 …`, an absolute path, any `git` global option)
does not get past it. Each command is judged on its own words, pipeline and
heredocs: a trailer in a heredoc append, a `grep` or an `echo` beside a clean commit
passes (0.14.0), while a message that reaches the commit through a pipe (across a
line break or out of a `{ }` or `( )` group too), a variable, a substitution, stdin
(`-F -`, `< file`) or an `-F` file written in the same command is still denied. The deny
reason tells the model to drop the lines and run the same command again.

Why a hook and not a sentence: the host setting `attribution.commit: ""` in
`~/.claude/settings.json` switches off the host's own trailer, and nothing else.
So does `"attribution": false` (Claude Code 2.1.281+), which hides commit and PR
attribution together — but a CLI older than 2.1.281 skips the whole settings file
that holds it, plugins enabled there included (2.1.280 listed this one `disabled`,
measured 2026-10-15), so keep the object form in a file shared across versions.
The model still wrote the trailer from habit (observed on Claude Code 2.1.266,
2026-09-09, setting present since 2026-09-03), and a skill saying "never add AI
attribution" did not stop it. A rule nothing reads back is `recorded`; this is
the reader.

Nothing to configure. To disable it for a session that WANTS the trailer, set
`CLAUDE_AI_TRAILER=allow` in the hook's environment (Claude Code: the `env`
block of a settings file). Check a command by hand:

```bash
bash hooks/no-ai-trailer.sh --check 'git commit -m "x

Co-Authored-By: Claude <noreply@anthropic.com>"'   # exit 2 = deny
```

## No merge while CI is still out

A second `PreToolUse` hook, `hooks/merge-checks.sh`, runs `gh pr checks` before a
`gh pr merge` and asks you to confirm when any check is pending, failing or cancelled,
naming them. It exists because a session merged a pull request while CI was still
running, CI then failed on the merged commit, and the user had asked to wait. It asks
rather than refuses: a known-flaky or non-required check is a legitimate merge, and only
you know which.

To wait instead, `scripts/merge-when-green.sh --pr <n>` polls the PR's check rollup, then
merges the commit it saw green (`--match-head-commit`), and the ask names that command for
a numbered PR. It never uses `--auto`, so it works where a repository refuses auto-merge,
and never deletes the branch. It merges nothing on a red or cancelled check (exit 1, named),
when no check reports within `--grace` (exit 5), or at `--timeout` (exit 6). It does not see
a required status the rollup omits, or a check that starts after every listed one passed.

- **What it reads.** `gh pr merge` at a command position, with the PR from its first
  argument (number, `#n`, URL or branch; never a redirection or a quoted `--body` value)
  or the current branch, and `-R/--repo` or a `GH_REPO=`/`GH_HOST=` prefix passed
  through; `gh` runs in the session's working directory. `--auto` (GitHub then waits for
  the required checks itself), `--disable-auto` and `--help` pass silently.
- **Fail-open.** No `gh`, not logged in, no network, no PR, no checks reported, or no
  answer within 5 s: silent, and the merge runs. It is the one hook here that makes a
  network call, and only on a `gh pr merge`; every other Bash call exits before reading
  anything.
- **Not caught.** A PR held in a variable (`gh pr merge "$n"`), any merge after the first
  in one command, a merge from the web UI or the API, and non-required checks that
  `--auto` does not wait for. A `cd` inside the command does not move where `gh` runs,
  and an `export GH_REPO=…` before the merge is not read; the ask names the PR, so a
  wrong one shows.
- **Off switch.** `CC_MERGE_CHECKS=off`, or the `cc_merge_checks` option under `/config`.

## Are we done?

Ask "are we done?", "what's left?" or "which PRs do I merge?" and the `where-we-stand` skill
runs `scripts/where-we-stand.sh` before answering; branch-completion's evidence step runs it
too. The branch diff shows what changed. It cannot show a commit that never left this
machine, a stash, a second worktree, the branch this one is stacked on, or a failing check
on the pull request underneath. The script prints each of those, then a Left list, and exits
0 when nothing is open, 1 when something is, 2 outside a repository.

- **What it reads.** Local refs, without fetching, so ahead and behind are as of the last
  fetch; merged means on origin's copy of the default branch, and a squash or rebase merge
  counts. A merge, rebase or cherry-pick in progress. Uncommitted and untracked files (the
  first 300 untracked ones scanned), with the lines that carry TEMP, TODO, FIXME, XXX, HACK,
  `dd`, `dump`, `var_dump`, `print_r`, `console.log`, `debugger`, fake, debug or a
  conflict marker. Stashes, other worktrees, other unmerged local branches. Your open pull
  requests through `gh`, with their checks, the merge order when one is stacked on another,
  and a warning when one targets a branch that is neither the default nor another open PR.
- **Changes nothing you work on.** It moves no ref and takes no index lock, so a session
  committing in another worktree is not blocked; the squash test writes one unreferenced
  object, as `gone-branches.sh` does.
- **Never cleans up.** Dropping a stash, removing a worktree or deleting a branch loses work,
  so the skill lists what each would lose and you choose. A worktree under
  `.claude/worktrees/` or `.codex/worktrees/` belongs to the tool that made it.
- **Not caught.** Ignored files, other repositories, other people's pull requests, pull
  requests off GitHub (with `gh` missing, signed out or unable to list, the section says
  "not checked" and the Left list carries it), markers outside the list, and file names git
  quotes (non-ASCII), whose changed lines are not scanned.

## Several PRs into one, and stacked branches

Ask for one PR in place of several ("a mega PR"), or for the next milestone from a branch not yet
merged, and `branch-completion` covers it. `scripts/combine-branches.sh --base origin/main --into
combined/<name> 12 13 feature/x` makes a new branch from the base and merges each source in order
with `--no-ff`: a file every source edits is resolved once and CI runs once, instead of each merge
conflicting the next. A PR number merges the head commit `gh` names, so fetch first. It stops at the
first conflict, naming the branch and the files, with the merge left in progress to resolve. It never
pushes, opens, closes or deletes: it prints the push (to the base's `pushRemote` or `remote.pushDefault`
when one is set), a `gh pr create` whose body lists the sources in order, and a `gh pr close` for each
source PR, to run once the combined PR has merged. A merge git refuses without a conflict, such as a
hook, exits 5 with the commands that back the run out. The `gh` calls leave the repository to gh when
it has a default (`gh repo set-default`, a fork cloned by gh) or the clone has one GitHub remote (on github.com or a
host gh holds a token for; gh ignores the rest, so a GitLab or Heroku remote does not count); with
several and no default they carry `--repo` of the base's remote, the output says so, and a PR gh
cannot read there names `gh repo set-default` as the way to read it from another remote.

- **Refuses, changing nothing.** Uncommitted or untracked files (the merges run in this checkout), an
  operation in progress, or an `--into` name that exists here or on a remote: exit 3. A base or source
  that is not a branch, a PR that is not open or whose head is not fetched, `gh` missing or failing:
  exit 4.
- **Not caught.** Anything since the last fetch (a local branch behind its upstream merges as it is,
  and the script says so; a local base's commits its remote lacks are listed, since the PR carries
  them), a source PR's own base, and whether the combined tree passes its checks.

For a stack, the skill cuts m2 from m1 with its PR based on m1. Once m1 merges it checks where m2's PR
points and retargets it; when m1 was squash- or rebase-merged, `git rebase --onto origin/main m1 m2`
runs first, before anything deletes m1.

## What has teeth

Standing markers per the marketplace convention (see
`.claude/skills/authoring-skills/SKILL.md` in the marketplace repository).

| Control | Standing | What actually happens |
|---|---|---|
| AI trailer in a commit/merge/tag/notes/rebase/cherry-pick/am or `gh` pr/release/repo command | **gate** — blocks the tool call | `permissionDecision: deny`; the command does not run |
| AI trailer written into a git message file | **gate** | denied on `Write`/`Edit` whose path is a git message file |
| the matching rules | **gate**, tested | `scripts/__tests__/no-ai-trailer.test.sh`, run in CI with every plugin harness (recount the assertions there; none is quoted here) |
| a human `Co-authored-by:` trailer | **allowed by design** | only trailers naming Claude or Anthropic match |
| `gh pr merge` while a check is pending, failing or cancelled | **gate** — asks, never blocks | `permissionDecision: ask` naming the checks; `scripts/__tests__/merge-checks.test.sh` drives it with a stub `gh` (verdicts, wrappers, silent shapes, fail-open, the switch) |
| waiting for CI, then merging (`scripts/merge-when-green.sh`, named by the merge-checks ask) | **gate** for the script; **recorded** for running it once the ask names it | `scripts/__tests__/merge-when-green.test.sh` drives it with a fake `gh` returning recorded check rollups: green, pending then green, no checks yet, a push while waiting, a 502, red, cancelled, timeout, a refused merge, every exit code |
| a merge whose PR is a variable, a second merge in one command, a merge outside `gh pr merge` | **unenforceable** | the PR cannot be read from the command, or no matched tool call carries it |
| `git commit -F <pre-existing file>`, a repo `prepare-commit-msg` hook, `git config trailer.*`, a commit outside the session | **unenforceable** | the message never crosses a matched tool call; silence means "no known shape matched", not "history is clean" |
| finish / clean-gone / worktree protocols | **recorded** | prose the model follows; nothing reads it back |
| a suite pass reused by finish | **gate** for the freshness rule; **recorded** for the finish step that calls it | `scripts/__tests__/receipt-fresh.test.sh` drives the reader; a change the Misses line above names still reads fresh |
| open inline review threads of a PR (`scripts/review-threads.sh`, cited by the review-exchange skill) | **gate** for the listing; **recorded** for re-verifying, replying and resolving only after the push and the user's go-ahead | `scripts/__tests__/review-threads.test.sh` drives it with a fake `gh` returning recorded GraphQL JSON: the unresolved filter, outdated threads, bot authors, an injected instruction printed as quoted data, the 100-thread note, every exit code; the script never replies or resolves |
| what is still open across the repository (`scripts/where-we-stand.sh`, run by the where-we-stand skill and branch-completion's evidence step) | **gate** for the output; **agent-graded** for running it and reporting all of it | `scripts/__tests__/where-we-stand.test.sh` builds repositories with an upstream, a stacked branch, a stash, other worktrees (linked, a tool's, a bare layout), TEMP code at column 1 and after a blank line, an untracked migration, a squash merge, a conflicted merge, no first commit and 305 untracked files, with a fake `gh` for stacked, flat, lost-base, signed-out and failing listings, and asserts each line and every exit code |
| combining branches or PRs into one (`scripts/combine-branches.sh`, named by branch-completion) | **gate** for the script; **recorded** for running it and for the order push, merge, close | `scripts/__tests__/combine-branches.test.sh` builds a bare origin and a clone with clean, conflicting, stacked and behind-upstream branches and a fake `gh`: a chain with a PR by number, an already-contained source, a conflict stop, a merge a hook refuses and its back-out, dirty (`status.showUntrackedFiles=no` included), in-progress (a merge, rebase or cherry-pick stopped on a clean tree) and existing-name refusals, base commits the remote lacks, a base tracking a branch of another name, the push remote, which repository the `gh` calls name (gh's default, one remote, a remote on a host gh holds no token for, several with an ssh host alias, and the `gh repo set-default` hint when gh cannot read a PR there), a base, source or PR that does not resolve, every exit code, nothing pushed or deleted, and the printed push and `gh pr create` run as printed |
| a stacked branch: m2 cut from m1, retargeted or rebased `--onto` once m1 merges | **recorded** | prose in branch-completion; nothing reads it back |
| which `[gone]` branches clean-gone offers to delete together | **gate** for the classification; **recorded** for the pick | `scripts/__tests__/gone-branches.test.sh` builds merged, squash-merged, rebase-merged, deleted-unmerged, committed-after-push and dirty-worktree branches and asserts each one's class |

Fail-open, deliberately, both hooks: missing `jq`, unparseable input, any internal error —
the hook stays silent, exits 0, and the command proceeds. Each harness asserts it.

## Pairs well with

- **taskmaster** / **task-runner** — task-runner's `--tracks` runs milestones in
  worktrees; this plugin's finish protocol closes the run out
- **code-architecture** — its work-verification discipline backs every gate in
  this plugin
