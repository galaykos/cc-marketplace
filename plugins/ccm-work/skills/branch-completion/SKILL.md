---
name: branch-completion
description: Use when the work on a branch is done and needs a destination ("open a PR", "merge it", "ship this branch"), when PR review comments need answering or acting on, when several branches or PRs should become one, when the next milestone stacks on a branch not yet merged, or when two pieces of work must not share a checkout — a hotfix while a feature is half done, a worktree.
---

## Guides in this skill

When the task fits a row, read that guide first. What this page says about skipping is about its own subject and
does not bind a guide. A `references/...` path inside a guide is relative to that guide's own folder.

| When | Guide |
|---|---|
| Acting on review comments, or asking for a review | `references/review-exchange/guide.md` |
| Work that needs its own worktree | `references/worktree-isolation/guide.md` |

**Ask first.** Every choice that affects the user is theirs: ask with AskUserQuestion, 2-4 options, each with what it
gains and costs, one marked (Recommended) with why. No answer or nobody there: list the open questions and stop. A
hands-off mode typed in this request decides the rest, never a merge, a push, a discard or a PR.

## Done code is not a done branch

"Implementation complete" describes the diff, not the branch. A branch is done
when its work has a destination — merged, in review, deliberately parked, or
deliberately destroyed — and its leftovers are gone. Everything between those
states is inventory: unmerged branches age into conflict farms, and every
"finished" branch nobody closed out is a decision someone postponed.

## The verification gate

Before any destination talk, run the project's full check suite — tests, lint, type-check,
build, whatever the repo defines — not just the tests near the change; local passes compose
into global failures, as in ccm-work's completion gate. A pass of that exact command at the branch's head on this
exact tree counts — `bash "${CLAUDE_PLUGIN_ROOT}/parts/git-workflow/scripts/receipt-fresh.sh" --name suite --root <worktree> --cmd "<suite command>"` prints `fresh:`
with that head — and the report says `Reused:` and names the receipt log; the post-merge suite never reuses. A red
suite ends the conversation: report the failures and fix first; never present destinations for a red branch.

## Evidence, then options

The user chooses the destination; this skill's job is to make that choice
informed. Gather state before asking:

```bash
git diff --stat "$BASE...HEAD"                          # what changed, how much
git rev-list --left-right --count "$BASE...HEAD"        # behind / ahead
git log --oneline "$BASE..HEAD"                         # the commits
```

Then run `bash "${CLAUDE_PLUGIN_ROOT}/parts/git-workflow/scripts/where-we-stand.sh"` for what the diff cannot show:
unpushed commits, stashes, other worktrees, the unmerged branch this one builds on, your open
PRs and their merge order (the `where-we-stand` skill says how to report it). Its Left list
joins the evidence; a TEMP or debug line in uncommitted work is asked about before any push.

Present that evidence plus the suite result, then the destination options — the
set depends on the base (see "The default branch is PR-only" below). For a large
or many-session branch, offer one optional artifact before the destination ask:
a change explainer — what changed, why, decisions and deviations — for a
reviewer who saw none of the work (HTML served on the project's own preview URL,
else markdown). Offer, never default: small branches don't earn the ceremony.
For a feature whose base is NOT the default branch, offer all four: merge
locally, push and open a PR, keep the branch open, discard the work. When the
base IS the default branch, drop "merge locally" — offer only push and open a
PR, keep the branch open, discard the work. Say with "merge locally" and "discard" that
the branch and its worktree are deleted afterwards. Never assume which applies: an
obviously mergeable branch may be an experiment, a scruffy spike may be
tomorrow's release. Interactive sessions ask via AskUserQuestion; headless
sessions report evidence and options, then stop — destructive defaults are how
work disappears. A pick made ahead, `--to pr|merge|keep`, skips only this
question: `references/destination-ahead.md`.

## The default branch is PR-only

The default branch is never a local-merge destination — PR is the sole route
onto it. Resolve which branch that is before offering options:

```bash
def=$(git symbolic-ref --quiet refs/remotes/origin/HEAD 2>/dev/null)
git show-ref --verify --quiet "$def" || def=        # unset, or naming a branch that is gone
def=${def#refs/remotes/origin/}                     # e.g. develop
case "$def" in '' | main | master) def="main master" ;; esac
```

`def` holds both names when the answer is `main`, `master` or nothing: after a rename on the remote a
clone can keep naming the old one, so each counts as the default branch here.

The rule binds ONLY to what `def` names: merging a feature into any other base
(`develop`, a stacked parent) keeps all four options and the Merge protocol.
Two halts, both surfacing rather than acting:

