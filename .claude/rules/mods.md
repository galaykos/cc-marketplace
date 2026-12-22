---
paths:
  - "plugins/*/hooks/*.{ts,tsx,mts,cts,js,mjs}"
  - "plugins/*/types/**"
  - "plugins/*/tests/**"
  - "templates/mods/**"
---

# Mod plugins

A mod ships the file its `hooks.json` `modules` entry names, the `hooks/` files that imports, its
`types/index.d.ts` contract and its `tests/*.test.ts`. One entry per plugin; `.ts` `.tsx` `.mts` `.cts`
`.js` `.mjs`; nested allowed.

**Standing: gate.** `pc_mod_modules` checks that the entry exists, has an allowed extension and exports
`register`. `pc_mod_kit` checks that every `cc-kit.ts` copy is byte-identical. `scripts/mod-tests.sh` runs
`claude plugin test` on every mod; a red test, a missing test file or modules turned off fails. The host
validator fails a `$.state` key the `types` contract does not declare.

The CLI generates `.claude-plugin/types/` and the root `tsconfig.json`. Both are gitignored and never
shipped.
