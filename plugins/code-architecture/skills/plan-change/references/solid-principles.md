## The lens, not the law

SOLID is five heuristics for keeping change cheap in class and module design. Each one earns
its keep only when the pain it prevents actually exists in the code — applied by reflex, every
one of them mass-produces the indirection that low-cognitive-load and yagni-check exist to
delete. For each principle: what it demands, the detection cue in real code, the concrete fix,
and when the apparent violation is actually fine.

## S — Single Responsibility: one reason to change

**Demands:** a class or module changes for one reason — one actor or feature area whose
requirements drive its edits.

**Cue:** the same class keeps showing up in diffs for unrelated feature requests.
`ReportService` gets edited for a tax-rule change, then a PDF-layout change, then an SMTP
migration — three unrelated pressures, one file. Names that need `Manager`, `Handler`, or an
"And" to stay honest are a secondary hint.

**Fix:** split along the reasons-to-change seams, not along method count. Extract the
formatting into one unit and the delivery into another; keep a thin orchestrator that calls
both. Each resulting piece should be editable by its own feature stream without touching the
others.

**Not a violation:** cohesive small helpers grouped for convenience — a module of five pure
string functions, or a value object that both parses and formats its own data. One conceptual
responsibility may legitimately span several methods; shattering a 40-line class into four
10-line classes nobody can find costs more than the "violation" ever did.

## L — Liskov Substitution: subtypes honor the base contract

**Demands:** any code written against the base type works, unchanged and unsurprised, when
handed any subtype. Substitutability is behavioral, not just type-signature deep.

**Cue:** overrides that throw "not supported" (a `Square` IS-A `Rectangle` until `setWidth`
breaks it), overrides that strengthen preconditions (base accepts any string, subtype rejects
empty ones), weaken postconditions, or return surprise nulls where the base promised a value.
Callers doing `instanceof` checks before daring to call a method are the smoke from this fire.

**Fix:** repair the hierarchy, not the caller. Either the subtype genuinely isn't a subtype —
break the inheritance and use composition instead — or the base contract promises too much:
narrow it (a read-only base that doesn't promise `add`) so every subtype can honor what
remains.

**Not a violation:** subtypes that extend behavior, accept *more* inputs than the base
promised, or differ in performance characteristics. LSP constrains the promised contract, not
every observable difference between implementations.

## I — Interface Segregation: no forced dependence on unused methods

**Demands:** clients depend only on the methods they actually call. An interface is shaped by
its consumers, not by the convenience of its one big implementer.

**Cue:** fat interfaces with stub implementations — classes implementing a 12-method
`Repository` where seven methods throw `NotImplemented` or return dummy values just to satisfy
the compiler. Test mocks that stub a dozen methods to exercise one are the same signal seen
from the test side.

**Fix:** slice the interface along client seams — `Readable` for the consumers that only read,
`Writable` for the one that writes — and let the big implementer implement several small
interfaces. Existing callers then narrow their parameter types to the slice they use.

**Not a violation:** splitting a two-method interface nobody struggles with. If every
implementer implements everything honestly and every client uses both methods, segregation
adds files and names for zero relief. Segregate when stubs appear, not before.

## D — Dependency Inversion: abstractions at module boundaries

**Demands:** high-level policy does not import low-level detail; at significant module
boundaries, both sides depend on an abstraction the policy side owns.

**Cue:** domain logic constructing infrastructure directly — a pricing rule that news up a
database client, an order workflow with an HTTP call and retry loop inline, a driver import at
the top of a file that is supposedly pure business policy. The test suite tells on it: you
cannot test the rule without a running database.

**Fix:** define the interface the domain needs (`OrderStore`, `PaymentGateway`), inject the
concrete implementation at the composition root, and keep infrastructure imports out of domain
modules. The abstraction belongs to the consumer and is shaped by what it needs — not a mirror
of the vendor SDK's surface.

**Boundary with yagni-check:** both rules fire on single-implementation interfaces.
Split by origin, not by implementation count — one the consumer wrote to state what
it needs at a genuine boundary is this principle and stands with one implementation;
one added because a second provider might arrive is yagni-check's, and it wins.

**Not a violation:** wrapping every concrete class in an interface by reflex. A value object,
a stdlib call, or a stable in-process collaborator needs no interface between you and it.
Invert at genuine boundaries — process edges, vendors, things you swap in tests — and let
everything inside a module stay concrete. Single-implementation interfaces everywhere is
yagni-check territory, not architecture.

## When to apply

Apply as a review lens when a class keeps changing for unrelated reasons, a dispatch chain
keeps growing, a mock needs a dozen stubs, or domain tests demand real infrastructure — those
pains are the trigger. Don't run it as a pre-emptive checklist on greenfield code: write the
simple concrete version first (low-cognitive-load), let real change pressure reveal which
seams matter, and reach for the relevant principle then.
