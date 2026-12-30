## Red is the point

A test never seen failing is unverified. It may pass vacuously — asserting
nothing, asserting a tautology, exercising a mock instead of the code — and
a vacuous test is worse than none, because it reports safety that does not
exist. The tautology tell: the assertion recomputes the expected value the way
the code does (`expect(total(items)).toBe(items.reduce(...))`), so it passes by
construction and red-before-green never catches it — the test is red only while
the function is unimplemented. Expected values come from an independent source: a
known-good literal, a worked example, the spec. The failing run is the only direct evidence the test CAN fail, which
is the only property that makes it worth keeping. Skipping red because "it
obviously fails" discards the single observation the discipline exists to
produce. Tests written after the implementation pass on their first run, so
that evidence is unobtainable — which is why after-the-fact tests, whatever
their coverage number, are not TDD.

## Green buys nothing extra

The minimum to pass often feels dumb — return the constant, handle the one
case, ignore the parameter. That feeling is correct, not a problem. If the
hardcoded return is wrong, the NEXT test on the list forces it out; if no
test on the list would ever force it out, either the list is missing a
behavior or the constant genuinely is the requirement. Generality is bought
with the next failing test, never with speculation — the plan-change (yagni-check guide)
discipline applied at test granularity. Building
the flexible version "while you're in there" produces untested branches by
definition, since no red test demanded them.

## Refactor includes the tests

On green, clean both sides: dedupe setup into factories and shared helpers,
extract builders, rename tests whose names drifted from what they assert.
Two hard lines:

- Never weaken an assertion to make a refactor pass. An assertion in the
  way of a refactor is either wrong (a previous cycle's bug — fix it as
  one) or right (the change alters behavior — it is not a refactor).
- Never add behavior during refactor. A new idea mid-cleanup goes on the
  test list and gets its own red test.

## The test list

Before the first test, jot the behaviors as a checklist: happy path, each
validation rule, each boundary, each failure mode — and name the seam each one is
tested at (the public boundary, not the helper you just wrote); in ad-hoc work
confirm the list and its seams with the user before the first test, and skip that confirmation
when a task card already fixes them. A behavior the request leaves open (what an empty input returns,
which error a user sees) is a question for the user, never a test you write from a guess. That is the plan — burn
it down one cycle per line. Cases discovered mid-cycle are appended to the
list, not folded into the current cycle; the test in front of you stays
about one behavior. The list is done when it is empty and no behavior you
would be embarrassed to lose is missing from the suite; then run the full
suite once.

## Cycle size

Minutes, not hours. One behavior in, one green out. A red phase that drags
means the step was too big — back up, split the behavior into smaller
lines on the list, take the smallest. A test that is painful to write is
design feedback, not a testing problem: interfaces that are hard to drive
from a test are hard to drive from calling code.

## When TDD is the wrong tool

- Exploratory spikes: when the solution's shape is unknown, spike freely
  without tests — then throw the spike away and TDD the real thing.
  Keeping the spike and back-filling tests is testing after with extra
  steps; "adapting it as reference" is the same thing in disguise.
- Pure glue and configuration with no logic to get wrong.
- Generated code owned by its generator.

The exemption list is short and does not include "too simple to test
first" — that phrase is how untested code ships. Simple code means the
test is cheap, not optional.

## Anti-patterns

- Tests written after the implementation, presented as TDD. Coverage, yes;
  evidence the tests work, no.
- Batching five red tests before writing any code. Failures stop pointing
  at one behavior, and the minimum-to-pass discipline collapses.
- Skipping the red run because "it obviously fails". Obvious is not
  observed.
- Going green on a failure never read — the test failed on a typo, the
  code got written, the test passes, and what it verifies is unknown.
- Asserting implementation details so the refactor step breaks green. The
  loop punishes this immediately; the fix is behavior-level assertions
  (testing-best-practices), not skipping refactors.
- Hardcoded returns that no later test forces out — the loop gamed from
  the inside. The missing entry belongs on the test list; add it.
- Deleting or skipping a red test to get to green. Red says the code is
  wrong; the test is innocent until the assertion itself is proven wrong.
