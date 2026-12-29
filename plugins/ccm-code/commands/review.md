---
description: Review a diff, PR, branch, path or commit range before it merges — bugs, smells, conventions, added comments and the rules of every stack it touches in one pass, with a second reader trying to refute each high finding. --debt counts technical debt against a baseline instead.
when_to_use: Use when asked to review code or changes ("review my diff before I push", "look over this PR"), not for a design or a spec.
argument-hint: "[path | PR number | branch | --debt]"
---

Review the code change in $ARGUMENTS.

**Ask first.** Which commits to review, whether a shorter pass is enough and which findings get
fixed are the user's choices: ask with AskUserQuestion, 2-4 options, each with what it gains and
costs, one marked (Recommended) with why. No answer or nobody there: skip no check, fix nothing,
and list the open questions with the report. Only a hands-off mode typed in this request decides
without them.

Resolve scope in this order:

1. If $ARGUMENTS names a path, PR number, branch, or commit range (`<sha>..HEAD`) — review that.
   A bare commit (`<sha>`, as the review-debt nudge names at a ship prompt) means everything
   since it: `git diff <sha>` plus untracked files.
   An `RV-RANGE: <sha>` token is ccm-work's run-close marker (its observer records it),
   not scope — resolve scope from the rest of $ARGUMENTS.
2. Else if staged changes exist (`git diff --cached --stat`) — review staged.
3. Else review the working tree against the default branch, untracked files included
   (`git diff $(git merge-base HEAD origin/HEAD 2>/dev/null || git merge-base HEAD origin/main 2>/dev/null || git merge-base HEAD origin/master 2>/dev/null || git merge-base HEAD main 2>/dev/null || git merge-base HEAD master 2>/dev/null || echo HEAD~1)`;
   `origin/HEAD` is unset in some clones and can name a branch renamed since). With only
   `HEAD~1` left, or no `origin` and nothing differing, ask which commits to review: the last
   one (Recommended, the newest work) or a range they name. No answer: stop there, with both
   forms of the command printed.
4. Nothing to review — say so and stop.

**Debt lane** (`/ccm-code:review --debt`, or on request): instead of the diff
review, run `bash "${CLAUDE_PLUGIN_ROOT}/parts/code-review/scripts/debt-scan.sh" --dir . --age` and
report the table it prints. Six categories — suppressions, skipped tests, bare
markers, deprecated-symbol references, feature flags, `shortcut:` markers — counted,
compared against `.claude/debt-baseline.json`, with `--age` resolving first-seen dates
by git pickaxe. Below the table it lists each `shortcut:` marker with no `; revisit when`
trigger — reported, never ratcheted. The shortcut count misses a ` * shortcut:` docblock line
and a capitalised `Shortcut:` or `SHORTCUT:` (the form is lowercase), counts a string
holding `// shortcut:`, and never reads file types outside the scan's extension list
(`.sh`, `.sql`, `.css` among them). Three things to say and none is the count: which
categories GREW, which markers are oldest, and which `shortcut:` markers carry no
trigger. "340 TODOs" is a number nobody acts on; "11 older than two years, 3 of them
in payments" is a decision. If no baseline exists, say that the first run only establishes
a line to hold, and ask whether to write one with `--update-baseline` (it
adds `.claude/debt-baseline.json`; without it later growth stays unseen) — do not present the
initial numbers as findings.

Standing of the ratchet: `recorded` — any session can run `--update-baseline`, and no hook asks
first, so the session that crossed the line can reset it. Never run `--update-baseline` to make a red debt
report green; growth is accepted by the user, not by the reviewer that caused it.

