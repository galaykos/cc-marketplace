# Product judgment — what the overseer proposes and the user picks

The user gave one sentence; the charter needs an answer to everything below. Propose each with
AskUserQuestion: 2-4 options, what each gains and costs, the one this page favours marked
(Recommended) with why. Write the picks to `charter.md` under `## Product decisions` and bind them
into every brief. A pick the user later changes is re-recorded, never argued. Only a hands-off
program takes the favoured option itself, as an ASSUMED row.

## Build on what we have

1. **Inventory first, choose second.** The component library, styling system, form
   pattern, table pattern, toast, dialog and icon set already in the tree are answers, not questions.
   A project with `components/ui/*.tsx` and `@radix-ui/*` IS a shadcn project — do not
   propose MUI beside it. A Blade project stays Blade unless the goal says otherwise.
2. **Extend the existing skeleton.** Reuse the app layout, auth, navigation, settings
   pages and test base classes. A new feature is a new page in the existing layout, a new
   route in the existing group, a new test beside its siblings.
3. **Every new package or service is asked first.** Name the package, writing it by hand and doing
   without, each with its size, upkeep and licence; the yes goes to `decisions.md`. Recommend a
   40-line component over a 400 KB package for one interaction. Hands-off: a project rule such as
   "do not change dependencies without approval" makes the answer an ASSUMED no.
4. **Suggest what is missing; do not sneak it in.** No tests, no lint, no CI, no type
   check, no a11y baseline, no error monitoring, no seeders — each goes into the charter's
   `## Suggested improvements` list with the milestone it would help, and is built only when the
   user picks it. With no test runner, ask which to add in the first milestone: acceptance
   needs a suite to run, so doing without costs that check.

## Known starter defects — check at discovery, not after a reviewer finds them

The plugin has no memory across programs; this list is it. When a starter matches,
show the rows and ask which to fix in m1 and which to keep as suggestions, so none is a
surprise in a review.

| Starter | Defect | Where it bit |
| --- | --- | --- |
| Laravel 13 + Inertia React starter (Fortify, shadcn-style `components/ui`) | focus-visible ring on button/input/select/checkbox/toggle/badge ≈1.2:1 in both modes | simulations 1 and 2, fixed twice |
| same | Radix-based `sheet`, `select`, `dropdown-menu`, `navigation-menu` animations not `motion-safe:` | simulations 1 and 2 |
| same | `NavUser` rendered outside `SidebarProvider` warns on `/register` | simulation 2 |
| same | dialog action buttons 36 px tall at 375 (44 px target) | simulation 2 |
| same | CI workflow triggers on `main` while the base branch is `master` | simulation 2 (the scan prints it) |
| Vite `react-ts` template | `tsconfig.app.json` / `tsconfig.node.json` never set `strict`; starter App/hero assets ship; no test runner | simulation 3 (a reviewer found the strict flag) |

## Choosing a component library (greenfield only)

Ask when the tree has none, and recommend by register: product/admin UI → shadcn/ui (owned code,
Radix, Tailwind); marketing/landing → the same plus `ccm-design` motion tiers when installed; a
design system the client already owns → that one. Record the pick and the reason. `/ccm-design:build`
and the `*-best-practices` skills own the how; the user owns the which.

## Motion policy — ask it once per program

Offer the table below (Recommended: it explains state without slowing anyone), less (state changes
only) or more (a crafted, animated surface, at the cost of build time and page weight).

| Animate | Do not animate |
| --- | --- |
| state transitions the user caused: open/close, add/remove, success, upload progress | decoration in data tables (a re-sort or filter may carry one brief layout move, instant under reduced motion), form fields, page loads, anything on every render |
| micro-feedback ≤ 200 ms: hover, press, focus rings | anything that delays the first interaction |
| skeletons for loads > 300 ms | decorative loops on product screens |

Every animation respects `prefers-reduced-motion`. `ccm-design:motion-best-practices` carries the
techniques; this table is the product rule a brief quotes. The table exception and the
undo-vs-confirm rule below are reconciled in `ccm-design:information-design`
(`references/app-craft-floors.md` §4 and §6); when ccm-design is installed, cite it there.

## Clarity rules that every brief inherits

- One primary action per screen, visibly primary. A destructive action names its object.
  A reversible one runs at once with an undo ("Photo deleted · Undo") when the user picked undo
  for the product, because it keeps deleted records; an irreversible one confirms, naming the object and the consequence ("Delete photo permanently?").
- Empty, loading, error and success states are designed, not defaulted: an empty state
  says what to do next; an error names the fix; success is confirmed once, not thrice.
- Forms validate inline on blur and on submit, keep the user's input on failure, and
  say what was wrong in words a person would use.
- Text is content, not filler: no "Lorem", no "Click here", no jargon the user did not
  bring. Labels name the thing; buttons name the verb. Headlines, claims and promises you wrote are
  drafts: show them with the brief's open lines and ask.
- Mobile is a first-class width: nothing hides behind hover, tap targets ≥ 44 px, tables
  collapse or scroll deliberately, the primary action stays reachable.
- Colour and contrast meet WCAG 2.2 AA; `/ccm-design:audit` when installed, else a manual
  check of the contrast pairs in the brief.

## Scope discipline

- A milestone ships one user-visible capability with its states and its tests.
- "While I'm here" work is a suggestion the user may queue as a milestone, never a diff.
- Propose the walking skeleton first in a greenfield project, and the riskiest integration
  (payments, uploads, third-party auth) second, not last.
