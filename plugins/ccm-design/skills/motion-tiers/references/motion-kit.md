# Motion kit — primitives a project installs and owns

Read before hand-rolling one of the ten effects below, or adding a library for it.
`/ccm-design:motion-kit` lists, installs and audits; this file is what it follows. The source is
`../../../parts/craft-layer/template/motion-kit/`: `core/` (zero-dependency ES modules with JSDoc types and one
`index.d.ts`), `react/`, `vue/`, and `demo/index.html`, a gallery of every primitive with a
reduced-motion switch. Serve that folder to open the demo; browsers do not load modules from
`file://`.

## The contract every primitive keeps

- **One call, one cleanup.** `primitive(element, options)` returns a function that removes every
  trace: listeners, observers, the inline styles it set, the nodes it added. Split text and a
  marquee go back to their original markup.
- **Tokens first.** Durations and easings resolve from the project's `--motion-duration-*` and
  `--motion-ease-*`, then the `--duration-*`, `--ease-in` and `--ease-out` names
  `ccm-design:design-tokens` emits, then the kit defaults: instant 0, fast 150, base 240, slow 400,
  deliberate 640 ms; standard, emphasized-in, emphasized-out, linear; springs gentle, snappy,
  bouncy (`--motion-spring-<name>: <stiffness> <damping> <mass>`); `--motion-stagger` 40 ms. Call
  `refreshTokens()` after a theme swap.
- **Reduced motion is live.** Every primitive subscribes to `prefers-reduced-motion` and re-runs
  when it flips, landing on the final state, or an opacity-only fade where `reduced: 'fade'`
  asks. `setMotionPreference('reduce' | 'no-preference' | null)` overrides the OS for every
  primitive at once (a site motion toggle) and mirrors to `<html data-motion>` for CSS.
  `adaptive(setup)` gives your own effect the same subscription.
- **Fallback-safe.** Neither markup nor CSS hides anything. An entrance hides its element from
  JS, only once an observer exists, and a print rule shows it again, so no-JS, print and
  prerender read the content (`gotchas.md`, whileInView).
- **Loops pause** offscreen, in a hidden tab, on hover and focus inside, and on their control.
- **Compositor-only, one writer.** Pointer effects write the individual `translate`, `rotate`
  and `scale` properties, never `transform`, so the element's own transform keeps working. One
  shared pointer loop serves every pointer effect, reads all layout before any write, and
  sleeps once each has settled (`pointer-patterns.md`).
- **Never fights scroll.** Listeners are passive; nothing cancels wheel or touch or moves the
  scroll position.
- **SSR-safe.** No module touches `window` at import; the adapters start primitives after mount.

Standing: the reduced path, the split-text naming, token reading, the view-transition queue, the
installer's closure and `motion-tokens.mjs` are **gate** (a test in the marketplace repository); the demo page's clean
load is **gate** only where Playwright launches (CI installs none); the rest of this list is
**recorded**.

## Catalog

