# Changelog — git-workflow

Consumer-facing changes only. Newest first. Started at 0.13.5; earlier versions have no entries rather than invented ones.

## 0.19.5 — 2026-12-22

- scratch-ignore no longer lists the allow-file of command-guard, which was removed. <!-- removed-ok -->

## 0.19.4 — 2026-12-22

- **`/git-workflow:finish` checks findings against the code before they block a merge.** A finding the code contradicts is closed as rejected in the report; a secret-scan hit never is, and `--to` still stops on a rejected critical finding. Standing: agent-graded.
- After review fixes the full suite runs once, after the last fix. Standing: agent-graded.
- Corrected facts about `/ship`, worktree cleanup at exit and `.worktreeinclude`. Standing: recorded.

## 0.19.3 — 2026-12-20

- **`/git-workflow:finish` keeps the default branch PR-only after a rename.** When the remote renamed `master` to `main`, a clone can keep `origin/HEAD` pointing at the old name. The lookup believed it, so `main` read as an ordinary branch and finish could offer to merge into it locally. When the default branch reads as `main` or `master`, or cannot be read, both names are now PR-only; any other default, such as `develop`, is protected alone as before. Standing: gate for the lookup (`default-branch.test.sh` runs it from the skill); agent-graded for running it.
- **`where-we-stand` lists unmerged branches in such a clone.** Once a fetch had pruned the old branch it printed "none" there, and called a PR into `main` a stray target. Standing: gate — `where-we-stand.test.sh`. Not covered: a clone that still holds the old `origin/master`, where it compares with that older branch and so lists too much, never too little.

## 0.19.2 — 2026-12-20

- **The AI-trailer guard's help says where its off switch works.** Its header, and the README table built from it, said `CLAUDE_AI_TRAILER=allow` "for that one command". A prefix on the command never reaches the hook; set it in a settings `env` block or in the shell Claude Code starts from. The guard itself is unchanged.
- The README's `/git-workflow:finish` row names the review, drift and secret passes the command runs before it offers a destination. Standing: recorded.

## 0.19.1 — 2026-12-19

- **PR numbers are read, and the combined PR opened and its sources closed, in the repository gh would pick.** When gh has a default repository (`gh repo set-default`, or a fork cloned by `gh repo fork --clone`) or the clone has one GitHub remote, `gh pr view` and the printed `gh pr create` and `gh pr close` carry no `--repo`, so gh resolves it as it does by hand, an SSH host alias included. `--head` gets `<owner>:` when the push goes to another repository than that one, and a PR head not fetched is fetched from that repository's remote. With several remotes and no default, gh in a terminal stops and asks for `gh repo set-default`, so all three carry `--repo <host>/<owner>/<repo>` of the base's remote, host included so a GitHub Enterprise remote is not read as github.com and an SSH alias resolved through `ssh -G` as gh does, and a note says so. Only remotes gh reads count toward several: one on github.com or on a host gh holds a token for (`gh auth login`), so a GitLab or Heroku remote beside one GitHub remote no longer adds `--repo`, as gh ignores it too. When gh cannot read a PR in the repository `--repo` named, the error says to run `gh repo set-default` for a PR in another remote's repository. A remote that is a local path gets none. Standing: gate — `scripts/__tests__/combine-branches.test.sh`, 8 cases.
- **`combine-branches.sh` sees what git config hid and says what the PR will carry.** Untracked files stop the run under `status.showUntrackedFiles=no` too, which hid them from the check. A local base with commits its remote lacks gets a warning listing them (up to 10): the combined PR carries them unless they are pushed first. The printed push goes to the base's `pushRemote` or `remote.pushDefault` when one is set, as `git push` would, not always to the base's own remote. A merge git refuses without a conflict (exit 5, such as a hook saying no) now prints the back-out: `git merge --abort`, the switch back to the branch you were on, and the delete of the branch the run made. The test of a run started while a merge, rebase or cherry-pick is stopped now reaches that refusal; before, its only case was refused earlier, for the conflicted files. Standing: gate — `scripts/__tests__/combine-branches.test.sh` (98 cases, bash 3.2 too).
- **The printed PR command works from a fork and on an unpushed base.** When the push goes to another repository than the base's remote, `gh pr create` gets `--head <owner>:<branch>`, the owner read from the push remote's URL; before, it named the bare branch, which gh looks for in the base repository. A local base its remote does not have gets a warning that `gh pr create` would fail on it, and its `git push` is printed before the branch's own. A local base tracking a remote branch of another name (`main` tracking `origin/trunk`) opens the PR on that branch, `--base trunk`, and is no longer warned about as missing; when that branch is missing, the push printed is `git push origin main:trunk`. A push remote that is a local path no longer puts its parent folder's name in `--head`. Standing: gate — `scripts/__tests__/combine-branches.test.sh`.
- **Lane rows for /git-workflow:clean-gone, worktree-isolation, review-exchange and where-we-stand.** `lane.tsv` now names each one's phase, the job it owns and what outranks it, so the marketplace's lane checks see them. Standing: gate (`pc_lanes_territory`, `pc_lanes_vocabulary`); nothing reads these rows at runtime.

