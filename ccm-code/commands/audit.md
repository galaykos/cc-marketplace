---
description: Audit composer/npm dependencies and container base images — vulnerabilities, outdated packages, licences by distribution mode; severity-sorted with a fix lane per finding; report-only
---

Audit the project's dependencies for vulnerabilities and outdated packages against
the `package-hygiene` skill from this plugin. Invoke the skill first.

Detect: check for `composer.json` and `package.json` at the project root. Determine
the JS package manager from the lockfile present: package-lock.json → npm,
yarn.lock → yarn, pnpm-lock.yaml → pnpm. With two of them, audit each and list which one to
keep as an open question. If an ecosystem's manifest is absent, skip
it and say so in the report. If neither manifest exists, do not stop: an infra-only
repo has dependencies too, they are just base images; run the image axis below and
report that alone.

Run read-only commands only — no fixes (`/ccm-code:security-audit` runs the same audit
commands when reviewing a diff; this command is the depth pass, and that review
should cite it rather than re-run):
- composer present: `composer audit` and `composer outdated --direct`
- JS present: `npm audit` / `yarn audit` (Yarn 1) or `yarn npm audit` (Yarn 2+, `yarn --version`
  tells which) / `pnpm audit` per detected PM, and `npm outdated` or the PM's equivalent

Report findings severity-sorted (critical → high → medium → low; advisory
"moderate" maps to medium), one line per
finding: `package — severity — direct|transitive — fix lane`, where fix lane is one
of: patch bump / minor bump / major bump / no fix available. After findings, give an
upgrade-lane summary: counts per lane, plus the outdated-but-not-vulnerable packages
grouped patch/minor/major. Then the licence lane and the image lane below, each under its
own heading; an axis that could not run says why. The offer comes last.

This command is report-only — apply nothing unasked. End with the picks (AskUserQuestion when
available), multiSelect, one package per option, worst advisory first, up to 4 questions of 4 a
call and further calls for the rest, one slot a call being "Stop, change nothing more". Each
option names the version it moves to, what else that brings and what staying costs, with
(Recommended) and why on the ones you would take: a patch or minor bump that closes an advisory,
as a rule. A major bump, an override and a replacement each get their own question with the ways
as options, and so does a licence finding: replace the package, or record an exception. Two lockfiles: ask
which package manager to keep, naming the one CI installs from. The user already asked for the
fixes: that covers every bump inside its constraint, so ask only about the rest. Nothing
picked: report only. When headless, print the exact commands the user would run instead.

## Image lane

The fourth axis, and the only one that survives a repo with no `composer.json` and no
`package.json`. Collect the tags: `FROM` lines in every `Dockerfile*`, and `image:`
values in `docker-compose.y*ml` / `compose.y*ml` and any Kubernetes manifest present.
Then, per distinct tag:

- **`trivy` on PATH** (check with `command -v trivy`): run
  `trivy image --severity HIGH,CRITICAL <tag>` and report its findings in the same
  severity-sorted shape as the package findings. That is a real CVE scan.
- **Otherwise**: take the tag's major (`node:20-alpine` → node 20) and check it against
  endoflife.date — `https://endoflife.date/api/<product>.json` via WebFetch when that
  tool is available — and report supported / approaching EOL / past EOL with the date.
  **Say plainly, in the report, that this is a TAG CHECK and not a CVE scan**: a
  fully-supported major with forty unpatched CVEs in its last build passes it. Naming
  the absent tool is the finding — "trivy not installed; image axis is EOL-only".
- **Neither reachable** (no `trivy`, no WebFetch, no network): say the image axis could
  not run, name both, and do not guess a date from memory.

This axis stops at the tag. Layer contents, the `USER`, the build context, the compose
topology and every other Dockerfile judgment belong to `/ccm-code:devops-review` — hand off to it
by name when a Dockerfile or compose file is in scope, and do not re-derive its findings
here. Standing: recorded. This lane runs no script: `parts/stack-scan/scripts/scan.sh` (`/ccm-code:report`)
lists `FROM` and compose `image:` tags and flags an unpinned one, but the trivy or EOL check
here is the model's.

## Licence lane

Dependency licences are the third axis of this audit and the only one with a
script, because it is the only one a read cannot do. Run:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/parts/stack-scan/scripts/licence-scan.sh" --dir . --distribution <mode>
```

`<mode>` is `saas`, `distributed-binary`, `internal`, `oss-permissive` or
`oss-copyleft`. **Ask the user which one if it is not already in `.licence-policy.json`, and do
not guess.** AskUserQuestion takes four options: offer `saas`, `distributed-binary`, `internal`
and "open source", and on "open source" ask once more, `oss-permissive` or `oss-copyleft`. The
mode IS the decision, and the
axes run opposite ways: MPL-2.0 and LGPL are routine in a SaaS backend and a
hazard in a shipped binary; AGPL is the exact inverse, biting hardest on SaaS,
where "we don't distribute, so copyleft doesn't apply" is precisely wrong. Headless with no
mode in the policy file: run nothing for this lane, report it as not run for want of a mode,
and print the command above with `<mode>` left for the user to fill.

Report the script's output, and say three things it makes visible that a
`package.json` read cannot:

- **Which findings are transitive.** Almost all of them will be. A denied licence
  usually arrives through a dependency of a dependency, so "we didn't install
  that" is not a defence and the fix is upstream, not in the manifest.
- **Exit 3 is not a pass.** It means unresolvable: an npm `lockfileVersion` 1
  carries no licence data at all, so a scan of it finds nothing for the wrong
  reason. Say that plainly rather than reporting "no licence issues".
- **This is declared metadata, not legal truth.** It cannot see a dual-licensed
  package that declares one side, vendored code with no manifest entry, or a
  LICENSE file contradicting the declared SPDX id. Never present it as advice a
  lawyer would give.
