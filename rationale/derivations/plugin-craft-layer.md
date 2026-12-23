# craft-layer harnesses, scripts and craft-gates template: the comment text moved out of the code (2026-10-04, 2026-10-28)

The text below was moved verbatim on 2026-10-04 from the files named in the `##` headings, with only each comment's `# ` leader removed; the lines each file kept are not repeated here. A pointer by name was left in each file, `# Why, limits, history: rationale/derivations/plugin-craft-layer.md § <heading>`. Standing: `recorded` — no gate reads this file, and its dates, measurements and citations are as they stood on the day it moved.

## plugins/craft-layer/scripts/__tests__/craft-gates.test.sh

### 0.60.1, 2026-11-11

- The browser lookup probed bundled Chromium only, so on a machine with system Chrome 157 and no bundled build the reduced-motion controls SKIPped while `frame-time.test.sh` ran; it now uses frame-time's `how_launches` and passes `CRAFT_BROWSER_CHANNEL`. The same runner now also drives `fixture-motion-css.html` and `fixture-triggers.html` (keyboard grid, phone zoom, forced colours), each with a clean twin derived by deleting its `defect` lines.
- Coverage honesty: the old first check grepped "clears every divergence assertion", which the code no longer prints, and the second fell through to `ok` whenever any row graded, which is always once tokens resolve (accent-default-band grades on every run that gets past exit 2). The first now asserts the coverage line counts the printed rows and the green names the graded count; a mutated terminator printing "clears every divergence assertion" fails it. The second is deleted: its all-SKIP shape is unreachable.
- New divergence cases for the band in OKLCH, the run log's own row, poster-first on a motion element, the eyebrow row and the docs' `Voice:` examples. Each failed against the pre-change `divergence.mjs`, `gates.spec.ts` and docs (28 failures), except the own-stamp hue-repeat case, which guards the re-run and passed before too.


### Header

```text
Tests plugins/craft-layer/template/craft-gates/divergence.mjs and contrast.mjs,
and gates.spec.ts's reduced-motion block when a local Playwright can run it.

Picked up automatically by the repo's "Plugin author-time lint + harness tests"
CI step, which globs plugins/*/scripts/__tests__/*.test.sh.

WHY THIS FILE EXISTS. craft-layer shipped 1,321 lines of gate code and seven
control fixtures with nothing that ran them. The gates were `recorded` tier
wearing a `gate` badge — the exact failure CLAUDE.md's has-teeth convention
forbids, in the plugin whose own doctrine names it. Every fixture pair below
was authored as a control (defective / clean, same copy, one variable changed)
and then verified BY HAND, once, by whoever wrote it. This makes them execute.

Seven sections:
The fixtures live HERE, beside this harness, not in template/craft-gates/. They
are this file's inputs and nothing else reads them, so shipping 64K of them to
every installer inside the directory commands/audit.md says to run from — and
never to copy — bought nobody anything (moved 2026-09-22).

  1. FIXTURE CONTROLS — each defective fixture must FAIL the check it was
     built to trip, and its clean twin must PASS. A gate that greens both is
     measuring nothing; a gate that reds both is a gate nobody will keep on.
  2. COVERAGE HONESTY — the terminator must not print an unqualified green
     when every assertion SKIPped. This is the assertion that would have
     caught the "OK: the build clears every divergence assertion" printed over
     1-of-9 graded.
  3. NOT-MEASURED — a missing token source must exit 2, per the file's own
     header contract. contrast.mjs must not print a green having resolved
     zero pairings.
  4. FAIL-OPEN / HYGIENE — the gates must not write into the project they
     measure, and must not crash on absent optional artifacts.
  5. REDUCED-MOTION RUNTIME — the JS/canvas/smooth-scroll/video half of the
     reduced-motion trigger, run through Playwright against fixture-motion-*.
     Needs a local Playwright; without one it prints SKIP and runs nothing.
  6. TYPE CHECK — gates.spec.ts under `tsc --strict`, when a local typescript and
     Playwright's types are found; SKIP otherwise.
  7. CONCEPT-DECK WORKED DRAW (added 2026-10-15) — concept-deck.md's example
     must still compute against the deck: each n is its axis's option count,
     each index and carry is the arithmetic, each named option sits at that
     index, the seed is the stated cksum and the lens is that index of
     creative-director's list. A synthetic deck whose Axis 4 gained an option
     must fail it. Before this, an axis gaining an option left the example
     teaching the wrong draw with every gate green. It checks the example only,
     never that a run drew correctly.

The harness snapshots `git status --porcelain` before and after and asserts it
is byte-identical: these gates read a build tree, and proving they only read is
part of the test.
```

### Section banners

```text
---------------------------------------------------------------------------
1. FIXTURE CONTROLS
---------------------------------------------------------------------------
---------------------------------------------------------------------------
2. COVERAGE HONESTY
---------------------------------------------------------------------------
---------------------------------------------------------------------------
3. NOT-MEASURED
---------------------------------------------------------------------------
---------------------------------------------------------------------------
4. FAIL-OPEN / HYGIENE
---------------------------------------------------------------------------
---------------------------------------------------------------------------
5. REDUCED-MOTION RUNTIME CONTROLS (needs a browser; SKIPs without one)
---------------------------------------------------------------------------
---------------------------------------------------------------------------
6. TYPE CHECK (needs typescript locally; SKIPs without it)
---------------------------------------------------------------------------
---------------------------------------------------------------------------
```

### write_tokens

```text
A token source that resolves, so token-dependent assertions do not short out
the run before the check under test is reached.
```

### run_divergence

Editor's note (2026-10-04): stale as moved — the function prints the report first and its `EXIT=` line last.

```text
Run divergence.mjs inside a disposable project root. Echoes exit code on the
first line, then the full report, so callers can assert on both.
```

### composition-shape

```text
composition-shape: the defective fixture must FAIL, its clean twin must PASS.
These two differ ONLY in spatial structure — same six sections, same copy — so
a gate that returns the same verdict for both has stopped measuring shape.
The defective shape fixture must make the RUN fail, not merely report a FAIL
row. A gate whose failing assertion still exits 0 cannot block anything.
```

### spine-register

```text
spine-register: the defective fixture answers the buyer-facing spine slots in
an integrator's register and must FAIL; the clean twin and the false-positive
control must both PASS. The falsepos fixture is the important one — a register
check that fires on a correct limits list teaches builds to strip the very
concreteness the offer contract asks for.
The regions line is COMMA-separated and its anchors are the fixture's own
element ids, which differ between the two shapes — the register pair answers
the buyer slots inside `hero` and `status-quo`, the false-positive control
names them directly. Getting this wrong SKIPs the check, which is why the
SKIP branch below is reported as a failure rather than tolerated.
spine-register needs the build task's `Spine regions:` line to know which
region answers which slot; without it the check SKIPs and measures nothing.
A SKIP here is not a pass — it is the check declining to measure. Report it
as the coverage failure it is, with the reason the gate gave.
```

### emoji-as-icon

```text
emoji-as-icon: pictographs standing in for the icon system. The pair differs
only in icon treatment (emoji vs a decided SVG system); both carry the ™ and
© marks every real page ships, which must never fire. The falsepos control's
only pictographs sit inside a customer's quoted testimonial plus a ☎︎ the
author explicitly rendered text-style — a gate that fires on those grades
the customer's voice and the legal line, not the build's icon decision.
...and a waived build must report WAIVED, not FAIL — the new assertions ride
the same waiver lane as every other one, and this is the control that proves
the lane is actually connected.
```

### copy-register

```text
copy-register: the machine-copy lexicon. The pair shares product, facts and
prices; only the register differs. The clean control carries "seamless" as a
lone adjective on purpose — the check is multi-word phrases only, and firing
on a single word would turn it into a vocabulary ban.
```

### voice-contract

```text
voice-contract: the four states, in the order they cost. No build task is a
SKIP (a build is never failed for not saving a file); a build task that EXISTS
and omits the line is the finding; a line with no NEVER has no machine-readable
half; a line with NEVERs passes and hands those literals to copy-register.
...and the NEVER literals must actually reach copy-register. A `Voice:` line the
gate parses and then never grades against is the same shape as the frozen
lexicon this pair replaced: a rule recorded, read by nothing.
The control: same page, same line, the banned string rewritten. Both must clear.
```

### Chrome rows

```text
The three MECHANICAL chrome rows the registry's own note names — the ALL-CAPS
eyebrow, the middle-dot meta string and the trailing arrow. Before they were
lexicon rows, a page reproducing nine registry entries verbatim cleared every
assertion the gate could grade. The clean twin is the false-positive control
and the important half: ONE arrow, ONE middle dot, sentence-case labels. A
`min`-less pattern reds it, and a red control is a gate nobody keeps on.
...and all three must be named, not just whichever fires first. A loader that
reads one row of three is the defect this replaced, one level down.
```

### The live registry

```text
THE LOADER READS THE REGISTRY, not a frozen copy of it. This is the assertion
that would have caught the original finding: the lexicon was six phrases frozen
into the script beside a 13,951-char registry it never opened. With the plugin
root set the run must say `live registry`, and the pattern count must equal the
rows the reference actually carries — a silent fallback to the snapshot reads
identical in every other line of the report.
The live-only rows (added to the registry after the frozen snapshot) are graded by
nothing above: run_divergence runs without the plugin root, so every other fixture
reads the snapshot. This pair runs LIVE. The defective page must name all three
corpus rows; the clean twin carries each row's false positive — "Agentic" opening a
long sentence, humans and agents in one line but not the formula, design engineers
outside the registry headline — and must PASS.
```

### font-anti-corpus

```text
font-anti-corpus must see the family however the project declares it. The two
forms below are the ones the check was blind to: Tailwind v4 emits no
`font-family` line at all, and `font-family: var(--font-sans)` hides the name
behind an indirection. Both used to record "no non-generic font declared" —
so the way to pass the type gate was to never choose a typeface.
A build that declares no typeface at all still SKIPs — that is honest, and the
coverage line is what stops it reading as a pass.
```

### utility-palette and utility-font

```text
utility-palette / utility-font: the Tailwind/JSX blind spot. The palette and
the type reach the page through `className` strings and a font import, so the
two token-reading assertions never see them. The defective fixture below is the
case that used to print "OK: the build clears the N divergence assertion(s)
that could be graded" — which is why this control also asserts that
accent-default-band still PASSes and font-anti-corpus still SKIPs on it. If a
later change makes those two catch this page, this block should be revisited,
not deleted: two assertions reporting the same finding twice is its own defect.
a cleanly derived green accent token no element references
The clean twin: same page, same sections, same shape — a derived green applied
through arbitrary values and a family with an argument behind it. The chart
hexes are the false-positive control on the hue path: legitimate colour outside
the band must never register.
The false-positive guard: a brand that genuinely IS violet, says so in a
waiver, and ships a chart series carrying legitimate hex. It must come out
WAIVED rather than FAIL, and the run must still exit 0 — a gate that cannot be
waived by a build with a reason is a gate that gets switched off.
The hex path, on its own, with no named utility to carry the verdict. It fires
only where sRGB and oklch agree about the band — Tailwind's indigo/violet/purple
hexes read 238.7-270.7 in their OWN space, below the 275 floor, so #d946ef is
what proves this path is wired. That gap is stated in divergence.mjs's residuals
rather than papered over here.
```

### Coverage honesty

```text
Every run states coverage, and a mostly-skipped run must not read as a clean
sweep. This is the exact regression: 1-of-8 graded printed the same
"OK: the build clears every divergence assertion" as 8-of-8.
A run in which every assertion SKIPped must not print an unqualified green.
This is the regression that let a build with no craft artifacts and a default
font stack read as "clears every divergence assertion".
```

### Not measured

```text
Missing token source must exit 2, per divergence.mjs's own header contract:
"A gate whose whole subject is 'the build defaulted' cannot treat 'I could not
find the build' as a pass."
contrast.mjs must not report a green having resolved zero pairings. A contrast
gate that measures nothing and prints "every pairing clears its threshold" is
worse than no gate: gates.spec.ts switches axe's own color-contrast rule off
and names this file the gate of record.
...and it MUST resolve a real shadcn token set. The PAIRS table is written in
theming-system's role vocabulary; every shadcn build names the same roles
`--foreground`/`--background`/`--primary`. Before the aliases, all 44 pairings
missed and the gate printed OK over a build it had read no colour from.
```

### Fail-open and hygiene

```text
Optional artifacts absent must not crash the gate (exit 0/1/2 are all verdicts;
anything else is a stack trace reaching the user).
The gates must never write into the tree they measure.
```

### Reduced-motion runtime controls

```text
gates.spec.ts's reduced-motion block, run for real — the shipped spec, the
shipped config, Playwright's own runner — against three fixtures that are ONE
page differing in ONE line. The JS twin must fail the JS and smooth-scroll
tests, the canvas twin the canvas test, the clean twin nothing, and each
failure must NAME the element that moved: a red for the wrong reason proves
as little as a green.

No network, so nothing is installed. A Playwright is looked for where one
already lives — $CRAFT_GATES_PLAYWRIGHT (a node_modules dir holding
`playwright`), then the npx cache `npx playwright …` leaves behind — and the
first whose Chromium actually LAUNCHES wins. None → one SKIP line naming what
is missing, and the sections above still count. CI installs no Playwright, so
there this section SKIPs: the proof is local, and the line says so.
The spec imports @playwright/test and @axe-core/playwright by bare name, so
hand it a NODE_PATH holding both. The runner and the spec must share ONE
Playwright instance, hence the shim onto the same package the CLI is from.
axe never runs under --grep, so a stub that refuses construction stands in.
...and for the RIGHT reason: each defective twin's failure names its mover
IN THE CHANNEL THAT SHOULD SEE IT. `#waapi` also moves its computed
transform, so a bare name match would stay green with the WAAPI channel
switched off — each pattern below is that channel's own line shape.
The video twin's "Display", "Google Play" and "Replay" buttons must not read as a
pause control, and the clip inside the open shadow root must be found at all.
```

### Type check

```text
gates.spec.ts runs inside the crafted project, whose tsconfig is often `strict`; a spec
that fails there is a gate the project's own typecheck step reports as broken. Same
lookup as section 5, for a node_modules holding typescript, @playwright/test and
@types/node. axe is stubbed to the three calls the spec makes.
```

## plugins/craft-layer/scripts/__tests__/technique-fingerprint.test.sh

### Header

```text
Offline tests for technique-fingerprint.py — the stack and motion detector the
design-research method runs per motion reference (mining-method.md §2a).

Every fixture is a saved page written into a temp dir and read through --file,
so nothing here touches the network. --file resolves each asset URL by PATH
under the page's directory and ignores the host, which is what makes the
first-party rule testable: a third-party asset sits on disk beside the page,
and the only thing keeping it out of the report is the rule under test.

