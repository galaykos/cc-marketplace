---
name: where-we-stand
description: Use when the user asks whether the work is done or what is left before merging — "are we done", "what's left", "anything left before I merge", "which PRs do I merge", "is the repo clean", "all worktrees deleted?" — and before telling them a branch is ready. Also when work is put off for later, or the user asks what was: "remind me after the release", "what did we put off".
---

## Read the repository, not only the diff

"Done" is a property of the repository: a commit that never left this machine, a stash, a second
worktree, the branch a PR is stacked on, a failing check on the PR underneath. Answer from the
script's output, never from memory of the session:

    bash "${CLAUDE_PLUGIN_ROOT}/parts/git-workflow/scripts/where-we-stand.sh"

It prints Branch, Working tree, Stashes, Other worktrees, Local branches not merged, Open pull
requests and a closing Left list. Exit 0: nothing open; 1: something open; 2: not a repository.
Pull requests are yours only and need `gh` signed in; without it the section says "not checked".
Say so, and never report the PRs as fine. Ahead and behind are as of the last fetch.

## Report it

- Lead with the verdict in one line: done, or not done and the main reason.
- Then each Left item with what could be done about it, in this order (doing any of it waits for the
  user's pick): what would ship wrong (a marker
  line such as TEMP, debug or fake in uncommitted work; a failing check; a merge or rebase left
  half done; a PR targeting a branch nothing will merge), what would be lost
  (unpushed commits, a stash, commits only another worktree or branch holds), then housekeeping.
- Stacked PRs: give the merge order the script prints. The later PR merges after the one it is
  stacked on, or is retargeted to the default branch first.
- A marker line is a question, not a verdict: quote it and ask whether it should ship.
- The script reads state, not code: still read the branch's own diff for unfinished work (a stub, a
  doc naming something that does not exist) and report it beside the Left list.
- Checks you did not run (tests, a build) stay unchecked: name them, do not imply them.

## The later list

Putting off something the user asked for is their decision: offer it with what waiting costs, and add
the row after their yes. Work put off until a release, a date or a merged PR goes on one list per
repository. ccm-work names a
row at the session start once its tag exists, its date has come or its PR is merged. A comment that
says so (`TODO: drop once v2.0 is tagged`) goes on it by itself, and the row leaves with
the comment. For anything else:

    python3 "${CLAUDE_PLUGIN_ROOT}/parts/later/scripts/later.py" add "<what>" --when "after v2.0"

`--who you` marks what only the user can do; `list` shows the rows, `done <id>` closes one. A
condition with no tag, date or PR in it is listed and never called due: say so to the user. The script
prints "Put off" from the same list; those rows are not this branch's work.

## Never clean up on your own

Dropping a stash, removing a worktree, deleting a branch or discarding a change loses work. List
what each would lose and let the user choose; `/ccm-work:clean-gone` handles branches whose
upstream is gone. A worktree the script marks "made by a tool" (under `.claude/worktrees/` or
`.codex/worktrees/`) is that tool's to remove: report it, never remove it.

Standing: the script's output is a gate, tested in the marketplace repository; running it and
reporting all of it is agent-graded.
