# Card agent routing (main-runner only)

Read expands no variables: `${CLAUDE_PLUGIN_ROOT}` on this page means this plugin's folder, the one that holds
the `skills/` directory this file is in. Write its absolute path into a command before running it.

Only the main `/ccm-work:run` orchestrator routes (it spawns subagents and sees the
agent-types list); a resolved worker is a **leaf** that never re-routes. Tag keys stay in
sync with `ccm-work/skills/task-cards/references/agent-tags.md`
(`scripts/validate.sh` fails on drift).

## Resolution map (ordered preference — first reachable wins, else `task-executor`)

```
database      → [ccm-code:database-engineer]
frontend      → [ccm-code:web-developer]
ui-ux         → [ccm-design:ui-ux-engineer]
security      → [ccm-code:security-engineer]
testing       → [ccm-work:test-engineer]
devops        → [ccm-code:devops-engineer]
performance   → [ccm-work:task-executor]
observability → [ccm-work:task-executor]
backend       → [ccm-code:backend-engineer if Laravel*, ccm-code:web-developer]
api           → [ccm-code:backend-engineer if Laravel*, ccm-code:web-developer]
asset         → [ccm-work:task-executor]
generic       → [ccm-work:task-executor]
```

\* `composer.json` requires `laravel/framework`: the stack decides, never what is installed.
`asset`: the card's `<skill>` stamps carry the domain rules.
`performance`, `observability`: prime ccm-code's `skills/performance-tuning/SKILL.md` or
`skills/resilience-design/references/observability-design/guide.md` by absolute path. A performance card returns
a before and an after number for each fix, or "not measured" and why.

## Per-card dispatch procedure

1. **Read the tag.** Take the card's `<agent>` value (`**Agent:**` on a legacy card). Missing or out of
   vocabulary → `generic`, logged.
2. **Resolve the worker.** Walk the tag's preference list; pick the first agent present
   in the runner's available-agent-types list, else `ccm-work:task-executor`. Log any
   downgrade (requested tag → actual worker) in the run report. A card calling an MCP
   tool (Meshy's, Blender's) runs inline whatever its tag: workers hold no MCP tools.
   Standing: agent-graded.
3. **Arm scope.** Write the card's allowed files to
   `<repo root>/.cc-artifacts/task-runner/scope-<cardId>.json` as
   `{"allow":["path","dir/"],"task":"<cardId>"}` (no other shape is read), not the
   inline path's `scope.json`. The dispatch names it as armed.
4. **Inject discipline + prime stack skills.** Read
   `${CLAUDE_PLUGIN_ROOT}/skills/delegation-contracts/references/discipline-preamble.md` and
   paste its text **verbatim** into the dispatch prompt, together with the card, its
   allowed-files, and the index's `## Upgraded statement` block when one is present.
   The preamble overrides the worker's own default procedure. THEN, for
   every `<skill name="…"/>` in the card's `<must>`, resolve its installed `SKILL.md`
   and inject a `Read <abs-path>` line into the same prompt (delegation-contracts
   § Skill priming) — a delegate cannot self-load skills. Do this **unconditionally, not
   only under ultra**: unprimed, a framework card is written framework-blind.
   Resolve every card's stamped skills once, before the start round. One whose `SKILL.md` cannot
   be resolved (plugin not installed) is a question there: install the plugin first, or run the
   card without it (`run-start.md` § Ask first). On "without", print one line in the run output —
   `degraded: card <id> runs framework-blind ("<skill>" not installed; install <plugin> to fix)`.
   Found later: park the card `needs-user` with the same question.
5. **Dispatch** the resolved worker with that prompt. **The resolution binds only if the
   dispatch names the worker:** `subagent_type: <resolved>` on the Agent path, the
   `agentType` option on `Workflow` (`agent(prompt, {agentType: 'ccm-work:task-executor', …})`).
   A `Workflow` `agent()` call omitting it spawns the GENERIC subagent: the prompt arrives,
   the resolved agent's contract (e.g. `task-executor`'s code-shape and named-untested
   rules) silently does not, and every gate still passes green.

   Log the dispatch mechanism and the bound agent per card in the run report, next to
   the worker downgrade line from step 2.

   **Standing: agent-graded.** `scripts/validate.sh` fails a shipped `agent(<args>)`
   code sample that spawns a plugin's own agent without `agentType`, which is what
   catches a recipe. It cannot read a prose instruction like this one and confirm the
   orchestrator followed it — that is the residual, and the run-report line above is the
   only place it becomes visible after the fact.
6. **Enforce + verify on return.** First take each entry under `QUESTIONS`: it is the user's to
   answer, never yours, so park the card `needs-user` with it as asked. Then run a **diff-vs-declared-files check** (git diff of
   the paths the worker touched vs the declared allowed-files); reclaim/reject a card
   that touched out-of-set files. Then re-verify the card yourself (§ Delegating parallel
   groups), whether or not a PostToolUse hook fired inside the subagent. Under
   `Verify: range` that is `check-receipt.sh check`: `fresh:` closes the card here, and only
   `stale:` means running the verify command again (`references/range-verification.md`).
   On a per-card run, run the card's exact verify command; on green, run the
   **negative-control** before the card closes — the same gate the inline inner loop runs (`references/negative-control.md`,
   `task-execution/SKILL.md` inner-loop step 3): `negative-control.sh --verify "<the card's
   exact verify>" --target <impl-file> --auto --record-dir .cc-artifacts/task-runner/nc --card <cardId>`,
   with `--target` set to the CARD's declared primary implementation file, even on a
   multi-file return (the copy carries the other files along).
   `discriminating` closes the card; `vacuous`/`invalid-control` counts as a failed
   re-verification under the two-strike rule (§ Delegating parallel groups): one
   re-dispatch, then reclaim the card for inline execution where the inner-loop 3-cycle
   ceiling applies; exit 5 halts, unless it says `--auto` found no edit (run it again
   with `--mutate`). The standard exemptions apply (a manual/visual
   line, or a card declaring no single implementation file → on the user's yes, `--skip "<why>"` with the same
   `--record-dir` and `--card`, `references/negative-control.md` § Exemptions) — never a silent pass.