Triage before the deep read: the short lane is a conjunction, and every clause must
hold. A change that is single-file AND purely mechanical (a rename, a move within one
directory, a format, a constant swap; a move across directories, packages or namespaces is the
structural row's below) AND under the thresholds below may stop at a one-line verdict that says
the full pass did not run. Ask: stop there (Recommended: a mechanical change leaves a second
read little to find) or run the full pass. Any doubt on any clause is the full pass, and so is no answer. Take
the full pass below when the change
touches correctness-sensitive code (auth, data, migrations, concurrency, money, PII, or an
irreversible operation such as a delete or a mass send), OR spans more than 5 files, OR
exceeds 300 changed lines (a NEW file counts its full length as changed).

Stack fan-in — one pass, no duplicate reviews: from the changed files' types and
manifests, list every matching best-practice skill (`.ts`/`.tsx`/`.jsx`/`.vue` →
ccm-code's react-native and vite skills per their manifest markers, and its `frontend-reviewer`
agent when component state, effects, keys or data fetching changed; markup/utility classes touched →
ccm-design's tailwind-best-practices, shadcn-best-practices or reui-best-practices, whichever the
project uses, + a11y-audit, and its `ui-ux-reviewer` agent when layout or styles changed; an import of
another UI library (MUI, PrimeReact, Astryx, Aceternity) → ccm-design's
component-libraries skill and that library's guide; `.php`/`.blade.php` → laravel per composer.json, plus its
inertia skill when `inertiajs/inertia-laravel` or `@inertiajs/*` is in the manifests;
`next.config.*`/`app/` routes → ccm-code's nextjs skill; `.sql`/migrations → ccm-code's sql skill, plus its
MariaDB guide when that engine is detected (`${CLAUDE_PLUGIN_ROOT}/skills/sql-best-practices/references/mariadb-best-practices/guide.md`); test files, fixtures, or production code
changed with no covering test → ccm-work's testing-best-practices; `.github/workflows/`,
`.gitlab-ci.yml`, `Jenkinsfile`, `.circleci/`, Kubernetes manifests, Helm charts, `*.tf`, deploy or secret
config, `Dockerfile*`, `docker-compose*.y*ml`, `compose*.y*ml` → devops-practices, with the Terraform and
GitHub Actions audits of `${CLAUDE_PLUGIN_ROOT}/commands/devops-review.md` step 3, plus docker-best-practices
for the container files; routes, controllers, API resources, OpenAPI/GraphQL/proto files →
api-design; Three.js / react-three-fiber imports → ccm-design's threejs-best-practices;
authentication, authorization, sessions, tokens, uploads, webhooks, secrets, personal data, or user
input reaching a query, a shell, a URL fetch or HTML → ccm-code's security-review skill (its
data-privacy guide for personal data), plus api-auth for token, OAuth or scope code;
a configured analyzer for the changed language (phpstan/psalm/phpcs, tsc/eslint/biome,
vue-tsc, and for styles and markup stylelint/pa11y/axe/lighthouse-ci), or a configured
dependency checker for it (deptrac, dependency-cruiser, import-linter, ArchUnit) → this
plugin's `analyzer-expert` agent, which RUNS it rather than reciting it, plus the
analyzer-triage skill to say whether CI enforces the result; a diff matching
ccm-work's lane trigger for its reviewer, "diff adds or moves a module (a
package, namespace, layer or directory of its own; a new file inside an existing one, such
as src/utils/slugify.ts, or a test file is not one by itself — otherwise every file a feature
adds in ES or Python would match), an interface (or a protocol or abstract type), or a public
unit boundary (a new export from a package's public entry such as index.ts or __init__.py, or
a changed public boundary), or a design doc / service topology was drafted or
changed" → its `architecture-reviewer` agent, the structural pass below).
Load each skill whose plugin IS installed and apply it inside the
single pass below. Before the pass, print what resolved as a checklist, one
`- [ ] plugin:skill` per item: every installed skill or agent the rows above and the
resilience selection below pick, plus comment-discipline when the diff adds comments.
`Checked:` accounts for each by name — applied, or under `Not checked:` with why; an
earlier per-card review is a reason only if it loaded that same skill. Standing:
agent-graded. Never tell the user to run the per-stack review commands
separately; this command is the fan-in for the overlapping review surfaces. Name
relevant-but-uninstalled plugins in one closing line instead.

