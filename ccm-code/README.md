# ccm-code

Code review and stack rules: reviews any diff, and carries the security, resilience, API, database, DevOps, Laravel, React, Next.js and React Native rules a review or an edit needs, plus installed-version and dependency checks.

Built by `scripts/build-ccm.py` from: code-review, security, resilience, api-design, database, devops, laravel, web-dev, stack-scan. Edit those plugins, not this folder.

## Commands

| Name | What it does |
|---|---|
| `/ccm-code:api-review` | Review API routes, controllers, or OpenAPI specs against api-design |
| `/ccm-code:audit` | Audit composer/npm dependencies and container base images |
| `/ccm-code:check` | Check that current API docs back the integration code you are about to write or review |
| `/ccm-code:comment-review` | Audit comments |
| `/ccm-code:devops-review` | Review CI/CD pipelines, Kubernetes manifests, deploy/secret config, Dockerfiles and compose files |
| `/ccm-code:drift` | Scan the current change (or repo) for documentation drift |
| `/ccm-code:init` | Scan the project's dependencies, propose a service plan, then generate docker-compose.yml (+ Dockerfile) to run it locally |
| `/ccm-code:report` | Inventory installed runtimes, frameworks, and packages from manifests, lockfiles, and container images |
| `/ccm-code:resilience-review` | Review code or a design for runtime-quality gaps |
| `/ccm-code:review` | Review any diff for bugs and smells, fanning in every installed stack review |
| `/ccm-code:scaffold` | Scaffold Laravel routes, FormRequests, and API Resources from an approved OpenAPI spec (spec-first) |
| `/ccm-code:security-audit` | Security-review a diff or path |

## Skills

| Name | What it does |
|---|---|
| `ccm-code:analyzer-triage` | Use when grading PHP, TypeScript, JavaScript, React, Vue or CSS code against the project's own static analysis, lint or typecheck |
| `ccm-code:api-auth` | Use when building or reviewing API authentication and authorization |
| `ccm-code:api-design` | Use when designing or reviewing your own REST API |
| `ccm-code:api-docs-first` | Use before writing any code that calls an external API, SDK, or third-party library |
| `ccm-code:code-smells` | Use when reviewing, refactoring, or judging code quality |
| `ccm-code:comment-discipline` | Use when writing or reviewing code and deciding whether a comment or docblock should exist |
| `ccm-code:compose-init` | Use when generating docker-compose.yml and a Dockerfile to run a project locally |
| `ccm-code:concurrency-safety` | Use when code has concurrent writers or retried operations |
| `ccm-code:devops-practices` | Use when writing or reviewing CI/CD pipelines, Kubernetes manifests, deployment strategy, or secrets handling |
| `ccm-code:docker-best-practices` | Use when writing or auditing Dockerfiles and compose files |
| `ccm-code:error-handling-design` | Use when writing or reviewing exception and error handling |
| `ccm-code:inertia-best-practices` | Use when writing or reviewing Inertia.js code in a Laravel app with the Vue, React or Svelte adapter |
| `ccm-code:installed-versions` | Use before version-dependent advice, when asked "what version of X is installed", or when work starts in an unfamiliar repo |
| `ccm-code:laravel-best-practices` | Use when writing or reviewing Laravel code |
| `ccm-code:nextjs-best-practices` | Use when writing or reviewing Next.js App Router code |
| `ccm-code:package-hygiene` | Use when editing composer.json or package.json, adding/updating/removing a dependency, bumping versions, resolving a lockfile conflict, or triaging `npm audit`/`composer audit` output |
| `ccm-code:performance-tuning` | Use when optimizing or profiling what is slow or heavy |
| `ccm-code:react-native-best-practices` | Use when writing or reviewing React Native or Expo code |
| `ccm-code:resilience-design` | Use when code crosses a process boundary |
| `ccm-code:reuse-hygiene` | Use before reusing an existing function, class, or symbol |
| `ccm-code:security-review` | Use when security-reviewing web application code |
| `ccm-code:sql-best-practices` | Use when writing or reviewing SQL or a schema on any engine, MariaDB included (it has its own guide here) |
| `ccm-code:threat-modeling` | Use during design |
| `ccm-code:vercel-skills-scout` | Use when hunting third-party skills for the current stack ("search skills.sh", "find a community skill for X", "is there a skill for this framework") |
| `ccm-code:vite-best-practices` | Use when writing or reviewing Vite config or a Vite-built app |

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

18 hooks on 4 events, in `hooks/hooks.json`.

## Options

Set one under `/config`, or with its environment variable, which wins. An option saved for one of the old plugins does not carry over: set it again here.

| Option | Variable | Default | What it does |
|---|---|---|---|
| `cc_comment_guard` | `CC_COMMENT_GUARD` | `on` | Refuse a write whose comments restate the code or pass the density ceiling: on or off. |
| `cc_conventions` | `CC_CONVENTIONS` | `on` | Name the convention configs and the CI command enforcing them at the first code write: on or off. |
| `cc_db_guard` | `CC_DB_GUARD` | `on` | Note a write that drops, truncates or mass-deletes data or takes a risky lock: on or off. |
| `cc_elision_guard` | `CC_ELISION_GUARD` | `on` | Refuse, not just warn about, a write replacing code with // … existing code … or similar: on or off. |
| `cc_remind` | `CC_REMIND` | `on` | Reminder hooks that add guidance to the session: on or off. Here it covers these parts: code-review, security, api-design. |
| `cc_review_nudge` | `CC_REVIEW_NUDGE` | `on` | Suggest an independent review once enough unreviewed or sensitive code has changed: on or off. |
| `cc_security_scan` | `CC_SECURITY_SCAN` | `on` | Warn when a write introduces a known-dangerous sink such as eval or shell-string exec: on or off. |
| `cc_version_pins` | `CC_VERSION_PINS` | `on` | Prepend the installed npm or composer version to a skill whose Last verified stamp names that package: on or off. |
| `cc_workflow_guard` | `CC_WORKFLOW_GUARD` | `on` | Refuse a GitHub workflow write that hands secrets or a write token to untrusted code: on or off. |
