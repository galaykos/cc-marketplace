---
description: Review CI/CD pipelines, Kubernetes manifests, deploy/secret config, Dockerfiles and compose files — devops-practices always, docker-best-practices when a Dockerfile or compose file is in scope
argument-hint: [path-or-diff]
---
Review the target in $ARGUMENTS against this plugin's rubrics — audit it, do not rewrite it.

Before reporting, validate mechanically against the artifact where a tool exists — `docker compose config -q` (without `-q` it prints every resolved `.env` value into the transcript), `kubectl apply --dry-run=client`, `hadolint`, `actionlint` — and cite the output; a finding is verified only when a check backs it. You audit configuration, you do not run deploys. OWNERSHIP: this review owns CI/PRODUCTION containers and pipelines; a docker-compose DEV environment or a dev Dockerfile in scope is reviewed here too, under `docker-best-practices` — the skill table below decides which rubric a file gets by its kind, not by where it sits.

1. Determine scope from $ARGUMENTS — a file, directory, diff/branch reference, or
   design document. If empty, default to recent changes (`git diff` against the merge
   base); when nothing differs, ask which commits to read, recommending the last one
   (no answer: say so and stop).

2. Run a triage pass before the deep read. The short lane is a conjunction: a change that
   is single-file AND purely mechanical (a rename, a move, a format) AND clear of every
   risk clause below may stop at a one-line verdict that says the deep pass did not run. Ask:
   stop there (Recommended: a mechanical change leaves a second read little to find) or run the
   deep pass. Any doubt is the deep pass, and so is no answer. Treat the change as risky and
   take the deep pass when it touches auth, data, migrations, or concurrency, OR spans
   more than 5 files, OR exceeds 300 changed lines (a NEW file counts its full length as
   changed).

   **Ask when the scope is not this stack's alone.** If the resolved scope contains
   anything besides CI, Kubernetes, deploy, secret, Terraform, Dockerfile or compose files,
   ask which review they want: the whole scope through `/ccm-code:review` (Recommended: one
   pass that loads every matching stack skill, the rubrics below included, and reports nothing
   twice; it takes longer), or only the infrastructure files here, with the rest named under
   `Not checked`. On the first, hand the scope over and stop; never run both, which is what
   produces duplicate findings. No answer, headless, or called by another command: the
   infrastructure files, as asked.

