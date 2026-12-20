# Motion kit

Ten motion primitives the project copies and owns. No dependency. Set `S` as in the skill.

`node "$S/scripts/motion-kit.mjs" list` names them: reveal, stagger, counter, marquee, magnetic, tilt,
split text, view transitions, springs and scroll progress. Options and types are in
`template/motion-kit/core/index.d.ts`. To see them, serve `template/motion-kit` on loopback and open
`/demo/`. Browsers do not load modules from `file://`.

## What each primitive keeps

- One call returns one cleanup that removes its listeners, styles and added nodes.
- Durations and easings come from the project's `--motion-duration-*`, `--motion-ease-*` and
  `--motion-stagger` properties, then from the kit's defaults.
- It follows the reduced-motion setting while the page is open. `setMotionPreference` overrides it.
- Content stays visible without JavaScript, in print and in prerendered pages.
- Loops pause offscreen. A marquee needs a visible pause button.

Use a library instead for lists whose items are added, removed or reordered, for drag, for physics
with collisions and for long choreographed timelines.

## Install

1. A React dependency takes `--adapter react`, a Vue or Nuxt one `--adapter vue`. Plain pages, Blade and
   Svelte use the core alone.
2. Pick the folder. Take the first existing of `src/lib`, `lib`, `src/utils`, `utils`,
   `resources/js/lib` and add `/motion`. Avoid folders the framework imports by name.
3. Show the plan first, then run it again without `--dry-run`:
   `node "$S/scripts/motion-kit.mjs" add reveal counter --dest src/lib/motion --adapter react --dry-run`
4. Exit 3 means a kit file was changed in the project and nothing was written. Ask which copy to keep:
   `--skip-conflicts` keeps the project's, `--force` replaces it.
5. In a JavaScript project, strip the types from the adapter files and rename them. The core is
   already JavaScript.
6. Run the project's type check, then look at the effect with reduced motion on and off.

## Tokens

`node "$S/scripts/motion-tokens.mjs" <project>` lists scattered durations and easings, proposes a `:root`
block and prints each replacement with its file and line. It edits nothing. Apply the block and the
replacements only when the user agrees, then run it again and compare the drift line. It cannot see
values built at run time.
