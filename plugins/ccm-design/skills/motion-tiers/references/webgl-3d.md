# Tier 3 — 3D / WebGL: lazy-load and static-fallback rules

Tier 3 (Three.js / R3F) is budget-gated because it is the only tier whose bundle-KB is
measured in hundreds, not tens. These rules govern WHEN it is allowed to load and WHAT
renders in its place. They do NOT teach R3F — renderer choice, disposal, the render
loop, and R3F correctness live in
`../../threejs-best-practices/SKILL.md`. Read it before writing any
scene; this file only sets the loading and fallback contract on top of it.

## The two-render contract

Every tier-3 surface ships two renders:

1. **The static fallback** — a poster image, `<video poster>`, or a flat SVG that
   captures the hero frame. This is what the initial HTML contains and what a crawler,
   a slow connection, and a reduced-motion user see.
2. **The 3D upgrade** — the WebGL scene, loaded only after the fallback is on screen and
   the load is affordable. The upgrade replaces the fallback in place; a failed or
   deferred load must **leave the fallback showing — which only happens behind an error
   boundary.** A lazy `import()` that rejects, or a WebGL context that cannot be created, throws
   *during render*; without a boundary that throw unmounts the React tree (a blank page).
   A `Suspense` / loading fallback does NOT catch it — a loading fallback is not a failure
   fallback. Wrap the scene in an error boundary whose fallback is the same static poster.
   A context lost later throws nothing: the canvas goes blank and fires `webglcontextlost`, so keep
   the poster painted under the canvas (`../../threejs-best-practices/references/webgl-first-site.md` § 6).

If you cannot produce the static fallback, you are not ready to ship the 3D — the
fallback is the source of truth for the surface, the scene is the enhancement.

## Lazy-load rules

- **Never in the initial bundle.** Code-split the `three` + R3F chunk behind a dynamic
  import; the entry bundle must not carry WebGL. (SSR frameworks additionally keep it
  off the server render — Next `dynamic(..., { ssr: false })`, Nuxt `.client` /
  `<ClientOnly>`; see `framework-bindings.md`.)
- **Load on intent, not on mount.** Trigger the import from an `IntersectionObserver`
  when the surface nears the viewport, or from a user interaction (a "view in 3D"
  button) — not eagerly at page load where it competes with LCP.
- **Gate on capability and preference.** Skip the upgrade entirely when
  `prefers-reduced-motion: reduce` matches, when the Save-Data header / low-end signals
  are present, or when WebGL is unavailable — the fallback already covers all three.
- **One renderer, reused.** Do not create a renderer per route or per view; browsers cap
  GPU contexts. Dispose the scene and the renderer on unmount. The how-to for renderer
  choice, `setAnimationLoop`, DPR capping, and disposal is in `threejs-best-practices`.
- **Pause the loop off-screen.** An animated surface (time- or scroll-driven) must STOP
  rendering when it leaves the viewport — not merely dispose on unmount. A hero left
  running a bloom/particle loop at full DPR after it scrolls away burns GPU on pixels no
  one sees. Toggle the loop off with the SAME viewport observer that gated the load (R3F:
  `frameloop="never"`; imperative: stop `setAnimationLoop` / gate `invalidate`), or
  unmount the canvas; resume when it returns. "Render-on-demand" covers a *static* scene —
  an *animated* one needs this explicit off-screen gate.

## Static fallback rules

- The fallback is a real asset in the initial render, not a spinner and not a blank
  canvas — a spinner that never resolves on a WebGL-less device is a broken surface.
- Match the fallback's dimensions and aspect ratio to the canvas so the 3D upgrade
  swaps in without layout shift (reserve the box; no CLS).
- Budget the fallback like any hero image (compressed WebP/AVIF) — it ships to everyone,
  so it must itself be cheap; it is also the reduced-bundle path for this tier.

## Arrival contract — poster-first, scene-first only as a recorded exception

Poster-first (the two-render contract above) is the default arrival for every tier-3
surface. A **scene-first** arrival — the page waits behind a loader until the scene is
ready — is an exception, allowed only when the user picked it over poster-first (stronger entrance;
visitors wait before they can act) and every rule below holds:

- **Recorded.** On a craft build it is written on the build task's `Motion:` line as
  `<surface>: tier 3 scene-first (escalated ← <reason>)`, the mark defined in
  `../../creative-direction/references/ambition-tiers.md`. Unrecorded
  scene-first is a finding.
- **Real progress.** The loader reads actual loading — `THREE.LoadingManager`'s
  `onProgress`, or drei's `useProgress` — never a timer counting to 100.
- **A time cap with a fallback.** After a hard cap the content shows whatever has
  loaded, and the scene attaches when ready; a failed load lands on the poster behind the
  error boundary above.
- **Text in the served HTML.** Headline, nav and copy are in the server response under
  the loader, so the LCP element is text and a crawler, a no-JS reader and a screen
  reader get the page. A loader over an empty document fails.
- **The loader honours reduced motion.** Under `prefers-reduced-motion: reduce` (and
  `Save-Data`) there is no animated loader or scene-first wait — go straight to the
  poster. Skip the loader on a repeat visit in the same session.

Standing: the served-HTML rule is checked by `/ccm-design:craft-audit`'s served-HTML step,
agent-run; a hero canvas or scene with no `<img>`/`<picture>`/poster in the same hero fails
`divergence.mjs`'s `poster-first` (gate where run, source only: it cannot tell a real frame from
a placeholder still; a decorative overlay canvas in a hero with no still fails too, so ask the user to
waive that one by its `<file>:<line>`, as
`../../creative-direction/references/register-corpus.md` § Waivers says); the rest is recorded. A page whose canvas IS the page — persistent across
routes, DOM synced to GL — follows
`../../threejs-best-practices/references/webgl-first-site.md`.

## prefers-reduced-motion within the scene

If a reduced-motion user does opt into the 3D (explicit interaction), the scene must not
auto-move: freeze the animation loop and render a single static frame — no auto-rotation,
no drifting camera, no parallax. Frame-rate-independent stepping and render-on-demand
from `threejs-best-practices` make the frozen frame cheap. The safe default remains the
static fallback; the frozen scene is only for an explicit opt-in.

## Review checklist (delegates to threejs-best-practices for the how)

- [ ] `three`/R3F chunk is dynamically imported, absent from the entry bundle.
- [ ] A static poster / `<video poster>` fallback renders first, sized to avoid CLS.
- [ ] Upgrade triggers on viewport / interaction, gated by reduced-motion + Save-Data.
- [ ] Scene freezes to one static frame under `prefers-reduced-motion: reduce`.
- [ ] An animated surface pauses its render loop off-screen (`frameloop→never` / unmount),
      not just disposed on unmount.
- [ ] The scene sits behind an error boundary so a rejected chunk import or a failed WebGL
      context falls back to the poster, not a blank/unmounted tree (a `Suspense` fallback does
      not catch a render-time throw); the poster stays under the canvas for a context lost later.
- [ ] Renderer reused and disposed on unmount (per `threejs-best-practices`).
- [ ] Scene-first arrival, if any, is recorded and meets the arrival contract; a loop
      running past five seconds has a visible pause control (`../SKILL.md`).