7. **Worker check.** After each worker returns, run `bash "${CLAUDE_PLUGIN_ROOT}/parts/task-runner/scripts/worker-check.sh" --since <sha before the card>`.
   Exit 1 names a stray commit on another branch (stop and show the user; never reset it
   yourself) or a comment-heavy diff (send the card back to strip comments it did not ask
   for). Standing: gate where run; nothing forces the call.

## Before a group goes out

Before any `DELEGATE` group or `BATCH` is dispatched, run
`bash "${CLAUDE_PLUGIN_ROOT}/parts/task-runner/scripts/plan-overlap.sh" --dir <cards dir> --group <card,card,...>`;
exit 1 names the pair that cannot run at once, and those cards run one after the other.

## Batch dispatch (bundled same-worker S-cards)

`parallel-planning` may return a **BATCH** verdict: a level's file-disjoint **same-worker**
S-cards (≥3, ≤8), fired only when the batch runs concurrently with a sibling dispatch (the
concurrency gate — `parallel-planning/references/dispatch-selection.md`). A batch is ONE
dispatch of several cards to a single worker; it is otherwise the per-card procedure above,
applied per member. Differences:

1. **Membership is homogeneous.** Every card in a batch resolves (step 2) to the SAME
   worker and its file-set is disjoint from every sibling in the batch. Mixed-tag S-cards
   are never co-batched — they form their own same-worker batch or stay inline.
2. **Arm scope per card**, not per batch: one `scope-<cardId>.json` for each member (step 3
   unchanged), so each card keeps its own declared-files boundary.
3. **Dispatch once — at the worker's own tier.** All member cards inline in the prompt, the
   discipline preamble verbatim, and the instruction to run the members **sequentially**,
   committing **one commit per card** (message `card <id>`) so the main runner can attribute
   per-card diffs on return. A batch worker is a leaf: it never re-routes or writes
   `00-INDEX.md`.

   **No tier override — batching is a parallelism mechanism, not a cost lever.** Dispatch a
   batch like any other delegated card: the worker runs at its shipped frontmatter tier (and,
   under a marker, the boost it would have received anyway), so batching never changes WHICH
   model writes the code. "No override" means UNFLOORED: every worker in the resolution map
   ships `model: inherit` with no row in delegation-contracts `references/role-floors.md`, so
   the batch passes no `model:` or `opts.effort` of its own; an agent that DOES carry
   a row dispatches at `max(marker tier if present ELSE the session model, its floor)`, which
   only raises (`verification-panels` `references/dispatch-tier.md`: it "never lowers an agent
   below the tier its own frontmatter ships").
   delegation-contracts' cheap tier does not apply: batches are picked by card SIZE, never by
   a mechanicalness test (`parallel-planning/references/dispatch-selection.md` § S-card batching).
4. **Mid-batch failure is park-one-continue-rest.** A member hitting its 3-cycle halt or a
   park is parked; the worker continues the remaining disjoint members and returns
   **per-card statuses** (done + commit sha, or parked + reason). Members are disjoint, so
   a parked member never blocks a sibling.
5. **Per-card teeth on return** (step 6, run per member against that member's commit — never
   the union): the diff-vs-declared check (that card's commit vs that card's declared
   files, so a member writing into a sibling's file IS caught), the exact verify command,
   and, on a per-card run, the negative-control with `--target` = that card's declared impl file. A member
   failing re-verification twice is reclaimed for **inline** execution (the two-strike rule
   applies per member, not to the whole batch).
6. **Reviewer pass is kept on a per-card run.** A returned batch is NOT a live parallel-group/track leaf (see
   `references/reviewer-routing.md` carve-out): the main runner runs the per-card reviewer
   pass on each member's diff, exactly as an inline S-card would have received it.

## Blast-radius detection — breakage in unlisted files halts, not follow-up

The scope lock's follow-up-and-continue rule (`task-execution/SKILL.md` § Scope lock) is for
*improving* an unlisted file. Evidence that the current change *breaks* an unlisted file is a
different signal — mis-scoped card / blast radius. It must halt-with-evidence or flag the
orchestrator, never become a silent follow-up; the orchestrator parks the card `needs-user`: widen
the card to that file, take another approach, or leave the change out. Three detection points:

1. Any compile/type/test error naming an unlisted file.
2. A call-site grep of a symbol being changed reveals callers in unlisted files.
3. A completion full-suite failure attributable to the card → reopen the card, don't hot-patch.

## Notes

- Every mapped agent is equally privileged (Read/Write/Edit/Bash on the same repo); the
  tag selects **aptitude, not authority**. A mis-tag routes to a competent-but-suboptimal
  worker, still scope-bounded by step 6.