- **HEAD is the default branch** with commits ahead of its upstream (work
  committed straight onto master/main, no feature branch): do not offer it a
  destination. Stop, show the commits, and route the user to move them onto a
  new branch and open a PR — offer to create the branch from here.
- **PR impossible** (base is the default branch but no remote / no `gh`): do
  not silently local-merge onto the default as a fallback. Report that a PR
  cannot be opened and stop; the default branch waits for a real PR.

## Merge protocol

This applies ONLY when the base is not the default branch — a feature based on
the default branch is finished via the PR protocol, never a local merge.

1. Update the base first: `git fetch`, then fast-forward the local base
   branch. Merging into a stale base produces a green merge that explodes on
   push.
2. Merge the feature branch into the base. For each conflict read both sides' commit
   messages, PR, and the issue it closes. Where only one side changed behavior, or both
   changes fit together, resolve it so both intents hold. Where both changed the same
   behavior, ask which wins: this side, that side, or a combination you describe, each
   with what is lost. No answer: leave the merge in progress and say so. Never invent
   behavior neither side had, and never `--abort` to dodge a hunk. One exception: a
   track merge under `/ccm-work:run --tracks` DOES abort and park, because there a
   textual conflict proves the disjoint-file promise was broken.
3. Re-run the full suite on the merged result. The pre-merge pass certified
   the branch against an old base; the merged tree is new code nobody has
   tested. Conflict resolutions are edits like any other.
4. Only after the post-merge suite passes: remove the worktree, then delete
   the branch (`git branch -d` — if it refuses, something is not merged;
   investigate, do not reach for `-D`).

## PR protocol

Push with an upstream (`git push -u origin <branch>`), then write the title
and description from the ACTUAL diff — read `git diff "$BASE...HEAD"` again
rather than trusting session memory, which describes what was attempted, not
what survived.

**Fill the repo's own PR template if it has one** — `.github/PULL_REQUEST_TEMPLATE.md`,
`.github/pull_request_template.md`, `docs/pull_request_template.md`, in that order. Its
headings and checkboxes are what that team's reviewers look for and what their release
tooling parses; three sections of your own discard both. Say which file you filled, or
say none existed. Only with none: state what the change does, why, and how it was
verified, and link the issues it closes.

**Without a template, show the change and its way back.** Add before/after evidence
copied from a run — the failing output then the passing one when a run can show the
change, else the passing run alone, said so — quoting only the lines that carry the
signal, never a token or an env value. For a visual change the user uploads a
screenshot pair (`gh` cannot attach one) and the body names it. Close with one
reversibility line: revert-safe, or it moves data or a public contract — and who is hit
if it is wrong.

**Name the owning teams.** If `CODEOWNERS` exists (`.github/`, repo root, or `docs/`),
match `git diff --name-only "$BASE...HEAD"` against its patterns — last matching rule
wins, as GitHub resolves it — and name the owning teams in the finish report. A PR that
routes past its owners waits on a review request nobody knew to make.

Standing for all three: recorded. No script checks the template, the body's evidence
or reversibility line, or the ownership map; `parts/git-workflow/hooks/no-ai-trailer.sh` reads the body only
for an AI trailer.

Keep the branch and its worktree alive — review feedback
lands here, and deleting the workspace under an open PR guarantees a rushed
re-setup at the worst moment. Watching the open PR is Claude Code's own `/steward` (CI
failures, conflicts, review comments, up to 7 days); `/ship` commits, opens the PR, reviews it
with `/code-review` and then watches it, without this skill's suite gate or destination choice.
Only the user can start either: name `/steward` in the finish report, never run it.

## Stacked and combined branches

**The next milestone before this one merges.** Cut it from the unmerged branch and point its PR
at that branch, so the review shows only the new work:

```bash
git switch -c m2 m1          # origin/m1 after a fetch, when m1 is not local
gh pr create --base m1 …
```

**m1 merges first.** Read where m2's PR points now, `gh pr view <m2> --json baseRefName`; never
assume it followed. Then go by how m1 merged:

- A merge commit: m1's commits sit on the default branch unchanged. `gh pr edit <m2> --base main`,
  nothing to rebase.
- A squash or rebase merge: the default branch holds copies, and m2 still carries m1's originals,
  which reappear in m2's diff and conflict. Replay only m2's own commits, cutting at the m1 that m2
  was made from, before `/ccm-work:clean-gone` deletes it:

```bash
git fetch origin
git rebase --onto origin/main m1 m2
git push --force-with-lease origin m2   # rewrites m2: the suite passes and the user says go first
gh pr edit <m2> --base main
```

