## Version-constraint strategy

- Default for applications: caret (`^1.2.3`) backed by a committed lockfile.
  Tight pins without a reason just delay patches.
- Exact-pin (`1.2.3`) only with a stated reason in the commit or a manifest
  comment: a known-bad upstream range you must steer around, a
  security-critical package where every bump gets reviewed, or
  reproducibility-critical tooling (formatters, code generators) where a
  patch release changes output.
- Cross-ecosystem tilde trap: composer `~1.2.3` allows patch-only
  (>=1.2.3 <1.3.0), and npm `~1.2.3` behaves the same — but composer `~1.2`
  allows minor updates (>=1.2 <2.0.0), while npm `~1.2` stays within 1.2.x.
  Two-segment tilde means different things in the two files; prefer caret
  and be explicit.
- Pre-1.0 caret is narrower: `^0.3.1` permits only 0.3.x in both
  ecosystems, because 0.x minors are treated as breaking. Expect churn from
  0.x dependencies and review their bumps like majors.

## Lockfile discipline

The manifest states intent; the lockfile states fact. Commit it, never
hand-edit it: resolved graphs and integrity hashes are generated artifacts.

- CI installs from the lockfile and never resolves fresh: `npm ci` and
  `composer install`. `npm install` or `composer update` in CI tests a
  different dependency graph than the one you deploy.
- Merge conflicts in a lockfile are never hand-merged. Resolve the manifest
  conflict normally, check out one side of the lockfile, and regenerate:

      git checkout --theirs package-lock.json && npm install
      git checkout --theirs composer.lock && composer update --lock

  If the branches changed different packages, follow with a scoped
  `composer update vendor/pkg` for the packages your side touched.
- One package manager per repo. Detect it from the lockfile present —
  `package-lock.json` = npm, `yarn.lock` = yarn, `pnpm-lock.yaml` = pnpm —
  and use that one. Two lockfiles in a repo are two competing truths, and which one
  goes is the user's call: ask which package manager to keep, with what CI, the
  `packageManager` field and the newer file point at, then delete the other.

## Upgrade strategy

Survey first: `composer outdated --direct` / `npm outdated`. Route each
package into a lane, show the lanes, and ask which packages move now unless the
request already named them. Merging is always the user's yes:

- **Patch** — apply, run the suite, show the result. No changelog reading required.
- **Minor** — read the changelog first (new deprecations, changed
  defaults), then apply and run the suite. A changed default people would notice is
  asked about before the bump.
- **Major** — its own task with the package's migration/UPGRADE notes in
  hand, started when the user says so. One major per PR; budget for code changes, not
  just a version bump.

## Anti-patterns, by name

The handles a review cites; each one's rule is above. Hand-edited lockfile ·
`npm install` in CI · mixed package managers · `npm audit fix --force` ·
upgrade-everything-at-once PRs · undocumented overrides (no advisory ID, no
removal condition) · wildcard `*` constraints, which claim "any future
breaking change is fine" and never mean it.

## Verify version-sensitive flags before quoting them

Audit output shapes and CLI flags move across package-manager majors —
`--omit=dev` replaced `--production`, and override syntax differs by
composer/npm major. Read `npm -v` / `composer --version` first, then check
that version's docs (https://docs.npmjs.com, https://getcomposer.org/doc/)
rather than answering from memory.
