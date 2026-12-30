## What this decides

This reference decides WHETHER a route or page change earns a transition and HOW to
choreograph it across the frameworks this plugin targets. It does not re-teach the View
Transitions API — `document.startViewTransition`, the `@view-transition { navigation }`
at-rule, feature-detection, and Motion's `animateView` already live in
the motion-best-practices guide of `audit-interface`.

**Reconciliation:** audit-interface owns the *API* (how to call the browser's
view-transition primitives and the reduced-motion snippet). This reference owns the
*page-level decision + choreography*: when a navigation deserves a transition, which
element persists across it, and how each router commits the DOM so the snapshot is
correct. Different jobs — pick the API there, pick the transition here.

**Arrival is not a transition:** first-load arrival choreography — how the first screen
assembles on load — is its own art-direction decision; this reference owns motion BETWEEN
documents and routes, and state changes within one.

## Decide: does a page transition earn its cost?

Answer before adding anything; the first that fits the navigation is the one to recommend, and the user
picks:

1. The two views share no spatial relationship (unrelated pages) → **no transition.** A
   native, instant navigation reads as faster. Do not crossfade for polish.
2. An element persists across the nav — a thumbnail that becomes the hero, a list row
   that opens into a detail — → a **shared-element transition** on that one element.
3. The whole page changes mood (marketing → app, section → section) → a **full-page
   crossfade or clip**, no shared element.
4. Reduced-bundle target, or a browser without the API → **instant navigation**, no
   transition. The fallback below is mandatory, not optional.

A page transition costs a snapshot of both states and a blocked paint during the swap;
spend it only where it carries continuity the eye would otherwise lose.

## Shared-element choreography

The whole trick is one persistent name, assigned for the duration of the nav only:

- Give the element the SAME `view-transition-name` in the outgoing and incoming views
  (e.g. `view-transition-name: card-42`). The browser matches the two snapshots by name
  and tweens position/size between them.
- The name must be **unique while live** — two elements sharing a name at snapshot time
  breaks the capture. Derive it from a stable id (`card-${id}`), not a constant; for
  same-document lists `view-transition-name: match-element` names by element identity.
- Assign it late and clear it after: set the name just before navigating, remove it once
  the transition settles, so an off-screen list of 50 cards never holds 50 live names.
- Only the ONE continuous element gets a name; everything else rides the default
  root crossfade. Naming many elements fights itself and janks.

## In-page state transitions

The same API animates a state change inside one route — a list re-sort, a filter, a tab
swap, a drag-reorder. Same reduced-motion and fallback rules; a reorder is the one place
many names are right — each moved item via `match-element`, on a short visible list,
since snapshot cost scales with named elements. One trap routes do not have:
**frequency**. Starting a view transition while one runs
SKIPS the running one with an `AbortError`, and the spec warns the two update callbacks
may then run out of sequence. A live list re-sorting several times a second never
finishes a transition and can commit out of order. Coalesce updates to at most one
transition per duration, or animate the list with Motion `layout` or AutoAnimate instead. Standing: recorded.

## Unsupported browsers — feature-detect and fall through

- Feature-detect (`if (!document.startViewTransition) { navigate(); return }`) and let
  the navigation happen instantly. Detection detail is in audit-interface — apply
  it; never block or delay a navigation waiting on a capability the browser lacks.
- Cross-document (`@view-transition { navigation: auto }`) already degrades to a normal
  page load where unsupported; do not polyfill it.

## Anti-patterns

- **Transition on every nav** — crossfading unrelated pages; it taxes each navigation
  and reads as slower, not more premium.
- **Name collision** — two live elements sharing one `view-transition-name` at snapshot
  time; the capture breaks and the transition no-ops or flickers.
- **Blocking the nav** — awaiting the API on a browser that lacks it, or wrapping an
  async commit that has not landed, so navigation stalls.
- **Naming everything** — a `view-transition-name` on every card of a route transition;
  the transitions fight and jank. One continuous element only (an in-page reorder is the
  exception above).
- **No reduced-motion / no fallback** — a transition with no `prefers-reduced-motion`
  branch or no instant-navigation path for unsupported browsers.
- **Re-teaching the API** — restating `startViewTransition` / `@view-transition` here
  instead of referencing audit-interface.
- **A transition per tick** — wrapping a high-frequency live update in a view transition;
  each start skips the last, so nothing ever animates.