**Several PRs into one.** When the user wants one PR in place of several ("a mega PR"), combine them once
and run CI once. When several branches edit one shared file, so each merge conflicts the next, offer it:

```bash
git fetch origin
bash "${CLAUDE_PLUGIN_ROOT}/parts/git-workflow/scripts/combine-branches.sh" --base origin/main --into combined/<name> 12 13 feature/x
```

It makes a new branch from the base and merges each source in the order given with `--no-ff`. A PR
number merges the head commit `gh` names; quote `'#12'` or write `12`, since a bare `#` starts a
shell comment. At the first conflict it stops, names the branch and files and leaves the merge in
progress: resolve it as in Merge protocol, step 2, `git commit --no-edit`, then run
the merges it printed for the rest. It pushes, opens, closes and deletes nothing. It prints the push,
`gh pr create` and `gh pr close` commands: run the full suite on the combined branch, push and open
the PR when the user says so, and close the source PRs only after the combined one merges. Exit
codes: the script's header. Standing: **gate** for the script,
tested in the marketplace repository; **recorded** for running it and for that order.

## Keep-open protocol

Parking is a decision, not a default. Ask why the branch stays open and
what is missing, and record the answer, so the next session is not reverse-engineering intent from a
diff: `python3 "${CLAUDE_PLUGIN_ROOT}/parts/later/scripts/later.py" add "<branch>: <what is missing>" --when "<tag, date or PR>"`
names it at the session start once that has come. A kept branch keeps its worktree; no written
reason = a zombie with paperwork pending.

## Discard protocol

Destruction requires friction. Show exactly what dies — branch name, commit
list, worktree path — and require the user to type the branch name back; a
"yes" is not enough to separate deliberate discard from autocomplete accident.
Only then: remove the worktree, `git branch -D <branch>`, report what died.

## Refresh the project map

If the repo carries a brain map — `.cc-artifacts/brain/INDEX.md`, or a committed `brain/INDEX.md`
from before 2026-11-14 — whose `built:` stamp is behind the merged result, offer `/ccm-work:brain index`
(incremental) alongside the destination step — a branch finish is exactly when the map went
stale. Never run it unasked; it rewrites the map.

## Plugin scratch stays off the branch

Plugins of this marketplace write into the project — mockups, preview state, scratch entries,
run markers; since 2026-11-14 all under `.cc-artifacts/`, the inventory's first row.
`bash "${CLAUDE_PLUGIN_ROOT}/parts/git-workflow/scripts/scratch-ignore.sh" --check` reads `references/marketplace-scratch.tsv` (pattern, plugin,
kind, location, the file that writes it) and exits 1 when a `scratch` or `cleaned` path is on disk
and neither ignored nor tracked; `--apply` writes one managed block into `.gitignore`, rewritten
in place, never a tracked path (that is warned, not ignored). `legacy` rows are what older
versions wrote; `state` rows (the older `brain/`, `design-system/`, `research/`) are left to the team.
`plugin-data` rows are legacy in-repo paths of hook state now under `${CLAUDE_PLUGIN_DATA}`,
kept in the block so old dirs stay ignored; `home` rows (`~/…`) are never touched.
Standing: **gate** for the script's verdict;
**recorded** for running it — `/ccm-work:finish` tells the model to, and "Leave it"
continues. The inventory is **recorded** — a plugin that starts writing a new directory
must add its row, and nothing proves the list complete.

## No zombies

Cleanup has a fixed order because git enforces one: a branch checked out in
any worktree cannot be deleted, so the worktree goes first, then the branch,
then `git worktree prune` for stale registrations. After merge or discard,
verify the end state:

```bash
git worktree list       # only trees that should exist
git branch --list       # no leftover feature branch
```

Two caveats: never remove a worktree the harness or platform created — report
it instead and let the owner reclaim it — and never run `git worktree remove`
from inside the worktree being removed; `cd` to the main checkout root first.

## Anti-patterns

- Presenting merge/PR options before the full suite has passed — offering
  destinations for broken work.
- Skipping the post-merge suite because "it passed before the merge".
- Picking a destination for the user because it seemed obvious.
- PR descriptions written from memory of the session instead of the diff.
- Discarding on an untyped "yes", or force-deleting a branch because `-d`
  refused and `-D` was quicker than understanding why.
- Deleting the branch first, then wondering why the worktree is orphaned.
- Auto-merging in a headless run — no interlocutor, no destructive action.
- Finishing the merge and leaving the worktree behind "for now" — that is the
  zombie this skill exists to prevent.
- Merging a feature into the default branch locally instead of via a PR — the
  default branch is reached only through review.
- Committing directly on the default branch, then finishing it in place instead
  of moving the work to a branch and opening a PR.
