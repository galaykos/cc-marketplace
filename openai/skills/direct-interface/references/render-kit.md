# Render kit

Product-shot art for a marketing hero, feature or tile, rendered in headless Blender from a scene
script the project owns. The kit ships code, never art. Set `S` as in the skill. The files are in
`$S/template/render-kit/`: `find-blender.sh`, `kit.py` (the library a scene imports), `render.sh`
(render, WebP, provenance), `layer-motion.css` and `layer-motion.js` (the page side) and
`examples/hero-dock.py`.

## Set up

1. `bash "$S/template/render-kit/find-blender.sh"` prints the command and version of the first
   Blender 4.2 or later in `$BLENDER`, PATH, `~/Applications/blender-*/blender` (newest first),
   `/opt/blender*/blender`, Blender.app, flatpak or snap, or one line saying where it looked. A shell
   alias is invisible to scripts: point `BLENDER` at the binary. Never download or install Blender
   unasked. With none, say so in one line and make the art another way.
2. Copy `kit.py`, `render.sh` and `find-blender.sh` into `artwork/render-kit/` and the two
   `layer-motion` files into the project's source, so the art re-renders without the plugin.
3. Start a scene from `examples/hero-dock.py` as `artwork/hero.py`. It takes `--accent` (sRGB hex),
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

Call `studio()` before `fit()`, so the frame holds the ground shadow too. A shadow cut by the image
edge shows on the page as a hard line.

| Call | What it gives |
| --- | --- |
| `args(**defaults)` | the `-- --name value` arguments, typed like each default; an unknown name exits |
| `color(hex)`, `shade(hex, amount)` | linear RGBA from sRGB hex; a darker or lighter hex for trims |
| `material(...)`, `preset(kind, hex)` | Principled BSDF checked against the running Blender; presets `gloss_plastic`, `painted_metal`, `brushed_metal`, `chrome`, `rubber`, `glass`, `led`; `micro` varies roughness |
| `rounded_box`, `cylinder`, `rounded_plate` | bevelled edges with hardened normals; a plate lies flat or stands facing -Y or +X |
| `tube(points, radius)`, `text(body)`, `svg_logo(path)` | a capped tube along a path; extruded text; an SVG's filled shapes extruded |
| `group()` | collects what the block creates, for `render_layers` |
| `studio()`, `shadow_catcher(z)` | key, fill and rim lights round the camera, a ground light and a sky-over-floor world; an invisible ground that keeps only its shadow |
| `iso_camera()`, `perspective_camera()`, `fit()` | isometric orthographic or long-lens three-quarter; frame the objects and their shadow |
| `render_settings()` | Cycles, GPU when Cycles sees one, adaptive samples, denoise, transparent film, Khronos PBR Neutral |
| `render(name)`, `render_layers(layers)` | one PNG; one PNG per layer through the same camera |

## Layers that move

`render_layers` takes layers back to front. Layers behind a pass are holdouts and layers in front are
hidden from the camera only, so the back layer carries their shadows and reflections. Stacked, the
PNGs recompose the full render. A front layer's shadow stays put when CSS moves that layer, so keep
the motion to a lift of a few percent.

## Render, then look

```bash
bash artwork/render-kit/render.sh --size 400 --samples 32 artwork/hero.py public/art -- --accent '#ff6a00' --logo public/brand/mark.svg
```

Run it from the project root. PNG masters go to `.cc-artifacts/craft-layer/renders/<scene>/` (`--png`
moves them) and WebP to the output folder. `--device cpu` forces the CPU. Draft small, then render at
the scene's size. Inspect every PNG and a composite on the page colour:

```bash
ffmpeg -v error -f lavfi -i color=c=0xf4f5f7:s=1400x1400 -i hero-base.png -i hero-subject.png -filter_complex '[0][1]overlay[a];[a][2]overlay' -frames:v 1 composite.png
```

Judge it as an art director and report what each round changed:

- every edge catches a highlight and curves are smooth, not faceted;
- paint, metal, rubber and emissive parts read as different materials;
- one soft contact shadow sits wholly inside the frame, and nothing is clipped;
- the accent matches its hex on a cropped lit face (AgX turns a saturated accent pastel);
- labels and the logo read the right way round and clear of parts in front of them.

## Budget and provenance

`render.sh` prints each WebP's size and flags one over the 150 KB eager budget (`RENDER_BUDGET_KB`
changes it). Over it, lower `--size` or `--quality` (default 90), or lazy-load it below the fold. The
base layer of a hero is the LCP image: give it `fetchpriority="high"`, a width and a height.

Each WebP gets one record in the project's manifest: the first of `ASSETS`, `CREDITS`, `PROVENANCE`
and `THIRD-PARTY-NOTICES` in the working directory, else a new `ASSETS.md`. `--manifest` names
another and `--no-manifest` skips it. A re-render replaces its line. The source is the scene script,
so commit it with `kit.py`. The `asset-manifest` check in `template/craft-gates/divergence.mjs`
reads these records.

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

The stage is one image to assistive technology and each layer has `alt=""`. `--rk-depth` scales a
layer's pointer shift, `--rk-lift` and `--rk-dock-duration` tune the loop on `.rk-dock` and
`--rk-aspect` sets the box. Nothing moves under reduced motion or the motion kit's
`<html data-motion="reduce">`, and `data-motion="full"` overrides the system setting.
`<html class="paused">` stops the loop and the shift; the page owns the button that sets it. Only
Blender 5.2 and 5.3 have been run.
