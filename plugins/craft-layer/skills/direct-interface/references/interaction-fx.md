## Accessibility (non-negotiable)

- **Never hide the real cursor** (`cursor: none`) unless a keyboard-navigable equivalent
  exists AND the custom cursor conveys no information the pointer did not. When in doubt,
  keep the system cursor visible under the custom one.
- **`pointer: coarse`** (touch) disables custom-cursor, magnetic, and tilt — they need a
  hover pointer. Gate with `@media (hover: hover) and (pointer: fine)` / a matchMedia
  check.
- **`:focus-visible` parity** — any state a mouse hover reveals (a CTA's magnetic emphasis,
  a card's lift) must also appear on keyboard focus, so keyboard users are not stranded.

## Perf budget

- Exactly **one** rAF pointer loop for the whole page — read the shared pointer position,
  write each active effect from it. A per-element rAF loop is a budget and a jank bug.
- Transform / opacity only (compositor); never animate `top`/`left`/`width` from the
  pointer. One writer per property per element (gotchas) — Framer OR a manual write,
  never both on the same transform.
- Throttle writes to frame cadence; passive `pointermove` listeners.

## Anti-patterns

- **Hidden real cursor** — `cursor: none` with no keyboard equivalent; keyboard and
  fallback users lose the pointer entirely.
- **Cursor FX on touch** — magnetic/tilt/custom-cursor left on under `pointer: coarse`,
  where there is no hover pointer to drive them.
- **Two writers on one transform** — Framer and a manual rAF both writing the same
  element's transform; they fight each frame (gotchas).
- **Per-element rAF loops** — a loop per magnetic button instead of one shared pointer
  loop; needless main-thread cost.
- **No focus parity** — hover-only emphasis with no `:focus-visible` equivalent.
- **No reduced-motion gate** — a pointer loop with no `prefers-reduced-motion` branch.
- **Re-teaching Framer** here instead of referencing motion-best-practices.
