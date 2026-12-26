# Program state — files, statuses, resume

Everything lives under `<project>/.cc-artifacts/overseer/`. The directory carries its own
`.gitignore` holding `*`: state follows the working copy across branch switches (untracked
files survive `git switch`) and never lands in a commit. A teammate who clones gets no
program — that is the stated limitation; the charter and briefs are re-creatable, the
evidence is machine-local by nature. Write every file here, never under `.claude/`: Claude
Code protects that folder, so a Write there prompts in default and acceptEdits mode, goes to
the classifier in auto mode and is denied under `dontAsk`, which stalls a hands-off program.
Its exception the overseer uses is `.claude/worktrees/` (`worktree.md`).

A program opened before 2026-11-14 lives in `.claude/overseer/`. Until the new directory
exists the SessionStart hook reads it there; the first `program.sh` call
copies the whole directory over once and leaves the original untouched (**gate**). From then on only `.cc-artifacts/overseer/` counts.
A Read before that first call is not ledgered: `parts/overseer/hooks/track-read.sh` writes only the new
directory.

```
.cc-artifacts/overseer/
  .gitignore              # "*"
  program.json            # the machine-read state (schema below) — written ONLY by program.sh
  program.json.sum        # its checksum after program.sh's last write: a state changed outside it is refused (gate)
  charter.md              # raw goal, upgraded statement, users, must-haves, non-goals, product decisions, suggestions
  discovery.md            # project inventory (stack, features, components, tests, tooling, CI)
  capabilities.tsv        # capability-scan.sh output at start time
  decisions.md            # the user's answers and, in a hands-off run, what was decided for them (ASSUMED rows)
  milestones/<id>/
    brief.md              # the milestone brief handed to the pipeline (dispatch-prompts.md § Brief)
    dispatch/<n>.md       # every prompt dispatched directly, as sent, after `program.sh dispatch check`
                          # (a follow-up message to a live worker too: <n>-followup.md, --kind followup;
                          # a fresh worker sent to fix: <n>-fix.md — both count toward the three-fix cap,
                          # and so does any worker gated after the milestone's first evidence row,
                          # accepting status or gated reviewer, whatever its name)
    findings.md           # reviewer findings and what was done with each; points at decisions.md rows
    evidence/             # screenshots, console dumps, test output the accept step recorded
  archive/<slug>-<at>/    # a closed program: its program.json (evidence paths rewritten to the
                          # archive), milestones/, the md files and capabilities.tsv — moved, so the
                          # next program starts with an empty decisions.md
```

## program.json

```json
{
  "version": 1,
  "goal": "Build a CRM that manages clients",
  "slug": "crm-clients",
  "base_branch": "master",
  "hands_off": false,
  "hands_off_reason": "",
  "model": "opus",
  "created_at": "2026-09-11T10:00:00Z",
  "milestones": [
    {
      "id": "m1",
      "title": "Walking skeleton: clients list page",
      "branch": "overseer/m1-clients-list",
      "kind": "crud",
      "size": "M",
      "depends": [],
      "history": [ { "status": "queued", "at": "…" }, { "status": "building", "at": "…" } ],
      "status": "queued",
      "reason": "",
      "evidence": [ { "kind": "tests", "note": "pest 42 · pint · phpstan · tsc · build", "file": "/abs/…/tests.txt", "at": "…", "sha": "<branch tip at record time>" } ]
    }
  ]
}
```

`history` is appended by every `milestone set` and by `accept`; `status` derives wall time
from the first `briefed`/`building` stamp to `done`, and `program.sh log` merges it with
evidence stamps, dispatch file times, `decisions.md` and `suggestions.md` into one timeline
(the guidance log of a run is that export plus hand-written learnings, never typed stamps).
`suggestions.md` (`program.sh suggestion add --text … --from mN`) is the deferred ledger
close prints and archives.

