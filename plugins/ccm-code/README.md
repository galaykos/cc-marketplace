# ccm-code

Code review and stack rules: reviews any diff, and carries the security, resilience, API, database, DevOps, Laravel, React, Next.js and React Native rules a review or an edit needs, plus installed-version and dependency checks.

## Install

```
/plugin install ccm-code --marketplace galaykos/cc-marketplace
```

With the marketplace already added: `/plugin install ccm-code@cc-plugins-marketplace`. Do not keep one of the old plugins listed below enabled beside it: every hook would run twice.

On a 200k context window Claude Code keeps every skill's name in view but drops the descriptions of the ones you use least. If a skill you expect does not load, set `"skillListingBudgetFraction": 0.08` in `settings.json` to keep them all, for about 8,000 tokens of context. `/doctor` shows the result.

Outside auto mode Claude Code asks before it reads a plugin's guide or reference file, and `claude -p` refuses the read. This rule in `~/.claude/settings.json` allows it:

```json
{ "permissions": { "allow": ["Read(~/.claude/plugins/cache/cc-plugins-marketplace/**)"] } }
```

Made from these older plugins: code-review, security, resilience, api-design, database, devops, laravel, web-dev, stack-scan. Its files are edited here now; [ARCHIVE.md](https://github.com/galaykos/cc-marketplace/blob/master/ARCHIVE.md) says what changed with the move and how to bring an old one back.

## Asking first

Claude does not decide or assume for you. Every choice that affects you comes to you first: scope, behaviour, design, copy, data, packages, architecture, deletions, skipped checks. Each question gives two to four options, says what each gains and costs, and marks one as recommended with the reason. No answer means no work on what depends on it.

- **With `ccm-work` on, no project file is written until you have answered a question about the request.** A small fix asks you to confirm the reading. Turn it off with `cc_clarify_gate`.
- **To skip the questions for one request,** say so in it: "no questions", "just do it" or "you decide".
- **To hand every choice over,** type a hands-off mode in the request: `--hands-off`, `--run-to-end`, or `goal` as the first word after a command that takes it. Claude then decides and logs each choice. A mention, an old marker file or a run with nobody there does not switch it on.

## Commands

| Name | Arguments | What it does |
|---|---|---|
| `/ccm-code:api-review` | `[files-or-diff]` | Review API routes, controllers, resources, or an OpenAPI, GraphQL or proto schema against the contract rules |
| `/ccm-code:audit` |  | Audit composer/npm dependencies and container base images |
| `/ccm-code:check` | `[library-sdk-or-api]` | Check that current API docs back the integration code you are about to write or review |
| `/ccm-code:comment-review` | `[path-or-diff]` | Audit comments |
| `/ccm-code:devops-review` | `[path-or-diff]` | Review CI/CD pipelines, Kubernetes manifests, deploy/secret config, Dockerfiles and compose files |
| `/ccm-code:drift` | `[path-range-or-repo]` | Scan the current change (or repo) for documentation drift |
| `/ccm-code:init` | `[path]` | Scan the project's dependencies, propose a service plan, then generate docker-compose.yml (+ Dockerfile) to run it locally |
| `/ccm-code:report` | `[path]` | Inventory installed runtimes, frameworks, and packages from manifests, lockfiles, and container images |
| `/ccm-code:resilience-review` | `[path-diff-or-design-doc] [--concern failure\|errors\|concurrency\|observability\|performance\|events\|all]` | Review code or a design for runtime-quality gaps |
| `/ccm-code:review` | `[path \| PR number \| branch \| --debt]` | Review a diff, PR, branch, path or commit range before it merges |
| `/ccm-code:scaffold` | `[openapi-spec-path]` | Scaffold Laravel routes, FormRequests, and API Resources from an approved OpenAPI spec (spec-first) |
| `/ccm-code:security-audit` | `[files-or-diff]` | Security-review a diff or path |

Claude Code has its own `/init`, `/review`, `/security-review`: type the `ccm-code:` prefix for the one here.

## Skills

| Name | What it does |
|---|---|
| `ccm-code:analyzer-triage` | Use when grading PHP, TypeScript, JavaScript, React, Vue or CSS code against the project's own static analysis, lint or typecheck |
| `ccm-code:api-auth` | Use when building or reviewing API authentication and authorization |
| `ccm-code:api-design` | Use when designing or reviewing your own REST API |
| `ccm-code:api-docs-first` | Use before writing any code that calls an external API, SDK, or third-party library |
| `ccm-code:code-smells` | Use when reviewing, refactoring, or judging code quality |
| `ccm-code:comment-discipline` | Use when writing or reviewing code and deciding whether a comment or docblock should exist |
| `ccm-code:compose-init` | Use when the user wants this project running locally in Docker |
| `ccm-code:concurrency-safety` | Use when two requests, workers or users can change the same thing at once, or an operation may run twice |
| `ccm-code:devops-practices` | Use when writing, reviewing or fixing a CI/CD pipeline (GitHub Actions, GitLab CI, Jenkins, CircleCI), Kubernetes manifests or a Helm chart, when reading a terraform plan before apply, or when deciding how a release reaches production: rolling, blue-green, canary, rollback, secrets |
| `ccm-code:docker-best-practices` | Use when writing or auditing Dockerfiles and compose files |
| `ccm-code:error-handling-design` | Use when writing or reviewing exception and error handling |
| `ccm-code:inertia-best-practices` | Use when writing or reviewing Inertia.js pages in a Laravel app with the Vue, React or Svelte adapter |
| `ccm-code:installed-versions` | Use before version-dependent advice, when asked "what version of X is installed", or when work starts in an unfamiliar repo |
| `ccm-code:laravel-best-practices` | Use when writing or reviewing Laravel code |
| `ccm-code:nextjs-best-practices` | Use when writing or reviewing Next.js App Router code |
| `ccm-code:package-hygiene` | Use when editing composer.json or package.json, adding/updating/removing a dependency, bumping versions, resolving a lockfile conflict, or triaging `npm audit`/`composer audit` output |
| `ccm-code:performance-tuning` | Use when something is slow or heavy |
| `ccm-code:react-native-best-practices` | Use when writing or reviewing React Native or Expo code |
| `ccm-code:resilience-design` | Use when code calls something that can be down, slow or called twice |
| `ccm-code:reuse-hygiene` | Use before reusing an existing function, class, or symbol |
| `ccm-code:security-review` | Use when reviewing or fixing web application code for security |
| `ccm-code:sql-best-practices` | Use when writing or reviewing SQL, a migration or a schema on any engine |
| `ccm-code:threat-modeling` | Use during design |
| `ccm-code:vercel-skills-scout` | Use when hunting third-party skills for the current stack ("search skills.sh", "find a community skill for X", "is there a skill for this framework") |
| `ccm-code:vite-best-practices` | Use when writing or reviewing Vite config or a Vite-built app |

## Guides

These were skills of their own and now open from the skill beside them. Ask in plain words, or name the skill and what you want:
`/ccm-code:security-review GDPR check of the export job`.

| Guide | Opens from | For |
|---|---|---|
| event-driven guide | `ccm-code:resilience-design` | Brokers, queues, outbox, sagas, dead letters |
| observability-design guide | `ccm-code:resilience-design` | Logs, metrics, traces, health checks, alerts |
| data-privacy guide | `ccm-code:security-review` | Personal data, consent, retention, GDPR or CCPA |
| mariadb-best-practices guide | `ccm-code:sql-best-practices` | The engine is MariaDB |

## Agents

| Name | What it does |
|---|---|
| `ccm-code:analyzer-expert` | Use PROACTIVELY after changing PHP, TypeScript, JavaScript, React, Vue or CSS code in a project that configures a static analyzer, typecheck or lint |
| `ccm-code:backend-engineer` | Use PROACTIVELY when implementing or fixing PHP/Laravel backend code with a data dimension |
| `ccm-code:code-reviewer` | Use PROACTIVELY after writing or modifying code outside UI frameworks |
| `ccm-code:database-engineer` | Use PROACTIVELY for schema design, migrations, indexing, query optimization, or connection-pooling work in any relational database |
| `ccm-code:devops-engineer` | Use PROACTIVELY for CI/CD pipelines, container builds, Kubernetes manifests, deployment strategy, observability, or secrets-handling work |
| `ccm-code:devops-reviewer` | Use PROACTIVELY after a CI/CD pipeline, Dockerfile, Kubernetes manifest, or deploy config is written or changed |
| `ccm-code:frontend-reviewer` | Use PROACTIVELY after changing component or view LOGIC in any JS/TS framework |
| `ccm-code:security-engineer` | Use PROACTIVELY to implement defensive security fixes |
| `ccm-code:web-developer` | Use PROACTIVELY for general web implementation work |

## Hooks

18 hooks on 4 events, in `hooks/hooks.json`. Most only add a note. These can hold a tool call or a turn:

| What | When | Turn it off with |
|---|---|---|
| A comment that restates the code, commented-out code, or code replaced by a placeholder; twice a file at most | refused | `cc_comment_guard`, `cc_elision_guard` |
| A file with more comment than the ceiling allows; twice a file at most | refused | `cc_comment_guard` |
| A GitHub workflow that hands secrets or a write token to untrusted code | refused | `cc_workflow_guard` |
| Installing every skill of a third-party pack at once; a plugin install with no scope or `npm audit fix --force` asks | refused or asks | none |
| `expo prebuild` that would wipe uncommitted native folders | asks | none |

## Options

Set one under `/config`, or with its environment variable, which wins. When an old plugin moved here, the options saved for the first one that moved are kept: set those of the others again.

| Option | Variable | Default | What it does |
|---|---|---|---|
| `cc_comment_guard` | `CC_COMMENT_GUARD` | `on` | Refuse a write whose comments restate the code or pass the density ceiling: on or off. |
| `cc_conventions` | `CC_CONVENTIONS` | `on` | Name the convention configs and the CI command enforcing them at the first code write: on or off. |
| `cc_db_guard` | `CC_DB_GUARD` | `on` | Note a write that drops, truncates or mass-deletes data or takes a risky lock, and tell Claude to ask you about it: on or off. |
| `cc_elision_guard` | `CC_ELISION_GUARD` | `on` | Refuse, not just warn about, a write replacing code with // … existing code … or similar: on or off. |
| `cc_remind` | `CC_REMIND` | `on` | Reminder hooks that add guidance to the session: on or off. Here it covers these parts: code-review, security, api-design. |
| `cc_review_nudge` | `CC_REVIEW_NUDGE` | `on` | Suggest an independent review once enough unreviewed or sensitive code has changed: on or off. |
| `cc_security_scan` | `CC_SECURITY_SCAN` | `on` | Warn when a write introduces a known-dangerous sink such as eval or shell-string exec: on or off. |
| `cc_version_pins` | `CC_VERSION_PINS` | `on` | Prepend the installed npm or composer version to a skill whose Last verified stamp names that package: on or off. |
| `cc_workflow_guard` | `CC_WORKFLOW_GUARD` | `on` | Refuse a GitHub workflow write that hands secrets or a write token to untrusted code: on or off. |

## Evals

`evals/` holds paid test prompts for whoever maintains this plugin; nothing runs them by itself. The first command only checks, for free, that they load. The second runs each case with and without the plugin:

```bash
claude plugin eval ./plugins/ccm-code --max-cost-usd 0 --no-publish --trust-plugin
claude plugin eval ./plugins/ccm-code --ablation with-without --runs 5 --allow-tools Write Edit Bash --scaffold --no-publish --trust-plugin
```

`--allow-tools` grants the tools a case asks for; without it such a case measures nothing. `--scaffold` builds the folder a case works in; without it the case runs on the folder you are in. Results of earlier runs, where a case has any, are in the README or CHANGELOG of the older plugin it came from: `git show old-plugins:plugins/<name>/README.md`, or `CHANGELOG.md` in the same folder.