3. Load the skills from this plugin and apply each across every file in scope, not only
   the first match:

   | Evidence | Skill |
   |---|---|
   | CI config, Kubernetes manifest, deploy or secret config (always in scope) | `devops-practices` |
   | `Dockerfile*`, `docker-compose*.y*ml`, `compose*.y*ml` | `docker-best-practices` |

   **Terraform/OpenTofu in scope.** When the scope contains `*.tf`/`*.tofu` files or a
   plan JSON, run the plan reader and report its lines as findings — exit 2 is a critical
   finding, exit 1 means it could not read the input and nothing was checked:
   `bash "${CLAUDE_PLUGIN_ROOT}/parts/devops/scripts/plan-audit.sh" <plan.json> --tf-dir <tf-source-dir> --base <merge-base-ref>`.
   With no plan JSON to hand, do not run `terraform plan` yourself — it needs credentials
   and state; ask the user for `terraform show -json plan.out` (or `tofu show -json`)
   output, and say in the report that the destructive-plan axis went unchecked without it.
   `--list-types` prints what the reader treats as stateful. This plugin carries no other
   Terraform rubric — do not write terraform advice into the report from memory.

   **GitHub Actions in scope.** When the scope has files under `.github/workflows/` or a
   `.github/actions/*/action.yml`, run the trust-boundary audit from the repository root:
   `bash "${CLAUDE_PLUGIN_ROOT}/parts/devops/scripts/workflow-audit.sh"` (`--dir <path>` for a workflows
   directory elsewhere). Its `critical` lines are critical findings and exit 2, its `warn`
   lines medium; exit 3 means it read nothing, so say so under `Not checked`. When
   `command -v zizmor` finds it, also run zizmor on those
   files: `zizmor --offline --format=plain <workflow files>`. `--offline` keeps the run
   local even when `GH_TOKEN` or `GITHUB_TOKEN` is set, which would otherwise switch it
   to the GitHub API; its four online audits (`impostor-commit`,
   `known-vulnerable-actions`, `ref-confusion`, `stale-action-refs`) then go under
   `Not checked`. Never pass `--fix`: it rewrites the files in place. Exit 0 is clean and
   11–14 means findings (14 when one is high); 1, 2 or 3 is a failed run (3: nothing
   collected). Each finding's `-->` line is the locator, and its level is the severity:
   `error` high, `warning` medium, `help` and `info` low. A hit noted `audit confidence →
   High` is an executed check, so CONFIRMED; lower confidence stays PLAUSIBLE until
   traced. When `workflow-audit.sh` flags the same line and class, report one finding at
   the higher severity, citing both. Not on PATH: `Not checked: zizmor (not installed)`,
   and go on — never install it. Standing: recorded — nothing checks the run happened.

   For the Docker rubric, read the project manifests (composer.json, package.json,
   .env.example) first and pin findings to the actual stack — flag image tags that
   contradict the manifests' version floors, missing `ext-*` requirements, and a compose
   file whose services do not match the DSNs the app reads. Cite each skill's rubric; do
   not restate it here. When unsure of a directive or API, verify against the official
   docs (https://docs.docker.com, https://kubernetes.io/docs) rather than answering from
   memory.

   Report every issue you find at step 4, including ones you are uncertain about or
   consider low-severity; step 5 is the filter, and a finding it drops costs less than a
   real bug silently withheld.

4. Report findings one line each, sorted by severity (critical, high, medium, low):
   `locator — severity — [CONFIRMED|PLAUSIBLE] problem — fix` — the
   locator is `path:line`, or the section/heading for a design-doc review. Mark a
   finding `CONFIRMED` only with a traced call path, an executed check, or a
   reproduction; absent the ability to execute, findings stay `PLAUSIBLE` — that is
   acceptable, not a failure. No finding without evidence and a concrete fix; no praise,
   no padding.

5. Close with a coverage inventory and a self-refute pass. State `Checked: …` and
   `Not checked: … (why)` so it is explicit what was covered, what was clean, and what
   was skipped — not only what broke. Then run one adversarial self-refute pass over
   every critical finding. Drop or downgrade one only on a cited line or command output that
   contradicts it, named in the note; a doubt with no citation keeps it, as `PLAUSIBLE`.
   Same-model second thoughts with no outside signal flip true findings too (Huang et al.,
   ICLR 2024).

6. When findings exist, the first line that fits settles what happens next:
   - **The user said no fixes** (report only, change nothing): report and ask nothing.
   - **Another command ran this review** (`/ccm-code:audit` hands Dockerfile and
     compose judgment here): give it the findings and ask nothing.
   - **The user already asked for fixes**: that is the answer; dispatch as below. Ask only about
     a fix with more than one way.
   - **Headless or non-interactive**: report only; close with the findings addressed to
     `ccm-code:devops-engineer` as its fix list, and dispatch nothing.
   - **Otherwise the user picks**: AskUserQuestion, multiSelect, one finding per option, worst
     first, up to 4 questions of 4 a call and further calls for the rest, one slot a call being
     "Stop, fix nothing more". Each option says what the fix changes and what leaving it costs,
     with (Recommended) and why on the ones you would fix. A fix with more than one way (a
     rollout strategy, where a secret lives) gets its own question. What is not picked stays
     open in the report.

   To apply, dispatch the picked findings down the static chain devops-engineer →
   ccm-work:task-executor if installed → inline — never leave the user to retype
   findings as instructions. A `QUESTIONS` list in the worker's return goes to the user with
   its options; never answer it yourself.

You may close by recommending a re-run with `ultra-assess` in the first 200 characters
of the prompt (ccm-work's boost hook, only when that plugin is installed) when the
change was large or high-risk — recommend it only, never self-execute it.
