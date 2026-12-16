---
name: inspect-stack
description: "Inventory project runtimes, packages, lockfile drift and dependency license signals, or recommend plugins based on concrete stack evidence."
---

Run `bash "$S/scripts/scan.sh" .` in the relevant package root. Reconcile with workspace manifests,
runtime pins, CI images and the lockfile selected by the project's package manager. The default
scan skips runtime launches. Check for shims first. Use `CC_SCAN_RUNTIMES=1` only when launching
the local runtimes is appropriate. Avoid starting containers or installing anything for inventory.
Report a lockfile version as resolved. Verify installed packages and running versions separately.
Inspect unsupported ecosystems manually. An empty inventory or zero exit is inconclusive.

For a dependency review, explain why each package is present and how it reaches production. Verify
uncertain release and support facts from maintainers. For a known distribution model use
`bash "$S/scripts/licence-scan.sh" --distribution <mode>` with internal, saas, distributed-binary,
oss-permissive or oss-copyleft. Treat the result as triage. Missing metadata needs review.

For recommendations, match observed usage to the current catalog. Examples include Laravel plus
Inertia, React Native with Expo, or MariaDB migrations. Explain what each plugin adds and which
installed capability already covers it. Keep discovery separate from installation or upgrades.
