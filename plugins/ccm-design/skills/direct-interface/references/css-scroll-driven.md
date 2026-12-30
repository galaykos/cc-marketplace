## Two timeline sources

- `animation-timeline: scroll(<scroller> <axis>)` — progress = how far a scroll
  container has scrolled. Use for progress bars, a sticky header shrink, a page-wide
  parallax layer.
- `animation-timeline: view()` — progress = an element's travel through the viewport.
  Use for reveal-on-enter and per-element scrub. Pair with `animation-range`
  (e.g. `entry 0% cover 40%`) to bound when it plays.

Example — a per-element reveal, no JS:

    @keyframes reveal { from { opacity: 0; translate: 0 2rem } to { opacity: 1; translate: 0 } }
    .card {
      animation: reveal linear both;
      animation-timeline: view();
      animation-range: entry 0% cover 30%;
    }

**Order trap:** `animation-timeline` is a reset-only part of the `animation` shorthand.
Any `animation` declaration resets a timeline declared before it to `auto`, and the
reveal silently becomes a time-based animation — it snaps to its end state (no duration)
or plays once on load, never on scroll. Declare
`animation-timeline` AFTER the shorthand (MDN), and keep `animation-range` after it too,
as every example here does. Standing: recorded.

## Reduced-motion gating (mandatory)

Wrap the motion in a no-preference query so reduced-motion users get the static
layout:

    @media (prefers-reduced-motion: no-preference) {
      @supports (animation-timeline: scroll()) {
        .card { animation: reveal linear both; animation-timeline: view(); }
      }
    }

- Never put the reveal in the base rule and try to cancel it under
  `reduce` — start static, add motion only when both no-preference AND supported.
