## The goal: minimize what a reader has to hold in their head

Code is read far more often than it's written, and a reader has a small working-memory budget.
Every extra live variable, nesting level, hidden side effect, or ambiguous name spends part of
that budget before the reader gets to the actual logic. Low-cognitive-load code spends that
budget on the problem, not on decoding the code.

## Function fits on screen

If a function doesn't fit on one screen without scrolling, the reader has to hold the top of
the function in memory while reading the bottom — that's a direct tax on comprehension. Long
functions are usually doing more than one job; split by responsibility,
not by arbitrary line count. Extract named sub-steps: `validateInput()`, `applyDiscount()`,
`buildReceipt()` reads as a summary of what the function does, in order, versus 150 inlined
lines the reader must simulate to understand.

## Guard clauses over nesting

Deep nesting forces the reader to track multiple simultaneously-true conditions to understand
any inner line. Invert conditions and return/continue early so the main body is flat and
represents the "normal" path with preconditions handled up front.

## Avoid boolean params

A boolean parameter forces the reader (and every call site) to decode what `true` means without
looking it up, and it silently signals the function does two different things depending on the
flag. Split into two named functions, or use a named-options object where the key documents
itself — `renderList(items, true)` against `renderCompactList(items)`.

If the function starts accumulating multiple boolean flags, that's a stronger signal it's
secretly several functions glued together — split it before adding a third flag. The
named-options object is the boolean-param fix only when every field has a concrete consumer
today; yagni-check's options-object red flag targets speculative fields, not this.

## Locality of behavior over scattered indirection

Prefer code where the behavior relevant to understanding a line is nearby — in the same
function or file — over code that's technically "clean" but forces the reader to jump through
four files and two levels of dependency injection to see what actually happens. Indirection
earns its cost only when it removes real duplication or isolates real variation; indirection added purely for "layering" makes the reader do the
integration work the code should have done for them.

- Prefer a slightly longer function with the logic visible over scattering it across
  many tiny one-line wrapper functions that exist only to satisfy a style rule.
  If the reader has to open several other files just to trace one call, the split has
  gone past the point of paying for itself. Weigh a split by its depth: what a caller must
  learn to use the unit — its signature, the call order it requires, its error modes, the
  config it needs — against what the unit gets done for them. A unit whose interface is as
  wide as its body is a pass-through: inline it — unless it is the seam at a genuine boundary
  (a vendor, a process edge, a slot a test fills), which solid-principles keeps. Standing:
  **recorded**.
- Keep configuration/constants near where they're used unless they're genuinely shared
  across many call sites — a single-use constant defined 300 lines away from its one usage
  costs a lookup for no benefit.

## Few live variables per scope

Every variable alive in a scope is something the reader must track for the rest of that scope.
Narrow variable lifetime: declare as close to first use as possible, and let variables go out
of scope (return early, use a block) as soon as they're no longer needed rather than keeping
a wide, long-lived set of mutable locals that all interact by the end of the function.

## When to apply

Apply these checks while writing new code and specifically during self-review before a change
is considered done: read the diff as a stranger would, and note every place you had to pause to
decode a name, hold extra state in your head, or trace into another file to understand a single
line. Each pause is a concrete, fixable instance of cognitive load.
