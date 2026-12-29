# SVG / vector + 3D-model sourcing

SOURCING decisions only — where a vector or model comes from, its format, and its licence. The
bundle budget lives in `../../motion-tiers/references/tier-budgets.md`, the loading contract in
`../../motion-tiers/references/webgl-3d.md`, draw calls and disposal in
`../../threejs-best-practices/SKILL.md`. **No perf recipes here** — cite those.

## SVG / vector

- **Recommend build-in-code first** — a shape, an icon, a simple illustration is often cheaper
  hand-authored as inline SVG (themeable, zero request) than sourced. Offer a sourced one when the
  fidelity is beyond hand-authoring.
- **Optimise** — run vector output through an optimiser (e.g. SVGO) to strip editor cruft; inline
  small/critical vectors, file-reference large or repeated ones.
- **Licence** — a sourced vector or illustration is under the licence gate (`licence-discipline.md`);
  record class + source.

## 3D models

- **Format** — glTF / GLB is the delivery standard; compress geometry (Draco / meshopt) and
  textures; ship USDZ alongside for iOS AR quick-look when AR is in scope. These are open FORMATS,
  not vendors.
- **Where from (categorical)** — build-in-code (procedural / parametric), an open-source-lib model,
  an asset-marketplace model, or a commission — ask the user, with the six-axis framework in
  `sourcing-decision.md` behind the options; licence and fidelity usually separate them.
- **Budget + correctness** — the bundle budget, draw calls and disposal are **owned by Tier 3 /
  threejs**: cite them, never restate a number here. No polygon or texture cap is written
  anywhere: measure and record.
- **Licence** — a sourced model is under the licence gate; a marketplace model usually carries a
  specific commercial / attribution licence — record it.
