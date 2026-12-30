## `prefers-reduced-motion` is a hard rule, not a nice-to-have

Vestibular disorders make large or unexpected motion physically harmful, so every animation
ships with a reduced-motion path — this is an accessibility requirement, not polish. "Reduce"
means removing movement (translation, scale, parallax, spin, autoplay), not necessarily all
feedback: an opacity crossfade is usually a safe substitute for a slide or zoom.

```css
@media (prefers-reduced-motion: reduce) {
  *, *::before, *::after {
    animation-duration: 0.01ms !important; animation-iteration-count: 1 !important;
    transition-duration: 0.01ms !important; scroll-behavior: auto !important;
  }
}
```

The global kill-switch above is the minimum baseline; per-component crossfade fallbacks are
better. In JS the preference is a **subscription, not a one-time read** — a bare `.matches`
check on mount answers only for the instant it ran, so a visitor who turns the setting on
mid-session keeps every animation until reload, which is exactly when they wanted it to stop.
Hold the query and `mq.addEventListener("change", …)`, tearing motion down when it flips to
`reduce`. CSS re-evaluates itself; only the JS path needs this, and so only it gets it wrong.

## CSS transitions and entry/exit effects

Use transitions for two-state changes and `@keyframes` for multi-step sequences. To animate
an element entering from `display: none` (dialogs, popovers, toasts), pair `@starting-style`
with `transition-behavior: allow-discrete` — Baseline since late 2024 and safe as progressive
enhancement: unsupported browsers just show the element instantly.

```css
dialog[open] {
  opacity: 1;
  transition: opacity 200ms ease-out, display 200ms allow-discrete, overlay 200ms allow-discrete;
  @starting-style { opacity: 0; }
}
```

Reduced-motion fallback: entry/exit effects collapse to instant appearance or a short fade —
never a slide or scale — under the media query above.

## Scroll-driven animations (CSS, no JS)

`animation-timeline: scroll()` / `view()` replaces JS scroll listeners for progress bars,
reveal-on-scroll, and parallax. Support (mid-2026): Chrome/Edge 115+, Safari 26+; Firefox
stable still gates it behind a flag — treat it as a progressive enhancement wrapped in
`@supports (animation-timeline: view())`, with the element resting in its final state otherwise.

Reduced-motion fallback: scroll-linked movement and parallax are among the strongest vestibular
triggers. Under `prefers-reduced-motion: reduce`, set `animation: none` and show content in its
final state; keep at most an opacity-only reveal.

## View Transitions API

Same-document (`document.startViewTransition(cb)`) is Baseline: Chrome 111+, Safari 18+,
Firefox 144+ (Level 1 only — no transition types yet, which some framework wrappers need).
Cross-document, opt in on both pages with `@view-transition { navigation: auto; }` — Chrome
126+ and Safari 18.2+, not yet Firefox. Always feature-detect and fall back to an instant
DOM update or plain navigation; the transition is decoration, never a dependency.

Reduced-motion fallback:

```css
@media (prefers-reduced-motion: reduce) {
  ::view-transition-group(*), ::view-transition-old(*), ::view-transition-new(*) { animation: none !important; }
}
```

## Choosing a library

Use what the project already ships for the job it does. Adding a library is the user's pick: ask with
2–4 options, each with what it gains and its KB, the one below that fits marked (Recommended) with
why. No answer: leave that motion out and list the question.

- CSS first: transitions, `@keyframes`, and scroll-driven animations cover most UI motion with zero JS.
- Motion — declarative React/Vue component animation: gestures, layout and exit transitions.
- GSAP — complex imperative timelines, ScrollTrigger scenes, SplitText typography.
- anime.js — lightweight dependency-free imperative tweens/timelines, vanilla-first codebases.
- Three.js — WebGL/3D scenes, not DOM animation.
- One writer per property per element: never point two libraries at the same `transform`.

## Common mistakes

- Shipping any motion with no `prefers-reduced-motion` path — an accessibility
  failure, not a style choice.
- Animating layout properties (`width`, `top`, `margin`) instead of `transform`.
- Permanent `will-change` on many elements "for performance".
- Infinite or autoplaying decorative loops with no pause affordance — anything that moves on its own
  for more than 5 s owes a visible pause control to every user, not only a reduced-motion gate
  (SC 2.2.2, stated once in `a11y-audit`). Standing: recorded.
- JS scroll listeners restyling per scroll event where `animation-timeline` or an
  `IntersectionObserver` toggle would do.
- Importing `framer-motion` in new code instead of `motion` / `motion/react`; calling
  anime.js v4 with v3's `anime({ targets })` style or `easing:` param.
- Treating View Transitions as required — no feature detection, broken without
  `startViewTransition`.
- Reading a CSS time token in JS as milliseconds: production minifiers rewrite `600ms` to `.6s`, so
  `parseFloat(getPropertyValue("--d"))` runs a 0.6 ms animation in the build and 600 ms in dev. Check
  the unit: `v.endsWith("ms") ? n : n * 1000`.
- Assuming GSAP plugins still need a Club licence — they have been free since 3.13.
