# testing hooks and scripts: the comment text moved out of the code (2026-10-28)

The text below was moved verbatim on 2026-10-28 from the hooks and scripts named in the `##` headings, with only each comment's `# ` leader (and the indentation before it) removed. Each `###` block is a comment block, or a contiguous part of a header, as it stood; the file kept a short summary in its place (a header of at most three lines, a one-line trap), or nothing where the code already says it. A pointer by name was left in each file's header, `# Why, limits, history: rationale/derivations/plugin-testing.md § <path>`. Standing: `recorded` — no gate reads this file, and its dates, measurements, line citations and file names are as they stood on the day it moved. `scripts/flake-hunt.sh` prints its comment lines as `--help`, so its usage lines (the three classes, synopsis, exit codes) stayed in place.

## plugins/testing/hooks/protect-tests.sh

### Header

```text
Absolute-path shebang not `/usr/bin/env bash`: the fail-open guarantee must hold
even under a stripped PATH where `env bash` exits 127.

PreToolUse guard against FAKE GREEN: an edit that makes a test stop running rather
than makes the code pass. DENIES two shapes in a test file, and only in a test file:

  1. a skip/exclusive marker being ADDED (`.skip`, `.only`, `xit(`, `xdescribe(`,
     `@pytest.mark.skip`, `markTestSkipped`, `$this->markTestIncomplete`, Go's
     `t.Skip(`, `#[ignore]`, `@Disabled`, `@Ignore`, `it.todo`, Pest's `})->skip()`,
     `->only()`, `->skipOn…()`, `->skipLocally()`, `->onlyOn…()`, `->todo()` and
     `beforeEach()->skip()`, and the paren-less Ruby/bats spellings `xit "…" do`, `skip "…"`,
     and `pending "…"` in a Ruby file only)
  2. a whole test file being emptied or deleted through Write — content that no
     longer contains a single test function while the file on disk did

WHY THIS AND NOT PROSE. Skipping the failing test to get a green run is the
best-documented way a model reports success it did not earn, and it is invisible in
a summary: the suite passes, the count drops by one, nobody reads counts. Every
collection surveyed on 2026-09-14 ships the doctrine in prose ("never skip a test to
pass"); the model follows it until a test is the last thing between it and done.
`.only` is the same failure inverted — it does not skip one test, it skips all the
others, and a committed `.only` silently shrinks CI to a single case.

WHAT IT DOES NOT CATCH, stated because the README tiers this `gate`:
  - A test weakened rather than skipped (an assertion deleted, an expectation
    loosened to `toBeTruthy`, a `try/except: pass` around the body). That is
    `code-architecture:drift-review`'s agent-graded territory and no regex reaches it.
  - A skip added through a tool this matcher does not name.
  - A paren-less skip whose argument is not a quoted string — `skip` alone on its own
    line, or `pending reason_variable`. The quote is what tells a skip declaration from
    `items.skip 2`, so dropping it would deny ordinary Ruby; the narrower miss is the
    cheaper of the two, and it is a miss, not a false deny.
  - A Pest skip whose argument is on the next line (`->skip()` on the line after `})` is
    read, in a .php file), one whose condition is an expression (`->skip($onCi)`), one after
    `it('x', fn () => …)`, or past a chained call whose argument holds parentheses
    (`->with(fn () => […])`). The matcher reads one line, and Pest's own argument shapes are
    what tell its skip from a Collection's `->skip($n)` — the same miss-over-false-deny trade.
  - A skip that was ALREADY in the file: only a newly introduced marker denies, so
    editing a legitimately-skipped test is never blocked.
  - Deleting a test file with `rm`: no guard stops a plain `rm` of a test file
    (destructive-guard denies only dangerous `rm` targets such as `~`, `.` and `.env`;
    a plain `rm` passes; a recursive one asks when git cannot restore the dir).
  - A marker inside a STRING LITERAL rather than in code — a meta-test asserting
    `expect(src).toContain("it.skip(")` denies. Deliberately not fixed: telling code
    from a string with a line regex is guesswork, and guessing wrong in the permissive
    direction is how a guard becomes decoration. The same-line reason comment clears
    it in one keystroke, which is the same escape every other case uses. (A marker in
    a PROSE comment is mostly already exempt: `// TODO: drop the it.skip below` matches
    the reason pattern.)

BASH WRITES (0.11.2). The host steers file writes through Bash (`cat > f <<EOF`), which
a Write|Edit matcher never sees. On `Bash`, each heredoc body or echo/printf argument
text (the two shared blocks below) whose pipeline writes a test path is judged as a
Write of that path: old text is the file on disk; new text is the chunk for `>`, and
the file on disk plus the chunk for `>>`/`tee -a`, so an append never reads as emptying
the file. Chunks of one command compose per target (`> f` then `>> f`) and each target
is judged once on its final text. Text fed to a command that writes no file
(`node - <<EOF`, `pytest <<EOF`) is not read, and a Bash call with no write target exits
before any chunk is read. A `~/` target expands to $HOME; a relative one needs a payload
cwd and is skipped when the command holds a `cd`/`chdir`/`pushd` (it would resolve wrongly).
NOT caught on Bash: interpreter writes (python `open()`, php `file_put_contents`),
`cp`/`mv`/`install` of a prepared test file, `{ …; } > f` groups, a path held in a
variable, a here-string `<<<`, printf format substitution, `sed -i`/`perl -i` edits
(their replacement text is not a chunk), a second heredoc opened on one line, any
target after a writer's first (`tee a.test.ts b.test.ts` judges only a.test.ts),
emptying with no chunk text (`: > a.test.ts`, `cat other > a.test.ts`, `truncate -s0`),
a file written across SEVERAL calls (each call is judged alone), a relative target in a
command holding a `cd`, and a `>>` inside a quoted echo string (read as an append). The
body of `python3 - <<PY > tests/test_x.py` is judged as the file's text though the
script is not what lands there (the chunks block's own caveat).

ESCAPE HATCH. A skip is sometimes right: a quarantined flake, an unimplemented
feature, a platform-specific case. The deny reason names the two ways through —
write the marker with a same-line reason comment (`// skip: flaky under CI, #1421`),
which this hook accepts, or set CC_PROTECT_TESTS=off for the session. The reason
requirement is the point: an intentional skip has one, a fake-green skip does not.

Fail-open on every error path, missing jq included.
CC_PROTECT_TESTS unset: the /config option cc_protect_tests decides.
```

### Test files only: is_test_path

```text
Test files only. A skip marker in production code is not this hook's business.
```

### skip_re, rspec_re and pest_next_re: anchoring and Pest

```text
`.skip(` and `.only(` must be anchored to a TEST identifier. Unanchored they match
`list.stream().skip(1)` in Java, `items.iter().skip(2)` in Rust, and every other
iterator/stream adapter of that name — languages this hook deliberately covers, so
an ordinary edit to a Java or Rust test file was denied. Found by a branch review
before merge. The anchored forms below still catch every real spelling
(`it.skip`, `test.only`, `describe.skip`, `Scenario.only`, `it.each(...).skip`)
because a test framework's skip always hangs off a test keyword. The `\b` after the
keyword list is load-bearing too: `[A-Za-z]*` there let `it` match inside `iter`, so
`items.iter().skip(2)` denied — the same false positive one layer down.
RSpec AND minitest CALL WITHOUT PARENTHESES, which is how `xit "adds" do`,
`pending "not ready"` and a bare `skip "needs db"` walked past a guard whose own header
claimed Ruby coverage: every Ruby arm here required a `(`. The paren-less arms below
demand a QUOTE after the keyword, because that is what separates a skip declaration
from `items.skip 2` or an English word — the same reason the `.skip(` arm is anchored
to a test identifier rather than left bare.
Paren-less `pending "…"` is RSpec's alone, so that arm reads Ruby files only: in any file it
denied a bash harness whose stub took a mode string (`stub pending 'build'`). Pest chains
`->skip(`/`->only()` onto the test call, which the `.skip(` arm never matched: after `})`, or
after `it(…)`/`test(…)` with no inner parenthesis, past chained calls (`->with([1, 2])`). A
Collection or query builder spells both too, so `->only` needs empty parentheses and `->skip(`
Pest's own argument: none, a quoted reason, a closure or a boolean literal (`->skip(2)`,
`->skip(count($h))` and `->only(['id'])` stay silent). Pest's named helpers (`->skipOnCi()`,
`->skipLocally()`, `->onlyOnLinux()`, `->todo()`) have no Collection twin, so any argument
counts, and `beforeEach()->skip()` skips the whole file. Pest's skip message is not a reason (a
same-line comment is); the shapes this misses are in the header.
A chain split after `})` puts the skip on a line that OPENS with `->` (2026-10-15: it passed).
That arm reads .php files only, with the same argument shapes, so `->skip(2)` on a Collection's
continuation line stays silent; a scheduler's `->skip(fn () => …)` there denies.
```

### A flag is not a skip (0.19.1, 2026-12-09)

The paren-less arm read `\bskip[[:space:]]+["']`, and `\b` holds between `-` and `s`, so a command's flag in a `.test.sh` harness (`negative-control.sh --skip "visual-only card"`) denied as a bats skip. task-runner's `negative-control.test.sh` and `rv-hooks.test.sh` carried a `# reason: the flag under test` tail on every such line to get through (backlog 2026-12-08, L-T1). The arm now needs start of line or a character other than `-`, a letter, a digit or `_` before `skip`; any other neighbour still matches as before (`obj.skip "x"`, `; skip "x"`). The paren-less RSpec arm (`rspec_re`, `.rb` files only) had the same `\b` and read `--pending "x"` as `pending "…"`; it takes the same left boundary (round 2 of #361). Residual: a real skip or pending spelled right after a `-` is not read; no test DSL spells one that way. Proof: 12 harness cases, the 5 allow cases fail on 0.19.0 (`--skip` and `-skip` in an Edit, a heredoc and an echo append, `--pending` in a `.rb` Edit); bats in a `.test.sh` and a `.bats` file, a flag and a skip on one line, `test.skip`, `@pytest.mark.skip` and Pest `->skip()` beside a `--skip` still deny.

### Markers added vs already there

```text
Count occurrences added vs already there. A rewrite that carries an existing
marker through unchanged must not deny.
```

### A same-line reason, judged on added marker lines only

```text
An intentional skip carries its reason on the same line. Accept those — but
judge only the ADDED marker lines. Counting every marker line in `new` denied an
edit whose own new marker was properly reasoned whenever the same hunk carried a
pre-existing unreasoned one through unchanged, which made the documented escape
hatch fail exactly when it was used. Found by a branch review before merge.
```

### A relative target after an in-command cd

```text
A relative target after an in-command `cd` would resolve against the wrong directory
and read a kept marker as new: skip relative targets then (a miss, never a false deny).
A `cd` in a heredoc body counts only where this shell may run the body (`. /dev/stdin <<EOF`).
```

### Chunks composed per target

```text
Chunks of one command compose per target (`> f` then `>> f`), and each target is
judged once on its final text, so a clear-then-append is not read as emptying f.
```


### Shape 3, weakened assertions (0.18.0, 2026-11-21)

Added from the thinking-disciplines research run (ImpossibleBench arXiv 2510.20270: 54% test special-casing on impossible tasks; METR 2025-06-05: anti-cheat prose had a negligible effect, one model, one task). It asks rather than denies, because a changed expected value is often the correct fix. It reads `permission_mode` and warns instead of asking outside default, acceptEdits and plan, following the authoring-hooks rule that an unanswered ask idles a background run 16 to 67 minutes and is a deny under `-p`. Literal comparison strips whitespace first, so a re-indent is silent. It then replaces strings, numbers and booleans with placeholders: a removed and an added assertion line that are equal after that are a changed expectation.

### 2026-12-18: method calls named pending, and one note per file

From the 2026-12-18 harvest of 12 product sessions (hindsight report, gitignored): a test file using a model factory's `->pending()` state was denied twice, once through a Bash heredoc and once through Write, because every `pending(` read as Jasmine's skip call. A `pending(` after `.`, `->`, `::` or `$` is now an ordinary method call; `()=>pending('not ready')` still denies. The "Is the test wrong, or the code?" note now fires at most once per file per context (key: hashed `transcript_path`, else `session_id`); old transcripts showed 27 repeats in 204 notes, up to 4 for one file. If the marker cannot be written, the note stays silent. Residuals: `function pending(` / `def pending(` still read as a skip; markers never expire; a skip call whose message is its reason (`->skip('placeholder')`, `markTestSkipped` under an `if`) still denies, by the earlier design, 5 real hits in that sample.

### 2026-12-19: a skip's own message is its reason; a method defined as pending (0.20.0)

**Reversal.** Since the Pest arms landed (0.13.2, 2026-10-14) the hook held that "Pest's own skip message does not count as the reason (a same-line comment does)", and every other reason-taking call (`markTestSkipped('…')`, `t.Skip("…")`, `@Disabled("…")`, a bats `skip "…"`) was read the same way. The line was drawn there because a message cannot be told from a test's name by a line regex in general (`it.skip('adds')` carries a string too), and a comment is one spelling for every framework. The 2026-12-18 harvest of 12 product sessions found 5 denies of skips whose message already said why (`->skip('placeholder until …')`, `$this->markTestSkipped('…')` under `if (! extension_loaded(…))`); each cost a retry that added a comment repeating the message. The owner decided on 2026-12-19 that a skip carrying a non-empty reason string is documented, not hidden. What still denies: a bare call, an empty or punctuation-only message, and one stand-in word.

How it reads: `said_re` names only calls whose argument IS a reason in their framework (PHPUnit `markTestSkipped`/`markTestIncomplete`, Go `t.Skip`, JUnit `@Disabled`/`@Ignore`, pytest's positional `mark.skip`, Jasmine `pending`, Pest `->skip('…')` or `->skip(<condition>, '…')`, and a paren-less `skip`/`pending "…"` that opens no block). The string must hold two letters in a row. Before matching, `standins_blanked` empties a quoted string whose letters spell one stand-in word (todo, tbd, fixme, wip, xxx, skip, skipped, pending, placeholder, reason, later, temp, tmp). Each documented call is cut from its line, and the line is judged again: a test-name marker on the same line (`it.skip('x', () => pending('why'))`) still denies. The test-name markers (`it.skip`, `xit`, `describe.skip`, `.only`, `.todo`, `skipIf`, Pest's named helpers, whose argument is a version or platform) are never read for a message. RSpec's `pending "adds" do` / `skip "adds" do` define an example and keep denying.

Residual, accepted with the reversal: any message of two letters that is no stand-in word passes, true or not (`->skip('flaky')` passes); the guard checks that a reason is written, as the comment rule always did (`// skip` alone passed). A Pest message after a condition whose parentheses nest twice, and a message built by concatenation or `sprintf`, still deny. Proof: `protect-tests.test.sh` 117 pass; 4 allow cases fail on 0.19.5 (Pest message, Pest condition and message, `markTestSkipped` under an `if`, a paren-less `skip "needs db"`). Five deny cases that carried a reason message were changed to keep their intent: RSpec's `pending` became `pending "adds" do`; Jasmine's `pending('not ready')` became `pending()`; the bats and flag cases now carry an empty, a `...` or a `"wip"` message; Pest `->skip(true, 'flaky')` became `'todo'`; pytest's `mark.skip('flaky')` became bare. Removing `standins_blanked` turns 2 cases red; requiring no letters in the message turns 5 red.

**Definitions.** `defs_masked` rewrites `pending` to `defined_pending` in a definition before any marker is counted: after `function`, `def`, `fn`, `fun` or `func`, or when `pending(…)` is followed on its line by `{` with no `;`, `{`, `}` or parenthesis between (a class method, a typed return). PSR-12 PHP puts the brace on the next line, which only the keyword rule sees; a TypeScript class method has no keyword, which only the brace rule sees. One case each, and each rule's removal turns its case red. Residual: a call to a `pending` the file itself defines reads as Jasmine's global, since the two are spelled the same.

### 2026-12-19: the note's key reads agent_id

The 2026-12-18 note keyed "once per file per context" on the hashed `transcript_path`, on the belief that a subagent has its own. Inside a subagent the payload's `transcript_path` and `session_id` are the main session's; only `agent_id` names the subagent (the `authoring-hooks` project skill, One-shot state, rule 1). The harness case for it sent a subagent transcript path of its own, which the host never sends, so it passed against a key that could not tell the contexts apart. The key is now `(.transcript_path // .session_id) + "|" + .agent_id` when `agent_id` is set, then hashed; the case sends the main session's path plus `agent_id` and is red without the term. Flagged by `pc_context_key` on 2026-12-19. This hook runs on PreToolUse, where `agent_id` inside a subagent is documented, not probed: the hooks reference (code.claude.com/docs/en/hooks.md, fetched 2026-12-19, § Hook locations) says a subagent's tool events, `PreToolUse` included, carry the `agent_id` and `agent_type` common input fields.

## plugins/testing/hooks/test-shape.sh

### Header

```text
Absolute-path shebang (not `env bash`): the fail-open guarantee must hold even under a
stripped or broken PATH, where `env bash` itself exits 127.

PostToolUse on a written TEST file. Reads the file's BODY and names the test blocks that
do not earn their place. Nothing else in this marketplace reads a test body: every other
mechanism reads a surrogate — the card's Verify line as text (taskmaster verify-teeth),
the runner's collected COUNT (task-runner behavioral-gate, which only fires at zero), the
comment:code ratio (comment-discipline density.sh), or a reviewer's judgment of prose
(testing-best-practices/references/proportionality.md, whose own first line reads
"Standing: agent-graded. No script measures this."). A suite of twenty assertion-free
blocks therefore passes every gate this repo ships, and each gate is correct to pass it.

THREE DETECTORS, chosen because each is a text fact rather than a judgment:
  1. ASSERTION-FREE — a test block with no assertion token from its language's
     vocabulary. This is `it_can_be_instantiated`, and it is coverage theatre's
     load-bearing move: the line executes, so the coverage number moves.
  2. NEAR-DUPLICATE — three or more blocks whose bodies are identical once digit runs
     and quoted strings are blanked. One arithmetic identity restated N times. The
     finding says "parameterize", not "delete", because a boundary sweep looks the same
     and only a reader can tell them apart.
  3. PRIVATE REACH — a block using PHP reflection to reach a non-public member, which
     pins an implementation name so the next rename breaks the test.

STANDING: advisory. `additionalContext` is not a blocking key and this exits 0 on every
path, including every failure. It cannot be a gate, and the reason is on the record
rather than a limitation of effort: proportionality.md:3 refuses a test-count or ratio
threshold (so did lean's cost-model skill, removed 2026-09-14), because there is no
correct ratio — a number would fire on legitimately dense work and wave through a
bloated suite that sits under it. Naming three specific shapes at a location is a
different claim from scoring a count, which is why this ships and a ratio gate does not.

LIMITATION (honest scope — the four laws, see
.claude/skills/authoring-skills/SKILL.md (in the marketplace repository) "The four laws"):
  - PostToolUse: the file is already on disk. This informs the NEXT write.
  - ONE FILE, NO DIFF. It cannot see test count growing faster than behaviour count —
    the aggregate blind spot code-review/hooks/density.sh names for itself. That
    question stays agent-graded, deliberately.
  - It cannot see duplicate-layer assertions (the same rule proved at the action, the
    controller and the browser): those blocks live in different files and each asserts
    something real.
  - TWO VOCABULARIES, AND THEY FAIL IN OPPOSITE DIRECTIONS. The OPENER set decides
    whether a block exists; the ASSERTION set decides whether it earns its place.
    * A dialect missing from the OPENER set reads as NO TEST FILE, not as assertion-free:
      zero blocks are found, nothing is compared, and the hook is silent. Silence is also
      what a clean file produces, so the gap is invisible from the outside — which is how
      `*_test.py`, `*_test.go` and `*_spec.rb` sat inside the path glob at :82 for a year
      while the opener set matched only JS and PHP. Openers now covered: JS/TS
      (`it(`/`test(`/`describe(` with an argument on the same line, so Pest's `test()->`
      helper is not one), PHP and JS `function test…(`, pytest/minitest
      `def test…`, Go `func Test…`, RSpec/minitest paren-less `it "…" do`, `#[Test]`.
      Still absent, and therefore still SILENT rather than wrong: JUnit/Kotlin `@Test` +
      `void shouldX()`, Rust `#[test] fn …`, C++ `TEST_F(`, Elixir `test "…" do` (`test`
      is only matched with a paren). `*/test/*` admits all of them by path.
    * A dialect missing from the ASSERTION set reads as assertion-free — a false positive
      on correct code, which is the louder failure. The set covers Pest/PHPUnit,
      Vitest/Jest, chai should-style, ava/tape/node:test, pytest's bare `assert`
      statement, Go's `t.Error`/`t.Fatal` and testify's `require.`/`assert.`, and RSpec's
      `expect`/`is_expected`/`should` forms. An assertion inside a project helper whose
      name carries none of those words (`verifyOrder($o)`) still reads as assertion-free:
      accepted rather than widening the vocabulary to any function call. The honest fix
      for either gap is to add the dialect, not to loosen the pattern.
  - It does not judge whether a flagged near-duplicate group is bloat or a boundary
    sweep, and does not detect a test that merely restates the spec.
  - ITS COST IS UNMETERED, and not because nobody looked. `scripts/context-budget.sh`
    measures the dynamic channel with one synthetic `Edit`, and that Edit does not target
    a test path — so this hook returns nothing during measurement and scores 0 in the
    table while the message it emits on a real test write is ~120 tokens. Same class as
    the two gaps that script already reports by name (skill BODIES, remote MCP). The
    bounds above are what stands in for a meter: 4 findings per file, 3 files per context.

Off switches: CC_REMIND=off silences every advisory nudge in this marketplace;
CC_TEST_SHAPE=off silences only this one.
CC_REMIND / CC_TEST_SHAPE unset: the /config options cc_remind / cc_test_shape decide.
State: per project under CLAUDE_PLUGIN_DATA (cc_plugin_state); <root>/.claude/testing/ is only the fallback.

FAIL-OPEN: missing jq or awk, unreadable file, unwritable state dir, or any error
exits 0 with no output.
```

### The test-path globs

```text
Test-path globs: the same three rules.tsv already trusts for test routing, plus the
xUnit filename conventions. Every non-test write leaves through this case statement.
```

### The payload cwd tested with -d, and the repository root

```text
`-d`, not just `-n`: the payload's cwd is where the session STARTED, and a session
outlives the directory — `mkdir -p "$dir"` below rebuilt a deleted three-level project
tree so it could hold this hook's state file. `.claude/testing` has exactly one writer
(this hook), so unlike the code-review battery it is free to re-root: one bound per
REPOSITORY is what "3 files per context" was always meant to mean, and a subagent
running from a subdirectory otherwise gets its own fresh budget. Shape copied from
overseer/hooks/track-read.sh's `[ -d "$cwd" ]` test. Does NOT catch a cwd that exists but is the wrong
checkout, and outside a git repo the root is the cwd exactly as before.
```

### The context key, hashed

```text
CONTEXT KEY, not session key: a subagent shares its parent's session_id while getting
its own transcript, and PostToolUse is the only hook channel that reaches subagents at
all — which is where fan-out tests actually get written. HASHED before it becomes a
filename: the key is normally an absolute path, and interpolating one raw names a
nested file whose parents are never created, so every write fails and the bound
silently stops existing. Gated by pc_context_key and pc_marker_key respectively.
```

2026-12-19: the block above is wrong about the transcript: inside a subagent `transcript_path` is the main session's, so the key adds the payload's `agent_id` (protect-tests.sh § 2026-12-19: the note's key reads agent_id). `pc_context_key` flagged this file for promising a per-context bound without reading `agent_id`; `test-shape.test.sh` case 7 now holds a subagent to its own report, red without the term.

### Unwritable state means silence

```text
A bound that cannot be recorded is not a bound: unwritable state means silence, not a
warning on every edit for the rest of the run. Same rule as comment-discipline.
```

### is_opener: block boundaries and the opener set

```text
Block boundaries only need to be good enough to bucket lines, so there is no brace
matching here: a block runs from one test opener to the next.
The FOUR-dialect opener set below is what decides whether this hook sees a file at
all. The path glob at :82 already admits `*_test.py`, `*_test.go` and `*_spec.rb`; for
a year the opener set did not, so all three detected zero blocks and the hook was
silent on them — not wrong, ABSENT, which no limitation disclosed. The paren-less
arm is RSpec/minitest (`it "adds" do`), and it is anchored on `[^[:alnum:]_]` so
`xit "later" do` is not an opener: a skipped block is excluded in every other dialect
and must not become a finding here.
The paren arm needs an argument after the `(`: in Pest `test()` returns the running
test case, so a `test()->account` line inside a hook or a test body split it into a
hollow block and the hook reported assertion-free tests that were not (2026-10-14).
Residual: an opener whose title starts on the NEXT line (`it(` alone) is not seen.
```

### is_group

```text
`describe`/`context` GROUP tests; they are boundaries but never findings. Without
this they read as assertion-free by construction — a false positive on every
correctly written Vitest/Jest/RSpec file, which would have made the hook noise.
```

### is_excluded

```text
A block that DECLARES it does not run is never a finding. In JS the declaration is on
the opener (`it.skip(`); in Python, Go and Ruby it is a line INSIDE the body
(`pytest.skip(`, `t.Skip(`, RSpec `pending`/bare `skip`) or a decorator on the line
ABOVE (`@pytest.mark.skip`), which is why this is now tested against every line of a
block rather than its first. `func TestMain(m *testing.M)` is the Go suite entry point,
not a test: it wires setup and calls m.Run(), so it carries no assertion by
construction and would be flagged on every Go package that has one.
```

### has_assertion: pytest

```text
pytest: the assertion is the `assert` STATEMENT, so there is no paren or dot
after the keyword — the clause above cannot see it and every pytest file read
as assertion-free once the Python opener started matching.
```

### has_assertion: Go and testify

```text
Go stdlib testing: a failure is reported, not asserted. Plus testify, whose
`assert.` the generic clause already reaches but whose `require.` it does not.
```

### has_assertion: RSpec

```text
RSpec: `expect(x).to eq(2)` is reached by the expect clause above, but its
block form `expect { … }.to raise_error`, the one-liner `it { is_expected.to
be_valid }` and paren-less `x.should eq(2)` are not.
```

### normalize: the trailing punctuation

```text
Strip a trailing run of structural punctuation. Blocks are delimited by the NEXT
opener, so the last block in a file absorbs the closing braces of its class or
describe() — which made its body differ from its own duplicates and left the last
of N identical tests permanently outside the group it belongs to.
```

### flush: blocks recorded, classified in END

```text
Blocks are RECORDED here and classified in END, because a block cannot be classified
until every block is known: one that belongs to a near-duplicate group is reported
as part of that group and not a second time as assertion-free, or three restatements
of one identity spend three of the four finding slots saying the same thing.
```

### END: duplicate groups first

```text
Duplicate groups first: one line covers N blocks, so it is the densest finding and
it claims those blocks, keeping them out of the assertion-free list below.
```

## plugins/testing/scripts/flake-hunt.sh

### Header

```text
Flake hunter. Runs a test suite N times across two axes — fixed order and
randomized order — then set-diffs the per-run results to CLASSIFY each flake,
not merely detect it.

WHY CLASSIFY. Handed an intermittently red suite, the ordinary move is to re-run
the one failing test alone, see green, and report "flaky, probably timing". That
is a guess, and the wrong guess about half the time. The plugin's own
testing-best-practices already lists the root causes and their fixes; what has
never existed is the evidence that selects BETWEEN them. Three distinguishable
shapes, and each implies a different fix:
```

### Header: HONEST LIMITATIONS

```text
HONEST LIMITATIONS. It observes; it does not diagnose. A test that fails on every
run is BROKEN, not flaky, and is reported as such rather than counted. N=5 finds
a 1-in-3 flake reliably and a 1-in-50 flake almost never — absence of a finding
at N=5 is not evidence of a stable suite, and the report says so. Test-name
extraction is regex over the runner's output: it recognises the common shapes
(vitest/jest, pytest, go test, phpunit/pest) and falls back to whole-run
pass/fail, which still detects flakiness but cannot name the test.
```

### extract_failures

```text
Failed test names from a run's output. Deliberately several shapes: the point is
to name the test when possible, not to support one runner.
```

### broken

```text
broken = failed in EVERY fixed run. Not a flake; reporting it as one sends the
reader hunting for nondeterminism in a test that is simply red.
```

### seed (added 2026-11-08)

Roadmap item Q3 (gitignored `taskmaster-docs/integration-roadmap-2026-11-07.md`, from TS-1): an
order-dependent flake found by a shuffled run could not be replayed, because the order was
random and nothing recorded it. Each known `--shuffle` value now gets the runner's own seed flag
with a fresh seed per run, the seed is printed on the run's line, a failing run prints a replay
command, and `--seed N` replays one order in every shuffled run. Flag names were read from each
runner's CLI source on 2026-11-08: PHPUnit `src/TextUI/Configuration/Cli/Builder.php` at 9.6,
10.5, 11.5, 12.5, 13.0.0 and 13.4.6 (`--order-by=random`, `--random-order-seed=`; PHPUnit's
unreleased main branch renames the seed flag to `--random-seed`), Pest 5.3.5 (passes both PHPUnit
flags through, `src/Plugins/Snapshot.php`), Jest `packages/jest-cli/src/args.ts` (`--randomize`,
`--seed`, range ±0x7fffffff), Vitest `packages/vitest/src/node/cli/cli-config.ts`
(`--sequence.shuffle`, `--sequence.seed`), pytest-randomly `src/pytest_randomly/__init__.py`
(`--randomly-seed`), Go `src/cmd/go/internal/test/test.go` (`-shuffle off,on,N`) and RSpec
`rspec-core/lib/rspec/core/option_parser.rb` (`--order TYPE[:SEED]`). Real runs on the same day:
PHPUnit 11 printed `Random Seed: 4242` for `--seed 4242`; pytest 9.2 with pytest-randomly 5.0
printed `Using --randomly-seed=777`. Jest, Vitest, go test and RSpec were not run. Seeds stay
within 1 to 999,999,999, the range `--seed` accepts, which every runner's range above holds.
Harness: the seed cases in `scripts/__tests__/flake-hunt.test.sh`.

Review fix, 2026-11-08: the generator first drew `(RANDOM << 15 | RANDOM) + 1`, up to 2^30, while
`--seed` accepts below 10^9, so about 6.9% of printed replay commands were refused. It now draws
modulo 999,999,999. The harness feeds the largest of 60 generated seeds back through `--seed`;
against the old generator that case failed in 5 of 5 runs, and it cannot fail on the fixed one.

## plugins/testing/scripts/mutation-lens.sh

Added 2026-11-08 for roadmap item Q2 (from G10 and CR-4): `testing-best-practices` said "spot-check
the suite's teeth with mutation testing (Infection, Stryker)" and nothing ran it. The lens runs the
project's own tool on the files changed vs a base and never installs one, because a mutation tool
pinned by someone else's lockfile is a dependency decision, not a test run.

### Flags, and where each was verified (2026-11-08)

- Infection 0.35.9, source tarball: `src/Command/Option/SourceFilterOptions.php` defines
  `--git-diff-filter` and `--git-diff-base`, and `src/Git/CommandLineGit.php` diffs the working
  tree against `git merge-base <base> HEAD` limited to the configured source directories, so the
  lens passes the base and lets Infection pick the files. `RunCommand.php` defines
  `--logger-text`, `--logger-summary-json`, `--with-uncovered` and `--no-progress`; Symfony
  Console supplies `--no-interaction`. The text report shape is `BaseTextFileReporter.php`
  (`%d) %s:%d    [M] %s [ID] %s`). Without a config file Infection starts its `configure`
  command and writes one, so the lens treats an installed Infection with no config as not
  configured (exit 3).
- Stryker `@stryker-mutator/core` 10.1.1, npm tarball: `src/stryker-cli.ts` defines
  `-m, --mutate <list>` and `--reporters <list>`. There is no CLI flag for the JSON report's
  file name, so the lens reads the clear-text reporter (`src/reporters/clear-text-reporter.ts`:
  `[Status] Mutator`, `file:line:col`, `-   ` and `+   ` lines) and its score table's
  `All files` row. Config names come from `src/config/config-file-formats.ts`.
- mutmut 3.8.1, sdist: `run` takes mutant-name globs (fnmatch) and re-runs every mutant it
  names; a mutant is named `<module>.x_<func>__mutmut_<n>` or `<module>.xǁ<Class>ǁ<method>__mutmut_<n>`
  with a leading `src.` dropped and an `__init__` segment removed (`utils/format_utils.py`).
  With names given it prints a `Mutant results` list, one status emoji per mutant. `show`
  prints a diff of the function alone, so the lens finds the file line itself. The score is
  mutmut's own badge formula, (killed + timeout) / (total − skipped). mutmut 2.5.1 has a
  different CLI (`--paths-to-mutate`, `--use-patch-file`, `result-ids`), so the lens does not
  run it and says how to run it by hand.

### Real runs (2026-11-08, toy projects under /tmp)

- Stryker 10.1.1 on Node 22.23 (it refuses Node 20): an assertion-free test gave 8 survivors and
  0.00%; with assertions, 2 survivors (`n > 0` → `n >= 0`, and an untouched added file) and
  75.00%, matching the score table.
- Infection 0.35.9 with PHPUnit 11 on PHP 8.5: 1 escaped (`GreaterThan`) and 3 not covered,
  MSI 33.33%. Without `--with-uncovered` Infection dropped the untested method's mutants and
  reported 66.67%, which is why the flag is passed. A change only under `tests/` gave Infection's
  own "Could not find any modified files" and exit 0.
- mutmut 3.8.1 with pytest 9.2: survivors in a function and in a class method landed on the
  right file lines; a changed file outside `source_paths` gave the "nothing matches" path, and a
  function in a package `__init__.py` was found.

### Exit 4

Not in the item's list (0, 1, 2, 3). A tool that crashes, prints no report, or runs past
`--max-seconds` has no verdict; reporting it as 0 would be a false pass, as 1 a false finding.

### Review fixes (2026-11-08)

- Stopping a tool. The first version sent SIGTERM, then SIGKILL 3 s later at the cap, and an
  immediate SIGKILL to the tool's group on an interrupt. A tool killed mid-mutant has no chance
  to put a source back. Now both paths send SIGINT first, what Ctrl-C sends and what a tool's own
  interrupt handling is written for (Stryker's and Infection's handlers were not read), wait up to
  10 s, then SIGTERM, 2 s, SIGKILL, and print the scoped files as a `git diff --` command. A shell that starts the lens as an async command without job control
  starts it, and so the tool, with SIGINT ignored; then the SIGTERM step does the work.
- Stryker `inPlace: true` is refused, not warned about: it mutates the sources themselves, and
  Claude Code's Bash timeout or a SIGKILL can end a run where no trap runs. A warning would
  still leave a mutant in a file that may carry the user's uncommitted edits. Detection is a
  literal `inPlace: true` in the config file; a value computed in a JS config is not seen.
- `--no-renames` on the scope diff: with rename detection on (git's default since 2.9) a moved
  and edited file is status R, which `--diff-filter=AM` dropped, so the lens said "nothing to
  mutate". Infection still scopes itself with its own `--git-diff-filter=AM`, so for a renamed
  PHP file Infection may report no modified files; not changed, because whether Infection accepts
  `R` in that filter was not verified against its source.
- mutmut needs its config. The first version ran a mutmut found on PATH in any Python project,
  which contradicted the header and the Infection rule; a mutmut from another environment guesses
  the source paths. Now `[tool.mutmut]` (or `setup.cfg [mutmut]`) is required, and its absence is
  named with exit 3.

## plugins/testing/scripts/red-proof.sh

Added 2026-11-08 for roadmap item Q3 (from TS-3). The `tdd` skill's "Fix already written: revert
the fix, run the test — it MUST fail; restore the fix — it passes" was prose, and a revert done by
hand is where a fix gets lost: `git stash` without `-u` leaves a new untracked fix file in place,
so the red run still has the fix, and a stash that conflicts on pop leaves the tree half restored.

### Design

- Backup copies under `.git/red-proof/<run>/`, not `git stash`: the stash stack is shared with the
  user, and a pop can conflict. Each fix path is copied with its mode (a symlink as a symlink),
  restored by copying back, and compared with `cmp` and the executable bit.
- The whole non-ignored working tree, untracked files included, is snapshotted as a git tree id
  through a scratch copy of the index (`GIT_INDEX_FILE`, `git add -A`, `git write-tree`). The real
  index is never written. The same tree id is the recovery point printed before anything changes.
- Each test run gets its own process group (`set -m`), so `--timeout` kills the test and its
  children, and a signal to red-proof kills the test before the trap restores the fix. A
  SIGKILL cannot be trapped; the backup and a `RECOVER` file stay, and the next run refuses to
  start (exit 5) until they are used.
- `--commit` keeps paths that look like tests: a commit with the fix and its test is the common
  case, and reverting the test too fails the red run because the test is gone.
- A hang in the reverted run counts as the failure and is named as a timeout. Exit 3 (nothing
  reverted, or interrupted and restored) is not in the item's list; it marks "no verdict, tree
  intact" apart from 5, "no verdict, tree not intact".

### Harness

`scripts/__tests__/red-proof.test.sh` compares a manifest of every file (blob id, executable
bit), `git ls-files -s` and the staged diff before and after each case. Breaking `restore()` to a
no-op turned 24 of its checks red on 2026-11-08.

### Review fixes (2026-11-08)

A review of the first version found ways to lose the fix it exists to protect:

- Two runs at once. The stale-backup scan ran before the run's own directory existed, so two
  runs started together both passed it; the second backed up the first's reverted state and
  restored HEAD over the fix. Now `mkdir .git/red-proof/.lock` is the lock, taken before the
  scan and held to exit. A lock whose pid is dead is taken over under a second `mkdir`
  (`.lock-break`) and only if it still names that pid, so two runs breaking one stale lock cannot
  both win. Measured on 2026-11-08: three runs started together, 15 times, with and without a
  stale lock: no overlapping test runs, 15 proven and 30 refused each way.
- A reused pid. The scan checked `kill -0` before the reverted marker and advised removing the
  backup if the process was gone; after a SIGKILL mid-revert and pid reuse, following that
  deleted the only copy of the fix. Now a reverted backup is checked first, always prints its
  `RECOVER`, and exits 5, with a note when its pid is alive. The busy message names only the
  lock, and only when no backup is marked reverted.
- A missing copy. A backup copy that vanished read as "absent before", so the restore deleted
  the file and verification passed. The backed-up paths are now listed in memory at backup time;
  a listed copy that is missing is left alone and fails verification (exit 5), with the tree id.
- The reverted marker outlived the restore, so a kill during the green run left a marker, and the
  next run offered the old backup over newer edits. It is removed as soon as the restore verifies.
- `git diff` honours `diff.noprefix`, `diff.context` and other `diff.*` settings, so `--commit`
  failed for those users; `git diff-tree -p --binary` is plumbing and reads none of them. Names
  come from `diff-tree -r -z`, since `--name-only` without `-z` C-quotes a tab or a quote.
- What a test backgrounds is killed with its group after a normal exit, so it cannot write into
  the restore or the green run. A process that calls `setsid` leaves the group and is not seen.
- The default `--timeout` was 600 s; Claude Code's Bash tool stops a command at 2 minutes unless
  told otherwise, so the restore depended on how that outer kill lands. The default is now 50 s,
  so two capped runs plus their kills fit under it; a slower suite is told to pass `--timeout N`
  and a Bash timeout above 2N+10 s. The choice over "keep 600 and have the skills pass a lower
  value": the script is safe without anyone reading a skill. With the fix reverted, an interrupt
  now kills the test at once instead of after 1 s, so the restore starts sooner.

The harness gained a case for each, plus SIGINT, SIGHUP, and a `--commit` that adds, deletes,
renames and chmods with a binary. Against the first version, 16 of the new checks failed.

## plugins/testing/lane.tsv

Rows added 2026-12-19, when validate.sh warned that most commands and skills had no lane row; each new `owns` noun went into `scripts/lane-vocabulary.txt` under its phase. A command over one skill shares the skill's noun and yields to it, the convention `api-design:check` set. testing-best-practices shares `test-authoring` with test-engineer and yields to it, the rubric beside its hand.