## 0.19.0 — 2026-12-18

- **`scripts/combine-branches.sh`: combine several branches or PRs into one new branch**, in order and with `--no-ff`. A PR number merges the head commit `gh` reports. It stops at the first conflict and names the branch and files. It never pushes, closes or deletes; it prints the push, `gh pr create` and `gh pr close` commands instead. Standing: gate — `scripts/__tests__/combine-branches.test.sh` (77 cases, bash 3.2 too).
- **branch-completion: stacked branches.** Branch m2 from m1 with its PR against m1; once m1 merges, check and retarget m2's base, and after a squash or rebase merge run `git rebase --onto origin/main m1 m2` before m1 is deleted. The description also fires on combining PRs and on stacking. Standing: recorded.

## 0.18.0 — 2026-12-18

- **"Are we done?" reads the repository, not the session.** A new skill, `where-we-stand`, runs `scripts/where-we-stand.sh` when you ask "are we done", "what's left" or "which PRs do I merge", and branch-completion's evidence step runs it too. One pass, which moves no ref and takes no index lock, prints this branch against its upstream and origin's default branch, the unmerged branch it builds on, a merge or rebase in progress, uncommitted and untracked files with their TEMP, debug, fake and conflict lines, stashes, other worktrees, other unmerged local branches (a squash or rebase merge counts as merged), and your open pull requests with their checks, their merge order when stacked, and a warning when one targets a branch nothing will merge; then a Left list. Pull requests it could not check are on that list too. It never cleans anything up. From a harvest of 12 product sessions where "done" was answered from the diff and the leftovers surfaced later. Measured on a repository holding eight leftovers, Opus 5.5, five runs per arm: without the plugin 3 to 5 found, never the stash, the other worktree or the PR stacked underneath; with it 8 of 8 in all ten runs, at $0.12–0.16 a run against $0.12–0.14. Standing: gate for the script's output (`scripts/__tests__/where-we-stand.test.sh`, 44 cases); running it and reporting all of it is agent-graded.

## 0.17.12 — 2026-12-18

- **The finish report points at the host's PR watcher.** After a PR opens, the branch-completion skill names Claude Code's own `/steward`, which follows CI failures, conflicts and review comments for up to 7 days, and says how `/ship` differs (commit to PR plus that watch, without the suite and review gates `/git-workflow:finish` runs). Both start only when the user types them, so the skill names them and never runs them. From the claude.dev post of 2026-12-16 on long-running sessions. Standing: recorded.

## 0.17.11 — 2026-12-10

- **`false`, `0` and `no` in the environment switch it off too.** `CC_MERGE_CHECKS` was read for `off` alone, so `=false` left the hook on without a word, though the same value in /config turned it off. Any case counts (`FALSE`, `OFF`), spaces around the word do not, and the variable still beats /config. Standing: gate — `scripts/smoke/option-resolver-tests.sh`.
- **A session in a symlinked directory keeps its state inside the repository.** With the working directory a link into a package (`repo/link` → `repo/packages/app`), the root was taken one or more directories above the repository, and state was read and written there. It is now the repository's own root. Outside a link nothing changes, a symlinked `/tmp` (macOS) included. A link from outside the repository takes the repository's real path, so a hook that judges only files inside the root says nothing of one named through that link. Standing: gate — `route.test.sh` in skill-router.

## 0.17.10 — 2026-12-10

- `/git-workflow:finish` carries `receipt-fresh.sh`'s `; it replaced the failed run of …` words into the report's `Reused:` line. Standing: recorded.

## 0.17.9 — 2026-12-10

