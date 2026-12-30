---
name: system
description: Use when a project needs its design system written down from what actually exists. Extracts tokens, typefaces and a component inventory from the repo, a live URL, or a folder of brand assets. Writes them to .cc-artifacts/design-kit/design-system/ (DTCG tokens.json, DESIGN-SYSTEM.md, a UI-kit page). Or when a design, artifact or deck must start from the project's real palette, not a remembered one.
argument-hint: "[repo | https://url | brand-dir] [--out DIR]"
---

**Ask first.** Every choice that affects the user is theirs: ask with AskUserQuestion, 2-4 options,
each with what it gains and costs, one marked "(Recommended)" with why. No answer: the choice stays
open and nothing is built on it. Only a hands-off mode typed in this request, or passed on by the
command that called this one, decides without them.

## Entry: /ccm-design:system

Run this section only when a new extraction starts — the user typed `/ccm-design:system`
or asked for a new one; when loaded mid-task (after an edit, or to review a change), skip
to the next section.

Every script call below except step 2's dry run goes through
`bash "${CLAUDE_PLUGIN_ROOT}/parts/design-kit/scripts/dk.sh"` (it records the workshop state the other skills read).
Headless (`-p`, no TTY): ask nothing — list conflicting sources, `contract.json` and the CLAUDE.md
block as open questions in the reply, and write neither of the last two.

1. Resolve the target from `$ARGUMENTS`: a URL, a directory, or nothing (= the
   current repo). Do not guess a URL from the project name. `--out` overrides the
   output directory; default `.cc-artifacts/design-kit/design-system/` under the shell's working
   directory, so run it from the project root
   (older projects: `design-system/`, still read until a run writes the new one).
2. Dry-run first on a repo you have not seen:
   `python3 "${CLAUDE_PLUGIN_ROOT}/parts/design-kit/scripts/system-extract.py" <target> --dry-run`
   and read the table. For each token two sources disagree on (two `primary`
   rows with different sources), ask the user which is canonical before the
   full run: one question per token, up to four a call, each option naming the source and its
   value. Record the answers under `## Notes` ("Reading what came back", 1).
3. Full run + kit + server in one call: `dk.sh system <target> [--out DIR]`. It
   prints the summary line (tokens, components, sources), every `note:` line — the
   URL-mode "without running JavaScript" caveat is part of the answer, not noise —
   and `url=…/previews/kit.html`. Give the user that URL; the gallery at the base
   URL lists it too. On its first run in a repo dk.sh adds `.cc-artifacts/design-kit/` and
   `__design-kit__/` to `.git/info/exclude`, this clone's own ignore list, which git never commits
   (`DESIGN_KIT_IGNORE=off` skips it); repeat its `ccm-design: added …` line.
4. Repo target only: draft `contract.json` beside `tokens.json` (shape and readers:
   `references/contract.md`) from the component inventory: the card or panel primitive as
   `surface`, its folder as `primitives`, the layout files as `shell.owner`, the UI source root
   as `scope`. Show it and ask before writing it (AskUserQuestion): keep it, edit a field, or skip
   it. Never name a component the inventory did not find.
5. Offer, with AskUserQuestion, exactly two options: "Append the `## Design system`
   block to CLAUDE.md so every artifact, design and deck starts from it; every session then reads
   it" / "Leave CLAUDE.md alone — the block stays in .cc-artifacts/design-kit/design-system/DESIGN-SYSTEM.md,
   which this plugin's skills read anyway (Recommended)". Append only on the first. When CLAUDE.md
   already has a `## Design system` heading, the first option is "Replace that section" instead of a
   second one, and the question shows the text it would remove.
6. Close with the `## Not found` list from `DESIGN-SYSTEM.md` in one line each, so
   the user knows what the source does not define. Never fill a gap by hand.

The artifact, design, in-codebase and slides skills run `dk.sh check` before they build and
repeat its one line
(`design-system: current` / one `check:` line per moved token / none); this skill
is where a moved token gets re-extracted. Untested claims stay untested: `kit.html`
proves the inventory, not the look of a component — that is `/ccm-design:in-codebase`.

## What this decides

A design system here is a **record of what the source already has**, not a proposal.
The script `parts/design-kit/scripts/system-extract.py` reads the source and writes four files under
`.cc-artifacts/design-kit/design-system/`; this skill is the judgment around it — what to run it on, how to
read what comes back, and what never to add by hand.

**Recording values is this skill; GENERATING them is `/ccm-design:theme`.** When the `## Not
found` list says the source has no palette, no dark mode or no scale, that is the
deliverable — and the next move to offer is `/ccm-design:theme`, which derives a contrast-checked
light/dark token set with a live preview, written into the project's stylesheet. Re-run
the extraction afterwards and the record catches up.

## The rule the model gets wrong

Left to memory, the model *remembers* a palette: a primary the repo never declared, a
"standard" 4/8/12/16 spacing scale, Inter because Inter is everywhere. Every one of
those is an invented token, and an invented token in `DESIGN-SYSTEM.md` is worse than
a missing one — the host's artifact skill, `/ccm-design:design` and every deck will
build on it as if it were true. Therefore:

- **Nothing enters `tokens.json` without a source** — a `path:line`, or in rendered mode the
  element it was read from. The script enforces this (gate); do not hand-edit a value into it. If the source lacks a spacing scale,
  the `## Not found` list says so — that is the deliverable, not a gap to fill.
- **Two tiers stay two tiers.** `--primary` (semantic) and `--zinc-900` (primitive) are
  both emitted; do not collapse them into one "primary" line or drop the primitive.
  Aliases are kept as DTCG references (`{color.primary}`), never resolved by hand.
