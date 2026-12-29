# Redesign preservation — what an existing site keeps

A craft run aimed at a target that already ships a site is a redesign, and a redesign breaks
things a greenfield build cannot: a renamed slug drops an indexed page and every inbound link, a
renamed form field breaks the CRM import and autofill, a relabelled button ends the analytics
funnel someone reports on. The build looks better and no gate notices. This file owns the mode
a redesign runs in, what is read before anything is touched, and what never changes without
asking.

**Standing: `agent-graded`.** No script reads this file or `preserve.json`; `craft-reviewer`
compares the shipped build against the recorded values when the audit hands it both, and a
category recorded with no values is `not checked`, never kept. The one line a script reads is
the contract's `Brand echo:` (`offer-contract.md` Part 1): `divergence.mjs` excuses the echoed
accent and font values from its default-band and anti-corpus assertions, and any non-empty echo
skips `hue-repeat` and `font-repeat` for every value, not only the kept ones.

## The mode — three values, the user picks

| Mode | May change | Keeps | Costs |
| --- | --- | --- | --- |
| `keep-brand` | type, spacing, colour calibration, motion, section composition — as far down the levers below as the user says | the brand accent and font families, the IA, the content, every never-change value | the page stays recognisable, so the change reads smaller |
| `new-look` | the visual language, brand values included | the content, the IA, every never-change value | the recognition the brand already earned |
| `greenfield` | everything | nothing is inherited; no `preserve.json` is written | every slug, label and form field other systems rely on |

**A target already shipping routes, pages or content is a redesign.** So is a live site the brief
names, even when the target folder is empty: read the values below from that site. Only a target
with neither is `greenfield` without a question. Generator output is not a site: a starter page or
kit, demo routes, auth scaffolding (Breeze or Jetstream's `/login` and `/register`,
create-next-app's layout).

**Ask the mode with the contract, before the draw.** `preserve.json` and the concept dispatch both
need it. The three modes are the options, each with its row above. Recommend `keep-brand`: a new
look nobody wanted throws away recognition, and a user who wants one can pick it here. Recommend
`new-look` when the site is an earlier craft run's own output — a run log in
`.cc-artifacts/craft-layer/` (or an older `.craft-layer/`) or stamped `craft/` artifacts in the
target — because this run should differ from that one, unless its `preserve.json` records
`keep-brand`. A brief that names the mode in its own words has answered. The answer is the
contract's `Redesign` row.

**Then the never-change values, after the concept is picked.** For each value the picked candidate
would alter, ask one question: keep it, or change it to the new value, with who depends on the exact
value (the table below). A `guided` run may ask it in that section's round.

**No answer:** stop with the question open; no mode is assumed. Only a
hands-off run takes the recommended mode. It approves nothing, so every recorded value is kept.

## Read before touching

From the target's files, or from the live site the brief names when the target is empty, before the
deck draw, never from the brief's description or from memory:

- **Brand tokens** — the accent value(s), the font family names, the logo file, radius and
  surface treatment.
- **Information architecture** — the route tree, the primary nav, the path to the primary action.
- **Content blocks** — which carry the page and which are filler. The copy itself is ingested
  verbatim under `content-source.md`.
- **Patterns to keep and to retire** — what makes the site recognisable (a hero, an interaction,
  the voice) against sameness-fingerprint tells, broken layouts and dead links.
- **SEO baseline** — the indexed pages (the sitemap, else the route tree), each page's title and
  meta description, structured data. Titles and structured data are content: they carry over
  unless the brief rewrites them.

## Never change without asking

In `keep-brand` and `new-look` these are recorded as concrete current values and changed only
when the user approves that item, recorded in `preserve.json`'s `approved`. A brief asking for
"a new look" is not consent to rename a route.

| What | `preserve.json` key | Who depends on the exact value |
| --- | --- | --- |
| URL slugs and in-page anchors | `routes`, `anchors` | search engines, inbound links, deep links into a section |
| Primary nav labels | `nav` | returning visitors; tracking keyed on link text |
| Form field names, in order, per form | `forms` | CRM and email integrations, autofill, server validation |
| Analytics event IDs | `analytics` | every funnel and dashboard built on them |
| Logo / wordmark | `logo` | the brand itself (`offer-contract.md` Part 2) |
| Legal and consent copy | `legal` | the client's approved wording, reproduced in full (`content-source.md`) |

## `preserve.json`

Written at `/ccm-design:craft` step 0, before the deck draw, for `keep-brand` and `new-look`
only, at `<project>/.cc-artifacts/craft-layer/preserve.json` — project state that outlives the session, not
a `craft/` run artifact:

```json
{"stamp": {"date": "2026-10-05", "head": "<target git HEAD>"},
 "mode": "keep-brand",
 "routes": ["/", "/pricing", "/blog/launch-notes"],
 "anchors": ["pricing", "faq"],
 "nav": ["Product", "Pricing", "Docs", "Sign in"],
 "forms": [{"form": "/contact#lead", "fields": ["name", "email", "company", "message"]}],
 "analytics": ["cta_start_trial", "signup_submitted"],
 "logo": "public/brand/wordmark.svg",
 "legal": ["app/legal/privacy/page.mdx", "components/CookieBanner.tsx"],
 "approved": [{"item": "nav:Docs", "change": "Docs → Developers", "approvedAt": "2026-10-05T14:40Z"}]}
```

- `stamp.head` is the target's git HEAD; outside git, `stamp.hashes` maps each file a value came
  from to its SHA-256; for a live site, `stamp.urls` lists the pages read. A reader can then tell which
  revision the values describe.
- Values are read from source — the router or pages directory, the nav component, each form's
  field `name`s in source order, the analytics calls, the logo asset, the files holding legal
  and consent copy. A category the target lacks is `[]` or `null`.
- `approved` holds one entry per never-change value the user agreed to change: `item` is
  `<key>:<recorded value>`, `change` what it becomes, `approvedAt` when. `[]` until one is; a
  changed value with no entry is reported `approval not recorded`.
- A mode the user changes later is written back before step 1, with the contract's `Brand echo:`:
  `greenfield` removes the file, `keep-brand` ↔ `new-look` updates `mode`, and `Brand echo:` is
  added on entering `keep-brand` and removed on leaving it.

## Modernisation levers, in order

For `keep-brand`, ask how far down this list to go. Recommend the cheapest lever that answers the
brief; each one further changes more of what returning visitors know:

1. Type — hierarchy, scale, measure and weight, inside the kept families.
2. Spacing and rhythm.
3. Colour recalibration — neutrals and surfaces retuned, the brand accent kept.
4. Motion on the existing components, sized by `motion-tiers`.
5. Hero and key-section recomposition.
6. Block replacement — last, and only for a block that cannot be saved.

`new-look` starts at whichever lever the picked concept needs; the never-change table still binds.

Adapted from leonxlnx/taste-skill (commit ce26fc25, MIT, © 2026 Leonxlnx) — its redesign
protocol and `redesign-skill` — rewritten here rather than copied; its claims and figures are
upstream's and unverified here.
