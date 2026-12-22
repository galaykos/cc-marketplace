# Changelog — devops

Consumer-facing changes only. Newest first.

## 0.9.16 — 2026-12-22

- **Agents follow the session's effort level.** `effort: xhigh` is gone from this plugin's agents: on Opus 5.6 a reviewer found the same planted bugs at `medium` and `xhigh`, in about half the time and at a lower cost. Set the level with `/effort`. Standing: recorded; measured on one reviewer role only.
- **A worker rejects a finding that is wrong.** It checks each finding against the code, fixes the ones that hold and returns the others with the line that shows why; before, it was told the review's judgment stands. Standing: recorded.
- Current Opus and Fable sessions may compress the skills' procedure steps; before, only a Fable session could. Standing: recorded.

## 0.9.15 — 2026-12-19

- **`/devops:review` runs the workflow audit it cites.** Step 3 told the reviewer to merge zizmor hits with `workflow-audit.sh` findings, but never told it to run the script, so the trust-boundary audit ran only when the edit-time guard fired. It now runs `workflow-audit.sh` whenever a workflow or composite action is in scope: `critical` lines are critical findings, `warn` lines medium, and exit 3 goes under `Not checked`. Standing: recorded.
- **What follows a review takes the first rule that applies.** A user who asked for a report only is asked nothing; a review that `/stack-scan:audit` handed over gives its findings back; a headless run ends with the findings addressed to `devops-engineer` as its fix list, in place of an "apply command" that never existed. Standing: recorded.
- **`/devops:init` no longer hangs a headless run.** "Wait for confirmation" had no non-interactive path; the plan is now confirmed through AskUserQuestion, and headless it is printed and the files generated, an existing compose file or Dockerfile never overwritten (its diff is printed instead). The plan has a fixed shape: `| service | image:tag | evidence (file → key) | ASSUMED: why |`. Standing: recorded.
- **Compose validation no longer prints your `.env` into the transcript.** `/devops:review`, `devops-reviewer` and `devops-practices` ran `docker compose config`, which prints every resolved variable; they run `docker compose config -q`. Standing: recorded.
- **Smaller prompt fixes.** `gitlab-ci lint` (no such CLI) is `glab ci lint`. The compose diagram has a path, `.cc-artifacts/taskmaster/mockups/compose.html`, and opens via `file://` without taskmaster. `docker-best-practices` defers to `devops-practices` by name and gives the dev health interval as `interval: 5s`. `devops-reviewer` loads the Docker rubric for compose files too. The ultra-assess hint says how it is armed. `devops-engineer` drops a rollback bullet that repeated the one above it. Standing: recorded.
- **One Node tag in the examples.** `compose-init` showed `node:24.16-alpine` and `docker-best-practices` `node:24.13-alpine`; both show `node:24.24-alpine`, the newest Node 24 LTS on nodejs.org on 2026-12-19. Standing: recorded.
- **`workflow-audit.sh` reads composite actions in a repository with no workflows folder.** It exited 3 ("nothing to audit") when `.github/workflows/` was missing, before it looked at `.github/actions/*/action.yml`, so `/devops:review` filed such a scope under `Not checked`. It now exits 3 only when both folders are missing. Standing: gate — `scripts/__tests__/workflow-audit.test.sh`.
- **`/devops:init` boots no compose file it did not write.** A run that kept your existing compose file (headless, or the user said no) went on to `up -d --wait` and migrate, starting your services and migrating your dev database to check files it never wrote, and a Dockerfile written beside the kept file did not change that. Whenever the compose file `docker compose` loads is not one the run wrote, it now runs only `docker compose config -q` and says the boot check waits until the diff is applied. Standing: recorded.
- **The workflow guard's report command survives a space in the install path.** The deny message printed `bash <path>/scripts/workflow-audit.sh` unquoted; the path is quoted now. Standing: gate — `scripts/__tests__/workflow-audit.test.sh`.

## 0.9.14 — 2026-12-10

- **`false`, `0` and `no` in the environment switch it off too.** `CC_WORKFLOW_GUARD` was read for `off` alone, so `=false` left the hook on without a word, though the same value in /config turned it off. Any case counts (`FALSE`, `OFF`), spaces around the word do not, and the variable still beats /config. Standing: gate — `scripts/smoke/option-resolver-tests.sh`.