**Diff delivery to a dispatched reviewer.** A reviewer agent with `tools: Read, Grep, Glob`
(`code-reviewer`, `architecture-reviewer`, `frontend-reviewer`, `ui-ux-reviewer`) has no shell:
told to "review the diff" it re-reads whole files and judges against memory, and it cannot
read blame. Before the first such dispatch, write `git diff <scope>` (plus each untracked file
in scope as `git diff --no-index /dev/null <file>`, plus
`git blame --porcelain -L <a>,+<b> <base> -- <file>` for each modified hunk `@@ -<a>,<b>`;
porcelain carries each commit's subject, which the history pass reads) to
`.cc-artifacts/code-review/rv/diff-<short HEAD>.patch` at the repository root, with a `.gitignore` holding `*` in
`.cc-artifacts/code-review/` so the patch never lists itself as untracked. First remove this
command's own files there that are 14 days old or older, so patches and saved structural passes
do not pile up:

```bash
(top=$(git rev-parse --show-toplevel) && cd "$top" && { [ ! -d .cc-artifacts/code-review/rv ] || find .cc-artifacts/code-review/rv -maxdepth 1 -type f \( -name 'diff-*.patch' -o -name 'arch-*.md' \) -mmin +20160 -exec rm -f -- {} +; })
```

Name the patch path in every reviewer prompt and state "cite line numbers from the working
file, not the patch". Never tell a Read/Grep/Glob agent to run git. An agent that runs tools (`analyzer-expert`) has Bash and gets the scope instead. Standing: agent-graded — nothing
checks that a dispatch named the file or that the sweep ran.

**Structural pass, at most once per reviewed tip and scope.** The structural row dispatches
`ccm-work:architecture-reviewer` when ccm-work is installed (the Agent tool
lists that agent) and the diff matches the trigger quoted there (ccm-work's `lane.tsv`
owns it, what counts as a module included). A pipeline can run this command twice on one commit (ccm-work's close,
then `/ccm-work:finish`), so the pass is saved beside the patch as `.cc-artifacts/code-review/rv/arch-<short tip>.md` at the repository root. The tip is the commit
holding the code under review: HEAD for a staged, working-tree or `<sha>..HEAD` scope; the
branch's or the fetched PR's head (`FETCH_HEAD`) when that code is not checked out. The file's
first line is `tip: <full sha>; scope: <scope>; tree: clean|dirty`, where `dirty` means the
scope held uncommitted changes.

- **Reuse** only when that file exists and its tip, its scope and `tree: clean` all match this
  run, whose scope is clean too: take its finding lines as this agent's return and dispatch
  nothing.
- **Dispatch** in every other case: no file (the first run at this tip, or the file was
  removed), another tip or scope, or a dirty tree on either side. Use the patch file and prompt
  rules above, and overwrite the file. When the analyzer row fired too, dispatch after
  `analyzer-expert` returns and paste its dependency-checker lines (the record, the findings,
  the exit code) into the prompt, so the agent cites that run for the rules it covers; with no
  checker in that report, dispatch at once. A return of nothing writes no file, and makes this
  review `incomplete` (below).

Either way its finding lines join the merge (quote added, then the verdict) without the refute
pass, and the checklist's last two rows (a nit, a stylistic call) never drop them: the
failing-input form and those rows fit correctness bugs, not a design principle no project rule
states. A structural finding enters as `[PLAUSIBLE]` with the evidence the agent names (the
import or call that creates the edge); the first four rows still apply. Its checklist item says
`dispatched` or `reused`. ccm-work
not installed, or no Agent tool: no structural pass runs; `Not checked:` says structure was
not reviewed, and the closing line names ccm-work when it is the missing plugin.
Standing: agent-graded — nothing checks the dispatch, the saved file or the reuse.

Then:

**Generic pass — the host's, not a second one.** Claude Code ships a built-in
skill named `code-review` that reviews the current diff or a
PR/branch/path target for correctness bugs. It leaves cleanups to `/simplify`, and on Opus 5.5
or later it hides `CLAUDE.md` nits below `max` effort. Availability test: a skill
named exactly `code-review` (no plugin prefix) is listed in this session. When it
is, invoke it through the Skill tool — never the bare `/code-review` slash form — on the scope resolved in items 1–4
above, report-only: no `--fix`, no `--comment`, and no effort level or `--max-findings`.
The built-in reuses the level the user last typed, and a typed `--max-findings` until
`--max-findings default`; passing either here would swap the user's depth for a guess.
When the built-in reuses a saved level or limit it opens its report saying so: carry both
onto `Checked:`. Take its findings as the
correctness pass (item 2 below), graded on this command's scale: an
unlabelled finding is `high`, or `critical` when it fits that definition, and a labelled nit
`low`; do the hunk read (item 1), the smell, convention and
comment passes (items 3, 4 and 4a) and the history pass (item 5) yourself — the
built-in reads neither blame nor this plugin's comment rule — then the stack fan-in and
the merge. A smell or convention finding it still raises is reported once, with yours. The built-in applies neither the
`code-smells` catalog nor the concern-axis owner rules further down, so the merge
filters its findings through both before anything is reported (what falls out gets a `Dropped:`
line, see the refute pass), and pre-existing smells it raises outside the diff collapse to the
one summary note. Its convention
findings are judged against CLAUDE.md, REVIEW.md (below), the linters and the repo's contributing or
coding-standards doc when present — that doc for naming, structure and idiom only
(item 4) — and one drawn from a stated rule names its file and the rule. Everything
after the pass — fan-in merge, refute pass, `Checked:`, verdict, apply offer — is
this command's, and **this command emits `ReportFindings` once**; the built-in's
own emission, if any, is consumed as input, never forwarded. When the skill is
absent (older host, disabled, a headless run without it), run items 1–5 inline
exactly as written. **The generic pass runs once.** The Skill call can return before the
built-in's findings do (the host may run it in the background): do this command's own
part meanwhile (items 1 and 3 to 5, the fan-in), then wait for them. A built-in that fails,
is stopped or returns nothing, or a run that would end before it returns (headless),
counts as the skill absent. If its findings arrive once item 2 has started anyway,
whichever set of findings is complete first is the generic pass: leave the other set out, run
neither again, and say on `Checked:` which one was used and how many findings the other held.
Output contract unchanged either way; the `Checked:` line's
first token names which branch ran. Standing: recorded — no script reads it.

1. Read every changed hunk plus enough surrounding code to judge behavior —
   never review a hunk in isolation when it calls or is called by nearby code. Read its
   callers, and the tests that cover it: grep the test files for the changed symbols.
2. Correctness pass: logic errors, off-by-one, null/undefined paths, error
   handling gaps, race conditions, resource leaks, wrong boundary conditions.
3. Smell pass: apply the code-smells skill catalog to the changed code only —
   pre-existing smells outside the diff get one summary note, not findings.
4. Convention pass: naming, structure, and idiom drift versus the surrounding
   file and the project's stated conventions (CLAUDE.md, linters, existing code, and
   the repo's contributing or coding-standards doc when present — `CONTRIBUTING.md`,
   `CODING_STANDARDS.md` or `STYLEGUIDE.md`, at the root, in `.github/` or in `docs/`).
   That doc is a source for naming, structure and idiom only, never for comment volume
   or docblock style, which stay with CLAUDE.md and `comment-discipline`. A finding
   drawn from a stated rule names its file and the rule.
