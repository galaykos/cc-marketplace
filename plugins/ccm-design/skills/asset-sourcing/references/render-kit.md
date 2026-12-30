# Render kit — product-shot art from a scene script

Read expands no variables: `${CLAUDE_PLUGIN_ROOT}` on this page means this plugin's folder, the one that holds
the `skills/` directory this file is in. Write its absolute path into a command before running it.

Read when offering or making hero, feature or tile art for a marketing surface. Rendering is one of the
options in `../SKILL.md` § Render it: start only after the user picked it. For the question: two
sessions that rendered their hero this way spent $3.94 and $3.55 (13.5 and 12.5 minutes) on the whole
landing page, against $2.10–3.30 and 7–11 minutes for six with CSS and SVG only (measured 2026-12-21).
The kit lives in
`${CLAUDE_PLUGIN_ROOT}/parts/craft-layer/template/render-kit/`: `find-blender.sh`, `kit.py` (the helper library a
scene imports), `render.sh` (render, WebP, provenance), `layer-motion.css` and `layer-motion.js`
(the page side), and `examples/hero-dock.py`. It ships code, never art: every render is the
project's own, made from its brand.

## Set up

1. `bash "${CLAUDE_PLUGIN_ROOT}/parts/craft-layer/template/render-kit/find-blender.sh"` prints `<command><TAB><version>` for
   the first Blender 4.2+ in `$BLENDER`, PATH, `~/Applications/blender-*/blender` (newest first),
   `/opt/blender*/blender`, Blender.app, flatpak or snap, or one line saying where it looked. A
   shell alias is invisible to scripts: point `BLENDER` at the binary instead. Never download or
   install Blender unasked.
2. Copy `kit.py`, `render.sh` and `find-blender.sh` into the project (`artwork/render-kit/`) and
   the two `layer-motion` files into its source, so the art re-renders without the plugin.
3. Start a scene from `examples/hero-dock.py` (`artwork/hero.py`). It takes `--accent` (sRGB hex),
   `--logo` (an SVG of filled shapes), `--label`, `--size`, `--samples` and `--prefix`.

## A scene script

```python
import kit

a = kit.args(accent='#3b6cff', logo='', size=1400, samples=160)
kit.reset()
paint = kit.preset('painted_metal', a.accent)
with kit.group() as base:
    kit.rounded_plate(4.7, 2.5, 0.6, 0.14, (0, 0, 0.3), kit.preset('brushed_metal', '#c4c9d0'))
    kit.shadow_catcher(0.0)
with kit.group() as subject:
    kit.rounded_box((4.0, 1.6, 1.7), (0, 0, 1.5), paint, radius=0.03)
kit.render_settings(size=a.size, samples=a.samples)
kit.studio(azimuth=45, target=(0, 0, 1.2), distance=14)
kit.fit(kit.iso_camera(), base + subject, margin=0.04)
kit.render_layers([('base', base), ('subject', subject)], prefix='hero-')
```

Call `studio()` before `fit()`: the frame then holds the ground shadow too, and a shadow the image
edge cuts shows on the page as a hard line.

| Call | What it gives |
| --- | --- |
| `args(**defaults)` | the `-- --name value` arguments, typed like each default; an unknown name exits |
| `color(hex)`, `shade(hex, amount)` | linear RGBA from sRGB hex; a darker or lighter hex for trims |
| `material(...)`, `preset(kind, hex)` | Principled BSDF with socket names checked against the running Blender; presets `gloss_plastic`, `painted_metal`, `brushed_metal`, `chrome`, `rubber`, `glass`, `led`; `micro` varies roughness so a flat face is not a mirror |
| `rounded_box`, `cylinder`, `rounded_plate` | bevel-modifier edges with hardened normals; a plate lies on `plane` Z, or stands facing -Y or +X |
| `tube(points, radius)`, `text(body)`, `svg_logo(path)` | a capped tube along a path; extruded text; an SVG's filled shapes extruded to `size` |
| `group()` | collects what the block creates, for `render_layers` |
| `studio()`, `shadow_catcher(z)` | key, fill and rim area lights round the camera azimuth, an overhead light that reaches only the ground, a sky-over-floor world; an invisible ground keeping only its shadow |
| `iso_camera()`, `perspective_camera()`, `fit()` | true isometric orthographic or a long-lens three-quarter; re-centre and size the frame on the objects and their shadow |
| `render_settings()` | Cycles, GPU when Cycles sees one, adaptive samples, denoise, transparent film, view Khronos PBR Neutral |
| `render(name)`, `render_layers(layers)` | one PNG; one PNG per layer through the same camera |

## Layers that move

`render_layers` takes layers back to front. In each pass the layers behind are holdouts (they cut
the pass where they cover it and still shadow it) and the layers in front are hidden from the camera
only, so the back layer carries their shadows and reflections. Stacked, the PNGs recompose the full
render. The rendered pose is the rest pose, and the shadow a front layer leaves on the back layer
stays put when CSS moves it: keep the motion to a lift of a few percent.

## Render, then look

