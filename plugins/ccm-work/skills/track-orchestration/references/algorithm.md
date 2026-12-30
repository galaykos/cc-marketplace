# Track orchestration algorithm

Read expands no variables: `${CLAUDE_PLUGIN_ROOT}` on this page means this plugin's folder, the one that holds
the `skills/` directory this file is in. Write its absolute path into a command before running it.

The step-by-step the `track-orchestration` orchestrator runs. All git commands are pinned with `-C`; no command relies on an
inherited cwd.

## Definitions

- **run branch** — the dedicated non-base branch the run commits to. Preconditions: not
  a base/protected branch (master/main), and the main tree is clean. Otherwise the user is asked
  (SKILL.md § Preconditions) before any track starts.
- **cap** — `min(eligible, 4)` by default, or the `--tracks=N` value clamped to `[1,6]`.
- **`<wt>`** — a track's worktree path, `.claude/worktrees/<run-branch>-track-<slug>`.

## 0. Setup

1. Verify the run-branch precondition; establish the run branch.
2. Write a liveness marker `.cc-artifacts/task-runner/tracks-run-<id>.lock` (a unique id).
3. Detect orphans: for each `<run-branch>-track-*` entry in `git worktree list` with no
   live lock, show what each holds and offer cleanup (headless: skip, log). Never list foreign worktrees.

## 1. Classify (per references/eligibility.md)

0. **Announce the tier** (the index is readable from here; §0 runs before it is opened, so
   the banner cannot live there). Read BOTH markers — `Ultra:` when present, ELSE `Goal:`
   (a `Goal:` with `boost=off` is a standard run: no tier, no red-team bar the range teeth lens
   (SKILL.md § An index that already carries `Verify: range`); neither makes the run hands-off by itself) —
   resolve per task-execution's `references/boost-execution.md`, then print once:
   `⚡ Ultra run — workers model=<marker-model>→<resolved>, effort=<effort>` or
   `▷ Standard run — workers inherit the session model (<model>) · effort: <effort>`.

Run `"${CLAUDE_PLUGIN_ROOT}/parts/task-runner/scripts/plan-overlap.sh" --index <00-INDEX.md>` and take its lines as given
(`eligibility.md` says what it applies): `eligible` milestones may be tracks, `after:` lines order the
waves; the rest are **serial milestones** (orchestrator, main tree, dependency order). No `Files:`
lines, or 0–1 milestone eligible → ask (SKILL.md § Preconditions, "When tracks cannot run"). (Proportionality law: `.claude/skills/authoring-skills/SKILL.md` (in the marketplace repository) "The four laws".)

## 2. Wave loop (strict dependency waves — fork-join)

Repeat until no eligible milestone remains:

1. **Select** the launchable eligible milestones (all their dependency milestones have
   merged), up to `cap`, whose file-sets are also disjoint from each other.
2. **Create** each track's worktree + branch and its worktree-local dir. Per
   `ccm-work:branch-completion (worktree-isolation guide)`, PROVE `.claude/worktrees/` is ignored before the
   first `git worktree add` — never place a worktree bare in a tracked path:
   ```
   git check-ignore -q .claude/worktrees \
     || printf '\n.claude/worktrees/\n' >> "$(git rev-parse --git-path info/exclude)"   # this clone only, no commit
   git branch <run-branch>-track-<slug> <run-branch>
   git worktree add .claude/worktrees/<run-branch>-track-<slug> <run-branch>-track-<slug>
   mkdir -p <wt>/.cc-artifacts/task-runner
   cp .cc-artifacts/task-runner/.gitignore .cc-artifacts/task-runner/env-notes.md <wt>/.cc-artifacts/task-runner/
   bash "${CLAUDE_PLUGIN_ROOT}/parts/task-runner/scripts/track-ports.sh" claim --id <slug> >> <wt>/.cc-artifacts/task-runner/env-notes.md
   ```