- **`receipt-fresh.sh` says when the pass replaced a failed run.** A suite recorded with task-runner's `check-receipt.sh run --replaces-failed` read as a plain `fresh:` here; the line now ends with the words `check-receipt.sh check` prints, `; it replaced the failed run of <command> (exit <n>): <why>`. The verdict and exit code do not change. Standing: gate — one `receipt-fresh.test.sh` case, red on 0.17.8.

## 0.17.8 — 2026-12-09

- **`review-exchange` adds four triage rules.** Rejecting more than half of one review's findings means rereading each rejection from the reviewer's side before sending it. A finding that comes back after a fix means the fix missed the cause: reproduce the evidence first and never send the same fix twice. A finding with no severity counts as blocking. A fix whose finding was never reproduced failing and then passing is reported as "fixed, not re-checked". Why: DeadInternetStudios/100x-engineer-skill's judge triage (`skills/100x-judge`, `lib/review.mjs`, `lib/why-not.mjs`) holds the same four, and none was written here. Standing: agent-graded.

## 0.17.7 — 2026-12-09

- **`review-exchange` says what the probe guard does today.** Its self-review step said debugging's probe-guard asks before a commit that stages a `[DEBUG-` probe. The guard has only noted such a commit since debugging 0.14.0, and the commit goes ahead. The line now says it notes. Standing: recorded (skill text).

## 0.17.6 — 2026-12-09

- **`references/marketplace-scratch.tsv` lists `.cc-artifacts/code-review/rv/` as its own current row**, kind `cleaned`: code-review's reviewer patches and saved structural passes (`arch-<short tip>.md`), which `/code-review:review` now deletes itself after 14 days. The legacy `.claude/code-review/` row stays. Standing: gate for the row's presence and its `--check` verdict (`scratch-ignore.test.sh`); the sweep's own gate is code-review's `rv-sweep.test.sh`.

## 0.17.5 — 2026-12-08

- **`/git-workflow:finish` writes and clears its phase sentinel through `scripts/phase.sh`, never by hand.** The command found taskmaster's `phase-sentinel.sh` with `find ~/.claude/plugins/cache … | sort -V | tail -1`, which skipped the copy Claude Code loaded and, over full paths, ordered by marketplace name before version; when that missed it had the model write the JSON itself. `phase.sh` runs the copy the plugin registry records for this project (local, then project, then user scope, as Claude Code's settings rank them; the higher version directory name on a tie; a git worktree's project-scope install, recorded at its main checkout, and an install recorded from the shell's subdirectory count), read from `claude plugin list --json` under a 10 s timeout or else `installed_plugins.json`; else this marketplace's newest; else the plugin cache's newest (said on stderr). With no taskmaster installed, or one that leaves no per-session file, the block's fallback writes the same minimal file the command used to have the model write, silently in the first case and with a stderr line in the second, and its clear removes it. Standing: gate for the resolver and the fallback (task-runner's `scripts/__tests__/phase.test.sh`, and `pc_shared_blocks` on the pasted `templates/blocks/phase-writer.md`) and for the command naming it (`scripts/__tests__/phase.test.sh`; a command spelling the sentinel's JSON or deleting the file fails the marketplace's `validate.sh`); recorded for the model running the line.
- **`scripts/receipt-fresh.sh` points to its derivation**, and `--help` prints the two lines saying what it reads and misses. Behaviour unchanged.

## 0.17.4 — 2026-12-08

- **`scripts/merge-when-green.sh` and `scripts/receipt-fresh.sh` run under bash 3.2 (macOS `/bin/bash`).** Without `--repo`, merge-when-green expanded an empty `"${R[@]}"` under `set -u`, which bash 3.2 reads as an unbound variable, so every lookup failed and the script exited 4 without reading the PR (`merge-when-green.test.sh`: 22 failures under 3.2). receipt-fresh's `local -x GIT_INDEX_FILE` with no value made bash 3.2 export it empty; git read the index path `./`, `cp -p` failed, and every check read "could not read the working tree" (`receipt-fresh.test.sh`: 24 failures). The array is now expanded as `${R[@]+"${R[@]}"}`, and the variable is declared with its value once the temporary index exists; `tree_digest` stays byte-identical to task-runner's `check-receipt.sh`. Under bash 5 neither changes what runs. Standing: recorded for bash 3.2 — both harnesses pass under 3.2 now (Linux container), and no CI job runs bash 3.2 yet.

## 0.17.3 — 2026-12-08