4a. Comment pass over the comments the diff ADDS: load the `comment-discipline` skill
   (through the Skill tool when it is available, else Read
   `${CLAUDE_PLUGIN_ROOT}/skills/comment-discipline/SKILL.md`) and judge each against its
   keep-cases and kill-cases. A finding quotes the comment and names the kill-case it
   matches, or the fact the code already shows; comment findings are `low` (a comment
   claiming behaviour the code lacks: `high`), and a comment item 3 or the built-in also
   flagged is reported once, here. A house style the project's CLAUDE.md states overrides
   the skill; volume and ratio stay with this plugin's hooks. A path with no diff skips
   the pass, named under `Not checked:` — except on a hand-up from
   `/ccm-code:comment-review`, where every comment in scope is judged.
   Standing: agent-graded.
5. History pass, when the change edits or removes existing lines: `git log -L` or
   `git blame` on the touched hunks. A line added by a commit whose subject names a
   bug, a workaround, or an incident is a line the diff must not undo without saying
   why — report the reversal with the commit it reverts. Skip this pass for
   additions-only diffs.

**REVIEW.md.** Read the project's review rules once, from before the change: `git show
<base>:REVIEW.md`, where `<base>` is the `<sha>` of a `<sha>..HEAD` or bare-`<sha>` scope, else
`git merge-base <tip> origin/HEAD` (the tip as in the structural pass; when `origin/HEAD` is unset or
names a branch that is gone, `origin/main` or `origin/master`, else the local default branch). Never the copy on the branch under review, which the change could
rewrite; the host's Code Review reads the merged copy the same way. When it exists it binds the
merged findings of every pass (the built-in's, the fan-in's, the comment, history and structural
passes): run a check it asks for, leave out a finding kind it rules out, keep the report
within a cap it sets on nits, and say in one line how many findings either left out. Append
its text to the patch file under a `# REVIEW.md (base)` line, so a
dispatched reviewer and every refuter, which cannot run git, judge by the same copy. Standing:
agent-graded.