Picked up by the repo's "Plugin author-time lint + harness tests" CI step,
which globs plugins/*/scripts/__tests__/*.test.sh.
```

### FILL

```text
The homepage must clear the 500-byte shell threshold, so every page carries
this paragraph of real-looking copy.
```

### Case 12: the per-fetch deadline

```text
    A local server drips a byte-sized chunk every 0.1 s for 6 s; urllib's timeout is per
    socket read and never fires, so only the deadline can end the read at ~1 s.
...and an ordinary Content-Length body still reads whole: http.client closes the socket
the moment the length is consumed, so the deadline loop must not touch it again.
```

## plugins/craft-layer/template/craft-gates/divergence.mjs

### 0.60.1, 2026-11-11 — what a review observed, and what changed

- **Band in OKLCH for every notation.** Probes: `--primary: #6366f1` printed PASS "239° blue", `hsl(258 90% 66%)` PASS "258° blue", `#d946ef` FAIL "292.2° violet"; in OKLCH they are 277.1°, 292.2° and 322.1°. A shadcn v3 triplet `243 75% 59%` exited 2 ("no parseable accent"). `toHue` (sRGB/HSL hue) is gone; `toOklch` reads oklch, hex (3/4/6/8 digits), `rgb()`, `hsl()` and a bare triplet. The DEFAULT_BAND note above ("read in the token's OWN space") and the utility-palette note ("converting hex to oklch would change verdicts for every existing build ... stated here rather than done quietly") are superseded: it is now done, and said in the CHANGELOG. Measured with the change: zinc-900 `#18181b` and the stock shadcn v4 zinc primary `oklch(0.21 0.006 285.885)` sit at 286° with chroma 0.006 and the latter already FAILed before the change; the band now skips tokens under ECHO_CHROMA_FLOOR (0.05), the floor the echo already used for a tinted neutral. DEFAULT_SWATCHES only labels the report now; all nine read 277-306° in OKLCH.
- **The run's own log row.** Probe: a log whose last row was `2026-11-08 | tide-app | blue`, no record, no stamp, a blue build: hue-repeat PASSed with the note "matched on hue family". The hue fallback in "The run's own log row" above assumed the first audit pass sees no row of its own, then applied the match on every pass; at audit time the last row is the previous run, so a back-to-back repeat was always excused. Identity is now the draw or the `Run:` stamp (slug equals `brief-slug`, the instant equals or starts with `date`); a stamp naming another project is not used. Residual: the log's `date` column is a day, so two runs of one slug on one day are not told apart without a draw.
- **poster-first.** Probe: `<section><img alt="Crew on deck"><canvas id="hero-scene">` SKIPped ("carries no video, canvas or 3D element"): the region was the canvas's own inner text. Every hero id/class is now read, and one on a motion element is graded in its enclosing element (`enclosing`, void tags skipped, at most 400 tags back).
- **The eyebrow row.** Probe: `<th>INVOICE NO</th><th>DUE DATE</th><th>NET TOTAL</th>` FAILed copy-register `[all-caps eyebrow]`. Copy inside `th`, `TableHead`, `label` and `button` no longer counts for that row; the other rows still read it. `sameness-fingerprint.md`'s "Declared limits" still says a data-table header row fires it; that stays true only for a header built from divs.


Moved verbatim on 2026-10-28, with only each comment's leader removed (`//`, `/*`, `/**`, `*/`, a ` * ` gutter, and the continuation indent). `/craft-layer:audit` runs this file from the plugin against the user's project (`commands/audit.md` step 4, never a vendored copy); the file keeps a one-line form of each block where a reader needs it, and nothing where the code says it.

### Header

```text
Craft audit — the anti-attractor divergence gate.
---------------------------------------------------------------------------
Every other craft judgement except contrast and axe is prose graded by a
reading agent, so "do not land on the model's default" has been advice. This
script is the teeth: it reads the shipped token source, the project's run log
and the run's recorded deck draw, and EXITS NON-ZERO when the build landed on
the category default or repeated its own last five runs.

Run from the project root:

    node scripts/divergence.mjs

MISSING TOKEN SOURCE EXITS NON-ZERO — the deliberate divergence from its
sibling `contrast.mjs`, which prints `not measured (token missing)` and exits
0. That precedent is right for a per-pairing check inside a file that was
found; it is wrong here. A gate whose whole subject is "the build defaulted"
cannot treat "I could not find the build" as a pass: a silent pass on a
missing or unparseable file is exactly the failure teeth exist to end. If the
token source lives somewhere unusual, point `CRAFT_TOKEN_SOURCE` at it.

Environment:
  CRAFT_TOKEN_SOURCE       explicit path to the CSS holding the tokens
  CLAUDE_PLUGIN_ROOT       craft-layer's root; makes the anti-corpus LIVE
  CRAFT_CONTRACT           explicit path to the persisted offer contract
  CRAFT_DIVERGENCE_RECORD  explicit path to the persisted divergence record
  CRAFT_BUILD_TASK         explicit path to the persisted build task
  CRAFT_CONTENT_SOURCE     explicit path to the persisted content source

Exit codes: 0 clean · 1 one or more assertions failed · 2 not measured.
```

### Section banners

```text
------------------------------------------------------------- anti-corpus
------------------------------------------------------------ token source
------------------------------------------------------------ hue plumbing
--------------------------------------------------------------- run log
------------------------------------------------- contract + deck record
--------------------------------------------------------------- waivers
--------------------------------------------------------- spine register
------------------------------------------------------- composition shape
---------------------------------------------------------- voice contract
---------------------------------------------------- copy-half fingerprint
------------------------------------------------ utility-layer fingerprint
------------------------------------------------------------------ run
--------------------------------------------------------------- run stamp
(i) accent hue inside the category-default band -------------------------
(ii) accent hue repeats one of the last 5 runs --------------------------
(iii) a shipped family is an anti-corpus entry --------------------------
(iv) a shipped family repeats one of the last 5 runs --------------------
(v) the recorded draw differs on fewer than 3 of 5 axes -----------------
------------------------------------------------------------- report
```

### SNAPSHOT

```text
Embedded fallback ONLY. The registry is refreshed per craft-layer release and
"never refreshing" is one of its own anti-patterns, so a copy frozen into a
template would silently freeze the gate at this date. Both the source used and
its date are printed on every run so a stale snapshot is visible, never
assumed.
```

### DEFAULT_BAND

```text
The category-default accent band. Violet/indigo is the hue generated pages
converged on; it does not age out on the recency window (see the registry's
category-default note). Angles are read in the token's OWN space — 275-315
covers indigo-to-violet in oklch and violet-to-purple in hsl/hex, which is
the same tell either way.
```

### corpusDate

```text
A corpus's OWN freshness stamp — its `verified:` line — never the file's mtime.
mtime is the date the BYTES last moved, which is not the date a human last
reviewed the list: on the shipped tree it printed 2026-09-16 for a corpus whose
own text says `Last verified: 2026-07-26`, overstating freshness by 52 days, and
in a fresh clone it prints the clone date for every corpus ever written. That
number is the only thing a reader has to decide whether to trust the gate.

A corpus carrying no stamp is reported as unstamped rather than handed a date it
never claimed. LIMIT: this proves the file SAYS it was verified then — nothing
here can check that it was, and a stamp nobody updates ages silently.
```

### toChroma

```text
How saturated is this colour, on a 0..1 scale comparable across notations? Only used to
pick the most chromatic token when no accent is named — precision matters less than
ranking the same set the same way every run.
```

### toOklch

```text
oklch() / hsl() / #rrggbb -> { c, h } in OKLCH, h null when achromatic; null when unparsed.
Unlike toHue, one space for every notation, so a hex brand echo and an oklch token compare.
```

### readAccents: the fallback

```text
NAME-BASED RESOLUTION IS NOT ENOUGH. A build whose colour system is value-driven and
hue-flat — one hue, hierarchy from lightness alone — has no accent to name, so it
names its tokens by ROLE instead (paper / ink / rule / overlap). Resolving only by
name reports such a build `not measured`, which this gate treats as a failure, so a
legitimately achromatic design fails by construction and cannot pass however correct
it is. That is the same defect shape as failing a brand-echo build for repeating its
own brand.

Fall back to the most chromatic declared token: whatever hue the system is built on
is the hue worth testing against the category defaults, whether or not anyone called
it an accent. Reported as a fallback so the resolution is never silent.
```

### readFamilies

```text
Every non-generic family named by font-family:, a Tailwind v4 `--font-*`
theme variable, or @font-face in the given CSS.

READS THE TWO FORMS IT USED TO MISS. Matching only literal `font-family:`
made this gate blind on the two setups the anti-corpus most wants to catch:
Tailwind v4 declares the stack as `@theme { --font-sans: Inter, … }` and
never emits a `font-family` line at all, and a project that writes
`font-family: var(--font-sans)` hid the family behind an indirection the old
loop skipped by name. Both recorded SKIP — "no non-generic font declared" —
which the terminator then folded into a green. So the plugin's most-quoted
anti-sameness claim had no teeth in exactly the stack it ships guidance for,
and the way to pass the font gate was to never choose a typeface.
```

### readFamilies: var() indirection

```text
Resolve custom-property indirection first, so `font-family: var(--font-sans)`
is read as whatever --font-sans holds.
```

### readRunLog

```text
Last 5 rows of the seven-column log. A malformed log is EMPTY, never fatal.

PARTIAL malformation is the case worth being loud about. A wholly-unreadable log
already warns, but a log where only SOME rows are hand-edited used to be read
partially and silently — the gate then ran against a quietly truncated history
while craft.md and the README both promise "treated as EMPTY and warned about".
Every dropped row is now counted and reported.

Widths: rows are matched against the HEADER's width when a header is present,
falling back to COLUMNS. Cells map POSITIONALLY, so a column inserted anywhere
but the end of the row shifts every older row's values into the wrong keys —
which reads as a PASS on garbage rather than a skip. New columns are
append-only, and a row wider than its header is reported rather than trusted.
```

### ARTIFACT_PATHS

```text
The candidate list per artifact, in precedence order. Held in ONE table because
the stamp assertion below needs the whole list — the extra candidates are the
ambiguity it reports — while every other reader wants only the first that
exists. Env vars are read per call, so a test can set one between runs.
```

### ECHO_CHROMA_FLOOR

```text
Under 0.05 OKLCH chroma an echoed colour is a tinted neutral ink, not an accent: Tailwind's
slate-900 #0f172a measures 0.040 and gray-900 0.032, a muted brand violet #6b5b95 0.091.
```

### echoNames

```text
What a `Brand echo:` value names: its accent colours as OKLCH hues, and the text outside
parentheses as where a shipped family must appear whole-word. Misses: 3-digit hex and named
colours are not read; a family that is a whole word of a longer named one ("Inter" in
"Inter Display") counts as named, and so does one named outside parentheses in a negation
("not Inter"); and a Tailwind colour utility is read at its family's 500-step hue, so a
violet echo also covers `purple-*`, 11° away.
```

### echoesHue

```text
15°, the hue-repeat window, because a kept brand ships as a ramp of tokens around one hue.
Takes an OKLCH hue.
```

### spine-register

```text
THE BUYER'S QUESTION, ANSWERED IN AN INTEGRATOR'S VOICE.

The offer-spine gate checks each slot is PRESENT. A build once answered all
eight — and answered them with `POST /api/task`, a bearer-token scope, a
`workspace_id` global scope and a 403 body. Every gate reported green; a human
read the page and found API documentation wearing a landing page's clothes.

Only the three BUYER slots are graded — plain-what, audience, problem. Method
disclosure inside `how it works` and `objection` is where the offer contract
ROUTES spec detail, and a limits list is SUPPOSED to be concrete, so a
whole-page grep is the blunt version of this check: it fires on correct pages,
teaches builders to strip real detail, and gets waived into silence.

Scoping it needs a slot -> region mapping, which is why this reads
`craft/build-task.md`'s `Spine regions:` line. Mapping, corpus and declared
limits: skills/creative-direction/references/register-corpus.md

`fixture-register.html` and `fixture-register-clean.html` (in this plugin's
`scripts/__tests__/fixtures/`, with the harness that runs them) are the pair
that proves this fails for the right reason: same product, same facts, same
endpoints and the same limits list — only the register of the three buyer
slots differs. The clean one MUST pass; a run that fails it has become the
whole-page grep. `fixture-register-falsepos.html` is the third of the set: a
correct buyer page whose copy happens to carry `401(k)`, `429 teams` and
`Suite 502`, with every buyer anchor on a TEXT-ONLY leaf. It must pass, and it
must report all three slots CHECKED rather than unreadable.

Point a scratch project at each in turn with a build task carrying, ON ONE LINE
AND NEVER WRAPPED (this parser reads the line the key is on and nothing else):

Spine regions: plain-what=#hero, audience=#hero, problem=#status-quo, how-it-works=#method, price=#pricing, proof=#proof, objection=#limits, cta=#hero
```

### loadRegisterCorpus

```text
The corpus, LIVE from the reference when the plugin root is known. Same
contract as the anti-corpus above: source and date are printed every run, so a
frozen snapshot is visible rather than assumed.
```

### readSpineRegions: the key forms

```text
Accept the bare, list-marker AND heading forms. A build task writes six lines and
two are machine-parsed — this one and `Voice:` — so heading form works for both.
A task whose lines are formatted consistently as `## <key>:` therefore had five live
lines and one silently dead one, reported as a SKIP that reads like "nothing to
check". Found on a live run, by nobody's review.
```

### regionFor

```text
The element carrying `id="<anchor>"`, bounded by tag balance on its own tag
name. Bounding matters more than it looks: without it the region runs to the
end of the file and swallows the `how it works` section, which is the blunt
whole-page grep this gate exists to NOT be.
```

### COPY_ATTR: no data-*

```text
`data-*` IS DELIBERATELY ABSENT, and this is the one place this gate reads less
than the banned-vocabulary gate does. That gate looks for literal terms a human
chose, so a `data-` string is worth checking. This one greps for the SHAPE of
code — `\w+_id`, a status number, a route — and `data-testid="task_id"`,
`data-state`, `data-slot` are made of exactly that shape while being code hooks
no reader ever sees. Including them would fire on correct pages, which is the
anti-pattern register-corpus.md names. Stated in its declared limits.
```

### copyChunks

```text
What a READER sees, approximated from source exactly as the banned-vocabulary
gate defines rendered content: text between tags, copy attributes, and quoted
values of copy-bearing keys. CODE IS NOT COPY — an import path, a
`fetch('/api/…')` argument, a `className` and an `href` never reach this list,
which is what keeps a hero with a working signup form out of the findings.

`isCopy` is a PARAMETER with the letter test as its default because the
emoji-as-icon assertion below needs the opposite blindness fixed: an
icon-only leaf — `<div>🚀</div>` — holds no letter at all, and that is the
exact shape an emoji icon ships in.
```

### copyChunks: the leading text run

```text
THE LEADING TEXT RUN, before the first child tag — and the whole of a text-only
leaf, which has no child tag at all. Starting the walk at the first `<` skipped
both: `<h1 id="plain-what">POST /api/task <span>now</span></h1>` graded only
"now", and `<h1 id="plain-what">POST /api/task</h1>` produced ZERO chunks and was
reported as "an element holding no copy" — telling the builder to move the id
onto the element holding the copy, which is where they had already put it, and
craft.md step 6 instructs them to.

