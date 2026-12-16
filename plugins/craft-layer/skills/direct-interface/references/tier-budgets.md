## A tier is named for the job, not the package that currently does it

Name a tier by its job, never by its current package: when a package is superseded, a
library name is a fact you re-verify and re-date, but a library name that IS the taxonomy
slot invalidates the vocabulary every other file speaks.

The durable axis is what a tier is FOR — declarative UI state, imperative timeline, real
3D, raster frame sequence, authored vector data. Those five hold whatever ships next. So
the row reads `capability (occupant)`: the capability picks the tier, the occupant is the
current best answer inside it and is subject to the `Last verified` date above. Tiers 4
and 5 were already written this way, which is what made the inconsistency visible.

Replacing an occupant is a normal re-verification. Adding or removing a TIER is a change
to the decision itself and needs the argument that a sixth job exists.

## Reading the budget

- **Bundle-KB** is the gate for tier CHOICE: if the surface cannot afford the tier's KB
  on its target network, the reduced-bundle column IS the shipping default and the tier
  is a progressive upgrade — this is the rule for tiers 3 and 4 always.
- **Runtime cost** is the gate for tier CORRECTNESS: staying on the compositor (tiers
  1, 2, 4) or on-demand + disposed on the GPU (tier 3) is what keeps the tier within
  frame budget. The owning skills hold the how.
- **Both fallback columns are mandatory** — a surface that fills only one has not met
  the tier contract. reduced-motion is an accessibility requirement; reduced-bundle is a
  performance requirement. They are different axes and neither substitutes for the other.

## The cumulative budget (combined motion JS)

Per-tier KB is necessary but not sufficient — real surfaces combine tiers AND the sibling
engines (scroll-orchestration's Lenis + ScrollTrigger, physics-motion,
webgl-effects). Budget the COMBINED initial motion JS, not each piece alone:

- **Baseline** for a motion-rich page: Lenis + ScrollTrigger + ONE tier. That is the
  affordable default.
- **Every additional EAGER engine** — a second tier, physics (matter.js),
  WebGL (three) — must justify its weight or **lazy-load off the
  critical path** (on viewport / interaction, as tier 3 always does).
- If the hero does not need an engine, do not ship it eagerly for a below-the-fold
  surface — split it out and load on approach.
- No fixed ceiling: measure the combined initial motion JS per build against the target
  network. The rule is "one heavy engine eager, the rest lazy" — not a magic number.

## Not a tier

GSAP is deliberately absent: it is a powerful alternative for complex imperative
timelines and ScrollTrigger scenes, but it lives as an option inside
`motion-best-practices`, not as one of these craft decision tiers. Do not add a row
for it.

**Licensing note (it changed).** GSAP is now free for commercial and non-commercial use,
including the plugins that were formerly paid — SplitText, MorphSVG, and the rest of the
old Club GreenSock set — under a licence effective 2025-04-30. Two consequences: do not
plan around a paid tier or avoid SplitText on cost grounds (`kinetic-typography` may
assume it), and note the one carve-out — the licence excludes using GSAP to build a
no-code visual animation tool competing with its owner's. Re-check the current licence
text before relying on this; it is a snapshot.
