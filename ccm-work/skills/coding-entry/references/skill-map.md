# Detection map — project signals to primed skills

The **manifest-shaped** half of routing. The file-shaped half already exists and is NOT
duplicated here: `ccm-guard`'s `rules.tsv` maps edited file patterns to skills and
fires on every write. Two copies of one matcher guarantees that one goes stale — the same
reasoning `scripts/validate.sh` states about its own shared patterns — so this file covers
only what the router cannot see at prompt time: what the PROJECT is, before any file has
been touched.

Read a signal, prime the skills on its row. Priming is one `Read <abs-path>` line, not a
body load; the skill body's § Load, then prime has the form.

## Backend / language

| Signal | Prime |
|---|---|
| `composer.json` ~ `laravel/framework` | `ccm-code:laravel-best-practices` |
| `composer.json` ~ `inertiajs/inertia-laravel`, or `package.json` ~ `@inertiajs/` | `ccm-code:inertia-best-practices` |

## Frontend

| Signal | Prime |
|---|---|
| `package.json` ~ `"react-native"` | `ccm-code:react-native-best-practices` |
| `package.json` ~ `"next"` | `ccm-code:nextjs-best-practices` |
| `package.json` ~ `"vite"` | `ccm-code:vite-best-practices` |
| `package.json` ~ `"tailwindcss"` | `ccm-design:tailwind-best-practices` |
| `components.json` present (shadcn/ReUI registry) | `ccm-design:shadcn-best-practices` |
| any `*.tsx` / `*.jsx` / `*.vue` / `*.blade.php` in the tree | `ccm-design:a11y-audit` |

## Stack-neutral

Signals that say nothing about the stack, only that the surface exists. Both rows were
already emitted by `ccm-guard/parts/skill-router/hooks/prime.sh` and missing here — the drift this map's
own header warns about, found by `pc_prime_coverage` rather than by reading.

| Signal | Prime |
|---|---|
| any `composer.json` or `package.json` | `ccm-code:package-hygiene` |
| a `tests/` directory, or any `*.test.*` / `*.spec.*` | `ccm-work:testing-best-practices` |

## Data

| Signal | Prime |
|---|---|
| a `migrations/` directory, or any `*.sql` | `ccm-code:sql-best-practices` |
| compose file ~ `image: *mariadb*` | `ccm-code:sql-best-practices (mariadb-best-practices guide)` |

Engine detection mirrors `rules.tsv`'s chain and inherits its stated misses — compose
image first, because it is the one signal that separates MySQL from MariaDB cleanly.
Engines without a dialect plugin (MySQL, PostgreSQL, …) prime only the sql row.

## Infrastructure and cross-cutting

| Signal | Prime |
|---|---|
| `Dockerfile*` or a compose file | `ccm-code:docker-best-practices` |
| `.github/workflows/` | `ccm-code:devops-practices` |
| the ASK mentions auth, login, token, session, permission, or payment | `ccm-code:security-review` |
| the ASK mentions an external API, webhook, retry, or queue | `ccm-code:resilience-design` |

The last two rows key off the request, not the repository — they are the surfaces where
getting it wrong is expensive and the file that would trigger the router does not exist
yet, which is exactly the window this command covers.

## Degradation

A signal whose plugin is not installed primes nothing and is **named in the output**:
`not primed: laravel-best-practices (ccm-code plugin not installed)`. Silence would read as
"nothing applies here", which is the opposite of true. Same reasoning as
`task-execution/references/routing.md`'s degraded-worker line.

A repo with no recognisable manifest primes no stack skill — the comment rules and the four
primed house-rule skills are all it gets — and the command says so rather than guessing from directory names.