```bash
bash artwork/render-kit/render.sh --size 400 --samples 32 artwork/hero.py public/art -- --accent '#ff6a00' --logo public/brand/mark.svg
```

Run it from the project root. PNG masters land in `.cc-artifacts/craft-layer/renders/<scene>/`
(`--png` moves them), WebP in the out directory. `--device cpu` forces the CPU; RENDER_SIZE,
RENDER_SAMPLES and RENDER_DEVICE do the same for a direct Blender run. Draft small, then render at
the scene's size. Measured 2026-12-21 on Blender 5.3: three passes at 1400 px and 160 samples took
5.8, 4.3 and 1.4 s on an RTX 5090; at 700 px and 64 samples a 16-core CPU took 5.4, 2.2 and 1.2 s.

Read every PNG, and a composite on the page colour, `s=` being the size you rendered:

```bash
(cd .cc-artifacts/craft-layer/renders/hero && ffmpeg -v error -f lavfi -i color=c=0xf4f5f7:s=400x400 -i hero-base.png -i hero-subject.png -filter_complex '[0][1]overlay[a];[a][2]overlay' -frames:v 1 composite.png)
```

Judge it as an art director, in at most two draft rounds. Then show the user the render, say what each
round changed and what is still weak, and ask: place it, one more round, or another kind of art. Look
for:

- every edge catches a highlight; curves are smooth, not faceted;
- paint, metal, rubber and the emissive parts read as different materials;
- one soft contact shadow, wholly inside the frame;
- nothing clipped, with room for the lift;
- the accent reads true: crop a lit face (`-vf crop=6:6:X:Y,scale=1:1 -f rawvideo -pix_fmt rgb24 -`) and
  compare it with the hex. AgX turns a saturated accent pastel and Standard clips it toward yellow,
  which is why the kit defaults to Khronos PBR Neutral;
- labels and the logo read the right way round and clear of parts in front of them.

## Budget and provenance

`render.sh` prints each WebP's size and flags one over the eager per-sheet figure that tier 4 of
`../../motion-tiers/references/tier-budgets.md` sets (`RENDER_BUDGET_KB` changes it). Over it: a
smaller `--size`, a lower `--quality` (default 90), or a lazy load below the fold. The base layer of
a hero is the LCP image: give it `fetchpriority="high"` and its width and height.

Each WebP gets one record in the project's manifest (the first of `ASSETS`, `CREDITS`, `PROVENANCE`,
`THIRD-PARTY-NOTICES` in the working directory, else a new `ASSETS.md`; `--manifest` names another,
`--no-manifest` skips it). A re-render replaces the line rather than adding one:

    - ref: public/art/hero-base.webp · origin: first-party · licence-class: first-party · source: artwork/hero.py · tool: Blender 5.3.0 (render-kit)

A JSON manifest gets the same fields as an object (python3 edits it). The source is the scene
script, so keep it in the project with `kit.py`. `divergence.mjs`'s `asset-manifest` reads these records
(`licence-discipline.md`); the record says who made the file, not that a page uses it.

## On the page

```html
<div class="rk-stage" role="img" aria-label="An orange container docking on a server">
  <img class="rk-layer" style="--rk-depth: 0.4" src="/art/hero-base.webp" alt="" width="1400" height="1400" fetchpriority="high">
  <img class="rk-layer rk-dock" style="--rk-depth: 0.9" src="/art/hero-subject.webp" alt="" width="1400" height="1400">
</div>
<script type="module">
  import { parallax } from '/render-kit/layer-motion.js'
  document.querySelectorAll('.rk-stage').forEach((stage) => parallax(stage))
</script>
```

The stage is one image to assistive tech; each layer is `alt=""`. `--rk-depth` scales a layer's
pointer shift (`--rk-shift`, 12px), `--rk-lift` and `--rk-dock-duration` tune the loop on `.rk-dock`,
`--rk-aspect` sets the box. Under `prefers-reduced-motion: reduce`, or the motion kit's `<html data-motion="reduce">`,
nothing moves, and `data-motion="full"` overrides the OS as the kit does; `<html class="paused">`
pauses the loop and drops the shift, and the page owns the button that sets it. The stacked WebPs are
the still the poster-first rule asks for: nothing waits on a script.

## What has teeth

| Rule | Standing |
| --- | --- |
| find-blender's order, the 4.2 floor, one line when none | **gate** — a test in the marketplace repository, on a fake `~/Applications` |
| transparent WebP layers of one size, one manifest record per file, `asset-manifest` accepting it | **gate** where Blender and a WebP encoder run; CI has neither and SKIPs it |
| colour truth, shadow in frame, no clipping, believable materials | **agent-graded** — the Read step above |
| `layer-motion.js` writes no shift under `data-motion="reduce"` or the OS setting, and does under `full` | **gate** — the same test, on a stub DOM, where node runs |
| `layer-motion`: loop, parallax, reduced motion, `data-motion`, `.paused` in a browser | **recorded** — checked in Chromium (2026-12-21); no harness runs it |
| Blender 4.2 to 5.1 | **unenforceable** here — only 5.2.3 and 5.3.0 ran |
