---
description: List the motion kit, install its primitives into this project, or audit the project's durations and easings into tokens
argument-hint: [list | add <primitive...> | tokens [path]] [--hands-off]
disable-model-invocation: true
---

Not the host's /motion, which makes an animation as a claude.ai artifact: this installs motion primitives into the project's code.

# /ccm-design:motion-kit

Read `${CLAUDE_PLUGIN_ROOT}/skills/motion-tiers/references/motion-kit.md` first: its contract,
catalog and § Install are what this command follows, so this file does not restate them.
`$ARGUMENTS` is a subcommand, once `--hands-off` is stripped from it. Empty: run **list**, then ask which primitives to add. AskUserQuestion
holds at most four options a question and four questions a call, so ask multi-select questions of
at most four primitives each, grouped by job, each header naming its group and each option saying what
the primitive does and what it costs; run **add** on the picks, and nothing picked adds nothing.

Every question below is the user's to answer: each option says what it gains and costs, and one is marked
(Recommended) with why. No answer or nobody there: print the list or the plan with the command that
carries it out, and write nothing. Only a hands-off mode typed in this request, or passed on by the
command that called this one, decides without them, by taking the recommended option.

## list

Run `node "${CLAUDE_PLUGIN_ROOT}/parts/craft-layer/scripts/motion-kit.mjs" list` and print its lines. Then name the
gallery: `python3 -m http.server -d "${CLAUDE_PLUGIN_ROOT}/parts/craft-layer/template/motion-kit" 8000` and open
`http://localhost:8000/demo/`; it shows every primitive with a reduced-motion switch.

## add <primitive...>

1. A name the list lacks: say which, print the list, stop.
2. Resolve the stack, TypeScript and the folder per § Install steps 1 and 2.
3. Run `motion-kit.mjs add <names> --dest <folder> [--adapter react|vue] --dry-run`, which writes nothing,
   and show the folder and the files it lists. Typing `add` is the yes for the new files. Where they go is
   asked, unless the folder already holds the kit: "Write them to <folder> (Recommended)" with why that
   one / "Use another folder". A `conflict` line is a kit file the project changed: ask about each one, "Keep the
   project's copy (Recommended)" (its edits stay, it misses the kit's version) / "Replace it with the
   kit's" (its edits are lost). Then run it without `--dry-run`: with `--skip-conflicts` when every copy stays, with
   `--force` when every one is replaced. For a mix, run `--skip-conflicts`, then copy each file to replace
   from the same path under `${CLAUDE_PLUGIN_ROOT}/parts/craft-layer/template/motion-kit/`.
4. JavaScript project: strip the adapter types per § Install step 4, then run the project's own
   lint or type check on the copied files when it has one.
5. Tokens per § Install step 5. When the project has none, ask "Add the token block to <file>
   (Recommended)" (the kit and your own CSS read one scale) / "Print it only" (the kit runs on its defaults).
6. Print one usage snippet per primitive with the project's import path, plus what the user owes
   by hand: a core `marquee` needs a visible pause button passed as `control` (the React and Vue
   components render one).

## tokens [path]

1. Run `node "${CLAUDE_PLUGIN_ROOT}/parts/craft-layer/scripts/motion-tokens.mjs" <folder, default the project root>`
   and print its report.
2. `0 files scanned` means the path is not a folder with source files, never a clean audit: say so and
   ask for the folder. Every duration and easing already a token, or one value per token: say so and stop.
3. Ask what to consolidate. Replacements that keep the value change nothing on screen: one question,
   "Add the token block and apply them (Recommended)" / "Report only". A token that folds in a different
   value changes how the page moves (`300ms → 200ms`, `ease` → another curve): one question per such token,
   naming the old values, the new one and where they sit, "Apply" / "Keep their own value". When a pick
   includes a JS replacement and the kit is not installed, say that it also adds the kit's `tokens` files.
4. For what they picked: write the proposed `:root` block once, into the stylesheet that holds the project's
   tokens; apply each picked replacement at its file and line exactly as printed, and nothing the report
   kept (long loops, springs, steps, GSAP's named eases). A JS replacement imports `seconds`,
   `duration`, `easing` or `bezier` from the kit; without the kit installed, run `add tokens`
   first.
5. Re-run the audit and print its `Drift:` line before and after.