3. **Dispatch** the wave as ONE `Workflow` `agent()` batch (this blocks until all
   return — that is why scheduling is wave-granular, not rolling). Each track-worker
   dispatch carries the contract in §Dispatch below. Neither path takes a per-dispatch
   timeout; the host's stall window ends a track only when its output stops (10 minutes by
   default; `stallMs` on an `agent()` call, `CLAUDE_ASYNC_AGENT_STALL_TIMEOUT_MS` for every
   agent, Agent-tool subagents included). A workflow agent restarts up to five times, then
   comes back `null`; a subagent is aborted and its stall reported. A track that keeps working
   holds its wave until it returns or the user stops it. No `Workflow`
   tool: send the wave as Agent calls in ONE message,
   `subagent_type: ccm-work:task-executor`, `model:` as a parameter and `effort:` only when
   the Agent tool lists it. In an interactive session they start in the background and each
   reports in its own completion notification; the wave stays fork-join because you merge
   nothing and start no serial milestone until the last track of the wave has reported.
   **Tier is a PARAMETER of this call, not prose in the prompt:** under a marker pass
   `model:` (and `effort:`, valid on this `Workflow` path) as `agent()` options, using the
   tier RESOLVED per task-execution's `references/boost-execution.md` — never the literal `auto`, which is
   not a model. Prompt item 5 below is an informational echo only; it sets nothing.
   **The WORKER is a parameter of the same call:** pass
   `agentType: 'ccm-work:task-executor'`; omitted, generic workflow subagents run and the
   executor's contract never reaches the tracks (`task-execution/references/routing.md` step 5).
   A track worker stays `task-executor` rather than a specialist even when its cards
   carry specialist tags: it runs mixed cards INLINE as a leaf (§Dispatch item 4), so
   there is no per-card resolution to bind, and per-card skill priming is what carries
   the framework knowledge instead.
4. **Await** the whole batch. Update `00-INDEX.md` (only the orchestrator writes it) for a
   track that returned a park reason or no report (`null` from `agent()`, or a stall or error
   from the Agent call): its milestone's `Status:` line under the
   heading, `running(worktree)` → `parked (<reason>: <detail>)`, and its cards' cells through
   `parts/task-runner/scripts/card-status.sh`, `parked` with the worker's own reason (`evidence` for no report).
   A green track keeps `running(worktree)` and its cards stay as they are until §Merge writes
   them. A track state never goes in a card cell.
5. **Merge greens** (§Merge). A merge unblocks dependent milestones for the next wave.
6. Interleave any now-unblocked **serial** milestones (run inline in the main tree).

## Dispatch (the track-worker contract)

The prompt to each track-worker contains, in order:

1. The delegation-contracts **discipline preamble** verbatim (Read
   `${CLAUDE_PLUGIN_ROOT}/skills/delegation-contracts/references/discipline-preamble.md`
   and paste it).
2. The worktree **absolute path**, and: *"Your cwd resets between bash calls. Pin every
   command to this worktree with `git -C <abs>` or absolute paths. Do not touch any path
   outside it. Do not write `00-INDEX.md` (you do not have it)."*
3. The milestone's card **text** inline, in dependency order.
4. For every skill named in the cards' `<skill>` elements, the orchestrator resolves its
   installed `SKILL.md` and injects a `Read <abs-path>` line HERE (delegation-contracts
   § Skill priming) — the leaf cannot self-load skills, so priming it at dispatch is the
   ONLY way a framework card in a track reaches its worker with the skill loaded. Then:
   *"Run these cards INLINE yourself — do not route to specialist agents (you are a leaf
   and cannot); Read every primed SKILL.md above before implementing its card."*
5. Under ultra, an INFORMATIONAL ECHO of the tier already set as an `agent()` parameter in
   §2 step 3: *"Dispatched at model=<model>"* (and effort=<effort> when the call carried
   it). This line documents the tier; it never sets it.
6. *"Before reporting any card done, run the per-card negative-control —
   `<abs-negative-control.sh> --verify "<the card's exact verify>" --target
   <card's declared impl file> --root <worktree-abs> --auto --record-dir <abs-main-repo-nc>
   --card <cardId>` (exit 5 saying `--auto` found no edit: the same call with
   `--mutate '<sed expression>'` in place of `--auto`; a manual/visual verify
   line, or a card that declares no single implementation file: run no control and return the card id
   with why it cannot run, under `QUESTIONS` — never a silent skip). When done: `git -C <abs> add -A && git -C <abs> commit -m '<milestone>
   (track)'`, then return: touched files, the exact verify command + its tail output,
   each card's negative-control result, `QUESTIONS`, and the commit sha. If you cannot finish,
   return a park reason instead — do not force a pass."*
   A control that cannot run is skipped on the user's yes (task-execution `references/negative-control.md`
   § Exemptions); the orchestrator then records it itself:
   `negative-control.sh --skip "<why it cannot run>" --record-dir <abs-main-repo-nc> --card <cardId>`.
   The orchestrator substitutes `<abs-negative-control.sh>` with the ABSOLUTE path to
   `"${CLAUDE_PLUGIN_ROOT}/parts/task-runner/scripts/negative-control.sh"` at dispatch time (the leaf has no
   `CLAUDE_PLUGIN_ROOT` and a bare script name is command-not-found in its worktree), and
   `--root` with the worktree's absolute path.

   **`<abs-main-repo-nc>` is the MAIN repo's `.cc-artifacts/task-runner/nc`, absolute — never the
   worktree's**: that dir is gitignored, so a worktree-local record merges nowhere and the
   gate refuses the stop (SKILL.md § Coverage records on this path).

   Under the index's exact `Verify: range` line, item 6 carries no control: the worker verifies
   each card, commits and returns the same report without control results (SKILL.md § An index
   that already carries `Verify: range`).

