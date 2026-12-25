---
description: List the motion kit, install its primitives into this project, or audit the project's durations and easings into tokens
argument-hint: [list | add <primitive...> | tokens [path]]
disable-model-invocation: true
---

Not the host's /motion, which makes an animation as a claude.ai artifact: this installs motion primitives into the project's code.

# /ccm-design:motion-kit

Read `${CLAUDE_PLUGIN_ROOT}/skills/motion-tiers/references/motion-kit.md` first: its contract,
catalog and § Install are what this command follows, so this file does not restate them.
`$ARGUMENTS` is a subcommand. Empty: run **list**, then ask which primitives to add. AskUserQuestion
holds at most four options a question and four questions a call, so ask multi-select questions of
at most four primitives each, grouped by job, each header naming its group; run **add** on the
picks, and nothing picked adds nothing. Headless, print the list and the `add` line and stop.

## list

Run `node "${CLAUDE_PLUGIN_ROOT}/parts/craft-layer/scripts/motion-kit.mjs" list` and print its lines. Then name the
gallery: `python3 -m http.server -d "${CLAUDE_PLUGIN_ROOT}/parts/craft-layer/template/motion-kit" 8000` and open
`http://localhost:8000/demo/`; it shows every primitive with a reduced-motion switch.

## add <primitive...>

1. A name the list lacks: say which, print the list, stop.
2. Resolve the stack, TypeScript and the folder per § Install steps 1 and 2.
3. Run `motion-kit.mjs add <names> --dest <folder> [--adapter react|vue]`. Typing `add` is the
   consent for new files. Exit 3 wrote nothing: show the conflicts and ask once for all of them,
   "Keep the project's copy" (re-run with `--skip-conflicts`: the rest is written, those files stay)
   / "Replace it with the kit's" (re-run with `--force`). Headless: keep.
4. JavaScript project: strip the adapter types per § Install step 4, then run the project's own
   lint or type check on the copied files when it has one.
5. Tokens per § Install step 5. When the project has none, ask "Add the token block to <file>
   (Recommended)" / "Print it only"; headless, print it.
6. Print one usage snippet per primitive with the project's import path, plus what the user owes
   by hand: a core `marquee` needs a visible pause button passed as `control` (the React and Vue
   components render one).

## tokens [path]

1. Run `node "${CLAUDE_PLUGIN_ROOT}/parts/craft-layer/scripts/motion-tokens.mjs" <folder, default the project root>`
   and print its report.
2. `0 files scanned` means the path is not a folder with source files, never a clean audit: say so and
   ask for the folder. Every duration and easing already a token, or one value per token: say so and stop.
3. Ask "Consolidate: add the token block and apply the <n> replacements (Recommended)" /
   "Report only". Headless: report only.
4. On yes: write the proposed `:root` block once, into the stylesheet that holds the project's
   tokens; apply each replacement at its file and line exactly as printed, and nothing the report
   kept (long loops, springs, steps, GSAP's named eases). A JS replacement imports `seconds`,
   `duration`, `easing` or `bezier` from the kit; without the kit installed, run `add tokens`
   first.
5. Re-run the audit and print its `Drift:` line before and after.