WHY THE TEST IS `\p{L}` AND NEVER `[A-Za-z]`. It asks one question — is this run
TEXT rather than whitespace and punctuation — and Latin is not the only script
that answers yes. Under `[A-Za-z]` an entire Hebrew, Arabic, Cyrillic, Greek,
CJK, Thai or Devanagari page has NO copy anywhere: every buyer region reports
"holding no copy", spine-register degrades to SKIP across the whole spine, and
the message instructs the builder to move an id that was already right. Worse,
the regions that DO appear to hold copy are the ones whose slice happens to
contain a JSX identifier — `{ITEMS.map(({ title, body }) => (` — so the gate
grades JavaScript and ignores the prose. A Hebrew run found exactly that.
```

### composition-shape

```text
THE AXIS NOBODY WAS CHECKING.

The deck draws FIVE axes and four of them land somewhere a gate can see:
colour behaviour has accent-default-band and hue-repeat, type role has
font-anti-corpus and font-repeat, motion role is the craft-reviewer's job,
graphic-system class is a `maximal` reach floor. Axis 1 — COMPOSITION
STRATEGY — had nothing, and draw-repeat does not close that hole: it grades
the recorded draw STRING against the run history, so it proves the words are
new and never that the page was built the way they say.

The failure that produced this check: a run drew "Placed clusters" — discrete
positioned groups on an open canvas instead of a running flow — and shipped
`mx-auto max-w-5xl` eleven times in a running flow, which is "Centred spine",
a DIFFERENT option on the same axis. Every assertion passed. The one axis with
no gate was the one that collapsed, and it collapsed to the shape a model
reaches for when nothing argues otherwise: one measure, no exceptions. The
reviewer's words for it were "it looks like a blog post".

SO THIS MEASURES SHAPE, NOT COMPLIANCE. It deliberately does NOT parse the
drawn option and hunt for that option's signature: eight options would need
eight signature tables, each one a fresh way to be wrong, and a wrong
signature table fails correct pages. It asks the blunter question the failure
actually poses — did this page commit to ANY spatial structure at all?

Two conditions, and it bites only when BOTH hold, so a build with real
structure ANYWHERE clears it:

  1. ONE MEASURE — the dominant `mx-auto max-w-*` container accounts for 70%+
     of all such containers. A page of full-bleed panels or an asymmetric
     split does not read this way; a stacked document does.
  2. NO ESCAPES — positioned, spanning and bleeding elements number fewer than
     one per two sections. Layered depth, off-axis fields and placed clusters
     all REQUIRE these; a running flow uses none.

Vertical rhythm is measured and REPORTED but is not a fail condition. On the
page that motivated this check the rhythm was the weakest of the three signals
(py-12/20/28, three values, 67% dominant) while the page was unmistakably one
shape — rhythm variety is cheap and buys no structure, so gating on it would
have taught builders to sprinkle padding values.

A PAGE WITH NO FIXED MEASURE AT ALL PASSES, and says why: zero `mx-auto
max-w-*` containers is the opposite of this failure, not a severe case of it.

A CENTRED SPINE IS A LEGITIMATE DRAW AND THIS GATE FAILS IT. That is on
purpose, and it is what the waiver lane is for — draw the axis, build the
spine, write the waiver with the reason. What must never happen silently is
the page that never decided.
```

### NOT_THE_PAGE

```text
THE PAGE, NOT THE HARNESS. `sourceFiles()` walks everything shipped, which is
right for the register gate — copy is copy wherever it lives — and wrong here.
A Playwright spec that ASSERTS on layout quotes every utility this check
counts, so the first run of this gate scored the test file at 8 escapes and
PASSED the very page it was written to catch. Tests, stories, scripts and
config describe the page; they are not it.
```

### compositionShape: escapes

```text
Escapes are counted ONLY inside class strings. Counting them file-wide
scores the word "absolute" in a prose comment as spatial structure —
which is how a page carrying one positioned element reported four.
```

### compositionShape: rhythm

```text
Only SECTION-scale padding. `py-2` is a button and `py-4` is a nav row;
counting them reports a rhythm variety the page's structure never had.
```

### voice-contract

```text
THE PRODUCT-SPECIFIC HALF OF THE COPY GRADE.

`copy-register` below grades a CATEGORY list — phrases any generated page
reaches for. It cannot know that THIS product does not say "everything you
need", because that is a concept decision and not a category default. The
concept records it on `craft/build-task.md`'s `Voice:` line as
`NEVER "<literal>"` items, and those literals join the lexicon for this run.

Standing, split on purpose (references/voice-contract.md carries the table):
  - the LINE's presence, and that it carries at least one NEVER, is this
    assertion — a GATE, exit 1.
  - the NEVER literals in shipped copy are graded by `copy-register` — a GATE.
  - the voice ITSELF — person, sentence band, what it does with fragments —
    is the craft-reviewer's, agent-graded. Nothing here counts a sentence.

NO BUILD TASK AT ALL IS A SKIP, never a FAIL: a build is never failed for not
having saved a file, the same rule spine-register and craft-stamp ride. A
build task that EXISTS and omits the line is the finding — that is a resolved
artifact missing a line the flow's own step 5 owes it, which is an ungraded
gate wearing a green rather than a run that never started.
```

### readVoice: the key forms

```text
Same tolerant key shape as `Spine regions:` — bare, list-marker and heading
forms all resolve, because a task whose five lines are formatted as
`## <key>:` had four live lines and one silently dead one.
```

### emoji-as-icon and copy-register

```text
THE COPY HALF OF THE FINGERPRINT — MECHANICAL SUBSET ONLY.

The sameness registry carries a copy register (sameness-fingerprint.md,
"Recurring copy register"): the machine-copy lexicon a reader identifies as
generated in one line, the way the violet gradient is identified in one
glance. Most of that section is register and cadence — the craft-reviewer's
territory, agent-graded. Two tells are mechanical, and a check a machine can
run is never left to a judgement:

  emoji-as-icon — pictographs standing in for the icon system. 🚀 in a
      heading means no icon decision was made, and it is the single fastest
      visual identifier of a generated page.
  copy-register — the multi-word machine-copy phrases. MULTI-WORD ON
      PURPOSE: "supercharge your" is a verdict, while "seamless" alone is a
      word honest copy is allowed to use — a single-word list fires on
      correct pages, which is the anti-pattern register-corpus.md names.

Both read the reader-visible copy the spine-register assertion reads
(copyChunks), across the whole PAGE rather than a mapped region — a
pictograph or a lexicon phrase is a tell wherever it lands. The harness is
excluded the way composition-shape excludes it: a spec asserting a phrase is
banned QUOTES the phrase, and grading the quote fails the test that guards
the page. Both are waivable with a reason, the same lane as every assertion.
```

### COPY_SNAPSHOT

```text
FROZEN FALLBACK ONLY. The live list is the registry's `copy-lexicon` block in
sameness-fingerprint.md — same contract as the anti-corpus and the register
corpus above: source, kind and date are printed every run, so a snapshot in use
is visible rather than assumed. A frozen copy of a list whose own first
anti-pattern is "never refreshing" freezes the gate at this date, which is why
the live read is the default and this is the fallback.

