---
name: consult
description: Use when a session is stuck after repeated failed fix attempts, before an irreversible action (destructive command, schema drop, force-push, history rewrite), or when the user wants a second opinion on a fix that keeps failing or on a risky step — a blind consultant at or above the session tier returns an independent take, risks, one alternative. Advice only — never blocks.
---

## What this is

A "fresh take" at a key moment: a blind second opinion from a fresh context at or above the
session tier (the same model from an opus or fable session; see Dispatch)
pulled into the session exactly when the session's own judgment is least
trustworthy — deep in a failed-fix loop, or one keystroke from something
irreversible. The consultant forms its opinion blind from the code, not from
the thread's current hypothesis, which is the entire value: an opinion anchored
to the session's leaning is the session's leaning, restated slower.

## The two moments

- **Stuck debugging** (`stuck-debug`): the same class of fix has failed two or
  more times, or the session is circling one hypothesis without new
  information. The consult question is "what would someone who has not seen my
  attempts try first?" This sits deliberately one cycle EARLIER than the
  three-failures hard stop of `systematic-debugging` — a consult at two failures is
  the cheap exit that makes the third attempt unnecessary; at three, its
  stop-and-requestion rule owns the moment.
- **Irreversible decision** (`irreversible`): a destructive or one-way action
  is imminent — dropping a table or column, force-pushing or rewriting shared
  history, bulk deletion, an API contract about to freeze. The consult question
  is "what does this action foreclose, and is there a reversible route?"

Anything else — style debates, approach picks before code exists, routine
review — belongs to other tools (this plugin's `approach-deliberation`, code-review), not a consult.

## The brief contract (command → consultant)

The consult brief carries exactly four fields:

1. **Moment type** — `stuck-debug` or `irreversible`.
2. **Problem statement** — the observable state: the failing output for
   `stuck-debug`; the target and what currently depends on it for
   `irreversible`.
3. **History / plan** — for `stuck-debug`: what was tried and what each attempt
   produced; for `irreversible`: the exact action about to run, and why now.
4. **Relevant paths** — absolute paths of the files the consultant should start from.
   For `stuck-debug`, also write `git -C <project> log -p -3 -- <those paths>` to
   `<project>/.cc-artifacts/approaches/consult-history-<n>.txt` (`<n>` the next free
   number) and name that file here by absolute path: the consultant has no Bash, and the
   history stays out of the brief the lint reads.

Facts only. Quote real output; name real files. The consultant has read-only
repo access and checks every claim it can by reading the code; it runs nothing, so
quoted output is taken as given — a brief the code contradicts wastes the consult.

## The blind rule

The brief leaves out the session's preferred answer, current hypothesis,
leading framing ("I think it's the cache — check the cache"), or ranked
options. Attempts already made are facts and belong in the brief; the
conclusion drawn from them does not. This is the same blind-dispatch
discipline the marketplace uses everywhere a second opinion has value
(spec-adversary, the deliberation panel): anchoring is removed at composition time,
because it cannot be removed after.

**Mechanical check (run it, don't self-certify):** write the brief to
`<project>/.cc-artifacts/approaches/consult-brief-<n>.txt` and run `bash "${CLAUDE_PLUGIN_ROOT}/parts/approaches/scripts/brief-lint.sh" <file>`; rewrite
until it exits 0. Standing: recorded — nothing checks that the lint ran before dispatch.
The lint catches conclusion PHRASING only — a hypothesis
smuggled as a neutral fact ("the stale cache layer at src/cache.ts") still
passes, so a clean lint is necessary, never sufficient; reread for framing.

## Dispatch

Spawn the `consultant` agent from this plugin (`subagent_type: ccm-work:consultant`) with
the brief as its prompt.
One consultant per consult — never a panel, never a retry-for-a-better-answer.
The house cost rule applies (ccm-work's verification-panels: the default for
any output is ONE reviewer); a user who wants adversarial voting composes
verification-panels deliberately, paying that cost on purpose.

The consultant ships `model: inherit` / `effort: high`, and the caller RESOLVES its tier
at dispatch: **the session model or opus, whichever is higher on
`haiku<sonnet<opus<fable` — escalate, never downgrade.** A static pin cannot keep the
"at or above the session" promise: from a fable session opus is strictly weaker. The floor is
relative to the session, so never dispatch it BELOW the session model to save tokens — a
cheap fresh take is the session's own take with extra steps.

## Presenting the return

The consultant returns exactly three labeled sections — `Take`, `Risks`,
`Alternative`. Relay them verbatim: no paraphrase, no softening, no merging
into the session's own narrative. After the three sections, print one closing
line: "advice only — your call." For `irreversible`, ask the user before the action runs: run it /
the consultant's alternative / leave things as they are, each with what it gains and costs. No yes,
no action. For `stuck-debug`, test the take as the next hypothesis; a changed approach or a fix
is asked first. Disagreeing with the consultant is a legitimate outcome and needs no defense.

## Degraded path

If the consultant returns empty, malformed, or errors out (model unavailable,
dispatch failure), print the one-line notice "no advice returned" and continue
normally; an `irreversible` action still waits for the user's yes. Never dead-end the session on a failed consult, never loop retries,
never fabricate a take on the consultant's behalf. No Agent tool (a subagent whose `tools:` leaves it out):
return the linted brief to your caller instead; the consult is the caller's to run.

## When the nudge fired

The passive reminder hook matches key-moment phrases and prints one advisory
line naming the command. The nudge is a suggestion with no memory — it may
repeat on later matching prompts, and ignoring it is always legitimate. A nudge
is never a reason to consult by itself; the moment is.

## Beside the host's `/advisor`

Claude Code's `/advisor` is deprecated and turns off starting in January 2027. Until then it
also puts a stronger model beside the session, server-side, consulted mid-generation. It is cheaper to reach and needs no
brief. What a consult keeps: the brief is blind and facts-only, so the consultant never
sees the session's hypothesis — the advisor is consulted from inside the session's own
conversation; the consultant reads the repo itself, read-only, and checks every claim; and
the passive nudge fires on irreversible-command tokens in the user's prompt, which `/advisor`
does not watch (not on a command the model composes; permission rules and auto mode
see those).
Admission, stated plainly: if a blind brief does not beat an anchored advisor on the same
stuck moment, the consult agent duplicates `/advisor` and only the nudge earns its place.
No control-arm run has measured that — **recorded**, not shown.

## What a consult is not

- **Not a gate.** Nothing waits on the consultant; an irreversible action waits for the
  user, with or without its advice. The passive nudge only suggests the command.
- **Not an executor.** The consultant writes no code, edits no files, runs
  nothing. Its output is three sections of text.
- **Not an escalation of the run.** One consult escalates one opinion; session
  model tiers and pipeline boosts (ultra-*) are unrelated machinery.

## Anti-patterns

- **Leaning in the brief.** "We believe X, confirm" produces confirmation, not
  consultation. Strip conclusions; keep evidence.
- **Panelizing.** Three consultants voting is verification-panels' job, with
  its cost gate — not this skill's default.
- **Consult-as-procrastination.** A consult before any attempt exists has
  nothing to be fresh against; try first, consult when stuck.
- **Treating advice as verdict.** The consultant is an input to judgment, not
  a substitute for it. "The consultant said so" is not evidence; the reasons
  in its `Take` are.
- **Re-consulting the same question** hoping for a different answer — that is
  the anchoring problem wearing a new hat.
