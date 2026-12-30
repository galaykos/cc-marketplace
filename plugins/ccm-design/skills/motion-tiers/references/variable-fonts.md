# Variable fonts — setup, axis animation, payload caveats

> **Last verified: 2026-07-25** — the Fontsource packaging model and the axis/CSS
> property mapping. No typeface is named here by design; the family is derived,
> not looked up (`../../creative-direction/references/type-strategy.md`).

> Verify axis names and ranges against the specific family (Fontsource / the
> foundry's spec) before quoting a literal — `wght` range, whether `wdth` /
> `opsz` / `slnt` exist, and any custom axes differ per family.

Read on demand from `kinetic-typography.md`. This is the how-to for
animating font axes; WHEN to animate type at all is that file's decision.

## Ship one variable file

- Install `@fontsource-variable/<family>` and import the stylesheet that
  carries the axes you animate: `import '@fontsource-variable/<family>'` is the
  `wght` axis only, a per-axis file (`/opsz.css`, `/wdth.css`) exists where the
  package ships one, and `/full.css` carries every axis. An axis the imported
  file lacks does not move, with no error.
  Prefer the smallest that covers the spec: shipping every axis a variable font offers when the spec
  needs one is the commonest variable-font overspend. One file carries the whole
  continuous range — you never ship `-Regular` + `-Bold` + `-Black` separately.
- **Which family is not this file's call.** The typeface SPEC is derived by
  `../../creative-direction/references/type-strategy.md`; naming one here would
  be a catalog, and the obvious candidates are on the anti-corpus list precisely
  because docs like this one kept using them as the example.
- Declare the family once; set a default axis state on the base selector so the
  static render (and no-JS) is already correct:
  `font-family:'<Family> Variable'; font-variation-settings:"wght" 400;`.
- The registered axes have CSS properties: `font-weight` (`wght`), `font-stretch`
  (`wdth`), `font-style: oblique <angle>` (`slnt`), `font-optical-sizing` (`opsz`).
  Custom axes (`GRAD`, foundry axes) need `font-variation-settings`.

## Animate axes, not weight swaps

- `font-variation-settings` takes a whole declaration string, so it
  interpolates only when both ends list the same axes, and one axis cannot move alone. Drive each axis through a REGISTERED custom
  property and animate the number:

      @property --wght { syntax:'<number>'; inherits:false; initial-value:400 }
      @property --wdth { syntax:'<number>'; inherits:false; initial-value:100 }
      .kt { font-variation-settings:"wght" var(--wght), "wdth" var(--wdth); }

  Now `--wght` / `--wdth` tween smoothly via CSS transition, CSS scroll-driven
  animation, or a JS engine writing the custom property.
- Scroll-linked: `.kt { animation: thicken linear both; animation-timeline:
  scroll(); }` with `@keyframes thicken { to { --wght:800 } }`, or a GSAP
  ScrollTrigger `scrub` tween on `--wght` (ScrollTrigger detail lives in
  `ccm-design:motion-best-practices`'s `references/gsap.md`).
- Hover / focus: `.kt:hover, .kt:focus-visible { --wght:700; --wdth:90 }` with a
  `transition:--wght .25s, --wdth .25s`. Keep it short and to one or two axes.
- Cost: an axis change reflows the glyph outline (layout + paint), unlike
  `transform` / `opacity`. Restrict axis animation to the ONE focal element and
  a short duration; do not axis-animate paragraphs or lists.

## reduced-motion

- Under `@media (prefers-reduced-motion: reduce)` set the axis to its final
  static value and drop the `animation` / `transition`:
  `.kt { --wght:800; animation:none; transition:none; }`.
- Guard JS axis tweens (scroll scrub, hover interpolation) behind
  `matchMedia("(prefers-reduced-motion: reduce)")` before they start.

## Payload + flash caveats

- A variable file is larger than a single static weight. Preload it
  (`<link rel="preload" as="font" type="font/woff2" crossorigin>`) and self-host
  via Fontsource so it is not a third-party round-trip.
- Flash of wrong weight: with `font-display:swap` the fallback renders first,
  then the variable font swaps in and the weight jumps. Tune the fallback metrics
  (`size-adjust`, `ascent-override`) or accept a brief `optional` block; either
  way the SWAP, not just the timing, is what shifts axis state — verify the
  focal headline does not lurch weight on load.
- Subset to the glyphs and axes actually used; an unsubsetted multi-axis file can
  be hundreds of KB and undoes the one-file win.
