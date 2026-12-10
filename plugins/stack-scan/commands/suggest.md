---
description: Scan manifests, suggest every marketplace plugin in three tiers, install the picks. `--yes` auto-installs tiers 1-2; `--full` installs everything stack-relevant after one confirm. `--all` pages every row; `--persist` or `--global` sets scope; `--sync` reconciles the project's enabled set by scope. `--skills [query]` searches skills.sh for third-party skills instead, explicit picks only, never auto.
argument-hint: [path] [--yes] [--all] [--full] [--stack a,b,c] [--persist | --global] [--sync] | --skills [query]
---

Two modes, one command. Parse `--skills` out of $ARGUMENTS first: present, the
rest of $ARGUMENTS is a free-text skills.sh query and the **skills mode** below
runs; absent, the **plugin mode** runs against $ARGUMENTS (or the repository
root if no argument). The two modes never combine: `--skills` beside `--yes`,
`--full`, `--all`, `--stack`, `--persist`, `--global` or `--sync` aborts with one line —
skills.sh content is unvetted, so no auto-install or scope flag exists on that
side, and that is a rule of the `vercel-skills-scout` skill, not an omission.

## Plugin mode (default)

Invoke the `plugin-scout` skill from this plugin, parsing any `--yes`, `--all`,
`--full`, `--stack <tokens>` (also `--stack=<tokens>`), `--persist`, `--global`
and `--sync` flags out of $ARGUMENTS first — the token after `--stack` is consumed
before the remainder becomes the path. `--persist` and `--global` together are a
conflict: abort before anything else, including the marketplace-add prompt, with
one line asking for exactly one of them. A bare `--stack`, an empty token, a
token outside `references/stack-relevance.md`'s token column aborts the same way,
printing the accepted list; a positional argument that is itself a token
(`--stack laravel, react`) aborts with the hint `did you mean --stack laravel,react`.
`--sync` beside `--global`, `--full`, `--all` or `--stack` aborts the same way, before
Preflight: sync works on this project's scopes only.
Steps:

1. Preflight per the skill: check that the marketplace is registered, then
   detect the installed set — `claude plugin list --json` filtered to this
   project (the unfiltered list is machine-wide), unioned with the
   `enabledPlugins` keys of all three settings files (`.claude/settings.json`,
   `.claude/settings.local.json`, `~/.claude/settings.json`).
2. Detect the stack per the skill: resolve the path argument as the scan
   root, scan its manifests (plus workspace members one level deep), and
   fold in this plugin's `/stack-scan:report` inventory as a version-truth
   supplement — never as a replacement, and never accepting its offer to
   fix red flags from inside detection.
   With `--sync`, steps 3-5 do not run: follow the skill's `references/sync.md` —
   feed tier 1 + core to `scripts/sync-plan.sh`, print its plan, ask once, run only
   its command column, never touch user scope, and print the off-ramp row.
3. Output the numbered three-tier inventory as defined by the skill's Report
   section and `references/picker.md` — a header line plus one block per
   tier, tier 1 signal-backed with cited evidence, tier 2 the any-project
   core (`references/any-core.md`), tier 3 the universal remainder grouped
   by keyword, including unfired tier-1 candidates from either signal source
   marked "no signal detected". Every catalog plugin except stack-scan
   itself appears exactly once, untruncated; if a
   `references/signals.md` `—` row fired, lead with its routing line. Then run
   the tier-3 relevance pass per `references/relevance.md`: lift 3-5 remainder
   rows that fit THIS repo into a `worth a look here` group leading the tier-3
   block, each with a one-line reason rather than evidence — no extra
   questions, no promotion to tier 1, never `--yes`-eligible, and report zero
   rather than pad. Close the inventory with the `Beyond this marketplace`
   block from `references/official-complements.md`: the vendor-agnostic
   `claude-plugins-official` rows whose signal fired or that are `core`, each
   with its overlap sentence and its install command printed, never run.
   Before that block, print the companion install line for every recommended,
   picked or installed `ui-ux`, `craft-layer`, `ui-libraries` or `task-runner` whose partner is not installed
   (`references/signals.md` Companions) — printed, never run.
   Under `--full` this step prints only the header line and any fired `—`
   routing line — the plan in step 4 replaces the inventory.