- **Dark mode is a mode, not a second palette.** A `.dark` / `[data-theme=dark]` /
  `prefers-color-scheme: dark` value lands in `$extensions.design-kit.modes.dark` on the
  same token. If the source has no dark block, the `## Not found` list says "a dark
  mode"; do not derive one.
- **Never name a family you did not find.** `typography.family.*` comes from
  `@font-face`, `font-family` declarations, `--font-*` or a Google Fonts link. The
  system font stack is not a family. (agent-graded — the script cannot see a font a
  designer named in a meeting)

## Running it

```bash
python3 "${CLAUDE_PLUGIN_ROOT}/parts/design-kit/scripts/system-extract.py" <target> [--source repo|url|brand|rendered] [--out DIR] [--dry-run]
```

- **repo** (default for a directory with `package.json`, `composer.json`, `src/` or a
  Tailwind config): CSS custom properties in `:root`, dark selectors, `@theme {}` (v4),
  SCSS `$variables`, `theme.extend` in `tailwind.config.*` (literal entries only — no
  JS is evaluated), `components.json`, `@font-face` and `font-family`, and a component
  inventory (TS `Props` interfaces, `defineProps`, Blade `@props`, PHP view-component
  constructors, `*.stories.*` export names).
- **url**: the page plus its linked stylesheets, fetched without JavaScript. Runtime-
  injected styles are invisible and the output says so. Most-used literal colours are
  listed under `$extensions.design-kit.literalColors` — candidates, not tokens.
- **rendered** (never guessed — pass `--source rendered`, or `dk.sh system <url|file> --source rendered`):
  the page in the project's own Playwright Chromium after its JavaScript ran, through
  `parts/design-kit/scripts/system-render.mjs` — computed colours, font families and sizes, padding, gaps and radii
  of every visible element, clustered. Use it when url mode's note says styles are runtime-injected
  (an SPA, CSS-in-JS). Names are values (`color.1f2937`), never roles: which one is the primary
  is the user's answer, named in the source. Dark mode, motion, shadows and components are not read:
  `DESIGN-SYSTEM.md` lists them under `## Not read`, never as not found. Exit 3 names a missing
  Playwright or Chromium (`dk.sh system` renders once and passes the code through); nothing is
  installed, so ask before you install it. Gate where run. `dk.sh check`
  re-reads the repo, not the page, so after a url or rendered run its `check:` lines are not drift.
- **brand** (a directory with no manifest): `.css`, `.svg` fills and strokes, `.md`/`.txt`
  lines carrying a hex code or a "Typeface: X" phrase.

`--dry-run` prints the token table and touches nothing. Use it first on an unfamiliar
repo; the full run writes `tokens.json`, `components.json`, `DESIGN-SYSTEM.md`, `kit.html` into
`.cc-artifacts/design-kit/design-system/`.

## Reading what came back

1. **Conflicts are flagged, not resolved.** Two `primary` sources (a `:root` value and a
   Tailwind `extend.colors.primary`) both appear with their own `sources` list. Ask the
   user which is canonical; record the answer as a one-line note in `DESIGN-SYSTEM.md`
   under `## Notes` and, if they want the loser gone, remove it from the SOURCE and re-run.
   Editing `tokens.json` by hand is overwritten by the next run and leaves no trail.
2. **`literalColors` is evidence, not a palette.** A hex used forty times with no custom
   property behind it is a token the codebase never named. Offer to name it — in the
   source (a new custom property), then re-run — never by typing it into the record.
3. **Component cards are stand-ins.** `kit.html` renders a static approximation carrying
   the real component's name, path, props and variants. It proves the inventory, not
   the look. The look is the project's dev server (`/ccm-design:in-codebase`).
4. **`## Not found` is a section to keep.** It tells the next reader what the source
   does not define, which is exactly what a design or deck must not assume.

## Where the record is read

When Claude Code builds an artifact, it "looks for an existing design system in your
project before choosing its own" palette, typography and layout, in the plain form `DESIGN-SYSTEM.md`'s
`## Design system` block uses, and ranks it: **prompt > your design system > its own
defaults**. Entry step 5 offers to append that block to `CLAUDE.md`; without that yes `CLAUDE.md`
stays as it is and the block lives in `.cc-artifacts/design-kit/design-system/DESIGN-SYSTEM.md`. Either
way, `/ccm-design:design`, `/ccm-design:slides` and `/ccm-design:artifact` read the
block first (agent-graded — nothing proves a sibling skill read it).

`tokens.json` is DTCG-shaped (`$type`, `$value`, `{alias}`, `$extensions`) but keeps
colours, dimensions and durations as the strings the source wrote, where the final DTCG
2025.10 report requires objects; the exact shape, the mode convention and what a
consumer must tolerate are in `references/tokens-format.md`.

## Re-running

The output is deterministic: the same source gives byte-identical files (gate — the
harness runs twice and compares). So a `check:` line from `dk.sh check` is a real change
in the source, and `design-system: current` means nothing moved. Re-run after any
edit to a stylesheet, Tailwind config or component directory; this skill does not
watch for it.

## Anti-patterns

- Typing a hex into `DESIGN-SYSTEM.md` because "the brand is obviously blue".
- Renaming tokens to a nicer scheme in the record while the source keeps the old names —
  the record then describes a codebase that does not exist.
- Treating `kit.html` as the component library, or shipping it into the project tree.
- Running `url` mode against a site and calling the result that site's design system;
  it is the CSS the page happened to ship, minus anything JavaScript wrote.
