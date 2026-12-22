## Decide: does the motion need real physics?

Answer before adding anything; take the first that fits:

1. A spring or ease conveys it — a button settle, a drawer, a hover lift → **not
   physics.** Use Framer/anime (motion-best-practices); a physics engine is overkill.
2. Objects must **collide, stack, or fall under gravity** (a pile that settles, tossed
   cards that bump) → a **matter.js world.**
3. **Drag with real inertia + constraints** (throw-and-settle, a pinboard) → matter.js
   with a mouse constraint.
4. Reduced-motion, low-power, or a data/content surface → **static layout, no
   simulation** (the fallback below).

Physics costs a stepped simulation on the main thread every frame; spend it only where the
weight, collision, or inertia is the point.

## Driving DOM vs canvas

- **DOM**: read each body's `position`/`angle` in the loop and write `transform:
  translate()/rotate()` to the matching element — transform/opacity only, ONE writer per
  element (gotchas: never let physics and another tween fight the same transform).
- **Canvas**: render bodies to a `<canvas>` for many bodies (cheaper than many DOM nodes).
  Choose by body count — dozens of DOM elements is fine; hundreds want canvas.
- Sync once per frame from the ONE loop; never write element transforms from a separate
  observer or event. Recompute static walls on resize so bounds track the viewport.

## Accessibility

- A draggable/throwable object is a pointer affordance — any content or action it gates
  must also be reachable by keyboard and in the static fallback. Never make physics the
  only path to information.
- Every drag needs a single-pointer, non-dragging route to the same outcome — a
  click/tap control, not just a tab stop (SC 2.5.7; `ui-ux:a11y-audit` owns it).
- Respect focus and do not trap it inside a physics canvas.

## Perf budget

- One world, one step loop, body sleeping on, a body-count ceiling (≈tens for DOM,
  more for canvas), static bounds. Lazy-init; dispose the world on unmount.
- Transform/opacity only when driving DOM; one writer per property (gotchas).
- Do not run physics off-screen — pause the runner when the surface leaves the viewport.

## Anti-patterns

- **Physics for a spring** — a whole engine for a settle a spring does; wasteful and heavier.
- **Two writers on one transform** — matter.js and a tween both writing an element's
  transform; they fight each frame (gotchas).
- **Uncapped bodies** — an unbounded body count or no sleeping; the step cost balloons.
- **No reduced-motion gate** — a simulation loop with no `prefers-reduced-motion` branch
  and no static settled layout.
- **Drag-only affordance** — content reachable only by throwing/dragging, with no keyboard
  route or static fallback.
- **Off-screen simulation** — stepping a world for a surface that is not visible.