4. With `--full`: skip the inventory, the relevance pass and the picker. Print
   the plan block per `references/flags.md` `--full` — install list, installed
   count (project-filtered list ∪ settings files),
   each exclusion with its reason and the `--stack` token that includes it, the
   by-construction count, classes restored by `--stack`, overlap pairs, hooks by
   event, MCP servers local/remote, and the listing-cap cost per skill and
   command entry against 6,000 (200k) and 30,000 (1M) chars with the
   `skillListingBudgetFraction` lever — then the `Beyond this marketplace`
   block, then ONE AskUserQuestion, after Preflight's own ask if any: "Install N
   plugins into <project|local|user> (Recommended)" — name the resolved scope, not
   the letter — / "Print the commands instead" / "Stop".
   `--full --yes` skips the ask. Headless without `--yes`, or no `claude` CLI:
   print the commands and stop. Then install per leaf with the same `--scope`
   rules and the same exit-0 success rule below.
   Without `--full`: run the picker per the skill's `references/picker.md` contract: by
   default ONE AskUserQuestion call — tier-1 picks with evidence first, 4 options per
   question, then one core question whose options are its job groups (every core row a
   checkbox), and the last question is the way into
   everything else (browse the rest of the marketplace / print its install
   commands / just these / stop). With `--all`, page every eligible row as an explicit option
   instead, 15 per call with one "Stop — skip remaining" slot. Installed
   rows are never options;
   deprioritize only on the named overlap pairs, never on keyword overlap.
   Other takes
   numbers/names/ranges as bulk picks; >30 rows, offer the
   `scripts/pick.sh` TTY picker per the contract and read back its
   `PICKED:` line — an empty one means "picked nothing", not an error.
   Then run `claude plugin install <name>@cc-plugins-marketplace --scope local`
   per pick (`--scope project` when `--persist`, `--scope user` when
   `--global` — always pass `--scope`), treat exit 0 as the only success
   signal, and report the results plus the `/reload-plugins` line. Headless:
   print the exact install commands and stop. With `--yes`: skip this ask
   and auto-install the tier-1 signal-backed plus tier-2 core
   not-yet-installed picks per the skill's Flags section instead, naming the
   write-time hooks that lands.
5. With `--persist`: after installing, verify the project's
   `.claude/settings.json` carries the marketplace entry and one CLI-written
   `enabledPlugins` entry per plugin that installed successfully — report a
   missing entry rather than authoring one. With `--global`: no settings
   step — print the required machine-wide notice instead
   (`references/flags.md` for the full rules of both).

## Skills mode (`--skills [query]`)

Invoke the `vercel-skills-scout` skill from this plugin. The query, when
present, is a free-text search that replaces stack detection. Steps:

1. Preflight per the skill: check `npx` availability, list installed
   skills.sh skills via `npx -y skills ls` (fail-open), and record
   installed marketplace plugins via `claude plugin list` for the overlap
   column.
2. Detect per the skill: with a query, use it as the only query; otherwise
   self-scan the project's manifests and derive queries from the signal
   table. Zero signals and no query: ask for one (headless: report "no
   stack signals" with a rerun hint and stop).
3. Query `https://www.skills.sh/api/search?q=<query>` per query and print
   the numbered provenance table (# | skill | source repo | installs |
   evidence | overlap | installed) as defined by the skill, top 5 per
   query, deduplicated. On API failure, stop and point at browsing
   https://www.skills.sh.
4. Run the picker per the skill's Install section: max density — each
   AskUserQuestion call fills 4 multiSelect questions x 4 options (16
   slots), one "Stop — skip remaining" slot per call, paging until every
   eligible row was offered. Installed rows are never options;
   overlap-with-installed rows sort last, overlap named. Other takes
   numbers and/or `source/skillId` (ranges OK); >32 rows, offer the
   `scripts/pick.sh` TTY picker per `references/mechanics.md`. No
   recommended-set option: nothing on skills.sh is vetted. Headless:
   print the exact `npx -y skills add` commands from the skill's Install
   section — both of them, the `-l` listing step included — and stop.
   There is no auto-install in this mode — see the skill's Boundaries.
5. For each pick: preview its SKILL.md per the skill's Install section,
   then run the install pair it defines (`-l` to read the exact listed
   name, then `--skill '<listed name>' -y` — the skills.sh `skillId`
   installs nothing), confirm with `npx -y skills ls`, and report
   per-skill success or failure plus the final
   installed/failed/skipped summary line.