Output rules:

- One line per finding: ``path:line — severity — problem — fix — quote: `<verbatim excerpt>` ``.
  The quote is copied from the working file at that line, `…` marking a cut; doubled
  backticks hold one with a backtick inside. `critical` and `high` must carry one, the
  rest should; only the last `quote:` mark on the line is checked. A finding about code the
  change deleted quotes it as a trailing ``was: `…` `` field instead: never checked, since
  the working file no longer holds it.
  Severities: `critical` (wrong behavior/data loss), `high` (bug-prone or
  misleading), `medium` (smell/convention), `low` (nit). Sort by severity,
  critical first. A four-field line from a stack or
  dispatched reviewer gets its quote added here (the quote check below), never dropped for lacking one.
- No praise, no restating the diff, no findings on unchanged lines.
- A `critical` or `high` finding says how to show it fails — the input or state that
  produces the wrong output — inside its problem clause; a structural one names the import
  or call that creates the edge instead. It is the same content the
  `failure_scenario` field carries below; the prose line must not be the poorer copy.
- **Also emit through `ReportFindings` when that tool is available.** This command
  is the active code-review instruction the tool's own usage rule waits for, so
  the condition is met here. Emit once, after the refute pass and the quote check,
  with the surviving findings ranked most-severe first (an empty array when none survived),
  and keep the prose lines as well — the prose is what the stack fan-in merges on.
  Map the
  marketplace scale onto the tool's fields: `category` takes the kebab-case kind
  (`correctness`, `simplification`, `efficiency`, `test-coverage`), `verdict` is the
  finding's refute label below, `CONFIRMED` or `PLAUSIBLE`,
  `short_summary` is at most 60 characters (the tool rejects a longer one with an
  InputValidationError), and `failure_scenario` carries the concrete
  inputs-to-wrong-output line rather than a restatement of the summary. When the
  tool is absent, prose only — nothing else about this command changes.