## Merge (per track, on the orchestrator)

1. `git -C <wt> diff --name-only <run-branch>...` → the track's **actually-touched** set.
   If any touched path is undeclared AND overlaps another track's set → **park** (do not
   merge); reason = undeclared overlap + the paths: `Status: parked (evidence: …)`, its cards
   `parked` with reason `evidence`.
2. Else `git -C <repo> merge --no-ff <run-branch>-track-<slug>` into the run branch. A
   textual conflict → `git merge --abort`, **park** with the conflicting files as evidence, the
   same two writes as step 1; never auto-resolve.
3. On clean merge, and only then → `Status: merged (<merge sha>)` on the milestone and its
   cards `done` through `card-status.sh`: a card reads done only for code the run branch
   holds. A card with an open entry under `QUESTIONS` is not done: it goes `parked (needs-user:
   <question>)`, and a card that depends on it `blocked`, until the user has answered. Keep the worktree+branch for now
   (removed only after a green final gate).

## 3. Serial milestones + final gate

1. After the wave loop, run every remaining **serial** milestone inline in the main tree,
   in dependency order (normal per-card execution, the per-card dispatch/routing procedure is available here).
2. First ask the questions that waited, then `close-run.sh --check` and the whole-range review with `RV-RANGE: <HEAD12>`
   (task-execution `references/run-close.md`, down to § The whole-range review), its fixes committed. Under an `Ultra:`/`Goal:` marker
   (not `boost=off`) the code-redteam panel comes next, its fixes committed too. Then ask about the findings
   left (`run-close.md` § The findings you did not fix) and run **one** full project
   check suite on the merged run branch, through
   `bash "${CLAUDE_PLUGIN_ROOT}/parts/task-runner/scripts/check-receipt.sh" run --name suite -- bash -c '<whole suite>'` (the close reads its receipt), AND the behavioral-gate
   (`"${CLAUDE_PLUGIN_ROOT}/parts/task-runner/scripts/behavioral-gate.sh" --isolate --changed <all merged tracks' files>`
   in background Bash with `timeout: 7200000`; Read `${CLAUDE_PLUGIN_ROOT}/skills/behavioral-gate/SKILL.md`,
   which the Skill tool cannot load) — the merged code is exercised here, not just re-linted.
   Pass the code-redteam panel the resolved `model` and `effort` as `agent()` parameters (per its skill) — it never reads the index
   itself, so an unpassed tier means it silently runs native.
   Under the index's exact `Verify: range` line the close is range-verification's § At close
   instead, its `RT-LENS: teeth-<HEAD12>` round included on a boosted, unboosted or `boost=off` index.
3. **Green** → close the run first, every worktree still there, with
   `bash "${CLAUDE_PLUGIN_ROOT}/parts/task-runner/scripts/close-run.sh" --session "${CLAUDE_SESSION_ID}"` from the repo root (task-execution `references/run-close.md` § The close
   says what each exit means and which lines the report copies). Exit 0 → delete merged track branches, `git worktree remove` their (clean)
   worktrees, `track-ports.sh release --id <slug>` each, drop the lock, hand off to `ccm-work:finish` on the run branch.
4. **Red** → do not roll back. Preserve the run branch, all track branches, and their
   worktrees; report the failure and point the user at the retained branches for bisection.

## Partial failure, no report, cleanup

Per SKILL.md § Merge, park, and partial failure and § Preconditions: no report →
`parked (evidence: no report)`, worktree retained; a parked track's dependents are blocked, to the
backlog; merge the greens and gate what merged; empty merged set or a cascaded root →
**failed / no-op**, never green. Every remove/delete targets ONLY this
run's `<run-branch>-track-*` names, cross-checked against `git worktree list`; never
`git worktree remove --force`.

## Consumer-repo caveat

This marketplace repo has no dependency install. A consumer repo with dependencies must,
per `ccm-work:branch-completion (worktree-isolation guide)`, install deps (`npm ci` / `composer install`) and
copy untracked env/fixtures into each fresh worktree, and run a baseline check and record
its result, BEFORE the track-worker's first edit — the baseline is mandatory (the cited
skill requires it), so a pre-existing red test is attributed to the repo, not misblamed
on the track. Otherwise its verify fails in a bare worktree.
The "~200–500ms + disk per worktree" cost is for no-install repos; with installs the
per-worktree setup dominates and may erase the parallelism win for small milestones.