## 0.9.13 — 2026-12-02

- **`workflow-audit.sh` reads every YAML spelling of a trigger, as the guard does since 0.9.12.** Its CRITICAL (exit 2) for a PR-head checkout, and its self-hosted-runner and secrets warnings, matched only the mapping key `pull_request_target:`, so `on: pull_request_target`, `on: [push, pull_request_target]`, `on: {pull_request_target: {}}` and a `- pull_request_target` item (and the `workflow_run` and `pull_request` equivalents) reported clean. Standing: gate (`workflow-audit.test.sh`, 13 new cases fail without the change).

## 0.9.12 — 2026-12-02

- **The workflow guard denies every YAML spelling of a privileged trigger.** Rule 1 matched only the mapping key `pull_request_target:`, so `on: pull_request_target`, `on: [pull_request_target]`, `on: {pull_request_target: {}}` and a `- pull_request_target` list item (and the same four for `workflow_run`) with a PR-head checkout were written undenied. They now get the mapping form's verdict. `workflow-audit.sh` still reads the mapping form only, so its report misses those spellings. Standing: gate (`workflow-audit.test.sh`, 17 new cases).

## 0.9.11 — 2026-11-23

- **devops-engineer reaches the rubric skills without a dispatcher.** When no dispatch injects a skill's Read path, the worker now Reads this plugin's skills at `${CLAUDE_PLUGIN_ROOT}/skills/<name>/SKILL.md` and another plugin's from its `installPath` in `claude plugin list --json`, falling back to the plugin cache. Only skills matching the detected stack are read, and one it cannot find or is denied is named in its return as not applied. Before, a direct dispatch with no skill-router evidence ran without its rubric and said nothing. A literal `CLAUDE_PLUGIN_ROOT` inside a skill it Reads is read as that skill's plugin root, so scripts a skill names resolve. Standing: recorded; `pc_agent_skill_reach` checks the body names each skill, not that the agent reads it.
- **docker-best-practices is part of devops-engineer's rubric.** It was named as a secondary but never injected or listed; it is now in `bestpractices-skill` and the rubric line. A stack-scan inventory is used when the dispatch carries one, else the agent reads the manifests. Standing: recorded.
- **devops-reviewer reads its rubric and runs its audit scripts.** It Reads `devops-practices` (and `docker-best-practices` when a Dockerfile is in scope) by `${CLAUDE_PLUGIN_ROOT}` path; before, "Load the skill" had no Skill tool behind it. `workflow-audit.sh` and `plan-audit.sh` named in that skill now resolve to the installed scripts. Its body no longer claims `/devops:review` dispatches it; task-runner's reviewer routing does. Standing: gate (`pc_agent_skill_reach`) for the load line; recorded for the rest.

## 0.9.10 — 2026-11-21

- **`/devops:review`'s short lane is a conjunction.** "Trivial, single-file, or purely mechanical" let any one clause earn a one-line verdict; now the change must be single-file AND mechanical AND clear of every risk clause, and any doubt takes the deep pass (same fix as code-review 0.38.2).
- **The workflow guard judges an Edit on the file it leaves.** An Edit or MultiEdit was judged on its new text alone, so an Edit turning `ref: ${{ github.sha }}` into the PR head under an existing `pull_request_target:` trigger was never denied. The guard now rebuilds the file as the edit leaves it and denies when the edit adds a privileged-trigger checkout of PR code. An unrelated edit to a workflow that already has one is not denied; `workflow-audit.sh` reports it. The `run:` injection rule still reads the new text alone, so an injection added inside an existing multi-line `run: |` block is not seen.
- **The guard and `workflow-audit.sh` know more spellings of PR code.** `ref: refs/pull/<n>/merge` (or `/head`), `merge_commit_sha`, `workflow_run.pull_requests[0].head.sha` and a quoted ref now count as checking out the PR. Neither sees PR code fetched by a `run:` step (`gh pr checkout`), which the header and README now say. Standing: gate (`workflow-audit.test.sh`, 16 new cases).
- `/devops:review`'s self-refute pass drops or downgrades a critical finding only on a cited line or command output that contradicts it; an uncited doubt keeps the finding as `PLAUSIBLE`. Standing: recorded.
- `devops-practices` and the README label `plan-audit.sh` "gate where run; that it ran is recorded", the repository's wording for a script nothing runs on its own.

