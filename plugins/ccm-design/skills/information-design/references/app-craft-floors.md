# App-craft floors — what "too little" means behind the login

Every positive gate ccm-design ships is shaped like a marketing page. The
signature-interaction floor wants a hero. The content-depth floor counts
sections. The offer spine asks what the page sells. Point them at an internal
CRM and they answer `not applicable`, so an app surface falls through every
floor the plugin has and is judged only by ceilings — budgets, contrast,
reduced-motion — all of which a grey, sluggish, mouse-only admin panel passes
perfectly.

These are the floors for the surface behind the login. Same logic as the
signature floor: **they name what a build does too little of.** They apply when the
archetype is `app/CRM`, and to the logged-in half of a `product/SaaS` build; the
front door keeps the marketing floors.

**A floor that adds a feature or changes behaviour is a question, not a fix.** Undo, a
trash, a density switch, a command palette, optimistic writes, a new app state and motion on a
table each add code, and some add stored data. Report what is missing with 2–4 options, what each
gains and costs, and let the user pick; build the ones they pick. What breaks the screen as it is
(focus lost to `<body>`, a blank grid where an error belongs) is a defect and reported as one.

The reference class is the products this category is actually measured against —
the ones whose craft is felt as speed and control rather than seen as decoration.

## 1. Perceived speed

The floor most responsible for whether an app feels crafted, and the one no
contrast checker will ever catch.

- **Interaction feedback inside ~100ms.** Not completion — acknowledgement. A
  row highlights, a control depresses, a value commits locally. One product in
  this class made a 100ms budget its central design constraint, and it is the
  single most-copied thing about it.
- **Mutations are optimistic, with a real rollback path.** Apply the change
  locally, reconcile after, and on failure restore the prior value AND say what
  happened. Optimistic UI with no rollback is not speed, it is lying.
- **No spinner under about a second** (NN/g): an indicator that flashes reads as
  a glitch. Skeletons for container-shaped loads, a spinner for a single tile,
  a determinate bar past ten seconds.
- A surface that blocks on the network for its first paint has failed this floor
  however fast the network happened to be during development.

## 2. Keyboard reach

Not the accessibility floor — that is the minimum. This is the craft dimension:
in this category a keyboard-first product is the differentiator, and the
palette is how users discover the shortcuts they graduate to.

- **Every primary action reachable without a pointer**, and the path is short.
- **A dense grid is one tab stop**, arrow keys within (`dense-ui-patterns.md`).
- **Focus is never lost** on dismiss, delete, or route change: it returns to a
  defensible place, not to `<body>`.
- A command palette is earned, not assumed — but when the action surface has
  outgrown the nav, its absence is the finding.

## 3. State completeness

`dense-ui-patterns.md` requires four states per table. The APP owes more, and
these are the ones that ship broken because they are hard to reach in dev:

- **First run** — the org with no data at all, which is every customer's first
  impression and the state most often designed last.
- **Permission denied** — a real state with a real explanation, not a blank grid.
- **Partial failure** — three tiles loaded, one did not. The page must not
  present a partial truth as a whole one.
- **Stale / offline** — data shown after connectivity dropped is labelled as
  such, or it is a lie with a timestamp on it.

## 4. Motion that carries data

A dense surface is not a motion-free surface. `information-design`'s rule that
motion serves the reading is a CEILING; this is the floor under it. Route the
work to the existing tiers (`product-packages.md` says which):

- **Where a thing went.** A row leaving on filter, a card changing column, a
  list re-sorting — a shared-layout transition makes the change readable where a
  hard swap makes it a flash the eye cannot follow.
- **That a number changed.** Interpolate a KPI to its new value rather than
  swapping the glyphs; the movement is what tells a glancing reader to look.
- **That an optimistic write is provisional**, and that it settled or reverted.

Bounded by two rules that keep this a floor and not a licence: motion must never
delay the first read, and everything here must survive `prefers-reduced-motion`
by becoming instant — never by becoming absent, since the information the motion
carried has to arrive some other way.

**Tables: informative motion only.** This is the reconciled rule behind "do not animate data
tables" (the overseer's product judgment cites it here).
- **Never decorate a table.** No entrance stagger on rows, no animation on every render or
  poll, no hover flourish.
- **A change may move once.** A re-sort, a narrowing filter, a column change, or a row entering
  or leaving may carry ONE brief shared-layout transition, because it tells the reader where
  the row went.
- **Reduced motion.** That transition becomes instant.
- **Live data.** A table fed by a stream follows `live-surfaces.md`: it never re-sorts under the
  user.

`agent-graded`: the craft-reviewer runs these floors on app builds.

**Bindings for this floor.** Package facts live in
`../../motion-tiers/references/framework-bindings.md`. The rows below say which data-motion
job each one does.

| Binding | The job on a data surface | Reduced motion | Pick it when |
| --- | --- | --- | --- |
| AutoAnimate (`@formkit/auto-animate`, 0.x) | children added, removed or reordered inside ONE parent, from one ref or directive: the cheapest "where a thing went" | turns itself off, unless `disrespectUserMotionPreference` is set | a list or a single board column. It cannot move a card between parents, so a cross-column move needs a shared-layout tool |
| react-spring (`@react-spring/web` 10) | spring interpolation of a changed value (a KPI moving to its new number), and enter or leave via `useTransition` | NOT automatic: call `useReducedMotion()` once near the root; the hook sets `skipAnimation` and follows the setting | the project already uses it. Never beside Motion on one element's transform |

`recorded`

## 5. Density is offered

Comfortable / cozy / compact is a choice for the people who read the screen (see
`dense-ui-patterns.md`). Whether the app offers the switch is the user's call. The row-action
target holds the 24×24 floor at every height.

## 6. Undo over confirm

Recommend making destructive actions in a data product reversible rather than gating them
with a modal. A confirm dialog interrupts every user to prevent the mistakes of a few
and is routinely click-throughed; an undo affordance costs the mistaken user
seconds and everyone else nothing. Undo costs something too: deleted records are kept for
a while, which touches the data model and what the product may promise about deletion. Ask which
behaviour the product gets before building either one; an app that already does one keeps it. Reserve
confirmation for the genuinely irreversible, and say plainly what will be destroyed when you do.

This is the reconciled form of "destructive actions confirm" (the overseer's product judgment
cites it here). Both halves NAME THE OBJECT.

- **Reversible actions run at once, with an undo.** This covers archive, move to trash, and
  remove from a list. The undo names the object: "Deleted 'Halden Freight renewal' · Undo".
  - The undo stays reachable until the user dismisses it or moves on, or it also lives in a
    trash or history view. A toast that expires before the user can act is a time limit
    (SC 2.2.1).
- **Irreversible actions confirm.** This covers a permanent delete, a purge, sending, charging,
  and revoking a key. The confirmation names the object and the consequence: "Delete 'Halden
  Freight renewal' permanently? Its 14 activities go too."
  - The confirming button repeats the verb ("Delete permanently"), never "OK".
  - Where the blast radius is a workspace or production, the user types the name to confirm.

`agent-graded`: the craft-reviewer runs this floor, and `/ccm-design:audit` judges SC 2.2.1.

## What this file is not

Not a design. Not a component list. Not a claim that an app must have a command
palette, optimistic writes, and animated counters — each is earned by the
product's own shape. It is a set of questions an app surface must ANSWER, in the
same way the signature floor is a question a landing page must answer, so that
"we shipped a grey table that passes contrast" stops counting as done.