| Primitive | Does | Options | Accessibility and cost | A library tier wins when |
| --- | --- | --- | --- | --- |
| `reveal(el, o)` | Enters on scroll into view, once or every time | `from` below, above, start, end (follow text direction) or none; `distance`, `scale`, `duration`, `easing`, `delay`, `once`, `threshold`, `rootMargin`, `reduced` | Hidden only after JS confirms; one observer per call; WAAPI with `fill: backwards`, so nothing holds the element after it lands | A sequence choreographed across many elements: tier 2 timeline |
| `stagger(container, o)` | Brings items in order on one observer | `selector` (default the children), `step` (default `--motion-stagger`), `max` steps (12), `order` start, end or center, plus reveal's | As reveal; the cap keeps a long list's tail from waiting | Items added, removed or reordered: Motion `layout` or AutoAnimate (`framework-bindings.md`) |
| `counter(el, o)` | Counts to a value in view; `.set(v)` counts to a new one | `to` (else read from the text, digits and `.` only), `from`, `locale`, `format` (`Intl.NumberFormat` options), `duration`, `easing`, `startOnView` | The box is sized to the widest value with tabular digits, so nothing reflows; the moving digits are `aria-hidden`; a polite live region, in the DOM from the start, holds the final value and announces each new one once; a number already on screen at the start keeps its value, and only `.set()` or `startOnView: false` counts it | Odometer digit rolls: a dedicated library |
| `marquee(el, o)` | Seamless loop of the element's children | `speed` px/s (48), `direction` start or end (RTL aware), `pauseOnHover`, `control` | Copies are `aria-hidden` and `inert`, ids stripped; `control` is the visible pause WCAG 2.2.2 asks for past five seconds (also `.pause()` / `.play()`); reduced: still, and scrolls sideways so every item stays reachable | A draggable or swipeable carousel: a carousel library |
| `magnetic(el, o)` | Pulls the element toward a nearby pointer | `radius` px (72), `strength` (0.3), `spring`, `label` (an inner element that leads) | Fine pointer only; `data-magnetic="active"` on hover and keyboard focus alike, for one emphasis rule; off under reduced motion | The project already springs gestures with Motion: its `useSpring` |
| `tilt(el, o)` | 3D tilt toward the pointer, optional glare | `max` degrees (8, keep at most 10), `perspective` (set on the parent), `scale`, `glare`, `glareOpacity`, `spring` | Fine pointer only, no gyroscope; `data-tilt="active"` on hover and focus; off under reduced motion | A real 3D object: tier 3 |
| `splitText(el, o)` | Word or character stagger | `by` word or char, `trigger` view or manual (pieces carry `data-mk-piece`), `step`, `max`, plus reveal's | A plain-text heading keeps its text as `aria-label` with every piece `aria-hidden`; any other element, or one with inline markup, gets a visually hidden copy and an `aria-hidden` split; text holding a link or control, or gradient-clipped text, is revealed whole; characters split by grapheme; not split under reduced motion | Line splits that re-split on resize and font load, or masks: GSAP SplitText (`ccm-design:motion-best-practices`) |
| `startTransition(update, o)`, `navigate(to, o)` | View transitions | `shared: [{ name, from, to }]`, `types`; `viewTransitionName(...parts)`, `nameElement(el, name)` | Names land just before the snapshot and leave after; calls made during a transition queue into one instead of skipping each other; no API or reduced motion: the update runs at once | React 19.3 `<ViewTransition>`, the Next App Router or Astro: their own (`page-transitions.md`) |
| `animateSpring(onUpdate, o)`, `createSpring`, `solveSpring`, `springEasing` | Spring physics for any number | `spring` (token or stiffness, damping, mass), `precision`, `onRest`; `.set(to)` keeps the velocity | Closed form, so no step-size drift; settles exactly on the target; jumps under reduced motion; `springEasing()` gives a CSS `linear()` and its duration for plain transitions | Collisions and bodies: `physics-motion.md` |
| `scrollProgress(el, o)` | Ties an animation to scroll or to the element crossing the viewport | `keyframes` (default a bar filling), `timeline` scroll or view, `source`, `axis`, `range`, `onProgress`, `reduced` final or keep | Native `ScrollTimeline` / `ViewTimeline`; elsewhere one passive listener and one frame writing the time; `keep` for an indicator the user's own scroll drives | Pinned scenes and scrubbed timelines: `../../scroll-orchestration/SKILL.md`. On a page running Lenis, drive the bar from its ScrollTrigger (§ The single scroll contract there) |

## Adapters

- **React** (`react/`): `useReveal`, `useStagger`, `useScrollProgress`, `useMagnetic` and
  `<Magnetic>`, `useTilt` and `<Tilt>`, `<Counter>`, `<Marquee>` (renders its pause button;
  `pauseLabel={null}` for none), `<SplitText as="h2">` (a string child; a new text remounts it),
  `useViewTransition` (`flushSync` inside the update), `useSpring`, and `useMotion(primitive,
  options, deps?, onStart?)` for your own. The element hooks return a ref; `useSpring`
  returns the current number and `useViewTransition` a `start(update, options)` function. The primitive starts once the ref holds
  an element and restarts when the ref moves to another one, or when an item of `deps` changes
  (`Object.is`); with no `deps`, when the options change by value, functions and elements in them
  skipped. The primitive, the options and `onStart` (handed the controller) are read at each start,
  never compared, so an inline arrow or object restarts nothing; put a value in `deps` to restart on
  it. Standing: **gate** for this rule (the same test, on a stub React, under a Node that strips
  TypeScript); the other adapters are **recorded**.