## 0.9.9 — 2026-11-16

- **`devops-engineer` checks before writing new code and before handing back.** Before adding a helper, class, component, factory or status list it greps the repo for one and extends what exists; it extracts a shape on its second use; after fixing a pattern it greps sibling files for the same pattern; it keeps a card's `<invariant>`, `<reuse>` and `<interface>` lines and reports how each invariant holds. Before hand-back it runs the project's own linters and analyzers on every touched file, tests included, in addition to the tests, and reports an analyzer whose config skips one of them. Why: reviews of two real runs traced most post-build fix rounds to cross-card contract gaps and code rewritten beside an existing helper, and one run never ran its configured analyzer.
- Standing: agent-graded (agent text; no harness reads a worker's return).

## 0.9.8 — 2026-11-08

- **`/devops:review` runs zizmor on GitHub workflows when it is already installed.** When the scope has files under `.github/workflows/`, it runs `zizmor --offline --format=plain` on them. `--offline` keeps the run local even when a `GH_TOKEN` is set, and the review lists the four audits that need the GitHub API as not checked. It never passes `--fix`, which rewrites files. Each hit becomes a finding: zizmor's level sets the severity, and only a high-confidence hit is marked CONFIRMED. A hit on the same line as a `workflow-audit.sh` finding is merged into it. When zizmor is not installed, the coverage line says so and the review goes on. It never installs zizmor. Standing: recorded — nothing checks the run happened.
- The `devops-practices` skill names the zizmor route too, so `/code-review:review`'s skill fan-in reaches it.

## 0.9.7 — 2026-10-28

- **Comments cut to what a reader needs; behaviour unchanged.** `scripts/plan-audit.sh`, `scripts/workflow-audit.sh`; `hooks/workflow-guard.sh` (shared-block comments): each keeps a header saying what it does and misses, and one line per trap the code cannot show; the history moved to the marketplace repository's rationale/derivations/, which an install does not contain.

## 0.9.6 — 2026-10-28

- **Hook comments cut to what a reader needs; behaviour unchanged.** `hooks/workflow-guard.sh`: each keeps a header saying what it catches and misses, and one line per trap the code cannot show; the history moved to the marketplace repository's rationale/derivations/plugin-devops.md, which an install does not contain. Every hook parses to the same code as before (comments ignored).

## 0.9.5 — 2026-10-26

- **The workflow guard's deny is shorter; what it denies is unchanged.** It says what was blocked and the fix in two sentences, then the file, the audit command and `CC_WORKFLOW_GUARD=off`. Gate: `workflow-audit.test.sh` pins both texts.

## 0.9.4 — 2026-10-15

- **Runnable `${CLAUDE_PLUGIN_ROOT}` paths are quoted.** `/devops:review` and the devops-practices skill's `plan-audit.sh` and `workflow-audit.sh` lines passed `${CLAUDE_PLUGIN_ROOT}/…` to `bash`, `node` or `python3` unquoted, so an install path holding a space (a `HOME` or `CLAUDE_CONFIG_DIR` with one) split it and the script never ran. Each is now `"${CLAUDE_PLUGIN_ROOT}/…"`. Standing: gate — the marketplace's `validate.sh` fails an unquoted path on a runnable line of a command or skill.

## 0.9.3 — 2026-10-04

- **Hook comments cut to contract and limits; behaviour unchanged.** The shared blocks in `hooks/workflow-guard.sh` keep each function's contract and limits in a few lines; the derivations and history moved to the marketplace repository's `rationale/`. The hook parses to the same code as before, compared by bash's own parser with comments ignored.
- The `devops-engineer` agent's code-shape rule adds required call order to the docblock facts a signature cannot state (units, ownership, what throws). Its effect on what the agent writes is unmeasured.

## 0.9.2 — 2026-10-01

- The shared Bash-write parsers end a command at a lone `&`. Text a command writes after a backgrounded one is now read (`sleep 1 & echo "<text>" > f` was skipped), and a heredoc body is no longer judged as the content of a file a later command on the same line writes (in `cat <<EOF & echo done > log.txt` the body was attributed to `log.txt`). `workflow-guard.sh` carries both updated blocks.
- Not read: text in a command that a `&` inside `$(( ))` or `${ }` ends early.

## 0.9.1 — 2026-10-01

- `workflow-guard.sh` carries the updated shared Bash-write parser: the shared `cc_bash_write_targets` block now returns every file a `sed -i` / `perl -i` command edits instead of its last word, never a trailing redirect (`sed -i … tsconfig.json 2>/dev/null` used to yield `2>/dev/null`), and recognises GNU `--in-place[=SUF]` and BSD `-I`.
- What the guard judges on Bash is unchanged: heredoc bodies and `echo`/`printf` text. The result of a `sed -i` edit is still not read.

## 0.9.0 — 2026-09-30

- **Off-switches are now `/config` options:** `cc_workflow_guard`, under `/config` (or `/plugin configure devops`), each with today's default. The environment variable (`CC_WORKFLOW_GUARD`) still overrides its option. An interactive `/plugin install` now shows a Configure dialog for these options; it is optional — Esc keeps the defaults.

## 0.8.2 — 2026-09-29

### Changed
- **`hooks/workflow-guard.sh` now reads Bash writes.** The matcher adds `Bash`: a heredoc body or echo/printf arguments whose pipeline writes `.github/workflows/*.yml` or `.github/actions/*/action.yml` are denied on the same two shapes as a Write/Edit, with the same reason and the same `CC_WORKFLOW_GUARD=off` switch. Until now `cat > .github/workflows/ci.yml <<'EOF'` carrying a PR body in a `run:` step was never read, while the same text through Write was denied.
- Text fed to a command that writes no file (`yq eval - <<EOF`, `gh api --input - <<EOF`) is not read, and a heredoc to any other path is not judged. An append (`>>`) is judged on the appended text alone, as an Edit is on its `new_string`.
- An echo/printf line is judged with its leading quote stripped, so `echo '  - run: echo "${{ github.event.pull_request.body }}"' >> .github/workflows/ci.yml` is denied like the same line through Write. An echo is one line, so it only ever meets the `run:` rule.
- NOT caught, and named in the hook header: an echo with a flag or extra space before the quote (`echo -n '…'`), `printf '%s\n' '…'`, a run line holding `<<`, an escaped multi-line echo (`echo -e '…\n…'`, `$'…'`), which is not unescaped, a quoted string spanning lines, `sed -i`/`perl -i` edits, a second heredoc on one line, a relative target under a session cwd already inside `.github/`, interpreter writes, cp/mv/install of a prepared file, `{ …; } > f` groups, a path held in a variable or relative to an earlier `cd`, a here-string, printf format substitution, a target after the first on one writer, and a rule-1 trigger already in the file whose `ref:` arrives by append.
- non-write Bash: 16.9 ms median, 17.5 ms max (20 runs)

## 0.8.1 — 2026-09-25

### Changed
- `hooks/hooks.json` quotes `${CLAUDE_PLUGIN_ROOT}` in every hook command. Claude Code 2.1.282's `plugin validate --strict` rejects the unquoted form (an install path with a space splits into several words); the marketplace's CI pin moved to 2.1.282 with it.

## 0.8.0 — 2026-09-22

### Added
- **`scripts/plan-audit.sh` — a Terraform/OpenTofu plan reader with an exit code.**
  `terraform show -json plan.out | bash scripts/plan-audit.sh` (path or stdin) exits **2**
  when the plan deletes or replaces a resource whose type holds data — RDS, Aurora, S3,
  DynamoDB, EFS/EBS, Cloud SQL, GCS, Compute Disk, Azure storage account / SQL database /
  flexible server / managed disk, a PVC, and a `helm_release` only when its values or
  `set` blocks name one. `--list-types` prints the list with a reason per type. **1** means
  it could not read the input and nothing was checked; it fails CLOSED, unlike this
  plugin's hook, because the only other thing a reader can say about a plan it cannot
  parse is "clean". `/devops:review` runs it when `*.tf`/`*.tofu` or a plan JSON is in
  scope, and `devops-practices` carries the invocation. No hook: a plan arrives as a
  file, not as a tool call.
- The second half, `lifecycle.prevent_destroy = true` removed since `--base`, reads the
  `.tf` SOURCE in a git work tree (`--tf-dir`, `--base`), not the plan. Terraform does not
  record `lifecycle` in state and does not emit it in the JSON plan at all, so a
  plan-only check for it would have been theater; with no work tree to read, the reader
  prints `prevent_destroy: NOT CHECKED` and never "clean". Fixtures in
  `scripts/__tests__/plan-audit.test.sh` (28 asserts).
- What the reader does NOT catch is in its own header and the README: a resource type not
  on the list, another provider, a module that wraps storage under a type of its own, data
  loss inside an `update` (a shrunk volume, `skip_final_snapshot` flipped), a `moved`
  block, whether the destroy is recoverable, and a chart whose PVC never appears in the
  release's values. Untested against output a real `terraform` binary produced — no
  binary exists on the machine it was written on; the schema is honoured from
  HashiCorp's JSON output format docs, re-read 2026-09-22.
  Panel finding 43 (`rationale/specialist-panel-2026-09-22.md` §2): the marketplace had
  no IaC lane, and the mechanism-bearing slice of that gap is this reader, not a
  terraform skill — that shape is `rationale/measured-zero-shapes.md` shape 4.

## 0.7.1 — 2026-09-22

### Changed
- `compose-init`'s `Last verified` stamp carries a `version-tail-ok:` marker. The stamp
  points at an EOL calendar, not a package registry — the skill pins container image tags
  read from the project's manifests and depends on no package of its own — so
  `check-doc-staleness.sh --live` has nothing to compare and `pc_version_stamp_tail` was
  warning about a tail that cannot exist. The marker states that, and states that nothing
  machine-reads the EOL calendar either.

## 0.7.0 — 2026-09-22

### Fixed
- **Composite actions were a hole straight through both halves of the guard.** An
  identical `run: echo "${{ github.event.pull_request.title }}"` was denied in
  `.github/workflows/ci.yml` and allowed in `.github/actions/<name>/action.yml`, which a
  workflow calls with its own token — so the same command execution shipped through the
  side door. `hooks/workflow-guard.sh` now matches the composite path, and
  `scripts/workflow-audit.sh` reads `.github/actions/*/action.y{a,}ml` as a second root.
  Only rules 2 (expression injection) and 3 (unpinned third-party `uses:`) apply there;
  rules 1, 4, 5 and 6 read triggers, top-level `permissions:` and `runs-on`, fields a
  composite does not have, so applying them would warn on every composite in existence.
  Still not read: an `action.yml` outside `.github/actions/`, and a composite that shells
  out to a script file.
- **The deny reason named a path that does not exist on an installer's disk** —
  `plugins/devops/scripts/workflow-audit.sh` is this marketplace's own layout. It now
  resolves `${CLAUDE_PLUGIN_ROOT}` (falling back to the hook's own directory), so the
  command in the message is one the reader can paste.

### Changed
- Fixtures for every row above, both directions, in
  `scripts/__tests__/workflow-audit.test.sh`.
- `README.md`: the composite scope, and a **Running headless / in CI** note — this
  plugin's guard only ever denies, so it is headless-safe; the `ask` tiers belong to
  `command-guard` and `database`. Standing: recorded. <!-- removed-ok -->

### Changed
- `lane.tsv` now declares the `devops-practices` skill (build phase, `cicd-and-deploy-idioms`); it was the plugin's headline skill and the only one with no lane row.

## 0.6.10 — 2026-09-22

### Fixed
- `commands/review.md` recommended an ultra-assess re-run without saying it is
  task-runner's and only exists when that plugin is installed.

## 0.6.9 — 2026-09-16

### Changed
- `agents/devops-reviewer.md` names the standing of its read-only claim (trend audit
  E4, `rationale/marketplace-trend-audit-2026-09-16.md`): Bash is granted for dry-runs,
  so "read-only" is the body's rule, not a tool restriction — recorded, not enforced.
- README states the boundary with the host's built-in `/init`, which writes a
  `CLAUDE.md`; `/devops:init` generates docker-compose (audit C3). `commands/init.md`
  carries the matching `<!-- host-ok -->` blessing for the extended host-overlap gate
  (audit C2).

## 0.6.8

### Fixed
- **`devops-engineer`'s defer rule was unreadable.** A search-and-replace had turned
  "dev environment" into "devopsironment", so the one line telling the worker to hand
  local compose generation to `/devops:init` named nothing a reader could parse. Fixed
  in `.chassis.json` and the rendered agent.

### Changed
- **The README's has-teeth table said warn findings exit 2; they exit 0.** Only a
  CRITICAL finding exits 2 from `workflow-audit.sh`, and 3 means it could not read —
  verified by running it. `devops-practices` had this right all along, so the two
  surfaces contradicted each other; the README now matches the script, names which
  four findings are warn-level, and states the residual the script's own header
  carries (a line scan, not a YAML parser: a clean run is "none of the six known
  shapes", never "safe").
- `devops-practices` drops the `# DevOps practices` heading that restated its own
  title — no rule removed. Four of the marketplace's skill bodies carried one; the
  other seven in this sweep never did.

## 0.6.7

### Fixed
- **`workflow-guard` now has an off-switch**, `CC_WORKFLOW_GUARD=off`. It previously had none.

## 0.6.6

### Fixed
- **Two removed plugins were named in always-on listing bytes.** `devops-practices`'
  description and the `devops-engineer` agent's routed work to `dev-env` and <!-- removed-ok -->
  `observability`, both absorbed into other plugins — text the CLI sends every session.
  They now name this plugin's own `compose-init` skill and `resilience`. `pc_removed_refs`
  gained `dev-env` so the next one fails the build instead of shipping. <!-- removed-ok -->

### Added
- **A "What has teeth" table.** The README described the PreToolUse guard in one clause
  and never said what it denies (two shapes: a `pull_request_target`/`workflow_run`
  workflow that checks out the untrusted head ref, and a `${{ github.event.* }}` field
  interpolated into a `run:` block), nor that `workflow-audit.sh` exists at all.
## 0.6.5

### Changed
- `devops-practices` hands in-code instrumentation to `/resilience:review --concern
  observability`: resilience collapsed its five review commands into one on 2026-09-14.
  The boundary (application emits, devops wires) is unchanged.

## 0.6.4

### Changed
- `lane.tsv` rows for this plugin's chassis-generated artifacts are now rendered by
  `scripts/generate.sh` from `lane` keys on its `.chassis.json` objects (a
  `# generated:start` … `# generated:end` block) instead of being typed by hand —
  same territory, trigger and yields_to; `generate.sh --check` fails if the two drift.
  No behaviour change for a user of the plugin.

## 0.6.3

### Changed
- **Worker agents default to no comment.** The "Code shape" section no longer says
  "match the surrounding file's comment density". The default is no comment; a comment
  is one line for a fact the code cannot show, a docblock that repeats the signature is
  deleted, and only a house style stated in the project's CLAUDE.md overrides it. The
  matching hooks (deny lanes and the 0.4:1 ceiling) ship in code-review.

## 0.6.2

### Changed
- In-code instrumentation is deferred to resilience's observability skill and
  `/resilience:observability-review`; the observability plugin merged into resilience on <!-- removed-ok -->
  2026-09-02.

## 0.6.1

### Added
- **dev-env merged in.** `docker-best-practices` and `compose-init` are devops skills; <!-- removed-ok -->
  `/devops:init` generates a local compose environment from evidence, and
  `/devops:review` loads the Docker rubric whenever a Dockerfile or compose file is in
  scope. The old ownership split (prod containers here, dev compose there) is gone: one
  review, the skill table decides the rubric by what the file deploys.

## 0.5.9

### Changed
- **Meta-prose compressed to a one-line standing tag.** Sections narrating this
  skill's relationship to its siblings — boundary tours, "what this is NOT" lists,
  and in places the repository's own drift history — are replaced by a `Standing:`
  line on the rule they qualify. No actionable rule changed, and every named
  cross-skill reference was preserved: those names are what make the skills they
  point at reachable, and a re-scan confirmed none was orphaned.

## 0.5.8

### Changed
- **Every hook entry now declares a `timeout`.** `workflow-guard.sh` 15s. Before this release the
  plugin expressed no opinion about how long its own hook may hold a turn and
  relied entirely on the host default; a hook that blocks — a slow network mount,
  a large transcript — stalled the user with no per-hook ceiling. Sizes are per
  script, not one house number: 5s for a jq-only classifier, 10s for git/find
  work, 15s where the script shells out to the network, a package manager or
  node. No hook logic changed.

## 0.5.7

### Changed
- **`devops-reviewer` names the standing of its PROACTIVELY clause**: `recorded`
  — nothing dispatches the reviewer automatically after engineer output; the
  host heuristic and an explicit `/devops:review` are the only paths. Config
  shipped without the audit was not reviewed, and the agent now says so.
- Worker agents regenerated from the shared template: findings are confirmed
  against the code before any change (see the marketplace-wide template change).

## 0.5.6

### Changed
- **`/devops:review` hands the whole scope to `/code-review:review`** when the resolved
  scope reaches outside this plugin's stack surface and that plugin is installed.
  `code-review` already declared itself the fan-in for overlapping review surfaces, but
  only the aggregator knew it — entering through a stack command left the other stacks
  in a multi-stack diff unreviewed, or produced the duplicate findings the fan-in exists
  to prevent. The clause lives in `templates/blocks/triage.md`, shared by all 26
  generated stack reviews.

## 0.5.5 — 2026-08-16

### Added
- **`lane.tsv`** — `devops-reviewer` declares `pipeline-and-deploy-config-review` and
  yields to `dev-env:review` on local compose environments, which is the boundary the <!-- removed-ok -->
  two plugins' descriptions already asserted and no gate previously checked.

## 0.5.4 — 2026-08-15

### Changed
- **`agents/devops-engineer.md`** — re-stamped from the shared worker-agent template,
  which gained a cost-discipline paragraph in its `## Code shape` section: default to
  the smallest change that satisfies the fix list, name the trigger when exceeding it,
  and never cut a test to hit a ratio. Applies to all ten template-generated workers;
  no devops-specific behavior change beyond that shared paragraph.

## 0.5.2 — 2026-08-12

### Changed
- **`agents/devops-engineer.md`** — re-stamped from the shared worker-agent
  template, which now wraps the rubric-source sentence in a preserve block so a
  single agent can carry bespoke wording without opting out of the template. No
  behavior change for this agent; its rubric text is byte-identical inside the
  block.

## 0.5.1 — 2026-08-11

### Changed
- `devops-engineer` (chassis-regenerated) gains the shared **Code shape** section:
  match the surrounding file's naming, idiom, and comment density; comments state
  constraints the code cannot show, never narrate the edit; new behavior no test
  exercises is named as untested in the agent's return.

## 0.5.0 — 2026-08-02

### Added
- **`scripts/workflow-audit.sh`** — a GitHub Actions trust-boundary audit. Six
  rules; exit 2 on a critical finding, 0 otherwise, so it wires into your CI as
  one line. Criticals are the two shapes with no legitimate form:
  `pull_request_target`/`workflow_run` checking out the untrusted head, and an
  author-controlled `${{ github.event.* }}` field interpolated into a `run:` block.
  Warn-level: third-party actions pinned to a mutable tag, no top-level
  `permissions:`, a self-hosted runner on a fork-reachable trigger, and secrets
  reachable from a fork trigger.
- **`hooks/workflow-guard.sh`** — a PreToolUse hook denying those two critical
  shapes at the moment a workflow file is written. It denies nothing else on
  purpose: a deny that fires on ambiguous cases gets switched off and takes the
  unambiguous ones with it.

### Changed
- `devops-practices` gains a row in its mechanical-validation table for the audit,
  and states what it covers that `actionlint` does not — who the workflow trusts.

### Notes
- The audit is a line-oriented scan, not a YAML parser. A clean run means "none of
  the six known shapes are present in these files", never "this pipeline is safe".
- Rule 2 matches attacker-controlled fields by LEAF, not by prefix:
  `github.event.pull_request.base.sha` is generated by GitHub and is not a finding.
  An earlier draft flagged it, which is the false-positive class that gets a gate
  disabled.
