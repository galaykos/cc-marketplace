---
name: information-design
description: Use when building or reviewing a screen people work in all day — a CRM, admin panel, back office or SaaS app: dashboards, tables, list and record pages, KPI tiles, a kanban or pipeline board, a calendar, booking or Gantt view, a map, data that updates live, a chat panel for an AI assistant. Also when a screen shows too much or too little, or you must pick chart, table or stat tile. Chart form and colour: the dataviz skill.
---

# Information design for dense surfaces

This skill owns the informative half of a craft build for CRM/SaaS/admin screens
— the ones that carry a lot of data
and still have to be read in one glance. Craft without information design is
decoration; a dashboard where everything shouts says nothing.

Scope: hierarchy, density, and the chart/table/stat-tile decision. Out of scope:
chart form and colour (the `dataviz` skill owns those), design tokens
(`ccm-design:design-tokens`), and motion detail
(`../motion-tiers/SKILL.md`). Full layout recipes live in
`references/dense-ui-patterns.md`.

## Establish a signal hierarchy first

Every screen has exactly one job. Before styling, rank what is on it into three
tiers, and make the visual weight match the rank — not the other way round.

- **Primary signal** — the one number or record the user opened this screen to
  read. There is *one* per surface (per region on a dashboard). It gets the most
  weight: largest size, highest contrast, top-left / first fixation. If two
  things are primary, you have two screens or two regions.
- **Secondary signal** — what qualifies the primary: the delta, the status, the
  owner, the due date. Present and scannable, deliberately quieter — smaller,
  lower contrast, or set beside the primary as support.
- **Tertiary signal** — metadata, IDs, timestamps, row actions. Available on
  demand (hover, a detail drawer, an expand) but never competing for the first
  read. Tertiary content at primary weight is the most common density failure.

Rank with weight, not just size: contrast, position, whitespace, and color all
encode importance. Spend your strongest encoding (size + contrast + position)
once, on the primary. Demote everything else. A screen where five elements share
the top weight has no hierarchy — the eye finds no entry point and bounces.

Let research drive the ranking. `../design-research/SKILL.md` produces the brief
that says what this surface is *for* and who reads it; that intent decides which
signal is primary. Do not rank by what is easy to query — rank by the decision
the user came to make.

## Tune data density deliberately

Dense is a feature for CRM/SaaS power users, not an accident. The goal is high
information-per-pixel that stays legible — reached through alignment and rhythm,
not by cramming or by drawing a line around everything.

- **Group before you separate.** Proximity and shared alignment group related
  fields with no borders at all. Reach for whitespace first, a hairline divider
  second, a boxed card only when a region truly stands apart. Every rule line is
  ink that competes with data.
- **Rhythm on a scale.** All spacing comes from the token scale (`8 / 12 / 16 /
  24 …`). Tight *within* a group, looser *between* groups — that contrast is what
  makes a dense screen scannable instead of a grey slab. `padding: 13px` is a bug.
- **Align relentlessly.** Left-align text, right-align and decimal-align numbers,
  use tabular figures for any column the eye sums. Alignment does the work most
  borders are added to fake.
- **Density is a question, not a default.** Comfortable / cozy / compact row
  heights let readers choose their information-per-pixel, and the switch is a feature
  to build and keep. Ask whether this surface gets it, and which height it opens in.
  See the density-mode table in `references/dense-ui-patterns.md`.

### Tables

The default CRM/SaaS surface: many comparable records the user scans, sorts,
filters, and acts on. Order columns by scan priority (identity → decision-driving
status/amount → metadata → right-pinned actions), cap visible columns by when
horizontal scroll becomes the primary read, keep the header and identity column
sticky, hold row-action targets to the 24×24 minimum even in compact density, and
build all four states — loading (skeleton), empty, error, filtered-empty. Recipes:
`references/dense-ui-patterns.md`.

### Dashboards

A dashboard answers a few questions at a glance, then lets the user drill in — a
hierarchy of tiles on a 12-column grid, not a wall of charts. Reading order is
importance order: the primary signal top-left, KPIs across the top, supporting
detail below, raw tables last. Aim for 4–8 tiles above the fold; past ~10 the
page becomes a search task. Layout and cross-tile consistency rules:
`references/dense-ui-patterns.md`.

## Decide: chart vs table vs stat-tile

Pick the container from the *count and intent* of the signal, before picking any
chart type. Most CRM/SaaS "chart" requests are really a stat tile or a table. A form
the user named stands: when another one reads better, show them both and ask.

- **One number, or 2–3 KPIs → stat tile.** A single value or a tight KPI cluster.
  A chart for three numbers is decoration; a big value with a delta reads faster.
