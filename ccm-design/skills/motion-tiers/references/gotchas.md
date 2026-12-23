# Motion tool-usage gotchas

Traps that break real builds — how to wield the tools, not what to design. Each is a
bug that costs uniqueness or accessibility, not a style rule.

## Gradient text on split letters → invisible

`background-clip: text` + `color: transparent` on a word whose letters are separate
child spans: the children inherit `transparent` but carry NO gradient of their own, so
they paint nothing — the word vanishes. Fix: keep the gradient word as ONE element
(still animatable as a single unit), or apply the gradient to each glyph span. Never
split a `bg-clip:text` word into transparent children.

## Sticky header / pinned scene → focused control hidden behind it

Anything the craft layer pins or sticks to a viewport edge — a shrinking sticky nav, a
pinned ScrollTrigger scene, a floating CTA bar, a cookie/consent sliver — sits on top of
the page while the user tabs THROUGH the page underneath. Tab to a control that scrolls
under the sticky element and the focused control is behind it: the focus ring is present
but unseeable. This is a real, common failure of WCAG 2.2 SC 2.4.11 Focus Not Obscured
(Minimum), Level AA, which requires that a focused component is not ENTIRELY hidden by
author-created content. Fixes, cheapest first:

- `scroll-padding-top` on the scroll container, matched to the sticky element's height, so
  programmatic focus scrolling never parks a control underneath it.
- Shrink or hide the sticky element while keyboard focus is inside the region it covers.
- On a pinned scene, ensure the pinned layer is not focusable-through: either move focus
  with the pin or make the covered region inert for the duration.

Test it by tabbing the whole page with the sticky element at every state it has, not by
looking at the design. Full-page verification stays `/ccm-design:audit`'s job; not creating the
obstruction is the motion decision's job.

## whileInView / scroll-reveal → hidden until observed

An element that starts at `opacity: 0` and only reveals via an IntersectionObserver
(`whileInView`, custom reveal hooks) stays invisible whenever the observer never fires:
no-JS, an SSG/prerender snapshot, print, a full-page screenshot, an in-view-on-load
race, or a crawler that does not scroll. Fix: guarantee a visible fallback — start from
`opacity: 1` and only hide when JS is confirmed (e.g. a `js-ready` class on `<html>`),
or pair `viewport={{ once: true, amount: 0.2 }}` with a safety timeout that clears the
hidden state. The content must be readable with the animation stripped out.

AOS (`aos`, `data-aos` attributes) ships this trap by default. In 2.3.4 — the `latest` tag,
published 2018, with `next` a 2018 beta (npm, checked 2026-10-06) — the stylesheet sets every
`[data-aos^=fade]` element to `opacity: 0` with no JS-ready gate, so the content stays hidden
whenever the script does not run; neither its CSS nor its JS reads `prefers-reduced-motion`, and
its `disable` option is evaluated once, at `init`. Prefer the fallback-safe reveal above. A
project keeping AOS adds both missing halves itself: an override that shows `[data-aos]` without
JS, and a reduced-motion path that follows the media query. Standing: recorded.

## Split-text headings → screen-reader letter soup

Splitting text into per-letter or per-word spans makes assistive tech announce it piece by
piece ("B u i l d"). The fix depends on what was split:

- **Plain text inside a heading (`h1`–`h6`)** — `aria-label` with the phrase on the heading
  and `aria-hidden="true"` on every split piece is valid. GSAP SplitText's default
  `aria: "auto"` does exactly this, on whatever element you split.
- **A plain `div` or `span`** — ARIA 1.2 says authors MUST NOT name the generic role, so
  `aria-label` there is invalid (and SplitText's default puts it there). Keep a visually
  hidden copy of the text beside the animated one and mark the animated element and all
  its pieces `aria-hidden="true"` (SplitText `aria: "hidden"`).
- **Nested links, `<em>`, `<strong>`** — any `aria-label` flattens them and the link
  becomes unreachable. Use the visually hidden copy here too, even inside a heading.
- With the copy approach inside a heading, split an INNER wrapper
  (`<h2><span class="sr-only">…</span><span aria-hidden="true">…split…</span></h2>`) —
  hiding the heading element itself removes it from the page outline.

Split with SplitText. `split-type`, the old non-GSAP option, last published in October
2023 (npm, checked 2026-09-26) — treat it as unmaintained. Standing: recorded.

## One writer per property

Two tiers — or two libraries — animating the same `transform` / `opacity` on one
element fight each frame and jank. Pick a single owner per property per element; if a
handoff is needed, have one release before the other takes over.

## Scroll-linked motion without a smooth-scroll contract

Mixing native scroll, a smooth-scroll library, and scroll-driven animation with no
single source of truth causes drift and jitter (the animation reads one scroll position,
the page uses another). Choose ONE contract: native scroll + CSS scroll-driven
animations, or one smooth-scroll lib feeding one animation engine — never both at once.

## SPA route change desyncs smooth scroll from native scroll

On a client-side navigation, a collapsing layout — most often a pinned ScrollTrigger's
pin-spacer disappearing when the old route unmounts — leaves the native scroll position
and the smooth-scroll library's internal position disagreeing (native at 320px, the lib
at 0). The next scroll jumps, or the new page lands mid-content. Fix: on every route
change, inside a `requestAnimationFrame` AFTER the new route has laid out, hard-reset
native scroll (`window.scrollTo(0, 0)`) AND force-resync the smooth-scroll instance
(`lenis.scrollTo(0, { immediate: true, force: true })`), THEN call
`ScrollTrigger.refresh()` so pins recompute against the new document height. Resetting
only one of the two positions is the trap — they must be reset together.
