# ccm-design

Design and build interfaces: themes, components, accessibility, component libraries, crafted landing pages with motion and rendered art, and local design boards, decks, films and artifacts.

## Install

```
/plugin install ccm-design --marketplace galaykos/cc-marketplace
```

With the marketplace already added: `/plugin install ccm-design@cc-plugins-marketplace`. Do not keep one of the old plugins listed below enabled beside it: every hook would run twice.

On a 200k context window Claude Code keeps every skill's name in view but drops the descriptions of the ones you use least. If a skill you expect does not load, set `"skillListingBudgetFraction": 0.08` in `settings.json` to keep them all, for about 8,000 tokens of context. `/doctor` shows the result.

Outside auto mode Claude Code asks before it reads a plugin's guide or reference file, and `claude -p` refuses the read. This rule in `~/.claude/settings.json` allows it:

```json
{ "permissions": { "allow": ["Read(~/.claude/plugins/cache/cc-plugins-marketplace/**)"] } }
```

Made from these older plugins: ui-ux, ui-libraries, craft-layer, design-kit. Its files are edited here now; [ARCHIVE.md](https://github.com/galaykos/cc-marketplace/blob/master/ARCHIVE.md) says what changed with the move and how to bring an old one back.

## Asking first

Claude does not decide or assume for you. Every choice that affects you comes to you first: scope, behaviour, design, copy, data, packages, architecture, deletions, skipped checks. Each question gives two to four options, says what each gains and costs, and marks one as recommended with the reason. No answer means no work on what depends on it.

- **With `ccm-work` on, no project file is written until you have answered a question about the request.** A small fix asks you to confirm the reading. Turn it off with `cc_clarify_gate`.
- **To skip the questions for one request,** say so in it: "no questions", "just do it" or "you decide".
- **To hand every choice over,** type a hands-off mode in the request: `--hands-off`, `--run-to-end`, or `goal` as the first word after a command that takes it. Claude then decides and logs each choice. A mention, an old marker file or a run with nobody there does not switch it on.

## Commands

| Name | Arguments | What it does |
|---|---|---|
| `/ccm-design:audit` | `[files-or-diff] [--hands-off]` | Audit UI code for accessibility against WCAG 2.2 AA |
| `/ccm-design:build` | `[what-to-build] [--hands-off]` | Build or restyle a UI component/layout via ui-ux-engineer, using stack best-practice and token skills |
| `/ccm-design:craft-audit` | `[path-or-scope] [--hands-off]` | Audit a crafted web app's motion and asset gates, delegating a11y and performance to their owning tools |
| `/ccm-design:craft` | `[product-idea] [--hands-off]` | Create or redesign a website, homepage, landing page or crafted web app end to end |
| `/ccm-design:motion-kit` | `[list \| add <primitive...> \| tokens [path]] [--hands-off]` | List the motion kit, install its primitives into this project, or audit the project's durations and easings into tokens |
| `/ccm-design:research` | `[product-or-reference] [--hands-off]` | Turn a product or reference into buildable design direction |
| `/ccm-design:reuse` | `[path] [--apply <names>] [--hands-off]` | Find markup to turn into shared components in a React, Vue, Svelte or Blade app, pick which to extract, then have ui-ux-engineer build each and update every call site |
| `/ccm-design:sections` | `[page-or-scope] [--hands-off]` | Decide a crafted page section by section with the user |
| `/ccm-design:theme` | `[brand-color-vibe-or-reference] [--hands-off]` | Create or restyle a UI colour theme (shadcn/ReUI/Aceternity CSS variables, Tailwind, Astryx `defineTheme()`, or Bootstrap Sass) with a live preview URL for the colours |

Claude Code has its own `/design`, `/motion`, `/slides`, `/theme`: type the `ccm-design:` prefix for the one here.

## Skills

| Name | What it does |
|---|---|
| `ccm-design:a11y-audit` | Use when writing or reviewing UI markup, styles, or interactions, or when asked about accessibility (a11y, screen readers, keyboard use) |
| `ccm-design:artifact` | Use when session output is easier to look at than to read |
| `ccm-design:asset-sourcing` | Use when a landing page, marketing site or web-app surface needs hero or feature art or another visual asset |
| `ccm-design:component-api` | Use when designing, extracting or reviewing a reusable UI component in React, Vue, Svelte or Laravel Blade |
| `ccm-design:component-libraries` | Use when building or reviewing UI on a React, Vue or Svelte component library |
| `ccm-design:creative-direction` | Use when a website, homepage, landing page, SaaS, CRM or app must not look generic ("looks like every AI site", "make it feel premium", "it's boring") or a redesign has no idea behind it, and no concept is chosen yet |
| `ccm-design:design` | Use when asked for mockups, wireframes or a few design options for a screen, flow, landing page or feature before any code |
| `ccm-design:design-research` | Use when starting or restyling a UI/app build and reference designs must become buildable direction |
| `ccm-design:design-tokens` | Use when building or reviewing design-system foundations |
| `ccm-design:film` | Use when asked to make a video from a brief rather than from an existing design |
| `ccm-design:in-codebase` | Use when a design must be rendered with the project's OWN components on its OWN dev server |
| `ccm-design:information-design` | Use when building or reviewing a screen people work in all day |
| `ccm-design:motion` | Use when asked to animate a static design |
| `ccm-design:motion-best-practices` | Use when writing or reviewing UI animation |
| `ccm-design:motion-tiers` | Use when picking HOW to animate a web-app surface |
| `ccm-design:reui-best-practices` | Use when building or reviewing ReUI (reui.io) components or blocks |
| `ccm-design:scroll-orchestration` | Use when adding smooth scroll, scroll-linked reveals, scrub, pin, or parallax |
| `ccm-design:section-decisions` | Use when a craft build should be decided section by section with the user instead of generated in one shot |
| `ccm-design:shadcn-best-practices` | Use when building or reviewing shadcn/ui components |
| `ccm-design:shadcn-theming` | Use when creating or restyling a UI colour theme |
| `ccm-design:slides` | Use when asked for a deck, slides, a presentation, a pitch or a talk from a brief, notes or a repo |
| `ccm-design:system` | Use when a project needs its design system written down from what actually exists |
| `ccm-design:tailwind-best-practices` | Use when writing or reviewing Tailwind CSS |
| `ccm-design:theming-system` | Use when a concept must become a coherent token SYSTEM |
| `ccm-design:threejs-best-practices` | Use when building or reviewing Three.js or R3F code |
| `ccm-design:ultra-craft` | Use when a craft run is EXPLICITLY boosted |

## Guides

These were skills of their own and now open from the skill beside them. Ask in plain words, or name the skill and what you want:
`/ccm-design:component-libraries MUI review of src/components`.

| Guide | Opens from | For |
|---|---|---|
| aceternity-best-practices guide | `ccm-design:component-libraries` | Aceternity UI, Magic UI or React Bits |
| astryx-best-practices guide | `ccm-design:component-libraries` | Astryx (@astryxdesign/*) |
| mui-best-practices guide | `ccm-design:component-libraries` | Material UI (@mui/*) |
| primereact-best-practices guide | `ccm-design:component-libraries` | PrimeReact, or a v10 to v11 migration |

## Agents

| Name | What it does |
|---|---|
| `ccm-design:a11y-engineer` | Use PROACTIVELY when applying accessibility fixes to markup or components |
| `ccm-design:craft-reviewer` | Use PROACTIVELY when auditing a crafted web app's motion and asset gates |
| `ccm-design:creative-director` | Spawned by the craft flow (the creative-direction skill) to generate divergent creative concepts |
| `ccm-design:ui-ux-engineer` | Use PROACTIVELY to implement UI work |
| `ccm-design:ui-ux-reviewer` | Use PROACTIVELY after modifying markup or styles ONLY |

## Hooks

12 hooks on 4 events, in `hooks/hooks.json`. Most only add a note. These can hold a tool call or a turn:

| What | When | Turn it off with |
|---|---|---|
| A turn that changed a UI file nobody looked at in a browser | sent back once | `cc_ui_check` |
| In a site build, a deploy, CI or schema write before any screenshot was viewed | once a session | `cc_look_first` |
| An `astryx` command that would fetch an unknown package from the registry | refused | none |
| Publishing a local mockup page as a remote artifact | asks | `cc_preview_guard` |

## Options

Set one under `/config`, or with its environment variable, which wins. When an old plugin moved here, the options saved for the first one that moved are kept: set those of the others again.

| Option | Variable | Default | What it does |
|---|---|---|---|
| `cc_boost` | `CC_BOOST` | `on` | Boost hooks that raise model and effort when a prompt opens with an ultra- word: on or off. |
| `cc_design_contract` | `CC_DESIGN_CONTRACT` | `on` | When the project declares .cc-artifacts/design-kit/design-system/contract.json, name UI lines an edit adds that hand-build a surface, use a raw palette class or an arbitrary hex/px value: on or off. |
| `cc_design_kit_auto_bundle` | `CC_DESIGN_KIT_AUTO_BUNDLE` | `on` | Rebuild an artifact when the session edits its source under .cc-artifacts/design-kit/artifacts/.src/, and cut one version per changed artifact at the end of the turn: on or off. |
| `cc_design_kit_pick` | `CC_DESIGN_KIT_PICK` | `on` | Tell the session when a pick sent from a design-kit board is unread, how many notes, page actions and replies wait for dk notes, and when a page was restored to an older version: on or off. |
| `cc_look_first` | `CC_LOOK_FIRST` | `on` | In a site build session, send back once the first deploy, CI, schema or form-endpoint write made before any screenshot of the pages was viewed: on or off. |
| `cc_palette` | `CC_PALETTE` | `on` | Name the category-default indigo, violet or purple accent when a UI write uses it: on or off. |
| `cc_preview_guard` | `CC_PREVIEW_GUARD` | `on` | Ask before a page from the mockups folder is published as a remote artifact instead of served locally: on or off. |
| `cc_remind` | `CC_REMIND` | `on` | Reminder hooks that add guidance to the session: on or off. Here it covers these parts: ui-ux, craft-layer, design-kit. |
| `cc_render_nudge` | `CC_RENDER_NUDGE` | `on` | In a session that asked to build or redesign a site, landing page, app or design system (or ran /ccm-design:craft), when a page hero is written with no rendered art and Blender is installed, have Claude ask once per session whether to render its art: on or off. |
| `cc_ui_check` | `CC_UI_CHECK` | `on` | Send the turn back once when a UI file changed and was not checked in a browser since: on, warn (print, never send back) or off. |
| `craft_boost` | `CRAFT_BOOST` | `on` | The ultra-craft prompt boost that raises model and effort: on or off. |

## What a preview page can and cannot do

Boards, decks and artifacts open from a small server on your machine.

- **Who can open it.** This machine only. With `--lan`, whoever has the link with its key, over plain HTTP: others on the network can read the key and the page on the way. A `--lan` server ends after 60 minutes, any server after 4 hours with no request and no open page, and Claude ends it at once when you ask it to stop the preview (`dk serve --stop`).
- **What the page can do.** It runs in a sandbox: it cannot read another page, the viewer around it or your cookies. A host it wants to load files from, an action it wants to send and a command it wants to show data from do nothing until you press the button.
- **Commands.** A command you allow runs as you, with no shell, in the project folder. It also runs on its interval while the page is open in front of you, and when the session runs it. Allow only what you would run yourself.
- **Hosts.** A host you allow receives whatever the page writes into a request's address, for as long as it stays allowed.
- **Shared copies.** A zip, a pages branch and a PDF carry none of this protection: a shared page's script runs as any website's.

What can still leak or mislead you, and what to do about each: [the threat model](https://github.com/galaykos/cc-marketplace/blob/master/rationale/design-kit-threat-model.md).

## Permission rules

Three rules cover design-kit's scripts, wherever the plugin is installed: `Bash(bash */design-kit/*scripts/dk.sh*)` for ordinary use,
`Bash(python3 */design-kit/*scripts/*)` for films and the two checks `dk` has no verb for, and
`Bash(node */design-kit/*scripts/motion-check.mjs*)` for motion.

## Snapshots and review

Two `dk` verbs, no command and no hook — a UI change is easier to judge beside the screen
it replaced than from a diff:

```bash
dk snapshot --routes /,/pricing --device both        # one PNG per route per device
# …change the UI…
dk snapshot --routes /,/pricing --device both
dk review --base .cc-artifacts/design-kit/shots/<the first set>   # or a git ref whose shots were committed
```

`snapshot` loads each route in the same Chromium-family browser `board-export.sh` finds
(it asks that script, so one install hint serves both) and writes
`<out>/<device>/<route-slug>.png` — `<out>` defaults to
`.cc-artifacts/design-kit/shots/<git short sha, else a UTC timestamp>/`, desktop is 1440x900, mobile
390x844, and `--base-url` defaults to the dev URL `dk scratch --detect` reports. A second
shoot at the same commit writes `<sha>-2` rather than over the set you are about to
compare against. `review` pairs the newest set (or `--current`) against `--base`, writes
`.cc-artifacts/design-kit/reviews/<pair>.html` with **before | after | a pixel-diff heatmap** per
route (a shot that lies outside `shots/`, or under a dot folder as a git ref's shots do, as a copy
under `reviews/diff/<pair>/`, since a review page loads images from those two folders only and the
server serves no dot folder), serves it on the same preview URL as everything else, and prints one
table row per route with the changed-pixel percentage. The heatmap and the percentage need
`python3` with Pillow; without it the page shows the pair alone and every row reads `no diff
engine: install Pillow`.

**Exit codes are the contract** — **gate**, `scripts/__tests__/snapshot.test.sh` drives
each: `0` shot or rendered, `1` bad arguments, `2` the browser or the server was
unreachable, printed as `NOT MEASURED` and never as "no change" — a shot nobody took is
not a screen that did not change. Reading the pair is **agent-graded**: nothing here
asserts a pixel, so there is no threshold and no failing build. Also not here: signing in
(a route behind a login shoots the login page unless `--storage-state` replays a session,
below), per-component crops, scroll or animation settling past one 3 s budget, and device
emulation beyond the viewport size — no touch, no mobile UA, no DPR change. Two machines'
antialiasing counts as changed pixels.

### Behind a login

```bash
dk snapshot --routes /dashboard --device both --storage-state .cc-artifacts/design-kit/auth/walk.json
```

The file is a Playwright `storageState` JSON: cookies, plus localStorage per origin. Sign in
once through the project's walk access. When the project has none, ask the user which to add before
adding it: a test user with a password the agent sets (no code change, one account to remove later) or
an env-guarded local-only login (repeatable, but a login route in the code). **Never use the user's
own account.** Then save the state from that same Playwright MCP browser in one
`browser_run_code_unsafe` call:

```js
async (page) => {
  const file = '/ABSOLUTE/PATH/TO/REPO/.cc-artifacts/design-kit/auth/walk.json';
  const { origin, localStorage } = await page.evaluate(() => ({ origin: location.origin,
    localStorage: Object.entries(window.localStorage).map(([name, value]) => ({ name, value })) }));
  const state = { cookies: await page.context().cookies(page.url()), origins: [{ origin, localStorage }] };
  const browser = page.context().browser();
  if (!browser) { await page.context().storageState({ path: file }); return 'saved (whole context)'; }
  const ctx = await browser.newContext({ storageState: state });
  await ctx.storageState({ path: file }); await ctx.close(); return 'saved';
}
```

Why not a plain `page.context().storageState({ path })`? A Playwright MCP attached to a real
Chrome profile saves every site's cookies. Measured 2026-09-25: 48 of 49 cookies were the
user's own (Google, LinkedIn, YouTube and others) and one was the app's. The call above keeps
only the cookies the browser would send to the app's URL. It writes through Playwright because
the tool's sandbox has no `fs`, `require` or `URL`. `browser()` is null when the MCP launched its
own profile, which holds only what the agent browsed; then the whole context is saved. A project
with its own Playwright setup can write the same file with `context.storageState({ path })` from
an isolated context.

**The file holds a live session token.** Inside a git work tree `snapshot` refuses it with
exit 1 unless git ignores it, and a tracked file never counts as ignored. Keep it under
`.cc-artifacts/design-kit/`, which `dk` keeps ignored, or outside the repo. Delete it when the walk user goes.

What it carries: cookies and localStorage. It does not carry sessionStorage, IndexedDB or an HTTP
auth header. The browser's `--screenshot` CLI cannot take a cookie, so this path drives the same
browser over the DevTools protocol (python3 stdlib, no Node). It settles in real time: the load
event, then 500 ms without a request in flight, at most 3 s. The plain path uses a 3 s
virtual-time budget instead, so do not pair a signed-in set with a plain one. A route that ends
on another URL (a sign-in redirect, an expired session) is still shot, with a `WARN` naming
where it landed. A file that holds cookies for other hosts draws a `WARN` too. Nothing tells a
signed-in page from a login page that keeps its URL, so read the shot.

Standing: **gate** for the refusals. `snapshot.test.sh` drives a missing, a malformed, an
un-ignored and a tracked file. When a browser is installed it also shoots a cookie-guarded route
where the server logs the cookie and a localStorage beacon, plus an expired session that must
`WARN`. That the save call above produces a file which replays here was run by hand once
(CHANGELOG 0.6.0), not in CI.

## Award-grade scoring

The creative-director scores candidates against the only published award rubric in this
field: **Design 40% · Usability 30% · Creativity 20% · Content 10%** — usability outweighs
creativity by design, and substance is scored at all. The agent cites this note as its
source; when the rubric moves, fix and re-date it here first.

> Last verified: 2026-08-11 — https://www.awwwards.com/about-evaluation/

## Evals

`evals/` holds paid test prompts for whoever maintains this plugin; nothing runs them by itself. The first command only checks, for free, that they load. The second runs each case with and without the plugin:

```bash
claude plugin eval ./plugins/ccm-design --max-cost-usd 0 --no-publish --trust-plugin
claude plugin eval ./plugins/ccm-design --ablation with-without --runs 5 --allow-tools Write Edit --no-publish --trust-plugin
```

`--allow-tools` grants the tools a case asks for; without it such a case measures nothing. Results of earlier runs, where a case has any, are in the README or CHANGELOG of the older plugin it came from: `git show old-plugins:plugins/<name>/README.md`, or `CHANGELOG.md` in the same folder.