- **Many comparable records, exact values, scan/sort/act → table.** When the user
  needs to read precise values, compare rows, or take row actions, a table beats
  a chart every time. Do not chart what people need to read exactly.
- **A trend, a comparison, or a part-of-whole read as a *shape* → chart.** Reach
  for a chart only when the *pattern* is the message and no single number or row
  carries it: a trend over time, a distribution, a ranked comparison.

When a chart wins, stop here: its **form and color are the `dataviz` skill's
call** — mark selection, encoding accuracy, axis and legend discipline, and
palette all live there. This skill only decides *that* a chart belongs and sizes
it into the tile grid. Do not duplicate `dataviz` guidance here,
and never write the skill in slash form in committed text — cite it by name.

## What the app surface is BUILT from

Rules without routing get hand-rolled, and hand-rolled dense widgets lose the
accessibility a library ships by default — roving focus, type-ahead, drag
announcements, focus return. The capability areas a data-dense product needs
(data grid, virtualization, accessible primitives, drag & drop, command palette,
forms, charts, server state, dates), each with a when-to-use, a cost, and the
question unique to this layer — *what accessibility do I get free, and what am I
signing up to write myself?* — are in `references/product-packages.md`. The user picks
the package; the file supplies the options.

## Screen grammar by surface: read the one you are building

Each file describes the parts such a screen can have, not the scope of this one. A part the
request did not ask for (a bulk bar, saved views, a recommendation banner) is offered with
what it costs, not built.

- `references/product-mock.md`: the product's own UI shown on a marketing page or hero. Covers
  which screen to show, frame, crop, mock data, plate, motion and LCP.
- `references/console-patterns.md`: a hosting, deploy or observability console. Covers log
  stream, deploys, meters, uptime, topology, environment switcher and command chip.
- `references/crm-screens.md`: a record-centric product. Covers typed cells, views, board,
  record page, three-pane inbox and planner.
- `references/ai-surfaces.md`: agents or assistants in the app. Covers composer, status chip,
  run log, ledger and citations.
- `references/live-surfaces.md`: data that changes while the user reads. Covers live lists,
  timers, live charts, logs and chat.
- `references/spatial-surfaces.md`: maps, canvases, graphs, flows, SVG plans and pins. Every
  object on these also needs a list twin.
- `references/scheduling-surfaces.md`: calendars, schedulers and booking. Covers time zones,
  DST, recurrence, and drag with keyboard and dialog routes.

## The floors behind the login

ccm-design's positive gates are shaped like a marketing page: the signature
interaction wants a hero, content-depth counts sections. An app surface answers
`not applicable` to all of them and is left judged only by ceilings, which a
grey, sluggish, mouse-only panel passes perfectly. `references/app-craft-floors.md`
is the floor set for `app/CRM` (and the logged-in half of `product/SaaS`):
perceived speed, keyboard reach, state completeness, data motion, offered
density, and undo over confirm. A floor that adds a feature or changes behaviour is a
question to the user, not a fix. The file also says when a table may move and when
a destructive action confirms.

## Motion serves the reading, never the data

Motion supports information; it must not bury it. Transitions clarify *where a
number went* (a row entering, a filter narrowing, a value counting up) — they are
wayfinding, not spectacle. A KPI that animates every poll is noise; animate on
change, respect `prefers-reduced-motion`, and never delay the first read behind
an entrance. Tier and budget decisions live in `../motion-tiers/SKILL.md`.

That is the CEILING. It is not a reason to ship a static app: a data surface
earns tier-1 shared-layout transitions when a list re-sorts or a card changes
column, and tier-2 value interpolation when a number changes — the floor under
this rule is in `references/app-craft-floors.md`.

## Anti-patterns

- **Flat weight / no entry point.** Five elements at the same size and contrast;
  the eye finds nowhere to land. Rank into primary/secondary/tertiary and demote.
- **Chart-as-decoration.** A gauge or donut standing in for two numbers. If ≤3
  values answer the question, use a stat tile.
- **Box-everything density.** A border around every field to force grouping.
  Group with proximity and alignment; delete the boxes.
- **Off-scale spacing.** `margin: 13px`, mixed gutters. Every gap is a scale step.
- **Right-shouting metadata.** Timestamps and IDs at primary weight, drowning the
  value that matters. Push tertiary content to hover or a drawer.
- **Captioned layout.** A tagline under the page title, helper text under every
  field, a secondary label restating a column header. Do not write them; on a screen that
  already ships them, list them and ask before cutting. A screen that does
  not read without them has a ranking or grouping defect — fix that. Units, a field's
  required format (WCAG 3.3.2), errors and the qualifying delta are data, not captions.
- **Duplicating dataviz.** Restating chart-type or color rules here. Cite the
  `dataviz` skill and link out.
