---
name: verify-behavior
description: "Design regression tests, check test quality, diagnose flakes or assess surviving mutations with the project’s test runner."
---

Start from the externally visible failure. Pick the lowest layer that exercises the relevant
boundary. Prove that an ordinary failing case trips the new assertion, then check the fix with the
same input and a neighboring case. Verify selection counts and skipped tests. Preserve evidence of
any pre-existing failures.

For a flake, inspect shared state, clocks, random seeds and resource isolation. When the project
allows direct execution use
`bash "$S/scripts/flake-hunt.sh" --cmd '<trusted local test command>' --runs 5`. Add a supported
`--shuffle` flag for order dependence. Compare repeated fixed-order failures with shuffled failures.
Report the run count and failing seeds.

For mutation review, inspect the project's existing mutation setup before using
`bash "$S/scripts/mutation-lens.sh" --base <ref>` in isolation. Distinguish surviving changes in
meaningful behavior from equivalent mutations. Do not rewrite expected values, weaken assertions or
add skips just to get green.