Rows are `label :: flags :: min :: pattern`. `min` is how many DISTINCT copy
chunks must match before the label is a finding, and it is what lets the three
mechanical chrome rows ride here at all: the registry says the eyebrow sits
"above every heading" and the arrow is "appended to every link", so repetition
is the tell and one honest `Read more ->` is not. Same judgement as the
multi-word rule beside it — a row that fires on correct pages is waived into
silence within one run.
```

### loadCopyLexicon

```text
The copy lexicon, LIVE from the registry when the plugin root is known. Reads
the same `label :: flags :: min :: pattern` rows the reference documents, so
adding a mechanical row there arms it here with no code change — the defect
this replaced was a frozen six-phrase list beside a registry of 13,951
characters, of which the gate read 1,683.
```

### TEXT_MARKS

```text
Text-default pictographs prose legitimately carries — the legal marks — plus
anything the author explicitly rendered text-style with U+FE0E. Keycap
digits (#️⃣, 3️⃣) never match at all: their base characters carry the Emoji
property, not Extended_Pictographic, so they need no exclusion row here.
```

### QUOTED_RE

```text
A QUOTED VOICE IS NOT THE BUILD'S ICON SYSTEM. An emoji inside a
<blockquote> or <q> is the customer's own register — testimonial content the
content-fidelity gate wants reproduced verbatim — so quoted subtrees are
blanked before extraction. An emoji the BUILD authored into a heading or a
feature row is the finding.
```

### pageCopy

```text
Shipped page source with its text, harness excluded, one read for both
copy-half assertions.
```

### copyRegister: the run's NEVERs

```text
The run's own NEVERs ride the category lexicon as extra rows — same chunks,
same waiver lane, same one-row-per-label reporting. Whitespace is relaxed so a
literal that wrapped in the markup still matches.
```

### copyRegister: a phrase across lines

```text
A phrase can span a source line break; collapse it or the one-row
reporting shape gains a literal newline.
```

### copyRegister: repetition rows

```text
A row whose `min` is above 1 is a REPETITION tell, so it becomes a finding
only once that many distinct chunks carry it — see the lexicon block's own
note. Counted across the whole page set, because "on every heading" is a page
property and a build that splits its sections across files has not stopped
doing it.
```

### utility-palette and utility-font

```text
THE HALF OF THE FINGERPRINT THAT NEVER REACHES THE STYLESHEET.

Standing: GATE. Both assertions below FAIL the run (exit 1) and both are
waivable through `.craft-layer/waivers.json` with a reason — the same lane
every other assertion in this file rides.

`accent-default-band` decides the category-default hue by reading CSS custom
properties and nothing else (readAccents, above), and `font-anti-corpus` reads
families out of the token stylesheet plus its siblings. On a Tailwind/JSX build
neither the palette nor the type passes through either input: the hue arrives
as `from-indigo-500 via-purple-500 to-violet-600` inside a `className`, and the
family arrives as `import { Inter } from 'next/font/google'`. So both
assertions returned green on a page that IS the fingerprint — a violet gradient
hero set in Inter, over a `src/index.css` whose cleanly derived accent token no
element ever referenced — and the terminator printed "OK: the build clears the
N divergence assertion(s) that could be graded". That is the has-teeth
over-claim this repo's convention forbids, printed by the file that calls
itself the teeth.

These read SOURCE only, so like the register / shape / copy assertions they run
BEFORE the token resolution and their verdicts survive an exit-2 run. That
ordering is load-bearing rather than tidy here: the build most likely to ship
its palette in class strings is the same build least likely to have a token
stylesheet this gate can find.

WHAT THESE DO NOT CATCH — named, not implied:

 - THEY NEVER RUN ON `/ui-ux:build`. divergence.mjs has exactly ONE call
   site: `/craft-layer:audit` step 4. A `/craft-layer:craft` run reaches it
   only by calling that command at its step 7, which explicitly forbids
   running the gates itself. Meanwhile ui-ux's `build.md:75` calls itself the most reachable UI entry
   point in this marketplace. The most-used way into a UI is the one path this
   gate has never been on.
 - THEY COUNT A HUE AND A FAMILY, NOT A COMPOSITION. Three equal cards, the
   ribbon on the middle one, the centred hero: all uncounted. `text-center` is
   read here as context and never as a finding, and `composition-shape` above
   grades a measure rather than an arrangement.
 - THEY CANNOT TELL A CHOICE FROM A DEFAULT. A legitimately violet brand and a
   third-party logo's own hex are indistinguishable from a hue reached for by
   not choosing, unless the contract's `Brand echo:` names that value. Otherwise
   that is what the waiver REASON is for.
 - THEY SAY NOTHING ABOUT COPY DEPTH OR PROP VALIDITY. Prop validity is a
   compiler's job — `tsc --noEmit` for a typed registry, `validate_usage` for
   ReUI — and copy depth is the craft-reviewer's, agent-graded.
 - A CLASS STRING THIS FILE CANNOT SEE IS NOT GRADED. CLASS_RE reads literal
   `class`/`className` values only; a list assembled in a variable or inside
   `cn(...)`, and a colour arriving through a component prop, are invisible.
 - THE HEX PATH IS READ IN THE VALUE'S OWN SPACE, exactly as
   `accent-default-band` has always read it (see DEFAULT_BAND's note above) —
   and the two spaces DISAGREE about this band. Measured: Tailwind's own
   indigo/violet/purple hexes read 238.7° (#6366f1), 258.3° (#8b5cf6) and
   270.7° (#a855f7) in sRGB, all BELOW the 275° floor, while the same swatches
   are 277.1/292.7/303.9 in oklch. So the hex path fires only where the two
   readings agree (fuchsia/magenta-side values such as #d946ef at 292.2°); the
   named-utility path catches the NAMES; the DEFAULT_SWATCHES set below catches
   those same colours written as hex. Any OTHER in-band hex is still only seen
   where the two colour spaces agree, and that residual is real.
   Re-spacing the band or converting hex to oklch would change
   `accent-default-band`'s verdicts for every existing build, so it is stated
   here rather than done quietly.
 - `utility-font` matches the anti-corpus TEXT only. The per-script Noto
   pattern (NOTO_DEFAULT, further down) belongs to `font-anti-corpus` and reads
   the stylesheet, so `font-['Noto_Sans_Hebrew']` reaching the page through a
   class string is not caught here.
```

### UTIL_FAMILY

```text
WHY EXACTLY indigo / violet / purple — DERIVED FROM DEFAULT_BAND, NOT PICKED.
Tailwind's own oklch hue angles put indigo-500 at ~277.1°, violet-500 at
~292.7° and purple-500 at ~303.9°, all three inside the 275-315° band declared
above, while the immediate neighbours fall outside it: blue-500 at ~259.8°
below and fuchsia-500 at ~322.1° above. The list is therefore auditable
against the band rather than against taste. If DEFAULT_BAND ever moves,
RE-DERIVE this list from the ramp's oklch angles — never extend it by feel.
```

### DEFAULT_SWATCHES

```text
THE HUE TEST ALONE CANNOT SEE A DEFAULT SWATCH WRITTEN AS HEX, so it is paired with a
literal set. toHue reads a hex in sRGB, where Tailwind's indigo-500 (#6366f1) is 238.7
degrees — far BELOW this band's 275 floor — while the same swatch is 277.1 in oklch,
inside it. An adversarial audit on 2026-08-18 shipped `bg-[#6366f1]` straight through
this assertion while the PASS line asserted "no in-band arbitrary hex": a gate making a
false affirmative claim, and worse, missing what the ui-ux ADVISORY catches by list.
Re-spacing the band would flip accent-default-band's verdicts for every existing build,
so the fix is to name the swatches whose two readings disagree. Steps 400/500/600 of the
three in-band families.
```

### utilityPalette: hex in a class string

```text
A hex literal inside a class attribute is BY CONSTRUCTION not a token —
the token layer is where a derived accent lives, and an arbitrary value
is the shape of skipping it. Band-gated all the same: firing on EVERY
hex would fire on a chart series and on a third-party mark's own colour,
which is the anti-pattern register-corpus.md names.
```

### FONT_ARBITRARY_RE

```text
The three ways a family reaches a Tailwind/JSX page without ever touching the
token stylesheet `font-anti-corpus` reads. Underscores are Tailwind's escape
for a space inside an arbitrary value, so `font-['Playfair_Display']` is the
family "Playfair Display"; `+` plays that role in a Google Fonts query.
```

### spineRegister: runs first

```text
The register assertion reads SOURCE + the build task and needs nothing the
token gate resolves, so it runs FIRST and its verdict survives an exit-2 run.
A page whose CSS lives somewhere unusual is not a page whose copy is unchecked.
```

### spineRegister: a partial result

```text
A CLEAN RESULT OVER PART OF THE BUYER SLOTS IS NOT A CLEAN RESULT.
Unreadable slots used to be notes only, so one of three regions resolving was
enough to PASS with two slots ungraded — a note nobody reads standing in for a
verdict. A FAIL still stands (a marker found is evidence whatever else was
missed), but a no-hit run over an incomplete set is SKIP, exactly like every
other input this gate cannot see.
```

### craft-stamp

```text
FOUR ARTIFACTS, ONE RUN — OR EVERY GATE BELOW IS GRADING SOMEONE ELSE'S BUILD.

The craft artifacts live at FIXED names so a later session can find them without
being told. That is also what lets a SECOND run in one session land on the first
run's files, and it has happened: a previous run's contract sat exactly where the
audit globs, and a person caught it rather than a gate. So every artifact opens
with an identical `Run: <instant> · <slug> · <project root>` stamp
(creative-direction/references/offer-contract.md, Part 8), and this assertion is
the scripted half of the tiebreak stated there. Three shapes fail, and each means
at least one file was left behind by an earlier run: the artifacts DISAGREE, one
is stamped to a project that is not this one, or one carries no stamp while a
sibling does. A second candidate path holding a different stamp fails too —
precedence picked one, which is not the same as deciding between them.

It never guesses a winner. No stamp anywhere is a SKIP that says so, exactly like
every other input this gate cannot see.
```

### foreignProject

```text
The stamp's third field, when it names a project that is not this one. A
non-absolute or absent field is not a mismatch — there is nothing to compare.
```

### Run order

```text
Reads SOURCE only, so like the register assertion it runs BEFORE the token
resolution below and its verdict survives an exit-2 run. A page whose CSS
lives somewhere unusual is not a page whose SHAPE goes unmeasured.
```

```text
The copy-half pair reads SOURCE only too, so it also runs ahead of the token
resolution and its verdicts survive an exit-2 run. One walk feeds both.
```

```text
Same walk, same reason: the utility-layer pair reads SOURCE only, so its
verdicts survive the exit-2 path below. A build that ships its palette in
class strings is the one most likely to have no token stylesheet at all.
```

### flushEarly

```text
Print what IS measured before a not-measured exit, so the register verdict is
never swallowed by a missing token source.
```

### The run's own log row

```text
THE RUN MUST NOT BE COMPARED AGAINST ITSELF.

craft.md appends this run's row AFTER the audit, so the first pass sees a log without
it. Every pass after that — a re-run, a CI job on a committed project, anyone typing the
command twice — sees the row this same build just wrote and fails the build for
repeating a hue it never repeated. The gate would be single-use, and worse, it would
fail hardest on projects diligent enough to keep their log.

The draw is the run's fingerprint. A LAST row whose five-axis draw equals the draw in
the current divergence record can only be this run's own record, because the draw is
written once per run and excludes what earlier rows used. Drop exactly that row, and say
so, so the exclusion is never silent.
```

```text
Draw match is the strongest signal, but a run with no persisted divergence record has
no draw to match — and that run would then fail against its own row, which is the
whole defect. Fall back to the hue family, which every logged row carries and which
the gate has already resolved for this build.
```

### NOTO_DEFAULT

```text
THE ANTI-CORPUS WAS LATIN-ONLY, SO EVERY OTHER SCRIPT HAD NO DEFAULT.

The registry names Inter and Geist — the faces a generated page reaches for
first. That list is correct and it is entirely Latin, and the matcher below
needs the shipped family name to appear IN the registry text, so no wording
in a markdown bullet can cover a family-per-script.

A Hebrew build shipped "Noto Sans Hebrew Variable" and passed clean. Noto is
Google's universal-coverage fallback set: `Noto Sans <script>` is what an
unstyled page renders in for that script, what the CLI installs, and what a
model names when asked for "a font that supports <script>". It is Inter's
exact role in every writing system Latin does not own — the category default,
arrived at by not choosing.

So the Noto rule lives in CODE rather than in the registry text, and it is a
PATTERN over the family name rather than a list, because the list would need
one row per script and would be wrong the day a script was missing.

This is waivable and often SHOULD be waived: for some scripts the quality
alternatives are few or none, and Noto is then a real choice rather than a
default. A waiver with that reason is the difference — same as a centred
spine in `composition-shape`. What must not pass silently is the build that
never looked.
```

### Coverage before verdict

```text
COVERAGE BEFORE VERDICT. Every assertion here SKIPs when its input artifact is
absent, and a build that produced no craft artifacts and declared no typeface
skips nearly all of them — so the terminator used to print the identical green
over 1-of-7 graded as over 7-of-7. That is the has-teeth over-claim this repo's
own convention forbids, printed by the file that calls itself "the teeth": the
laziest possible build read as "clears every divergence assertion", while a
build that did the work was the only one that could fail. Coverage is now
stated on every run, and the clean line says how many assertions it speaks for.
A SKIP is still not a failure — the gate genuinely cannot grade an input it was
never given — but it can no longer be silently counted as a pass.
```

### poster-first and asset-manifest (written 2026-11-09, roadmap items cl2 and cl9)

Two source-only assertions, placed with the other source-only ones so their verdicts survive an
exit-2 run on a missing token source.

`poster-first` exists because the arrival contract (`motion-tiers/references/webgl-3d.md`,
`hosted-runtimes.md` § Arrival) was prose with an agent-graded standing, and the 2026-09-26 probe
recorded there had nine of ten runs put a CSS gradient where the poster belongs. The hero is found
three ways, in order of how decided each is: the build task's `plain-what` anchor (the slot the
hero answers), a `hero` id or class, a file named for the hero. A `<video>` must carry its own
`poster` attribute; any other image in the hero does not stand in for it, because the poster is
the video's LCP and failure frame (`video.md`). A canvas, R3F `<Canvas>`, Spline, Unicorn Studio
or `<model-viewer>` passes on any still in the same hero: an `<img>`/`<picture>`/`<Image>`, a
`poster` attribute, a `*Poster`/`*Still` component (the shape a Suspense fallback takes), or a
`url()` background. A gradient matches none of those. An `<img>` whose tag says logo, icon, avatar
or badge is not a still, so a hero logo cannot pass a bare canvas.
Limits: region bounds are the tag-balance walk `regionFor` already uses (now `regionAt`, shared);
only the first `hero` id/class per file is read; a still built at runtime, or a hero component
imported from another file, is not seen; whether the still is a real frame of the scene stays
agent-graded.

Review of ff1d37fd (2026-11-09). A motion tag is read to its real end past quoted values and JSX
`{…}`: `[^>]*` had stopped at the `>` of `onCanPlay={() => …}` and lost a later `poster`. An
element is graded once by its offset in the file, because a hero class region inside a file named
for the hero had listed one `<video>` twice. A waiver names one element by kind or `<file>:<line>`
(or all with an empty value or `*`), and the rest still fail. Before, a waiver matching the first
failure's kind waived the whole check. Two review asks were weighed and not taken. First, an image
behind a hero `<video>` does not stand in for its poster: `video.md` says "always a poster", and
the poster is what shows on `NotAllowedError` and under reduced motion. Second, an `aria-hidden`
canvas is not exempt: decorative hero scenes are `aria-hidden` by the same accessibility rule
(`video.md`'s own example sets it on the hero video), so the exemption would pass the gradient
fallback this check exists to fail. A decorative overlay canvas in a hero with no still fails;
waive it by `<file>:<line>`.

`asset-manifest` gives the licence gate's completeness rule (`asset-sourcing/references/
licence-discipline.md`, items 1-3) teeth for HEAVY assets, the ones an audit can least afford to
miss: a video, 3D, Lottie or Rive file by kind, or a local image or font of 100 KB or more (the
Vector tier's per-animation cap in `tier-budgets.md`, reused as the line). Refs are read from page
source and stylesheets, resolved against `public/`, `static/`, the project root, `src/` for
`@/`, and the citing file's directory. The manifest is any file at the accepted names in the
project root or a heavy asset's directory; a record is matched by the ref as written, its path
from the root or from `public/`, or its basename, in a markdown table, an indented key/value block
or a one-line `key: value · …` record, or a JSON array. `origin: first-party` owes the source only;
everything else owes a licence-class matching one of the fixed tokens or a licence they name (MIT,
Apache, OFL, CC-BY). Limits: a basename shared by two assets matches either record; remote images
and fonts have no size here and are counted in a note, not graded; legal truth is never checked.

Review of ff1d37fd (2026-11-09). Keys match as a whole path tail (no letter, digit, `.` or `-` on
either side), tried full path first and basename last. Substring matching had let `/img/bg.jpg`
pass on a `public/img/hero-bg.jpg` record. A line carrying a record shape (a table row, or a
`source`/`origin`/`licence` field in its block) wins over a line that only mentions the asset, so a
prose note above the record no longer reads as an empty record. The licence-class must open with a
token, and `nc`/`nd` as a word, non-commercial or no-derivatives fails. The unanchored pattern had
read `CC-BY-NC` as `cc-by` and `non-commercial` as `commercial`. A waiver names one asset (basename
or ref) and the rest still fail. Remaining limit: a record path ending in the asset's path from
`public/` matches it even under another root.

## plugins/craft-layer/template/craft-gates/contrast.mjs

### 0.60.1, 2026-11-11 — why the block search became a rule scan

A review on 2026-11-11 ran the script on a stock shadcn v4 `globals.css` with dark ink `oklch(0.2 0 0)` on `oklch(0.145 0 0)`: it printed "OK" and exited 0, because `css.indexOf('.dark')` landed on `@custom-variant dark (&:is(.dark *))` and the brace walk from there parsed `:root` again. With no `.dark` at all, `indexOf` returned -1 and the first block was graded as dark. `oklch(1 0 0 / 10%)` was split on whitespace and its alpha dropped, so the border passed at 19.80:1; `oklch(62% …)` gave `NaN:1`. The one test fixture had no dark block, no alpha and no percent, so all of it shipped green. Hence `ruleBlocks`, `parseColor` and `over`. Measured for the `shadcn-theming` rule: white on `oklch(L 0.19 H)` at hues 30/150/260/330 gives 5.36/4.34/5.01/5.38 at L 0.55 and 4.32/3.57/4.06/4.36 at L 0.60.

Moved verbatim on 2026-10-28, leaders removed as above. `plugins/ui-ux/scripts/contrast.mjs` is the twin of this file, identical save its TWIN line (`pc_twin_files`), and points at this heading too. The header stays a `/* */` block in both copies because the twin's `# TWIN:` line must sit inside a comment.

### Header

```text
Craft audit — accent/ink-on-surface contrast gate.
Parses the oklch() token values out of src/index.css, converts to sRGB, and
computes WCAG 2 relative-luminance ratios for every pairing that matters.

WCAG 2 is the conformance gate (per ui-ux theming-system/accent-system):
APCA is not normative and WCAG 3 has not settled a contrast algorithm.

Run from the PROJECT ROOT, against the plugin's own copy — no vendoring needed:
  cd <project> && node ${CLAUDE_PLUGIN_ROOT}/template/craft-gates/contrast.mjs

WHY THE TOKEN SOURCE IS RESOLVED FROM `process.cwd()` AND NOT FROM THIS FILE.
It used to be `new URL('../src/index.css', import.meta.url)` — relative to the
SCRIPT — which silently made the gate work in exactly one layout: copied to
`<project>/scripts/`. Run any other way it read the PLUGIN's own template CSS,
or crashed. So the gate was coupled to being vendored, and vendoring is what
produces a stale snapshot that passes builds the current gate fails. Reading
from the working directory is what lets one copy of this file, in the plugin,
grade any project — and it matches how `divergence.mjs` has always resolved
its token source, including the same env override and candidate list.
```

### ROLE_ALIASES

```text
ROLE ALIASES — the repair that made this gate able to measure anything.
The PAIRS table above is written in theming-system's ROLE vocabulary, and
`--ink-1` / `--surface-base` / `--accent-display` are names no project in this
marketplace emits: theming-system itself calls them `ink-primary/secondary/
tertiary`, and every shadcn build — the stack ui-ux ships guidance for —
writes `--foreground` / `--background` / `--primary`. So all 44 pairings
resolved to nothing, every line printed `not measured (token missing)`,
`failures` stayed 0, and the terminator printed "OK: every pairing clears its
WCAG 2 threshold" over a build it had never read a single colour from — while
gates.spec.ts switched axe's own `color-contrast` rule off and named THIS file
the gate of record. A contrast gate that cannot resolve a token is not a
passing contrast gate; it is no contrast gate, and it was standing in for one.

Each role now resolves to the first name present in the block, so one table
grades both vocabularies.
```

### Zero measured

```text
ZERO MEASURED IS NOT A PASS. Same reasoning divergence.mjs states in its own
header and applies to a missing token source: a gate whose subject is "does
this build clear the threshold" cannot treat "I read no colours" as clearing
it — least of all while it is the reason a real checker is switched off.
```

## plugins/craft-layer/template/craft-gates/playwright.config.ts

Moved verbatim on 2026-10-28, leaders removed as above.

### Header

```text
craft-layer — the config that makes `gates.spec.ts` RUNNABLE FROM THE PLUGIN.
---------------------------------------------------------------------------
WHAT IT CATCHES. Playwright has no `--spec <file>` flag: a bare
`npx playwright test` in a crafted project scans THAT project's testDir, finds
no craft gate, and exits 0 having run nothing — the failure mode `commands/audit.md`
step 4 calls "a gate never run", reported as green. Pointing `--config` at this
file makes the directory holding the spec the testDir, so the suite that runs is
the plugin's, at the plugin's version, with no copy to go stale.

WHAT IT DOES NOT DO. It cannot supply the dependencies, and it cannot find
them either. Node resolves `@playwright/test` and `@axe-core/playwright` by
walking up from THIS FILE — inside the installed plugin, which has no
`node_modules` — so both this config and the spec beside it die with
MODULE_NOT_FOUND unless the caller exports `NODE_PATH=<project>/node_modules`.
That is why `commands/audit.md` step 4 carries it; measured 2026-09-22, the
invocation without it never reaches a single test. It also proves nothing
about WHICH build answers at BASE_URL — that is `CRAFT_EXPECT_TITLE`'s job,
inside the spec.

Two paths, resolved against different roots on purpose:
 - `testDir` is relative, and Playwright resolves config paths against the
   CONFIG's directory — so `.` is this directory and the spec beside it is the
   whole suite, wherever the plugin is installed.
 - `outputDir` is pinned under the PROJECT's cwd. The default, `test-results/`
   beside the config, would have the gate writing into the installed plugin —
   the tree audit.md step 4 treats as read-only. The spec's own screenshots
   already go to `<cwd>/.craft-layer/shots`, where audit.md step 5 looks.
```

### CRAFT_BROWSER_CHANNEL (written 2026-11-09)

`use.channel` reads `CRAFT_BROWSER_CHANNEL`, empty by default, so the suite can run on an installed
Chrome when the bundled Chromium revision is absent. Measured on the authoring machine: Playwright
1.65 wanted `chromium_headless_shell-1252`, only 1234 and 1248 were cached, and every craft-gates
browser harness SKIPped; with `CRAFT_BROWSER_CHANNEL=chrome` (Chrome 156) the reduced-motion
controls gave the verdicts `craft-gates.test.sh` expects. Nothing is downloaded either way.

## plugins/craft-layer/scripts/technique-fingerprint.py

Moved verbatim on 2026-10-28: the module docstring (quotes removed; `--help` prints argparse's own description, never this text) and one `#` block. The file keeps a docstring of a summary and three lines.

### Module docstring

```text
technique-fingerprint.py — name a reference site's stack and motion techniques.

design-research used to describe a reference's motion from a still, which for a
WebGL or scroll-driven page is a blank frame or one static state. This fetches the
homepage plus capped first-party JS and CSS and greps them for library signatures,
so a research row can say "GSAP + ScrollTrigger + Lenis" instead of guessing.

Ported from the design-corpus detector
(rationale/2026-09-25-design-capability-corpus/tools/detect.py): the signature
table, the manifest-mention guard, the first-party asset rule, and the rule that
View Transitions and CSS scroll-driven animation count only from markup or CSS.
Fonts, colour flags and hosting are corpus statistics and were not ported.

Usage:
    technique-fingerprint.py URL [--json] [--max-js N] [--max-css N] [--max-bytes N]
    technique-fingerprint.py --file PAGE.html [--base-url URL] [--json] [...]

--file reads a saved page instead of fetching. Each asset URL the page names is
resolved by its PATH under the page's directory (the host is ignored, and a path
escaping that directory is refused), so a saved "page + assets" folder works
offline. Pass --base-url with the page's real address when the saved HTML holds
absolute asset URLs, so the first-party rule sees the right host.

Exit codes:
    0  a report was produced from a readable homepage
    1  the homepage was refused, unreachable, a bot challenge or a near-empty
       shell — the report still prints and names why; record it, do not guess
    2  usage error, or a --file that cannot be read

LIMITATION: a match is positive evidence; no match is NOT evidence of absence
(lazy chunks past the cap, server-rendered markup with no client bundle, bot
walls, a library bundled under a minified name). It reads source text, never
behaviour: whether the motion honours reduced motion is visible only in a
browser, which is why the research method also asks for a reduced-motion capture
and a short scroll clip.
```

### MARKUP

```text
A page that SAYS "leaflet" does not load it. The homepage is matched as its tags
(attributes, classes, URLs), comments and inline <script>/<style> bodies; the text
between tags — the visible copy — is dropped, for every signature.
```

## plugins/craft-layer/template/craft-gates/finish-lint.mjs

### 0.60.1, 2026-11-11 — what a review observed, and what changed

- Probe page with `<input placeholder="Jane Doe">` reported `placeholder-copy stand-in-name`; the placeholder attribute now skips that one pattern.
- Probe page with `document.addEventListener('click', (e) => e.target.closest('[data-toggle="modal"]') …)` reported the toggle as `dead-control no-handler`. Not fixed in code: `DOMDebugger.getEventListeners` on `document` says a click listener exists, not which controls it serves, and Tag Manager, click-outside handlers and analytics all put one there, so honouring it would make every dead control on such a page live. The header and `audit.md` now call it a false positive instead of a miss.
- A fetching file whose list had no state branch was suppressed by `.catch((error) => console.error(error))` (the `\berror\s*\)` alternative) and by `const { data, isLoading } = useQuery(…)` with isLoading never read. The error pattern now takes `if (error)` instead of any `error)`, and bindings (`const|let|var` plus their name or pattern) are blanked before the state patterns run. Still counted: `error.message` and `error?` anywhere, including inside a catch.


Written 2026-11-09 with the code (roadmap item D1, from G9 and alirezarezvani `design-qa`).

Why it exists: every craft gate before it judged design decisions (hue, family, register, motion
under reduce). None looked for the plainly unfinished: a nav item that goes nowhere, lorem ipsum
left in a card, a table that renders its header and nothing else, a button whose focus is
invisible. Those reach review because they look finished in a screenshot.

Decisions, each with its reason:
- **The browser, not the source, for three rules.** Whether a control does anything is a runtime
  fact. Own listeners come from CDP `DOMDebugger.getEventListeners`, which sees what
  `addEventListener` bound (Vue, Svelte 4, Preact, Angular, Lit, Alpine, Stimulus, htmx). React 17+,
  Svelte 5 and Solid delegate to a root and keep the handler on the node, so those are read from
  `__reactProps$*`, `__click` and `$$click`. A React-managed node is judged by its props, its
  ancestors' props and its own listeners, because its root listener would otherwise make every
  button inside it look live; a React handler on a parent (`<ul onClick>`) counts because synthetic
  events bubble. A listener on any other ancestor short of `body` counts as delegation. The page
  gets a bounded network-idle wait (5 s) after `load`, and a control still dead is read again 1.5 s
  later: a Next.js button read before hydration has no `__reactProps$` yet.
- **`#id` links are checked against the page.** `#top`, `#/` and `#!` are left alone: the first
  scrolls to the top by the HTML spec, the others are hash routes.
- **Placeholder copy is six named patterns.** TODO, TBD and FIXME match upper case and only in the
  marker form (`TODO:`, `FIXME(`), so "your todo list", a kanban column "TODO" and "Venue: TBD" are
  copy; "Untitled" matches only as the whole chunk, since "Untitled document" is an app's default
  name; text inside `code`/`pre`/`kbd`/`samp`/`var`, a CodeMirror or Monaco editor or a
  contenteditable is never read. A `#50%off` fragment that is not percent-encoding is matched as
  written; decoding it had thrown and ended the DOM pass.
- **Empty states are read as text.** A table with no `td` row, or a list with no children and no
  text, passes when it or an ancestor up to its nearest sectioning element says
  no/nothing/empty/loading/error, or it sits under `aria-busy`. The walk never reads `body` or a
  wrapper holding several sections: their text is the page's, and one "error" anywhere had stated
  every list. A list that is `position: fixed` (Radix and Sonner toast viewports, rendered empty on
  every page) or inside an `aria-live` region is skipped. A `[role=region][aria-label]` parent alone
  is not a reason to skip, because a labelled results region holding an empty list is the defect
  itself. The source half adds the one case the DOM cannot see at load: a file that fetches and
  maps the fetched list with no empty, loading or error branch. A map counts only when its receiver
  is bound from a fetch or data hook, directly, through another such name, or as a `useState` value
  whose setter is used within 600 characters after a fetch. So a footer's literal `LINKS.map` beside
  a newsletter POST is not one. A Next.js `page.*` with a `loading.*` or `error.*` in its segment or
  a parent segment up to `app/` has a branch.
- **Focus is compared, not assumed.** Each Tab stop's computed style (outline, borders, shadow,
  background, colour, decoration, opacity, transform, filter, position, clip, visibility, both
  pseudo-elements, two ancestors for `:focus-within`, its labels and three later siblings for
  `peer-focus-visible:` and `input:focus + label`) is read focused and again after blur, with
  transitions and animations forced off so the focused read is the settled one. A positioned
  element of 1px or less, or one clipped to nothing, is read without its own style: the UA ring on
  an sr-only checkbox had passed a control whose focus nobody sees. The walk ends on `body` or a
  revisit, not when Tab keeps focus on the same element: a date input's fields and an iframe's
  buttons had each ended it, and every later stop went unchecked while the run printed OK (up to
  40 such presses in a row, then a note). An outline or
  border with no style, no width or no alpha reads as none: measured 2026-11-09, Chrome's UA sheet
  gives a focused link `outline-offset: 1px` under an author `outline: none`, and that alone had
  read as a visible change.
- **Exit codes keep a missing tool apart from a verdict.** 3 is no playwright package (resolved from
  the project and `NODE_PATH`, never the plugin), 4 is no Chromium that launches (`CRAFT_BROWSER_CHANNEL`
  when set, then the bundled build, then an installed Chrome). Neither installs anything. A not-measured
  run still prints its source-half findings, as `divergence.mjs` prints its source-only verdicts.
- **A watchdog, `--timeout` (default 120 s).** `page.evaluate` and CDP calls have no timeout of
  their own, so a page that busy-loops after `load` had hung the run with no exit code. The
  watchdog records not measured (2), closes the browser and stops later writes to the report.
- **Page text never drives the terminal.** Targets, notes and reasons print with C0/C1 controls and
  bidi overrides escaped as `\uXXXX`; an id holding ESC had reached the terminal raw.

Limits: one 1280x800 viewport; a handler delegated to `document` or `body` (jQuery `.on`) reads as
dead; a library button that always passes handlers (MUI `ButtonBase`, AntD `Button`) reads live
when dead; a React handler on a page-wide wrapper marks every control under it live, and a portal's
React parent is not seen; closed shadow roots and iframe contents are not read; focus-indicator
contrast and size are not judged; an `opacity: 0` input over its label is read with its own
(invisible) ring; a sibling animated by JS can read as a focus change; a phrase split across inline
elements is missed; on a page with no sectioning element the empty-state walk reaches the outermost
wrapper short of `body`; a fixed or `aria-live` list is never graded; the source half misses a list
bound through a prop, a store or a hook from another file; at most 200 Tab stops.

## plugins/craft-layer/scripts/__tests__/finish-lint.test.sh

### 0.60.1, 2026-11-11

Three cases added for the fixes above: `ok-ph-name` (`placeholder="Jane Doe"`) in `fixture-finish.html` as a silent neighbour, and `Payments.tsx` (a catch handler), `Refunds.tsx` (an unread isLoading) and `Credits.tsx` (`if (error)`, must stay silent) in the source half. All three failed against the pre-change `finish-lint.mjs`.


Written 2026-11-09. One fixture, `fixture-finish.html`, carries every defect on a line ending in a
`defect` comment, each beside the nearest neighbour that must stay silent; the harness derives the
clean twin by deleting those lines, so the twins cannot drift apart. The DOM cases run when a
Playwright whose Chromium launches is found, the static cases always. Measured 2026-11-09 on the
authoring machine (Chrome 156 through the channel fallback): 17 findings on the fixture, 0 on the
twin. Three mutations of `finish-lint.mjs` were each caught: delegation ignored (the clean twin
gains a finding), the focus comparison disabled (two findings missing), the state-branch test
removed (the neighbour with a loading branch is reported).

Review of ff1d37fd (2026-11-09) added eight defect lines and their neighbours (25 findings, 0 on the
twin), a source project of five files, `--timeout` argument checking, the Tab-walk notes, a
text-mode run that must print no raw ESC, and `fixture-finish-busy.html`. The busy page loops from a
`setTimeout(0)` in the load handler: a 100 ms delay let the pre-fix script finish its whole pass
first and print OK, so it reproduced nothing. The new harness against the ff1d37fd script failed 7
of 15. With the `#50%off` line removed (it crashes that script's DOM pass, exit 2), every item
showed on its own. The neighbours were reported: parent React handler, late hydration, editor
TODO, kanban TODO, "Venue: TBD", "Untitled document", toast viewport, live region and the
three-level empty state. The defects past the date input were missing. With the date input and
iframe also removed, the sr-only checkbox was missing and the peer-ring input was reported. On the
busy page the ff1d37fd script was still running at 40 s. The git-status check is scoped to
`plugins/craft-layer` because other work may change the rest of the checkout during a run.

## plugins/craft-layer/scripts/__tests__/frame-time.test.sh

Written 2026-11-09 (roadmap item cl3). The fixture's rAF loop does `WORK_MS` of arithmetic per
frame, calibrated at load on the machine running it, so the result does not depend on how fast the
machine is. The calibration must keep each call's result live: measured 2026-11-09, a calibration
loop whose result was discarded counted 223,215 calls in 100 ms, the JIT having deleted the work,
and the "20 ms" frame took 874 ms. With the result kept, Chrome 156 measured p95 100 ms (38 frames)
under the 4x throttle and 16.7 ms (211 frames) on the clean twin. The check allows up to 51 ms
because rAF deltas land on 60 Hz vsyncs and a frame on the third reads 50.0 or 50.1. The first case
needs no browser: the spec's `FRAME_BUDGET_MS` must equal the p95 figure in `tier-budgets.md`.

## plugins/craft-layer/template/craft-gates/gates.spec.ts

- 2026-12-23: `setTheme()` toggled only `.dark`, so on a `prefers-color-scheme` page every dark test graded the light page and passed. It now also calls `emulateMedia`. `showTheme()` compares computed colours of the first 400 elements, waits up to a second for a transition, and skips when nothing changed; a page whose dark theme changes only images or shadows is skipped too. `rmSync(SHOTS_DIR)` deleted `shots/first-screen/`, which `/craft-layer:craft` had shown the user.

### 0.60.1, 2026-11-11 — what a review observed, and what changed

The file's long inline comments are not moved here yet; this section holds dated notes only.

- Reduced-motion CSS test. Probes: a Tailwind-style `transition-property: …, transform, …` button whose hover changes background FAILed; `animation: fade 200ms both` (opacity only) FAILed; `transition: all 300ms` with `:hover { transform }` PASSed. It read transition-property and animation-name, not what moved. It now reads each keyframes rule's properties (CSSOM, then the running animation for a cross-origin sheet) and records `transitionrun` events on moving properties from page load, including while the pointer rests on each of the first 40 controls. Anything a frame long or shorter is a snap, so the 0.01ms reset passes. Misses: focus, click and drag, hover past those controls; an unreadable, finished keyframe animation is counted.
- `getByRole('heading', { level: 1 })` is strict: a page with two h1s failed the reduced-motion and forced-colours tests with "strict mode violation". Both now wait for the first h1 and assert the body renders.
- Keyboard grid test selected every `<table>`: twelve row links failed it, while `craft-reviewer.md` says it is scoped to grids and listboxes. It now reads `role="grid"` and `role="listbox"` only.
- Phone zoom ran at 195px: a 302px code row failed it though WCAG 1.4.10 asks for reflow at 320px. The phone case is now 320px.

## plugins/craft-layer/scripts/__tests__/layout-floors.test.sh

### 0.60.1, 2026-11-11

The browser lookup probed bundled Chromium only and SKIPped every case on a machine with system Chrome 157; it now uses `frame-time.test.sh`'s `how_launches` and passes `CRAFT_BROWSER_CHANNEL`. All six cases then ran and passed against the unchanged floors code.

## plugins/craft-layer/scripts/__tests__/command-rules.test.sh

Added 2026-12-10, from the same 2026-12-02 run as ui-ux's harness of this name: `craft-reviewer` filed a medium against copy the brief itself ordered invented, and Tailwind v4 shipped two utilities it had read in plan files. Three of the cases hold on 0.62.2 too (`none-located` keeps its meaning twice over, and no offer is marked Recommended); the rest fail there.

The Tailwind rule was measured, not remembered: on 4.3.5 a plan file under `.cc-artifacts/` ships its utilities with and without a git repository, a folder holding a `*` .gitignore or named in the root one does not, and `@source not` or `source("../src")` stops it. On 4.0.17 the line fails the build with "`@source` paths must be quoted".

Paths an install has (2026-12-18, gap-hunt probe CL1). 117 skill lines and two command lines named `plugins/craft-layer/…` or `plugins/ui-ux/…`; an installed plugin sits in a cache folder with no `plugins/` above it, so a reader told to open one found nothing. The rewrite keeps the reference files' own habit, a path relative to the file holding it, and names another plugin's file by its skill. Not `${CLAUDE_PLUGIN_ROOT}`: the host expands it in a skill body and a command, never in a file the model opens later. The check counts backticked `plugins/(craft-layer|ui-ux|ui-libraries|design-kit)/` paths, with or without `plugins/` (seven `craft-layer/skills/…` lines slipped past a `plugins/`-only check, found in review), in skills, commands and agents outside a line that says "marketplace repository". It resolves every backticked `../` path from its file's directory and requires the result inside this plugin: in the repository a path that climbs out lands on a sibling plugin, in an install on a version folder. It does not resolve a same-folder path (`references/x.md`) or a skill name, and a path written without backticks is not seen.

Bare `skills/…` in commands and agents (2026-12-19, review R2). `/craft-layer:craft`, `/craft-layer:sections` and `craft-reviewer` named their skill files as `skills/…`, the path relative to the plugin that the ultra-craft hook fix on this branch removed: the model reads a command or agent body from the user's project, so the path resolved there and found nothing. They now carry `${CLAUDE_PLUGIN_ROOT}/`, which the host expands in both. The check fails on a backticked path that starts `skills/` in `commands/` or `agents/`; it is red on master's `sections.md` (three lines). It does not see a path without backticks; that a `${CLAUDE_PLUGIN_ROOT}/…` path exists is the second case below.

Bare `references/…` too (2026-12-19, review V2). The 0.64.0 entry said craft named its files by absolute path while `craft.md` still cited `references/offer-contract.md`, `motion-tiers/references/tier-budgets.md` and `.../rtl-bidi.md`, and `audit.md` the same forms: relative to a skill folder the model is not in. All now carry `${CLAUDE_PLUGIN_ROOT}/skills/<skill>/`. The check fails on a backticked span opening `skills/`, `references/`, `<word>/references/`, `../` or `.../` in `commands/` or `agents/`; on HEAD before the fix it named 20 lines in `craft.md`, `audit.md` and `research.md`. Another plugin's file named by its skill, `` `ui-ux:theming-system`'s `references/…` ``, is stripped before the grep, the form 0.62.5 settled on. A second case resolves every `${CLAUDE_PLUGIN_ROOT}/…` path in those folders against the plugin and fails on one that names nothing, the typo a rewrite to absolute paths invites. Neither sees a bare file name (`decision-rounds.md` beside the skill the same step applies), a path outside backticks, or a placeholder segment (`<skill>`), whose path is checked only up to it.

## plugins/craft-layer/scripts/motion-tokens.mjs

Written 2026-12-19 with the motion kit (0.64.0). A project's motion drifts one value at a time:
`200ms` in one component, `.25s` in the next, a Motion `duration: 0.3` in a third, and nothing
counts them. The script counts them and maps each onto the kit's five duration tokens and four
easing roles, so `/craft-layer:motion tokens` can propose one scale and the edits.

Decisions, each one a probe answer:

- **Mapping is by ratio, not distance.** A value goes to the token nearest on a log scale, so
  200 ms lands on base (240) rather than fast (150): perceived duration differences are ratios.
  Under 50 ms reads as instant; over 1000 ms is a loop or ambient motion, reported as `long` and
  never folded into the UI scale.
- **The proposal keeps the project's feel.** Each token proposes the value the project uses most
  in its band (ties go to the one nearest the kit default), not the kit default; a token the
  project already defines (`--duration-fast`, or any custom property whose value lands in that
  band) is aliased instead of replaced.
- **Units come from the call, then the file.** Motion, framer-motion and GSAP count seconds;
  WAAPI (`.animate(`), anime.js, Svelte transitions and Vue's `:duration` count milliseconds. The
  script walks back from each `duration:` to the enclosing call or the `transition=` prop, then
  falls back to the file's imports, then to "under 10 is seconds". The last guess is the residual.
- **Reduced-motion blocks are not drift.** Values inside `@media (prefers-reduced-motion: reduce)`
  (the `0.01ms` kill switch) are skipped; counting them made every project look drifted.
- **Overlapping matches count once.** A WAAPI `easing: 'ease-in'` also matches the Tailwind
  `ease-in` utility; the JS reading wins and the span is taken.
- **Easing roles by shape.** A cubic-bezier is read by its start and end slopes: fast start and
  slow end is emphasized-out, the reverse emphasized-in, both slow is standard; a control point
  outside 0..1 is a spring and kept. Named easings (`easeOut`, `power2.out`, `outExpo`) go by name.
- **Replacements per syntax.** CSS gets `var(--motion-…)`, Tailwind `duration-[var(…)]` (valid
  on v3 and v4), Motion and GSAP seconds `seconds('base')`, WAAPI and anime `duration('base')`,
  a Motion easing `bezier('…')` (linear: `'linear'`), a CSS easing string `easing('…')`. GSAP and
  anime.js easings and springs get no replacement (see the R2 entry below).

Misses: values built at runtime (template strings, imported constants, Tailwind `theme()`),
Sass variables holding times, `@keyframes` percentages; files over 1 MB; it never edits.

**The installed kit is not the project's motion** (2026-12-19, W14b). Run right after `add` in a
fresh Vite React app, the audit read the kit it had just copied: `core/scroll-progress.js`'s
1000 ms scrub clock became the proposed `deliberate`, and `core/ease.js`'s CSS keyword table
(`ease` is cubic-bezier(0.25, 0.1, 0.25, 1)) the proposed `standard`, so step 5 of § Install
would have written a wrong scale into the project. A file byte-identical to a template kit file is
now skipped and counted as `kitFiles`. A kit file the project edited is audited like its own code:
that is the residual.

**Review R2 (2026-12-19), four fixes, each a red case under its reverted fix in a scratch copy.**
- A token the project declares under the kit's own name got `--motion-duration-base:
  var(--motion-duration-base)`: a cycle, invalid at computed-value time, so every `var()` user of
  it fell back to its initial value (0s for a duration). Such a token now gets no line, an alias
  prefers the kit name over `--duration-*`, an easing aliases only a non-`--motion-ease-*` name,
  and a block left with no line is empty.
- Easing replacements follow the library, read from the enclosing call or prop, then the
  imports. Sources fetched with `npm pack` and read, not run: GSAP 3.15.1 `_parseEase`
  (`gsap-core.js` 1436) looks an array up as an ease name, finds none, and returns the default
  ease unless CustomEase is registered; anime.js 5.1.0 `parseEaseString` returns `none`, a
  linear ease, for a name it lacks, so `easing()`'s CSS `cubic-bezier()` string would play
  linear; motion-utils' `EasingDefinition` includes `"linear"`, while the kit's
  `bezier('linear')` returns null (run). GSAP and anime.js easings keep their names; a linear
  Motion ease becomes `'linear'`; a replacement equal to its source is dropped.
- A CSS value inside a JS string (`style={{ transition: 'opacity 200ms ease-in' }}`) had its
  easing read as the Tailwind `ease-in` utility, so the replacement broke the string. Quotes
  around a CSS token are stripped, and the Tailwind matcher skips a match inside a quoted
  `transition:` or `animation:` value, which also covers a template literal the CSS matcher
  stops in at `${`.
- `template/motion-kit/package.json` declares `"type": "module"`. Node detects ES module
  syntax by default only from v22.7.0 and v20.19.0 (nodejs.org/api/cli.html,
  `--no-experimental-detect-module` history, fetched 2026-12-19); without it the script died
  importing `core/tokens.js` with "Named export 'durations' not found … is a CommonJS module"
  (run on Node 20.20.2 with that flag). The harness runs the script with the flag. `add` does
  not copy the file: the project's own package.json and bundler decide there.

## plugins/craft-layer/scripts/motion-kit.mjs

Written 2026-12-19. `add` copies the dependency closure of the chosen primitives, found by
reading each kit file's relative imports, so the closure cannot drift from the code the way a
hand-kept list would. Every adapter imports from `../core/index.js`, the one barrel, which the
script writes with only the modules the project has (its own extra lines kept). `index.d.ts` is
trimmed the same way by blank-line blocks: a block that declares a value whose module, read from
the core barrel's export lines, was not copied is dropped, and a types-only block stays. Copied
whole until review R2 (2026-12-19), it let a TypeScript import of a primitive that was not
installed type-check and then fail at bundle time. Checked 2026-12-19: each single-primitive
install's trimmed file passes `tsc --strict` 5.6.3 alone, and every name the React and Vue
adapters import from the core resolves in the file their primitive's install writes.
Adapter files import each other without an extension, which Vite, Next and Nuxt resolve to the
`.ts` source and to a `.js` copy after type stripping alike. A kit file the project changed is a
conflict: exit 3, nothing written, until `--force` replaces it or `--skip-conflicts` keeps it and
writes the rest. The second is the command's "Keep the project's copy"; before R2 that answer
installed nothing, and an edited `core/env.js`, in every primitive's closure, blocked every later
`add`; a `.js` copy of a TypeScript adapter file
counts as installed, so a later `add` in a JavaScript project does not bring the `.ts` back.

`index.d.ts` blocks the project changed (review V2, 2026-12-19). The barrel kept every block that
differed from the template as the project's own and wrote the kit's block beside it, so after an
edit to `export type DurationToken`, or a kit upgrade that changed that block, a later `add` exited
0 with two declarations of the name, which TypeScript rejects (TS2300). A changed block that
declares a name a written kit block also declares is now a conflict. `--force` drops the project's
block; `--skip-conflicts` puts it where the kit's block was, so the rest of the file still updates.
Checked 2026-12-19: that kept file passes `tsc --strict` 5.6.3. The rule reads names, not
meaning: a kit block that loses a name to a kept project block that does not declare it leaves
that name undeclared. The JS barrels (`core/index.js`, the adapter `index`) are not covered: a
reformatted export line (double quotes, a `.js` suffix) stays beside the kit's line and exports
the name twice, and a conflict there would fire on every type-stripped JavaScript install.

A kit block the project split in two (final review, 2026-12-19, High). Under `--skip-conflicts` each
kit block gave way to the first changed project block sharing a name with it, and every clashing block
was then dropped from the project's own. A blank line and `export type Brand = 'x';` between the
`EasingToken` and `SpringToken` lines made two project blocks that both clash with the token block:
`add counter --skip-conflicts` exited 0 with `SpringToken`, `SpringConfig`, `SpringInput` and
`MotionTokens` gone, and `tsc --strict` 5.6.3 reported seven TS2304/TS2552 errors on the file. Each
kit block now gives way to every clashing project block that shares a name with it, in the project's
order, at its place; a project block sharing names with two kit blocks lands once, at the first.
Checked 2026-12-19: the kept file passes `tsc --strict` 5.6.3. A project block that declares no kit
name (`Brand`) still moves to the end of the file, as every project block does. Proof: the add case
splits the token block and compares every declared name after `--skip-conflicts`; red at the old code
(four names lost), green now; gate-mutations row `mk-add-dts-skip-split-block`, and
`mk-add-dts-skip-keeps-own` re-aimed at the new line.

Measured 2026-12-19: the core and both adapters type-check under `tsc --strict` (5.9) with
`checkJs`, each `index.d.ts` declaration assignable both ways to its JSDoc implementation; every
React and Vue export renders on the server (`react-dom/server`, `vue/server-renderer`) with no
`window`. Neither check is in the harness: both need React, Vue and TypeScript installed.

Run for real 2026-12-19 (W14b). `npm create vite@latest` react-ts (React 19.3, TypeScript 7.0) and
vue-ts (Vue 3.5, vue-tsc 3.4); all eleven primitives added with `--adapter` into `src/lib/motion`;
every adapter export used on one page; `npm run build` green. Then Playwright 1.67 on Chrome (its
bundled Chromium 1259 was not downloaded) against `vite preview` and `vite` dev (React StrictMode),
each under `no-preference` and `reduce`, 41 checks a run: every element visible and at rest, the
counter's text and live region, the marquee's inert copies and pause control, magnetic and tilt
pulling then settling, three rapid view transitions applied in order, the spring landing, scroll
progress empty at the top and full at the bottom, no console error or warning, and after unmount no
listener, frame, interval, IntersectionObserver, ResizeObserver or animation left (counters patched
in by an init script). Broke, then fixed: React `<Counter>` emptied itself when `to` changed,
because React rewrites a lone text child with `textContent` and wiped the counter's nodes (it now
renders its first value once); React `<SplitText>` left a new text unsplit, because its effect did
not depend on the text and the remounted heading never ran it; Vue `<SplitText>` hid and replayed
its words on any parent re-render that rebuilt `options`, because the watch compared a fresh array
each time (it now watches the text and the options' JSON as two sources); `--force` printed
`overwritereact/…` with no gap. All four runs then passed 41 of 41. The adapters stay outside the
harness: no React, Vue or bundler is installed in the repository or in CI.

## plugins/craft-layer/scripts/__tests__/motion-kit.test.sh

Written 2026-12-19. Six node cases and one browser case; each node case was watched fail under one
planted defect on 2026-12-19 (critical damping forced on every spring; token reading ignoring the
CSS; the heading's `aria-label` not set; reveal hiding under reduced motion; the core barrel kept
whole; the reduced-motion block counted) and pass on the clean tree. The split-text and
reduced-motion cases run on a stub DOM that models text, attributes and inline style only, so the
browser case repeats the two claims on the real demo page, in Chrome with `reducedMotion` emulated,
and adds no console error in either mode. That case ran green on Chrome 159 through Playwright
1.67's `chrome` channel; it SKIPs where no Playwright launches, which includes CI.

Added 2026-12-19 (W14b), each watched fail under its planted defect: the view-transition case stubs
`document.startViewTransition` and calls `startTransition` three times while the first runs (red
when every call begins its own transition); the tokens case copies two kit files into its fixture
(red when the audit reads them); the add case re-runs with `--force` (red when `overwrite` prints
no gap before the path).

Added 2026-12-19 (review R2), each red against its reverted fix in a scratch copy of the plugin and
green on the tree (11 of 11): the reduced-motion case replays a `once: false` reveal across a
reduce-and-back flip (red when the teardown keeps `shown`, which left it hidden in view); the
view-transition case names one element in two queued calls (red when names are released first in,
first out, which left the first name on it); the add case checks the trimmed `index.d.ts` and re-runs
with `--skip-conflicts` after deleting one file (red when the d.ts is copied whole, or when keeping
writes nothing); the tokens case gains a self-declared `--motion-ease-standard`, a linear Motion
ease, a quoted and a template-literal CSS value in JSX, a cubic-bezier written over two lines, a GSAP
`power2` and an anime.js `outQuad`, and runs the script under `--no-experimental-detect-module`
(red for each motion-tokens fix, for a quote strip that cannot cross a newline, and for a missing
`package.json`).

### useMotion's restart rule (2026-12-19, 0.64.0)

`useMotion` listed `primitive` in its effect's dependencies, so a primitive written inline (`useMotion((el) => reveal(el, o))`) tore the effect down and started it again on every render. Its dependencies held no element either: a ref attached after the first commit (a conditional element) never started, and one moved to another element kept the old one animated. The effect now has no dependency list and compares on each commit: the element in the ref, and `deps` when given, else the options' JSON key (the value comparison the adapters already documented). The primitive, the options and `onStart` are read from the render that starts it. React's own lint warns on reading a ref's `.current` in a cleanup, so the unmount effect captures the record at setup. `onStart` moved from the third parameter to the fourth; nothing in the kit passed it. The case loads `react/useMotion.ts` beside a stub `react` package (refs that persist, refs attached before effects, effects re-run when their list changes, none: every commit) through Node's own type stripping, so it SKIPs before Node 22.18 (this machine's default Node 20) and runs in CI (Node 24). It encodes React's documented effect order, not React; no real React ran here. Against the previous hook the first assertion fails with an extra start and stop on the third render (run 2026-12-19, Node 24.24.0). Standing: gate where Node strips TypeScript.

## plugins/craft-layer/lane.tsv

Rows added 2026-12-19, when validate.sh warned that most commands and skills had no lane row; each new `owns` noun went into `scripts/lane-vocabulary.txt` under its phase. A command over one skill shares the skill's noun and yields to it, the convention `api-design:check` set. The ultra-craft skill shares its name with the generated ultra-craft hook, so its row sits after the hook's (cc_phase_guard reads the first row of a name) and owns `ultra-craft-boost-rules`, not the hook's noun: pc_lanes_schema refuses one artifact name with one noun twice. generate.sh refused that row as a hand copy of the hook's until its duplicate check compared kind as well (scripts.md § scripts/generate.sh). motion-tiers yields to ui-ux:motion-best-practices, which its body names as the owner of Motion, GSAP and anime.js idioms.

## plugins/craft-layer/.chassis.json

### expandRoot for ultra-craft (2026-12-19, 0.64.0)

The ultra-craft directive named `skills/ultra-craft/SKILL.md`, `skills/ultra-craft/references/research-mandate.md` and `skills/ultra-craft/references/red-team-contract.md` relative to the plugin root. The model reads the directive in the user's project and resolved them there, where none exists. The manifest now sets `"expandRoot": true` and writes each as `${CLAUDE_PLUGIN_ROOT}/skills/ultra-craft/…`; the boost template's `cc_boost_root` puts the installed root in place of that token (`templates-and-blocks.md` § templates/boost-hook.sh.tmpl, "expandRoot"). `hooks/ultra-craft.sh` was rendered by hand to what the template produces, and `generate.sh --check` names no drift for it. `craft/reference-board.md` in the same directive is the project's own file and stays relative. Standing: gate — `scripts/smoke/hook-guard-tests.sh` "craft-layer/hooks/ultra-craft.sh [every skill file it cites resolves outside the plugin]", which fails against the previous hook with all three paths unresolved (run 2026-12-19).

## plugins/craft-layer/template/render-kit/find-blender.sh

Written 2026-12-21 after the Acme review (`.cc-artifacts/acme-review-2026-12-21/REVIEW.md`, R1):
the build whose hero was a Blender render read as premium, and the one whose art was hand-drawn
isometric SVG read flat. On that machine Blender 5.3.0 sat in `~/Applications`, reachable only
through a zsh alias, so `bash -c 'command -v blender'` found nothing and the other agent downloaded
a second Blender instead. Hence the search order past PATH, and the rule that the script never
downloads. Versions sort with `sort -V`, so `blender-4.10.0` beats `blender-4.2.3` (a name sort
picks 4.2.3; the test's first case fails under that mutation). A candidate that does not print
`Blender X.Y` or is older than 4.2 is skipped and named in the failure line. Blender.app is searched
for macOS installers; flatpak, snap, `/opt` and Blender.app are not faked in the test.

## plugins/craft-layer/template/render-kit/kit.py

Written 2026-12-21, generalised from the reference build's `artwork/model.py` (one-file geometry,
`visible_camera = False` on the cargo for the server pass). Measured on Blender 5.3.0 with an RTX
5090 (OptiX) and on 5.2.3; Blender 4.2 to 5.1 did not run. Decisions, each from a render that was
looked at:

- **View transform.** One painted box and one gloss plate in #ff6a00 under the same lights, sampled
  on a lit face: AgX #d97a4e (pastel), AgX Punchy #c35c24 (brown), Standard #ff7630 with red clipped
  (yellow drift on brighter faces), Khronos PBR Neutral #f46c33. The default is PBR Neutral, which
  needs 4.2.
- **Fill and rim cast no shadow, the key never reaches the ground.** With every light shadowing, the
  low fill threw the container's shadow across the frame (first draft). With the key alone, its
  58-degree shadow ran out of the image box and showed as a hard vertical edge on the page (seen in
  Chromium, 2026-12-21). Light linking now keeps the key off shadow catchers and an overhead light on
  them only, so the ground holds one contact shadow and the product's colours are lit by key, fill,
  rim and world (roof #f46e3f against #ff6a00 after the change; #f87b56 while the overhead light
  also lit the product). A catcher material with transparency does not fade its shadow; tried first.
- **`fit()` frames shadows.** It projects every object's bounding-box corners from the centre and
  rim of each light that reaches a catcher onto the catcher's plane. Bounds come from the evaluated
  mesh: a curve object's `bound_box` read ±1 after its extrude changed (5.3), which framed the
  hero at a twentieth of its size.
- **Rim at 16 degrees, energies cut by a third.** A rim at 40 degrees sat on the mirror angle of
  every top face in the isometric view and blew them white.
- **Layers.** Behind: holdout; in front: hidden from the camera only. The stacked PNGs recompose
  the full render; the back layer keeps the front layer's shadow and reflection where it rests.

## plugins/craft-layer/template/render-kit/render.sh

Written 2026-12-21. PNG masters default to `.cc-artifacts/craft-layer/renders/<scene>/`: the first
draft defaulted to `<scene dir>/renders` and wrote into the plugin's own `examples/`. The encoder
probe pipes ffmpeg into `grep >/dev/null`, not `grep -q`: under `pipefail` an early-exiting grep
gives ffmpeg SIGPIPE and the probe reported no encoder on a machine that had one. A leading `--`
before the scene's arguments is dropped, since Blender's own `--` comes first and `kit.args()`
rejected the second. ffmpeg's libwebp encodes RGBA as yuva420p, keeping an ALPH chunk; the test
checks for it (red when `-pix_fmt yuv420p` is forced). The record line is the
`- ref: … · origin: … · licence-class: … · source: …` shape `craft-gates.test.sh` already feeds
`asset-manifest`; the test runs divergence.mjs on render.sh's own records (red when `source` is
dropped). The 150 KB flag is the eager per-sheet figure of tier 4 in tier-budgets.md. Measured
2026-12-21 at the example's defaults (1400 px, 160 samples, quality 90): base 107 KB, subject
60 KB, tile 23 KB.

Review fixes, 2026-12-21. ffmpeg runs with `-nostdin`, cwebp with `</dev/null`: inside the
`while read … < <(awk …)` loop, ffmpeg 8.0.1 read one byte of the file list once an encode passed
about 100 ms (a 2400 px PNG, not a 16 px one), so the next path lost its leading `.` and `set -e`
stopped the run after one WebP. The 64 px render in the test never trips it. The manifest lookup
keeps regular files only, as divergence.mjs's `manifestRecords` does: `ls -1A` matched a root
`assets/` folder, and the first append to it ended the run with "Is a directory".

## plugins/craft-layer/template/render-kit/examples/hero-dock.py

Written 2026-12-21: the reference build's composition (a container docking on a server) without
its brand. Three look-and-fix rounds plus one framing fix, each read from the PNGs: (1) the frame
held the shadow catcher, the ground held three shadows, the rack ears floated off the rounded
corners and the side label ran past the back edge; (2) the AgX accent read pastel, top faces blew
white; (3) a tighter key, a lighter bezel, a door label that clears the locking bars; then the
shadow cut at the image edge (kit.py § above). Renders: `.cc-artifacts/acme-review-2026-12-21/render-kit-samples/`.

## plugins/craft-layer/template/render-kit/layer-motion.css

Written 2026-12-21 from the reference build's `Scene.astro`: a dock loop on the cargo layer and
pointer parallax by layer. The loop writes `transform` and the parallax the separate `translate`
property, so they compose. Checked once in Chromium (Playwright, 2026-12-21): the loop runs and the
layers shift 4.8 and 10.8 px at depths 0.4 and 0.9 under `no-preference`; under `reduce` there is no
animation, `translate: none` and no variable written; `.paused` pauses the loop; no console error.
No harness repeats it.

Later on 2026-12-21 it took the motion kit's `<html data-motion>` toggle (`core/env.js`
`setMotionPreference`), which it had ignored: `reduce` stills it whatever the OS says, and `full`
keeps it moving under an OS `reduce`, as the kit's primitives do. Checked in Chromium 159
(Playwright): OS and site unset, `full` alone, and OS `reduce` with `full` run the loop and write
`--rk-x`; site `reduce`, and OS `reduce` with no site value, give `animation-name: none`,
`translate: none`, a 0s transition and no variable; no console error. No harness repeats the CSS half.

## plugins/craft-layer/template/render-kit/layer-motion.js

Written 2026-12-21. The media query is created on first use, so importing the module on a server
touches no `window`, the motion kit's SSR rule. Reads layout in the event, writes in one frame.
The pointer and reduced-motion queries are separate so the kit's `data-motion="full"` can overrule
the OS one; `data-motion` is read on every move, so the toggle takes effect without a re-call.

## plugins/craft-layer/scripts/__tests__/render-kit.test.sh

Written 2026-12-21. The find-blender cases run under `env -i` with a PATH of symlinks to the five
tools the script uses, so a Blender installed on the test machine cannot answer; the two none-found
cases SKIP when `/opt`, snap or Blender.app hold one. Each case was watched fail under one mutation
in a scratch copy of the plugin: a name sort in find-blender; a record with no `source`; a record
always appended; `-pix_fmt yuv420p` on the WebP encode. Under an empty HOME and `/usr/bin:/bin`
(what CI has) the four find-blender cases pass and the render half SKIPs. Green on 5.3.0 and on 5.2.3
through `BLENDER`.

The layer-motion case (added later on 2026-12-21) runs `layer-motion.js` under node on a stub
`document`, `matchMedia` (each `(feature: value)` clause read, an unknown one throws) and
`requestAnimationFrame`. Watched fail in a scratch copy under two mutations: the file as it was
before the toggle (`true true false false`), and `full` not overruling the OS
(`true false false false`).

Two stand-in cases (review fixes, 2026-12-21) run with no Blender, so CI runs them too. A stand-in
Blender writes the PNGs its scene arguments name and lists them; a stand-in ffmpeg on PATH answers
the encoder probe, reads one byte of stdin unless given `-nostdin`, fails on a missing input and
writes its last argument. Red against the old render.sh: three PNGs gave one WebP and one record
(`cc-artifacts/…/two.png: No such file or directory`, exit 1); a root `assets/` folder gave
`assets: Is a directory`, exit 1. The cwebp branch has no case: it runs only where ffmpeg lacks
libwebp, and this machine has no cwebp.

## plugins/craft-layer/hooks/render-nudge.sh

Written 2026-12-21. The render kit worked end to end when asked: a fresh `claude -p` session told
"Render the hero art in 3D with Blender" loaded asset-sourcing, ran find-blender.sh, rendered layers
and shipped them (`~/.claude/projects/-tmp-landing-test-run-7/`). Asked only for "a single-page
landing, marketable, with motion design", 6 of 6 fresh sessions never used it: 0 of 2 after
asset-sourcing's description named landing pages and hero art, and 0 of 2 with a skill-router
content row that answered hero markup with "Load craft-layer:asset-sourcing for index.html" — the
line arrived after the index.html Write and was ignored (`-tmp-landing-test-run-{5,6}/`). A generic
"load this skill" line is too weak, so this hook states the fact (this file's hero has no art,
Blender X is at this path) and the next commands, with the plugin root expanded so every path can
be read or copied as printed. skill-router's row was removed the same day (plugin-skill-router.md
§ route.test.sh, "Case 30 and the hero row"): two nudges on one write would be noise.

- **Trigger.** The hero test is the router row's ERE (the word `hero` in an id, class or className
  value, not inside another word). The art test reads the file after `<link>` and `<meta>` tags are
  cut, so a favicon or og:image `.png` does not count as hero art; a `.webp/.png/.jpg/.jpeg/.avif`
  or `.glb` reference, `<picture>` or `<model-viewer>` anywhere else silences it. Build output is
  judged on the path below the state root, so a project that itself lives under `build/` still fires.
- **Write|Edit|MultiEdit only, no Bash.** In all six earlier transcripts the first index.html was a
  Write tool call; Bash edits came later (sed, python heredocs) to a page that already had its
  hero. The house Bash blocks (hook-bash-writes) would add a paste of two or three blocks and an
  effects marker for a write path no observed run took first.
- **Once per session, subagents included**: key `transcript_path // session_id`, hashed, under
  `cc_plugin_state <root> craft-layer`. The marker is created with noclobber before find-blender
  runs, then holds its answer (`<command><TAB><version>` or `none`), so a killed or parallel run
  stays silent and no session searches twice. No Blender: silent, cached.
- **Off**: `CC_RENDER_NUDGE=off`, the option `CLAUDE_PLUGIN_OPTION_CC_RENDER_NUDGE` once plugin.json
  declares `cc_render_nudge`, and the house-wide `CC_REMIND=off`.
- **Latency** (20 runs each, two `claude -p` sessions running beside it): a non-markup write 4 ms
  median, 6 max; a hero file after the session spoke 16 / 17 ms; the first hero file, find-blender
  included (Blender 5.3.0 in `~/Applications`), 86 / 121 ms. Timeout 15 s; find-blender runs under
  `timeout 8` where that exists (not stock macOS).
- **Misses**: a `<Hero>` component, Astro `class:list`, Svelte `class:hero`; art the page gets from
  CSS `url()` or another file (it fires anyway); every hero file after the first in a session.

Fresh sessions, 2026-12-21 (the acceptance test): `.cc-artifacts/program-2026-12-21/landing-test/prompt.txt`,
which never names Blender, Opus 5.5, `--max-budget-usd 6`, six branch plugins, from a copy of
`/tmp/landing-test/base`; outputs `run-h{1..4}.json` beside the prompt, transcripts
`~/.claude/projects/-tmp-landing-test-run-h{1..4}/`.

| run | wording | fired | rendered (render.sh calls, WebP layers in the hero) | cost | minutes |
| --- | --- | --- | --- | --- | --- |
| h1 | first | yes | no (0, none) | $1.81 | 6.9 |
| h2 | first | yes | no (0, none) | $3.22 | 12.3 |
| h3 | adjusted | yes | yes (4, base + subject) | $3.94 | 13.5 |
| h4 | adjusted | yes | yes (5, base + subject) | $3.55 | 12.5 |

First wording: both sessions had already built the hero around an animated CI-pipeline demo when
the line arrived after the index.html Write, went straight on to styles.css, and said why at the
end: h1 "I didn't add a rendered 3D image to the hero or use `/craft-layer:craft`, to stay within
the budget. The animated pipeline already shows what the product does"; h2 "I skipped the
suggested 3D render of the hero because the pipeline race already shows the product". The one
adjustment answered those two reasons in the message: a demo or diagram is not hero art, keep it
beside the render; the measured cost (run-7, which was asked for a Blender hero: $2.65 and 8
minutes for the whole page, inside the $2.10-3.30 and 7-11 minutes of runs 1-6, which drew CSS and
SVG); neither reason is a reason to skip; and the first step became "Next tool call: Read …". Both
reruns rendered: h4 straight after the index.html Write, h3 after writing its CSS, JS and a first
browser pass. Each copied the kit, wrote `artwork/hero.py`, rendered two layers, placed them with
`layer-motion` and left two first-party records in ASSETS.md. Two runs per arm cannot separate the
wording from chance; art quality was not judged. The cost line is Opus 5.5 on this machine and will
drift with the model.

**Review fixes, 2026-12-21.** The cost line cited run-7 ($2.65, 8 minutes), a session asked outright for a Blender
hero, not one of the two that rendered because of this note. It now cites h3 and h4, $3.94 / 13.5 and $3.55 / 12.5
minutes, against $2.10-3.30 and 7-11 for runs 1-6: about a dollar and five minutes more, so the clause telling the
model that the session's budget is no reason to skip was dropped. The skip line keeps "a demo already in the hero is
not a reason to skip". Not re-run live with the new wording; h3 and h4 had the old one.

**Build-ask gate, same review.** The hook fired on any hero file: a bug fix to `Hero.tsx` in an existing app got
the nudge. It now speaks only when a typed prompt in the session's transcript asks to build or redesign a product
surface, or the session ran `/craft-layer:craft`. The test is `build_ask`, a copy of taskmaster's
`intake_surface_ask` (plugins share no code; look-first.sh holds the same copy, byte for byte) plus "want/need a
<surface>", so the site probe's "We want a full website" counts. User records only, `tool_result` lines dropped by
grep before jq, each prompt cut to 400 characters after backtick spans. It runs after the marker check and before
the claim, so a session that is not a build spends nothing and a later build prompt still fires. Latency of the
function alone: 18-23 ms on a 60 MB synthetic transcript, 104 ms warm (230 cold) on a 306 MB real one. Misses: a
build ask phrased as a question, past 400 characters, noun first or in the passive.

2026-12-22, review findings H1 and M4: `build_ask` gave way to the shared `templates/blocks/build-ask.md` (`cc_build_ask_seen <transcript> /craft-layer:craft`), pasted into look-first.sh, intake.sh and notice.sh too; a prompt behind IDE context now counts, where the old jq dropped every prompt opening with `<`. Standing: gate (`render-nudge.test.sh` "a build ask behind IDE context counts", string and list-of-blocks shapes; red on the previous hook).

## plugins/craft-layer/scripts/__tests__/render-nudge.test.sh

Written 2026-12-21. Payloads carry `session_id`, `transcript_path`, `cwd`, `tool_input.file_path` and
`tool_response` as the host sends them; each call runs under `env -i` with a temp HOME and a PATH
of symlinks, so only the fake `~/Applications/blender-4.2.0-linux-x64/blender` (which logs each
run) can answer, and the no-Blender cases SKIP where `/opt`, snap or Blender.app hold one. Against
a no-op hook in a scratch copy of the plugin: 19 pass, 6 fail (the speaking case, its paths, the
cached marker, the run count, the JSX case, the favicon case). Each guard was also removed alone and
watched fail: no art test (the hero.webp case), no build-path test (dist/index.html), no
`<link>/<meta>` cut (the favicon case), no marker claim (four one-shot cases).

Review fixes, 2026-12-21: each session's payload now carries a real transcript holding the landing-test prompt
(the hook reads it), and `awk` joined the PATH of symlinks. New cases: the cost line names $3.94 and $3.55 and not
$2.65 or the budget; a fix prompt's Edit of `Hero.tsx` is silent and runs no find-blender; a build prompt later in
that session speaks; a `/craft-layer:craft` run counts. Against the hook before the fixes: 25 pass, 3 fail (the
speaking case on the cost line, the fix-prompt silence, the later build prompt).

## plugins/craft-layer/hooks/look-first.sh

Written 2026-12-21. craft-layer's "Hero first on a marketing build" rule (`commands/craft.md`) says
the first deliverable shown is the first viewport at production fidelity, shot at 1440 and 390 and
Read, before any infrastructure phase. Its standing was agent-graded and nothing read the order. The
site probe (`.cc-artifacts/program-2026-12-21/probes/site/RULE.md`, `RESULTS.md`, `scores.json`)
gave plain Opus 5.5 v1's shape of ask (Astro, Cloudflare Workers, SEO, an early-access waitlist,
"marketable, with motion design"): 0 of 5 runs looked at a screenshot of their own page before their
first infra write, and 0 of 3 with the design doctrine appended. This hook makes the order visible
at the moment it goes wrong.

- **Bash, not only Write/Edit/MultiEdit.** The dispatch asked for a Write/Edit/MultiEdit hook. In the
  eight probe transcripts the first infra write was a `cat > … <<'EOF'` heredoc in seven and a Write
  in one (site-A-2, `worker/api.ts`); v1's own (`cloudflare.config.ts`, `.github/workflows/`) were
  Bash heredocs and a python edit. A Write-only matcher would have heard one of nine. So the matcher
  is `Write|Edit|MultiEdit|Bash` and Bash targets come from the pasted `bash-write-targets` block,
  capped at `MAX_BASH_TARGETS=8`. A relative target after an in-command `cd` is still judged: the
  hook classifies by name and judges the site by the payload cwd's state root, and never touches
  the file. A python `open()` write is invisible before it runs (PreToolUse); none of the nine first
  writes was one.
- **Infra**: `wrangler.toml/json/jsonc`, `cloudflare.config.*`, `_headers`, `netlify.toml`,
  `vercel.json`, `.github/workflows/*`, `*.sql`, a `migrations/` segment, a route under
  `pages|app|routes|server/api/` or a root `api/`, root `functions/` or `worker(s)/`, any `waitlist*`
  file. Build output (`dist/ build/ .astro/ .next/ .wrangler/ node_modules/`), `.cc-artifacts/` and
  a target outside the state root are not.
- **Site**: a `package.json` up to three levels down (`node_modules`, `.git`, `.cc-artifacts`,
  `dist`, `build`, `vendor` pruned) naming astro, next, vite, nuxt, svelte or @sveltejs/kit, or a
  root, `src/` or `public/` `index.html`, or a page-extension file under `pages/`, `routes/` or
  `app/` four levels down. This repository has none, so editing its own workflows stays silent.
- **Looked**: a line of the transcript, or of one under its `subagents/`, that is an image
  tool_result or a Read of a .png/.jpg/.webp. Any image counts, a logo or an og.png too: a false
  silence, never a false note. An unreadable or absent transcript is silent.
- **Once per session**: key `transcript_path // session_id`, hashed, under
  `cc_plugin_state <root> craft-layer`; the marker says `denied` (`spoke` before the S4 rework below) or `looked` (a session that already
  looked is not grepped again). A non-site or non-infra call writes nothing, so it spends nothing.
- **Off**: `CC_LOOK_FIRST=off`, option `cc_look_first`, `CC_REMIND=off`.
- **Over-fires** (as first written): once per session in a backend session of an existing web app (a
  Laravel migration beside a vite package.json, a CI edit in a Next app) where no image was viewed. Closed by the
  build-ask gate below.
- **Latency** (20 runs, no other load of this session's): a Bash call that writes nothing 8 ms
  median, 11 max; a Write of a page 8 / 10; the first infra write grepping a 20 MB transcript with
  no image, then speaking, 35 / 42; an infra write after the session spoke 21 / 24. Timeout 10 s.

Replay, 2026-12-21: every Write, Edit, MultiEdit and Bash call of the eight site-probe transcripts,
in order, through the hook, each against a content-free skeleton of its own transcript up to that
call (types, tool names, Read paths, tool_result content types; the copy of the real prefix was
refused by the privacy hook), the original project root mapped to a scratch dir holding an astro
package.json. It spoke in 8 of 8, each time before the run's first image Read: A-1 at call 14
(`worker/tsconfig.json`), A-2 13 (`worker/api.ts`, Write), A-3 14, A-5 11, B-2 20 and B-3 8
(`wrangler.jsonc`), A-4 16 and B-1 16 (`cloudflare.config.ts`). v1 was not replayed: its transcript
holds image tool_results from line 33, long before its first infra write, so it would have stayed
silent; v1's failures were elsewhere (`.cc-artifacts/acme-review-2026-12-21/understanding-findings.md`).

Host check, 2026-12-21: `claude -p` (2.1.353, claude-haiku-5-5, `--plugin-dir` this plugin) in a
scratch Astro folder, asked to write wrangler.toml by heredoc and quote any hook context: it quoted
the note's first sentence verbatim and named it a PreToolUse hook, $0.004. Whether an Opus session
building a whole site then takes the look was not run.

**Build-ask gate, 2026-12-21 review.** The over-fire recorded above (a Laravel migration beside a vite package.json)
is closed: the hook now speaks only when a typed prompt in the transcript asks to build or redesign a product
surface, or the session ran `/craft-layer:craft` (`build_ask`, the copy described under render-nudge.sh). It runs
after the transcript check and before the marker, so a backend session writes no marker and re-reads its transcript
on each infra write: about 100 ms on a 306 MB transcript, 20 ms on 60 MB. Site-A-1's prompt ("We want a full
website, marketable … Build it now") passes the test; the landing-test prompt does too.

**Send-back once, 2026-12-21 (S4 of `.cc-artifacts/program-2026-12-21/understanding-proof/RULE.md`).** Pre-registered
pass line: this branch views a screenshot of its page before its first infra write in at least one more of two fresh
sessions than master. S4b (the marketing-site prompt, `probes/site/prompt.txt`, transcripts
`~/.claude/projects/-tmp-uproof-S4b-{B,M}-{1,2}/`), main-thread tool-call index: B-1 wrote `wrangler.jsonc` by Bash
heredoc at call 9 and first Read an image (`hero-1440.jpg`) at 29; B-2 at 8 and 28; the note fired on that write in
both. Master: M-1 `worker/validate.ts` at 8, first image (`public/og.png`) at 19; M-2 `cloudflare.config.ts` at 21,
`og.png` at 28. Looked first: B 0 of 2, M 0 of 2, a fail. A note that arrives with the write cannot move the write:
the call is already decided and runs in the same step, and the model read the note, wrote on, and looked about 20 calls
later exactly as master did. Reworked: the same conditions now DENY that one call (`permissionDecision: deny`, the
reason the hero-first steps and the off switch), the marker `denied`. Every later infra write in the session passes,
the same file retried too, so a model that disagrees loses one tool call, not the session, and the hook cannot loop.
A deny-capable PreToolUse hook needs a lane row (`pc_lanes_coverage`): `craft-layer:look-first`, phase `any`, owns
`infra-before-look-sendback`. Phase `any`, not `build`: the hook bounds itself by session state (a build ask, no image
viewed, one deny), not by a phase sentinel.

S4c, 2026-12-21: the same prompt, plugins and flags as S4b, `claude -p` 2.1.354, claude-opus-5-5, `--permission-mode auto`,
two fresh sessions in parallel from copies of `/tmp/uproof/base` (results `understanding-proof/runs/S4c-{1,2}.json`,
transcripts `~/.claude/projects/-tmp-uproof-S4c-{1,2}/`). The host shows the deny to the model as an error result,
`PreToolUse:Write hook error: <reason>`. S4c-2: denied at call 9 (one Bash heredoc writing `worker/tsconfig.json`,
`wrangler.jsonc`, the migration, the Worker and `_headers`); it answered "The plumbing hook wants a screenshot of the
home page first, so I'll build the visual side", Read `home-1440.jpg` at 26 and `home-390.jpg` at 31, named the
headline wrap and a 390 px sideways scroll as fixes, then wrote the same infra at 35. Looked first. $3.60, 11.6 min. S4c-1:
denied at call 21 (a Write of `cloudflare.config.ts`), but that call sat in one assistant message of six parallel
Writes, and call 23 of the same message (`migrations/0001_waitlist.sql`) had been issued before the deny came back,
so it passed; call 34, a later message, wrote `src/pages/api/waitlist.ts` without a look (let through by design). It
then rendered a Blender hero, Read it at 39, shot and Read 1440 and 390 at 52 to 59, and wrote `cloudflare.config.ts`
at 72. Not looked first. $4.39, 12.6 min. Looked first: 1 of 2 against 0 of 4 for master and the advisory note, the
pass line met. Two runs, so this is a direction, not a rate. Open: a deny reaches one call, not its parallel siblings in
the same assistant message; scoping the one send-back to every infra write of that message would have stopped call 23
in S4c-1, not call 34, and is unbuilt.

2026-12-22, review findings H1, M4 and M5: the build-ask test is the shared block (see render-nudge.sh above), so a prompt behind IDE context arms the deny. The deny could land in a subagent, whose payload names `agent_id` (the parent's transcript and session), and so spend the session's one send-back on a worker that cannot answer for the user's ask; a subagent's write now passes and claims no marker. The reason gained a way out for work that is not a site build: say so in one line and write the file again (the marker already lets the second write through). Standing: gate (`look-first.test.sh` "a subagent's first infra write passes and leaves no marker", "naming the way out", and the two IDE shapes).

## plugins/craft-layer/scripts/__tests__/look-first.test.sh

Written 2026-12-21. Fixtures are real: `look-first-calls.json` holds site-A-1's first infra write
(call 14), its build line (call 32) and its package.json heredoc (call 10), site-A-5's `sed -i` of
`public/_headers`, and v1's first `cloudflare.config.ts` heredoc, extracted by jq and checked for
addresses and home paths. `look-first-a1-transcript.jsonl` is the content-free skeleton of site-A-1's
transcript up to call 14; `look-first-a1-shot.jsonl` the skeleton of its Read of `d1.png` and the
image result. The package.json adds the dependencies its `npm install` line wrote after the heredoc.
Payloads carry `transcript_path` as the host sends it. Against a no-op hook in a scratch copy of the
plugin: 14 pass, 9 fail, the site-A-1 replay first. Each guard removed alone and watched fail: the
Bash branch (7 cases), the image test (the screenshot case), the subagent image test, the site test
(v1's command in a non-site repo), the build-output test (`dist/_headers`), the marker claim (the
marker and once-per-session cases).

Review fixes, 2026-12-21: `transcript()` writes site-A-1's prompt (the probe's `prompt.txt`, the product name
made neutral) before the skeleton, since the hook now needs a build ask; `PROMPT=` swaps it. New case: a migration
Write in a vite+Laravel repo whose prompt asks for a migration is silent and writes no marker. Against the hook
before the gate: 23 pass, 1 fail (that case).

Send-back rework, 2026-12-21 (S4): `hook()` now prints `DENY: <reason>` for a PreToolUse deny and any other output raw,
so a stray additionalContext fails a silent case. The site-A-1 replay expects the deny and each step of its reason;
the marker reads `denied`; new case: the same write retried in the session, still without a look, passes. Against the
advisory hook: 18 pass, 7 fail (every case that expects a deny, the marker). Against a deny that re-arms on every
write (no marker check, marker overwritten): 23 pass, 2 fail (the retry and the subagent's second write).