- Defer instead of duplicating. The fan-in covers two axes:
  - **Stack axis** — idiom detail is already loaded inline when the plugin is
    installed; when absent, name the plugin in the closing line rather than
    guessing its idioms.
  - **Concern axis** — two owners claim things step 2 also claims: the resilience skills
    (missing timeouts, unsafe retries, absent degradation paths; empty/over-broad
    catches, swallowed exceptions, missing cause chains; check-then-act races, retry
    idempotency, unguarded parallel writes; silent catch blocks, correlation IDs,
    secrets in logs; performance hotspots; at-least-once delivery, idempotent
    consumers, ordering and poison messages on a broker or queue) and this plugin's own `comment-discipline`
    skill (added comments, judged in item 4a; volume stays with the hooks). Load only
    the skills the diff's content selects: resilience-design for a call across a process
    boundary (HTTP, database, third-party API, job dispatch), error-handling-design for an
    added or changed try/catch or error type, concurrency-safety for a shared write, lock,
    retry or transaction, resilience-design's observability-design guide for a log, metric, trace or health check,
    performance-tuning for a query or I/O in a loop, a cache or payload/bundle size, and
    resilience-design's event-driven guide for a broker, queue consumer or event schema (`${CLAUDE_PLUGIN_ROOT}/skills/resilience-design/references/<guide>/guide.md`); a diff with none of these
    loads none. Apply them in this same pass and report each such
    finding once, tagged with the owning skill — never defer it to a `/ccm-code:resilience-review`
    command, because those commands hand their whole scope back here and a deferral
    is a loop in which nobody runs the rubric.
  - Structural/YAGNI → the structural pass above: ccm-work's
    `architecture-reviewer`, which flags speculative generality too, dispatched when its
    trigger holds. Not installed, or a diff the trigger does not pick: no structural pass ran.
    Item 3's speculative-generality cue is then the only YAGNI check. `/ccm-work:low-cognitive-load` is the user's
    to run — never dispatched from here.
    Dependency advisories, committed secrets and semgrep → `/ccm-code:security-audit`, which the
    closing line names when the security row above fired.

**Refute pass**, before the verdict. Dispatch `ccm-code:code-reviewer` once per `critical` and
`high` finding outside the structural pass's, all in one message, each in its own fresh context, with a prompt that opens with
the phrase that puts the agent in its refute mode, then the finding, the patch file above and the
checklist below: "Refute check: <finding line>. Try to prove this finding wrong against the working
file. Reply with one line, CONFIRMED — <evidence> or REFUTED — <reason>." A REFUTED finding gets a
`Dropped:` line, or is downgraded with a one-line note when only its severity fails; a CONFIRMED one opens
its problem clause with `[CONFIRMED]`. That label means a second reader in a fresh context, with
Read, Grep and Glob only, named the line and the failing input and could not refute it; it ran
nothing, so it filters one reader's error and is not a reproduction. Anything not re-checked, or
downgraded — `medium` and `low`, every finding when the agent or the Agent tool is absent
(headless) — gets the checklist here and opens with `[PLAUSIBLE]`. A refuter whose reply opens
with neither word, or that returns nothing, leaves its finding to that same checklist and
`[PLAUSIBLE]`; it never makes the review `incomplete`. Standing: agent-graded. The checklist is
the false-positive taxonomy. A finding matching any row is dropped, not downgraded, and never in
silence: it moves to a line of its own under the list, `Dropped: path:line — problem — the row or
the refuter's reason`, so the user can bring it back:

- pre-existing: the problem is on a line the diff did not touch, or existed before it
- silenced: the code carries a lint-ignore / suppression comment for exactly this
- tooling-caught: a linter, type-checker, compiler, or the test suite ACTUALLY RUN BY CI
  would report it (missing import, type error, formatting) — those are CI's job, not
  this review's. Check before dropping: a configured-but-unenforced analyzer (no CI
  workflow invokes it) catches nothing, so the finding stands. The
  analyzer-triage skill reads the workflow and labels exactly this case.
