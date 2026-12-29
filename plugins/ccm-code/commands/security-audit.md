---
description: Security-review a diff or path — injection, XSS, CSRF, IDOR, secrets
argument-hint: [files-or-diff]
---

Security-review the code in $ARGUMENTS (or the current diff if no argument) against
the security-review skill from this plugin. Invoke the skill first. When the change
touches personal-data handling (PII, consent, retention, erasure, data-subject
rights), also apply the security-review skill (data-privacy guide) from this plugin as a review lens; when
it touches auth mechanics (token model, OAuth2/OIDC flows, scopes, refresh
rotation), also apply the api-auth skill from this plugin.

Triage before the deep read: the short lane is a conjunction. A change that is
single-file AND purely mechanical AND has no security-relevant surface may stop at a one-line
verdict that says the full audit did not run. Ask: stop there (Recommended: a mechanical change
leaves an audit little to find) or run the full audit. Any doubt is the full audit, and so is
no answer. Take the full audit below when the change touches auth, input handling, crypto,
secrets, or dependencies, OR spans more than 5 files, OR exceeds 300 changed lines (a NEW file
counts its full length as changed).

**Generic OWASP pass — the host's, not a second one.** When triage takes the full
audit AND the resolved scope is the pending branch diff (no path or file set in
$ARGUMENTS): Claude Code ships a built-in skill listed as bare `security-review`
with no owning plugin — this plugin's own skill lists as `ccm-code:security-review`,
and matching that is not a hit. When the bare host skill is listed, invoke it through
the Skill tool (never the `/security-review` slash form), report-only, and take its
findings as the generic injection/XSS/authz/secrets pass. Everything this command
carries that the built-in does not stays here and runs on top: the version pin
against the installed framework, `composer audit` / `npm audit` folding (or the
`/ccm-code:audit` citation), the `/ccm-guard:scan` fold, the semgrep fold, the threat-model
disposition audit, the security-review (data-privacy guide) and api-auth lenses, the coverage inventory and
the self-refute pass. Filter the built-in's findings through
`ccm-code:security-review`'s exploitability triage before reporting — an
unreachable-path finding gets a `Dropped:` line, subject to the same
unless-nothing-else-is-found exception below. When $ARGUMENTS names a path or file set, or the host skill is
absent, run the whole review inline as written: the built-in reviews only the
branch diff and would not cover the requested scope. The `Checked:` line names
which branch did the generic pass. Standing: recorded — nothing checks which ran.

Before reporting, read the project manifests (composer.json / package.json and their
lockfiles) and pin every finding to the installed versions — do not flag vulnerabilities
the installed framework version already mitigates, and do not recommend APIs above it.
When lockfiles are present, run `composer audit` / `npm audit` and fold known advisories
into the findings — unless a `/ccm-code:audit` report already exists in this session:
cite its findings instead of re-running the same commands blind to it (ccm-code's
package-hygiene owns dependency-audit DEPTH — outdated lanes, transitive chains; this review
folds advisories into diff context). On a full audit, when the ccm-guard plugin
is installed, also invoke `ccm-guard:scan` through the Skill tool over the scope, skip its closing question
(this command makes the one offer) and fold its hits in —
its write-time hook cannot see secrets already committed, and this review's Secrets
section is the one place that looks back. Report findings one per line as
`path:line — severity — problem; who can exploit it and how — fix`, ordered by severity
(critical, high, medium, low); one the self-refute pass below keeps on doubt carries
`PLAUSIBLE` after its severity.
A theoretical issue with no reachable input path is dropped from the list unless nothing else is
found, never in silence: it moves to a line of its own under the list,
`Dropped: path:line — problem — no reachable input`, so the user can bring it back.

**Semgrep, when the user already has it.** On a full audit, when `command -v semgrep`
finds it, run it over the files in scope. With the project's own rules (a
`.semgrep.yml` or `.semgrep/` at the root) the run is offline:
`semgrep scan --config <those rules> --metrics off --disable-version-check --json <files>`.
Without them, pass `--config p/default` instead: it downloads that public ruleset from
semgrep.dev, sends no code, needs no login, and fails with no network. Never
`--config auto` (it sends the project URL to the registry and refuses `--metrics off`),
never `--autofix`. Exit 0 is a finished scan, hits or none; any other exit is a failed
run, and `errors[]` names files it could not parse. Each `results[]` entry is a finding
at `path:start.line`, problem from `check_id` and `extra.message`, ranked by this
review's exploitability triage, not `extra.severity`, and dropped when unreachable under
the same rule as a manual finding. A hit at the same line and class as a manual finding
merges into it, citing the `check_id`. On a diff scope, fold hits on changed lines and
count the rest in `Checked:` as pre-existing. Not on PATH, or the run failed:
`Not checked: semgrep (not installed | exit N: <first error>)`, and go on — never
install it. Standing: recorded — nothing checks the run happened.

When the scope includes a design doc or threat model, audit its dispositions: every
threat marked Accept must name the person who accepted it and why — an acceptance with no owner
is acceptance-by-omission, the exact failure the threat-modeling skill names as an
anti-pattern, and nothing else reads dispositions back. A row marked `open`, or a deferral with no
name, is a question for the user: list it, never settle it.

Close with a coverage inventory and a self-refute pass: state
`Checked: host built-in | inline — …` (the branch that ran the generic pass as its first token) and `Not checked: … (why)` so it is explicit what was covered, what was clean, and what was
skipped — not only what broke. Then run one adversarial self-refute pass over every
`critical` finding. Drop or downgrade one only on a cited line or command output that
contradicts it (the guard, binding or middleware that blocks the path, or a semgrep or audit
result), named in the note; a doubt with no citation keeps it at its severity, marked `PLAUSIBLE`. Same-model
second thoughts with no outside signal flip true findings too (Huang et al., ICLR 2024).

When findings exist, the first line that fits settles whether anything is fixed:

- **The user said no fixes**: their request, or a brief it sent you to, asks for a report
  only or for nothing to change. Report and ask nothing; what they said last counts.
- **Another command ran this review**: give it the findings and ask nothing; any offer is
  that command's.
- **The user already asked for fixes**: that is the answer; dispatch as below. Ask only about a
  fix with more than one way, or one that people will feel (a login that ends sooner, an
  upload that is refused).
- **Headless**: bare instructions only. Print each fix as an instruction a later run can apply, and dispatch nothing.
- **Otherwise the user picks**: AskUserQuestion, multiSelect, one finding per option, critical
  first, up to 4 questions of 4 a call and further calls for the rest, one slot a call being
  "Stop, fix nothing more". Each option says what the fix changes and what leaving the hole
  open costs, with (Recommended) and why on the ones you would fix. A fix with more than one
  way, or one that people will feel, gets its own question. What is not picked stays open in
  the report.

Standing: recorded. To remediate, dispatch the picked findings down the static chain
`ccm-code:security-engineer → ccm-work:task-executor if installed → inline` — never
leave the user to retype findings. A `QUESTIONS` list in the worker's return goes to the user
with its options; never answer it yourself.