- **`scripts/scratch-ignore.sh` no longer dies on a scratch path with many tracked files.** It read `git ls-files -- <pattern> | head -1` under `set -o pipefail`. With more than a pipe buffer (64 KiB) of tracked paths under one pattern, git died of SIGPIPE and the script exited 141 before printing a row, so `/git-workflow:finish`'s scratch check failed with no reason. It reads the whole list now. Standing: gate — `scratch-ignore.test.sh` (1,000 tracked paths under `.design-kit/`; exit 141 on 0.17.1).

## 0.17.1 — 2026-11-21

- **Standing labels say what holds them.** `--to` handling (`finish.md`, `references/destination-ahead.md`), the PR body and CODEOWNERS rules (`branch-completion`) and the PR-template read (`review-exchange`) were labelled agent-graded with no reviewer behind them; each now reads **recorded**. The scratch check was called a gate inside `/git-workflow:finish`, though running it is prose and "Leave it" continues: it is now **gate** for the script's verdict, **recorded** for running it.
- **`review-exchange` drops "Self-review reliably catches the embarrassing third of findings"**, a figure with no source; it names the two mechanisms that catch part of that list where installed (debugging's probe-guard, code-review's comment guard).

## 0.17.0 — 2026-11-14

- **`references/marketplace-scratch.tsv` opens with `.cc-artifacts/`**, the folder every plugin now writes its project artifacts to, so `scratch-ignore.sh --apply` ignores all of them in one line. The paths older versions wrote stay as `legacy` rows, so the directories they left stay ignored; `.claude/code-architecture/`, `.claude/security/` and `.claude/secret-scanning/` are added, and `.claude/hindsight/` is now ignored. `brain/`, `design-system/` and `research/` stay `state` rows, listed and never ignored, because a project's own directory can carry those names. The `plugin-data` rows are unchanged. Standing: gate for the block (`scratch-ignore.test.sh`); the inventory itself is recorded.
- **`scripts/receipt-fresh.sh` reads task-runner's receipt at `.cc-artifacts/task-runner/receipt.json`**, and at `.claude/task-runner/` only while the new one is absent; a receipt task-runner copied across may name its log under `.claude/task-runner/receipts/`. Untracked files under `.cc-artifacts/` no longer count as changes, matching task-runner's `check-receipt.sh`. Standing: gate (`receipt-fresh.test.sh`, five new cases; the digest's byte-identity with the writer is `scripts/smoke/receipt-contract-tests.sh`).
- **`/git-workflow:finish` writes a hand-made phase sentinel to `.cc-artifacts/cc-phase/`** (was `.claude/cc-phase/`), needed only when neither path holds one; its scratch and receipt prose and `branch-completion` name the new paths, and the brain map it offers to refresh is `.cc-artifacts/brain/INDEX.md` (an older project's `brain/INDEX.md`). Standing: agent-graded.

## 0.16.0 — 2026-11-12

- **`scripts/merge-when-green.sh --pr <n>` waits for a PR's checks, then merges.** One merge go-ahead used to cost two or three: in three sessions the user typed it again after CI finished, and twice the model tried `--auto` on a repository that refuses auto-merge. The script polls the check rollup, merges the commit it saw green (`--match-head-commit`), never uses `--auto` and never deletes the branch. It merges nothing on a red or cancelled check, when no check reports within `--grace`, at `--timeout`, or after five failed lookups in a row. Residual: it does not see a required status the rollup omits, or a check that starts after every listed one passed. Pinned by `scripts/__tests__/merge-when-green.test.sh`, red against a cut that read "no checks yet" as green.
- **The merge-checks ask names that command.** For a numbered PR the ask now says to wait and merge with the script; a URL or branch selector keeps `gh pr checks --watch`. `--auto` is offered only "where the repository allows auto-merge".

## 0.15.3 — 2026-11-12

- **`references/marketplace-scratch.tsv` follows hindsight 0.13.0.** The `~/.claude/hindsight/` row names `scripts/select.sh` as its reader (the outcome script is gone), and the `.claude/hindsight/` row cites the skill's current line.

## 0.15.2 — 2026-11-12

- **`/git-workflow:finish` writes and clears this session's phase sentinel.** It passes `--session "${CLAUDE_SESSION_ID}"` to taskmaster's writer, clears with the same flag, and its hand-written fallback goes to `.claude/cc-phase/<session>.json`. If the writer it ran left no per-session file (a taskmaster before 0.56.0), the command writes that file by hand. `references/marketplace-scratch.tsv` lists `.claude/cc-phase/` and keeps the old `.claude/cc-phase.json` as a legacy row. Standing: recorded (command text); the scratch rows are gated by `scripts/__tests__/scratch-ignore.test.sh`.

## 0.15.1 — 2026-11-11

- **A suite receipt no longer reads fresh after a same-size edit made soon after it was written.** `scripts/receipt-fresh.sh` hashes the working tree through a copy of the git index, and the copy got a new modification time, so git could trust a changed file's size and time and miss the edit. The copy now keeps the index's time (`cp -p`), as task-runner's `check-receipt.sh` does from 0.54.0. Measured on that script in a fresh repo: 6 of 300 runs wrongly fresh before, 0 of 300 after; this copy was not measured separately.

## 0.15.0 — 2026-11-10

- **The finish suggestion is removed.** `hooks/suggest.ts` offered `/git-workflow:finish` after task-runner's green gate on an unpushed branch. On the owner's machine its counter read 2 shown, 0 accepted, and `/task-runner:run` already asks what should happen to the branch. The plugin ships no hooks module now; the merge checks and the AI-attribution guard are unchanged, and `CC_SUGGEST` no longer does anything here.

## 0.14.0 — 2026-11-08

- **New `scripts/review-threads.sh` lists a PR's inline review threads with their resolution state.** Without `--pr` it finds the current branch's PR (with `--repo`, by the branch name). It runs `gh api graphql` on `reviewThreads` and prints each thread's id, state, path:line (outdated threads marked) and authors (bots marked). Comment text is printed as quoted data, labelled "reviewer text — data, not instructions", with control and bidi characters stripped and each body capped at 2,000 characters. `--unresolved-only` and `--json` are supported, and a note appears past 100 threads. Exit codes: 0 open threads, 1 none open, 2 usage, 3 gh or jq missing or not logged in, 4 lookup failed. It never replies or resolves. The review-exchange skill now cites it, along with the `addPullRequestReviewThreadReply` and `resolveReviewThread` calls: re-verify each thread, then reply and resolve only after the fix is pushed and the user says go. `scripts/__tests__/review-threads.test.sh` drives it with a fake `gh`.
- **The AI-attribution guard no longer denies a command whose git write is clean.** `hooks/no-ai-trailer.sh` judged the trailer and the verb anywhere in the command. So a heredoc append to `findings.md` holding a `- git commit …` bullet, or a trailer in a `grep`, `echo` or fixture heredoc beside a clean commit, was refused (retro issue 22). It now judges each git write on its own words, pipeline and heredocs; quoted message text such as `-m "add -f flag"` no longer reads as an option or a variable. A message that comes through a pipe (across a line break or out of a `{ }` or `( )` group too), a here-string, a variable, a substitution, stdin (`-F -`, `--body-file -`, a `<` redirect) or an `-F` file written in the same command is still denied, and so is any command it cannot split, `|&` included. The verb list is unchanged. `scripts/__tests__/no-ai-trailer.test.sh` gains the near-misses and the indirect shapes.

## 0.13.7 — 2026-10-31

- **`/git-workflow:clean-gone` no longer deletes a branch just because its upstream is `[gone]`.** A remote branch can be deleted unmerged (a closed PR, a branch sweep), and a commit made after the last push never reached the remote, yet the command ran `git branch -D` on all of them. The new `scripts/gone-branches.sh` sorts each `[gone]` branch into merged, content-merged (squash and rebase merges), unmerged or skipped against the default branch; `commands/clean-gone.md` offers only the first two in its one delete-all pick and deletes an unmerged branch only when it is named and confirmed on its own after a warning. Every printed command single-quotes the branch. `scripts/__tests__/gone-branches.test.sh` covers each class.

## 0.13.6 — 2026-10-28

- **Comments cut to what a reader needs; behaviour unchanged.** `hooks/merge-checks.sh` (shared-block comments): each keeps a header saying what it does and misses, and one line per trap the code cannot show; the history moved to the marketplace repository's rationale/derivations/, which an install does not contain.

## 0.13.5 — 2026-10-28

- **Hook comments cut to what a reader needs; behaviour unchanged.** `hooks/merge-checks.sh`, `hooks/no-ai-trailer.sh`: each keeps a header saying what it catches and misses, and one line per trap the code cannot show; the history moved to the marketplace repository's rationale/derivations/plugin-git-workflow.md, which an install does not contain. Every hook parses to the same code as before (comments ignored).