`kind` (default `feature`) selects the row of `kinds.tsv` whose skill groups `accept`
requires some gated dispatch to have pinned by an existing path, and whose `profile`
column (`ui` default, `headless`) picks the evidence set it demands (**gate**). `size`
(`S|M|L|XL`, default `M`) is the MILESTONE scale, not a card scale (sim
4's M was five cards and two hours — an L card): S one direct worker; M one taskmaster run
in one session; L two sessions; XL a roadmap error, split it before briefing. It routes the
pipeline: M and up are briefed to taskmaster, only S may go to one direct worker
(`dispatch check --milestone` WARNs otherwise); it is a roadmap
guess, so `milestone set --size <X> --reason` may correct it (history keeps the row) and
`accept` prints "sized X · actual …" beside it. `rigour` (`lean|standard|adversarial`,
unset until the brief is scored — `dispatch-prompts.md` § Rigour) says what scrutiny the
milestone buys; `dispatch check --milestone` WARNs while unset or contradicted by the card
index (**WARN**). `milestones/<id>/dispatch/.gated` is written by `dispatch check` (checksum,
kind, file, gating time per exit 0; a row written before 0.7.4 has no time and still counts; a brief gated with `--kind brief` is the row `../brief.md`); `accept` reads only files listed there and unchanged since, and its earliest gating time can start the milestone's clock. `model` (`opus|auto`, set by `init
--model`, default `opus`) is the tier every dispatch's `MODEL:` line must respect
(**gate**); a program written before the field exists reads as `opus`. `foreign_session_reason` at the
program level is set only by `init --foreign-session`; while it is non-empty every
`dispatch check --milestone` WARNs that the pipeline commands are unreachable.

Statuses, in order: `queued` → `briefed` → `building` → `accepting` → `done`, plus `parked`
from any state with a `reason`. `program.sh milestone set` refuses any other word and
refuses `done` (**gate**; only `accept` sets it). `done` and `parked` are both CLOSED for
`next`, the hook and `close`; a parked milestone whose dependants are queued makes them
unreachable, which the hook says out loud ("none runnable").

Evidence kinds (fixed vocabulary, **gate**): required under the `ui` evidence profile —
`tests`, `browser-happy`,
`browser-error`, `viewport:mobile`, `viewport:tablet`, `viewport:desktop`, `console-clean`,
`keyboard`, `motion`; required under `headless` (`audit`, `library`) — `tests` and
`run-log`; optional — `a11y`, `review`, `perf`, `dark-mode`, `progress`. Any kind may be
recorded on any milestone; the profile decides only what `accept` demands. Every
required kind needs `--file`, a non-empty regular file, stored as an absolute path and
re-checked by `accept`, and Read in this session since it last changed (**gate** — the
`.reads` ledger `parts/overseer/hooks/track-read.sh` writes; no session id or no row for the session → a
WARN and the row is recorded); every required row must be newer than the last gated worker or
follow-up dispatch and carry the sha the milestone branch has at accept (**gate** — a walk
before the last fix cycle or the last commit walked older code, on the taskmaster route too;
record the kinds again, the newest row counts; a branch that does not resolve is a WARN). Nine kinds on one file draws a WARN. See
`acceptance.md` for what each must contain.

`program.json` is edited only by `program.sh`: each write records the file's `cksum` in
`program.json.sum`, and the next write, `accept`, `close` or `dispatch check` exits 2 on a
state that no longer matches (`status` and `next` WARN). Undo the edit, or record a deliberate
one with `program.sh reseal --reason "<why>"` (a decisions.md row). A program without the file
is sealed by its first write (**gate**; a checksum forged with the state passes).

`program.sh relay --id mN` leaves a note for this session under `~/.claude/ccm-work/relay/`; when the turn
ends, `parts/overseer/hooks/relay.ts` clears the conversation and types `/ccm-work:resume mN`. In a hands-off
program it adds `--hands-off` to that command and to every prompt it types, so the mode goes on; it
also asks a milestone that stops half way to go on, up to five times over about an hour without a new
status or evidence. Whatever the person types, and Esc, ends both until the next `relay`.
`spent` holds what each session that relayed had used, so `budget_tokens` counts the whole chain.

`hands_off` is set by `init --hands-off --reason "<the request with the user's typed flag>"` and changed by
`program.sh hands-off on|off --reason "<what the user said>"`. It records how the program runs and
switches nothing on by itself: a session decides for the user only when its own request carries
`--hands-off`, and `/ccm-work:resume` without the flag asks once. `accept` refuses a hands-off
program until `decisions.md` carries at least one ASSUMED row, and `decision add --assumed` is refused
in any other program (**gate**).

## Resume — reconcile before continuing

`/ccm-work:resume` trusts the file for intent and git for facts:

1. `program.sh status` — the board. `0/0 done` and `next: none` means the roadmap step never
   ran: take the skill's Discover step with the recorded goal and go on from there. A `charter.md`
   already there is a draft nobody approved, unless `decisions.md` holds the user's yes to it: then
   register its milestones and go on.
2. For the target milestone, check `git branch --list <branch>`: missing and status past
   `queued` → the branch was deleted; set `parked` with reason "branch missing" and ask
   (hands-off: leave it parked, say so, and take `program.sh next`).
3. `git branch --merged <base>` containing the branch and status not `done` → the user
   merged by hand; run acceptance anyway (merged is not proven) — never skip to `done`.
4. Status `building` and a `.cc-artifacts/taskmaster/tasks/*/00-INDEX.md` (older
   taskmaster: `taskmaster-docs/tasks/`) whose `Milestone: <id>` line above its card table names
   the milestone (an index with no such line: one naming it in its path or first lines)
   and postdates its registration → continue that run via `/ccm-work:run <index>` (hands-off: add
   `--hands-off`, since the index's `Goal:` marker alone does not count);
   otherwise re-execute from the brief.
5. Status `accepting` → keep the evidence recorded at the branch's current tip and finish the
   walk: `program.sh accept --id <id>` names each kind that is missing, older than the last
   worker dispatch or recorded at another commit, and closes the milestone when none is. With
   uncommitted changes in the tree, which `accept` does not see, run `program.sh evidence clear
   --id <id>` first and walk it all again.

Before the first brief or dispatch a resumed session writes, read `charter.md` and
`decisions.md` whole. `program.sh resume` prints only the last decision, and what an
earlier session changed after the charter — a promise amended, a standing instruction the
user gave mid-program — is written nowhere else: a brief drawn from `charter.md` alone ships
the promise as first written. Standing: **recorded** — nothing checks the read happened.

The SessionStart hook (`parts/overseer/hooks/announce.sh`) prints one line when any milestone is neither
`done` nor `parked`; it resolves the project from the git toplevel of the session cwd (a
subdirectory still announces), reads the same file and writes nothing.
