## Reading the JS lockfile without drowning

Do not dump thousands of transitive entries. Resolve versions only for: direct
dependencies, the frameworks/tools other plugins key on (react, vue, tailwind,
vite, typescript), and anything the current task touches. `bun.lockb` is binary —
prefer the textual `bun.lock`; if only the binary exists, use `bun pm ls` or
fall back to constraint + a "lock unreadable here" note.

## PHP specifics worth extracting

- `config.platform.php` in composer.json overrides the real binary for dependency
  resolution — when set, IT is the effective floor, not `php -v`.
- `ext-*` entries in `require` are deploy requirements: a locally-loaded extension
  missing from the production image is a release-day failure; compare against the
  Dockerfile's `docker-php-ext-install`/`pecl` lines when present.
- Local dev via Herd/Valet/brew frequently runs a different PHP than the container
  — report both when both are visible, and say which one CI uses.

## Monorepos and workspaces

- Workspace roots (`pnpm-workspace.yaml`, `workspaces` field, turbo/nx configs)
  mean per-package manifests with ONE root lockfile — resolve versions from the
  root lock, but read `engines` and framework deps from the package actually
  being worked on.
- Composer `path` repositories and split packages: the locked version of a
  path-symlinked package is whatever the working tree holds — cite the path, not
  the version number, and flag it as locally mutable.

## When to rescan

The inventory is a snapshot: rescan after any lockfile-touching command, branch
switch, or rebase, and before upgrade advice when a manifest or lockfile may have
changed since the last scan. Stale inventory produces confidently wrong version pinning.

## The report

One table, one row per layer, nothing speculative:

```
| Layer     | Tool/Package        | Required (source)      | Installed (source)     |
|-----------|---------------------|------------------------|------------------------|
| Runtime   | php                 | ^8.5 (composer.json)   | 8.5.8 (php -v)         |
| Runtime   | node                | >=20 (engines)         | 24.13.0 (.nvmrc)       |
| Framework | laravel/framework   | ^13.0 (composer.json)  | 13.20.0 (composer.lock)|
| DB        | mariadb             | —                      | 11.4 (docker-compose)  |
| PkgMgr    | pnpm                | 9.x (packageManager)   | pnpm-lock.yaml present |
```

Below the table: the flags section (next heading), then a one-line stack summary, and
nothing else. The report is input for other work — advice pinning, upgrade planning —
not an essay.

## Red flags to raise

- **Multiple JS lockfiles** (`package-lock.json` + `bun.lock`): two installers
  have run; builds are nondeterministic until one goes. Which one stays is the user's
  call: ask, naming what CI installs with; never delete one on your own.
- **No lockfile committed** for a manifest that has dependencies.
- **Constraint/lock drift**: lock far behind constraint ceiling (stale installs)
  or manifest changed without `composer update`/`npm install` run.
- **Runtime mismatch**: `php -v` or `node -v` outside `engines`/`platform` — CI
  and local are building different realities.
- **EOL majors**: runtime or framework past end-of-life (verify current EOL
  status against endoflife.date rather than memory when it matters).
- **Docker vs local divergence**: compose says `postgres:18`, local psql is 14 —
  name which one production follows.

## Anti-patterns

- Answering "what version of X" from the constraint, memory, or the README.
- Running `npm install`/`composer update` to "check" — scanning is read-only;
  mutating lockfiles to observe them changes the thing observed.
- Reporting every transitive dependency — inventory the load-bearing stack, not
  the node_modules census.
- Trusting a local binary over the container image the app actually runs in.