- **Vue** (`vue/`): `v-reveal`, `v-stagger`, `v-magnetic`, `v-tilt`, `v-scroll-progress` (in
  `<script setup>` import `vReveal` and write `v-reveal`), `<Counter>`, `<Marquee>`,
  `<SplitText as="h2" :text="title" :options="{ by: 'char' }" />` (the text is a prop, not a slot),
  `useSpring`, `useViewTransition` (waits for `nextTick`), and
  `motionDirective(primitive)` for your own.
- **Svelte**: the primitives are already action-shaped:
  `const reveal$ = (node, o) => ({ destroy: reveal(node, o) })`, then `use:reveal$`.
- **Blade, Livewire, Alpine**: start a primitive in an Alpine `init()`, call its cleanup in
  `destroy()`, inside `wire:ignore` (`framework-bindings.md`).

## Install

The steps `/ccm-design:motion-kit add` runs, and the ones a build follows once the user picked the
kit for a surface. Typing that command is the yes for the new files, and so is picking the kit in a
craft run's plan question. After either, step 3 asks only about the folder, unless it already holds
the kit, and about each conflict. In a build where nobody has picked yet, show the `--dry-run` plan
(step 3) and ask: the kit's files (tested, no dependency, yours to maintain), a library, or plain CSS.

1. **Stack.** A React dependency in `package.json` (Next, Inertia-React, Vite) takes the React
   adapter; Vue or Nuxt the Vue one; Svelte, Blade and plain pages take the core alone. A
   `tsconfig.json` makes it a TypeScript project.
2. **Folder.** The first that exists of `src/lib`, `lib`, `src/utils`, `utils`,
   `resources/js/lib`, `resources/js/utils`, plus `/motion`. None: `resources/js/lib/motion` in
   Laravel, `src/lib/motion` when `src/` exists, else `lib/motion`. Never Nuxt's `utils/` or
   `composables/` (auto-imported by name) or a public or build folder.
3. **Copy.** The scripts sit at `../../../parts/craft-layer/scripts/` from this file; run them by absolute path.
   `node <that>/motion-kit.mjs add <primitive...> --dest <folder> --adapter react|vue --dry-run`
   (`<primitive>` is the installer's name: `reveal`, `stagger`, `counter`, `marquee`, `magnetic`, `tilt`,
   `split-text`, `view-transition`, `spring`, `scroll-progress`, or `tokens` for the readers alone)
   prints the plan: each primitive, every core module it imports, its
   adapter files, and `core/index.js`, `core/index.d.ts` and the adapter's `index.ts` trimmed to what
   the project has. Drop `--dry-run` to write. Exit 3 means a kit file the project changed and
   nothing was written: show the conflict and ask, then re-run with `--skip-conflicts` to keep the
   project's copy and write the rest, or with `--force` to replace it.
4. **JavaScript project.** Rewrite each adapter file as `.js` (`.jsx` for `.tsx`) with the
   types removed (`import type` lines, `interface` and `type` declarations, annotations,
   generic arguments, `as` casts), then delete the TypeScript file; the barrel too. The core is
   already JavaScript. A later `add` sees the `.js` copy and leaves it alone.
5. **Tokens.** `node <that>/motion-tokens.mjs <project> --json`: when
   `projectTokens` names no `--motion-*`, `--duration-*` or `--ease-*` value, show its `css` block and
   ask: add it to the stylesheet that holds the `:root` tokens (one place to tune all motion), or
   leave the file alone (the kit's own defaults apply). It aliases the project's own tokens where
   it found them. A JS replacement it prints needs the readers alone: `add tokens`.
6. **Usage.** One snippet per primitive, importing through the project's alias (`@/lib/motion/…`
   when `tsconfig.json` maps `@/*`), from the catalog's options.

Standing: steps 3 and 5 are **gate** (harness cases `motion-kit add` and `motion-tokens`); the
stack, the folder and the type stripping are **recorded**, with the project's own type check as the
only reader of the stripped files where the project has one.
