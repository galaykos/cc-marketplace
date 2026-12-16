## GLSL → TSL port checklist

Porting a raw GLSL `ShaderMaterial` so it runs on the WebGPU renderer too:

- Rewrite the fragment/vertex logic as a TSL node graph (`three/tsl`) instead of a GLSL
  string; TSL compiles to WGSL (WebGPU) and GLSL (WebGL) from one source.
- Map `uniform`s to TSL `uniform()` nodes; map `varying`s to the node equivalents;
  replace built-ins (`gl_FragCoord`, texture sampling) with their TSL nodes.
- Verify parity on BOTH backends: render once on WebGPU, once on the WebGL fallback, and
  confirm the effect matches. Keep the GLSL only as a reference, not as the shipped path.

## Verify the effect

- The pass count is ≤ the budget and expensive passes are downsampled.
- Uniforms are driven from ONE loop; no second rAF; `uTime` is gated by reduced-motion.
- The effect renders on both WebGPU and WebGL, or falls back to the static poster.
- The renderer + pipeline are disposed on unmount (threejs-best-practices).