- intentional: a behaviour change that is the point of the diff, not a side effect
- a nit a senior reviewer would not raise, or a general-quality wish (more tests,
  more docs) that no project rule asks for
- a stylistic call not stated in CLAUDE.md, the REVIEW.md copy in the patch file or the
  surrounding file — a preference, not a convention

**Quote check.** Pipe the surviving finding lines, from the repository, to
`bash "${CLAUDE_PLUGIN_ROOT}/parts/code-review/scripts/quote-check.sh"`; when the PR or branch under review is
not checked out, add `--ref <target>` (the branch, or `FETCH_HEAD` after
`git fetch origin pull/<n>/head`). Each `mismatch`: Read the cited line and fix the quote or
the citation, or give the finding a `Dropped:` line when the code does not hold what it claims. Each
`missing-quote`: Read the cited line and add the quote — a stack or dispatched reviewer's
four-field finding is never dropped for format. Each `unparsed` line (exit 2): rewrite it in
the finding shape. Re-run until it exits 0; `undecidable`, `unquoted` and `removed` lines
stand. Standing: gate for its verdicts (its harness); agent-graded for whether it runs.

Then state the coverage: `Checked: host built-in | inline — …`, the branch that ran the
generic pass as its first token — `host built-in` followed by the level and limit it ran at,
`(level high, limit 10)`, or by `(level and limit inherited)` when its report names neither —
then each fan-in checklist item and the quote check's last line (a findings count below
yours means a line is out of shape), and `Not checked: … (why)` so it is explicit what was
covered, what was clean, and what was skipped — not only what broke.

Close with a one-line verdict: merge-ready, merge-after-criticals, rework, or
**incomplete** — naming what is missing — when a pass `Checked:` names as applied did not
run, a dispatched reviewer other than a refuter returned nothing, or the quote check could
not run (its last run exited other than 0 or 1, or there was no shell). `incomplete` may
carry the findings so far but never sits beside merge-ready.

After the verdict, if findings exist, the first line that fits settles what gets fixed:

- **Fixes are ruled out** (report only, change nothing: their request, a brief it points to, or
  the review that handed its scope here): the report is the end, with no question.
- **Another command ran this review** (`/ccm-work:run`, `/ccm-work:finish`, an `RV-RANGE:` token):
  give it the findings and ask nothing; that command settles them.
- **The user already asked for the fixes**: that is the answer. Ask only about a fix with more
  than one way.
- **A hands-off mode was typed in this request**: fix the findings that hold, log each choice, and
  list what you left.
- **Headless**: the verdict and the open questions.
- **Otherwise the user picks**: AskUserQuestion, multiSelect, one finding per option, worst first,
  up to 4 questions of 4 a call and further calls for the rest, one slot a call being "Stop, fix
  nothing more". Each option says what the fix changes and what leaving it costs, with
  (Recommended) and why on the ones you would fix. A fix with more than one way, or one that
  changes what people see, gets its own question with the ways as options. What is not picked
  stays open in the report.

Dispatch the picked findings down the static chain
`ccm-work:task-executor if installed → this plugin's workers → inline` — never leave the user
to retype findings, and never apply a list of this size inline when a worker is available. A
`QUESTIONS` list in a worker's return goes to the user with its options; never answer it
yourself. For
this plugin's workers, group the findings by file, one dispatch per group: `backend-engineer` for
`.php`, `database-engineer` for SQL and migrations, `devops-engineer` for CI and container files,
`security-engineer` for a security finding, `web-developer` for other web code.
When the fixes return, close each applied finding in a table, one row per finding:
`| path:line | fixed | <changed path:line> |` or `| path:line | contested | <one-line reason> |`.
Pipe the applied finding lines and the table to
`bash "${CLAUDE_PLUGIN_ROOT}/parts/code-review/scripts/quote-check.sh" --close`; while it exits 1 a finding is
open: fix it, or contest it with the line that shows why. The user settles a contested one.
