## Renderer choice (2026 floor)

- **WebGPURenderer is the default for new plain-three work** —
  `import { WebGPURenderer } from 'three/webgpu'`, with a WebGL 2 backend it falls back
  to automatically. WebGPU itself is **not Baseline**: MDN lists it as limited
  availability, secure contexts only — a dev server on `http://<LAN-IP>` silently gets
  the WebGL 2 backend. Test both (`forceWebGL: true`).
- `await renderer.init()` before a direct `render()` — earlier it throws `.render() called
  before the backend is initialized`; `setAnimationLoop` awaits it, so render-on-demand breaks.
- WebGPURenderer does not run `ShaderMaterial`, `RawShaderMaterial`, `onBeforeCompile`
  or `EffectComposer`, on either backend. Write shaders in **TSL** (`three/tsl`, compiles
  to WGSL or GLSL) and post in the TSL pipeline; port a raw GLSL
  material to TSL rather than pinning the renderer to WebGL for one material.
- Keep `WebGLRenderer` for legacy code pinned below the WebGPU line, and for the R3F
  stacks named in the next section.
- One renderer, one canvas, reused — creating renderers per view or per
  route change leaks GPU contexts (browsers cap them).

## R3F on WebGPU

R3F's `<Canvas>` creates a `WebGLRenderer` by default. WebGPU needs the `gl` prop to return a
promise (`new WebGPURenderer(props)`, then `await renderer.init()`), and R3F's docs call
that renderer "still a work in progress". R3F 10, the WebGPU-first line, is in beta (December 2026).

- drei materials built on `ShaderMaterial` (`MeshTransmissionMaterial`, the
  `shaderMaterial` helper) and `@react-three/postprocessing` (on pmndrs `postprocessing`,
  WebGLRenderer only) do NOT run on WebGPU. A stack using any of them stays on R3F's
  default WebGL renderer — the correct choice, not legacy.
- Want WebGPU in R3F → TSL node materials and `RenderPipeline` for post; check every drei
  import against its docs first. One choice per canvas: when the project's own stack leaves it open,
  ask (WebGPU: newer effects, work in progress in R3F; WebGL: every drei effect runs) and record the
  answer. Standing: recorded.

## Scene and render-loop discipline

- Render on demand when nothing animates: drive frames from interaction/
  controls `change` events instead of an unconditional `requestAnimationFrame`
  loop — an idle spinning loop burns battery for a static scene.
- Use `renderer.setAnimationLoop(fn)` (required for WebXR, correct everywhere)
  instead of hand-rolled rAF recursion.
- Time-step animation with the loop's delta, never per-frame constants —
  frame-rate-independent motion is the difference between 60 and 120 Hz
  displays behaving the same.
- Take that delta from `THREE.Timer`, not `THREE.Clock` (deprecated since r183; it warns
  when constructed): `timer.update()` once per frame, then `getDelta()`, and
  `timer.connect(document)` so a tab coming back from hidden does not return one huge
  delta. R3F 9.8.1 still builds a Clock itself — that warning in an R3F app is the
  library's, not yours to fix.
- Cap `renderer.setPixelRatio(Math.min(devicePixelRatio, 2))` — full 3x DPR
  more than doubles the fragment work of 2x for imperceptible gain.

## Disposal — the leak discipline

Three.js does NOT garbage-collect GPU resources. Removing a mesh from the
scene keeps its geometry, material, and textures alive on the GPU:

- Every `Geometry`, `Material`, `Texture`, and render target you stop using
  gets `.dispose()`; traverse the removed subtree and dispose per node, plus a `SkinnedMesh`'s
  `skeleton.dispose()` (bone texture) and, from r186, `node.dispose()` on any `Object3D`
  (below r186 only lights, `InstancedMesh`, `BatchedMesh`: use `node.dispose?.()`).
- Share geometries/materials across meshes deliberately; dispose only when
  the LAST user goes away — an ownership question, decide it explicitly.
- On SPA route unmount: dispose the whole scene graph AND
  `renderer.dispose()`; in R3F this is handled for tree-managed objects, but
  anything created imperatively (in `useEffect`, loaders) is yours to dispose.
- Symptom to look for in review: a `new THREE.*Geometry/Material/Texture` in
  a hot path (render loop, resize handler, React render body) — allocation
  per frame is both a leak and a stutter source.

## react-three-fiber (R3F)

- R3F is the React reconciler for three — scene objects as JSX, hooks
  (`useFrame`, `useLoader`, `useThree`) for the loop and context; drei is the
  helper library (controls, loaders, staging). Since 9.5, R3F caps React's MINOR, not only
  the major — 9.8.1 peers `react >=19 <19.4` — so read fiber's peer range before a React
  minor bump. drei 10 and `@react-three/postprocessing` 3 need React 19; a React 18 app stays on
  fiber 8 + drei 9.
- Per-frame state does NOT go through React state — mutate refs in
  `useFrame`; a `setState` per frame re-renders the React tree at 60fps.
- `frameloop="demand"` renders only when a frame is requested. A prop changed through React
  requests one, and so does `@react-spring/three`'s `animated.*` (it invalidates itself). A
  GSAP tween, a spring outside `animated`, or a store subscription that mutates three objects
  outside `useFrame` does not — call `invalidate()` on every update, or the canvas stops
  repainting until something else asks.
- Extrusion depth is named differently per layer (read from source — drei 10.7.9,
  three-stdlib 2.36.1, three r172/r173 — not rendered): drei's `<Text3D>` takes `height`
  and passes it to three-stdlib's `TextGeometry` as depth, so a `depth` prop falls through
  to the mesh and changes nothing; three's own `TextGeometry` reads only `depth` since r173,
  so a `height` option there is ignored and the text extrudes 50 units.
- `useLoader` caches by URL and suspends — wrap scenes in `<Suspense>`; do
  not hand-roll loading state around it.
- Objects created in JSX are auto-disposed on unmount; objects created in
  effects/loaders follow the manual disposal rules above.

## Anti-patterns

- **Remembered-API advice** — rXXX moved it; check the migration guide for
  the locked revision.
- **New plain-three scenes on WebGLRenderer** — starting 2026 work on the legacy path.
- **WebGPU under drei GLSL materials or `@react-three/postprocessing`** — they only run
  on WebGL; the scene breaks or silently drops the effect.
- **Remove-without-dispose** — GPU leaks that profile as "memory grows per
  route visit".
- **Allocation in the render loop** — `new Vector3()` per frame; hoist and
  reuse scratch objects.
- **React state per frame** — `setState` inside `useFrame`.
- **Raw PNG texture pipelines** — no KTX2/Draco, VRAM and bundle both bloat.
