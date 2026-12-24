# all-plugins hooks and scripts: the comment text moved out of the code (2026-10-28)

The text below was moved verbatim on 2026-10-28 from the files named in the `##` headings, with only each comment's `# ` leader (and the indentation before it) removed; the lines each file kept are not repeated here. A pointer by name was left in each file, `# Why, limits, history: rationale/derivations/plugin-all-plugins.md § <heading>`. hint.sh's first comment line naming `CC_ALL_PLUGINS_HINT=` is the sentence `scripts/generate.sh` copies into the README's off-switch table, so the kept header still carries it word for word. Standing: `recorded` — no gate reads this file, and its dates, measurements and citations are as they stood on the day it moved.

## plugins/all-plugins/hooks/hint.sh

### Header

```text
SessionStart (startup only) hint: all-plugins is enabled and no other plugin of its marketplace is.
all-plugins installs the leaves and adds nothing itself; a user once ran days of sessions with zero
leaves, believing the marketplace was on. One line to the person (systemMessage, never model context).
CC_ALL_PLUGINS_HINT=off hides the startup line naming all-plugins as the only plugin enabled.
"Enabled" is the enabledPlugins map merged from the settings files the CLI writes, later wins: user
(${CLAUDE_CONFIG_DIR:-~/.claude}/settings.json), then project and local (<project>/.claude/settings.json,
settings.local.json), the project being CLAUDE_PROJECT_DIR, else the payload cwd.
Misses: managed policy settings, --settings files and --plugin-dir loads. Unseen all-plugins: silent;
leaves enabled only through a channel unread here: a wrong line.
Fail open: no jq, unreadable settings or any error prints nothing.
```

2026-12-10 (L389-F1): `CC_ALL_PLUGINS_HINT` takes `false`, `0` and `no` too, the words `cc_option` reads as off. The block itself is not pasted here: one variable, no /config option.

## plugins/all-plugins/scripts/all-plugins.sh

### Header

```text
all-plugins.sh — install every plugin of this marketplace at one scope with
zero prompts, uninstall them again, or list their state. A "leaf" is every plugin in
the marketplace.json: since 2026-09-26 no plugin here may declare `dependencies`
(the repo's validate.sh fails the key), so there is no bundle to skip. all-plugins
itself is on the list — `install` covers it (normally already there: `skip`),
`uninstall` keeps it unless --self, and removes it LAST with --self.

It installs what the marketplace holds WHEN IT RUNS. A plugin added later is not
installed by a marketplace update; run `install` again — installed ones are skipped. A mechanism, not prose:
the exit code is the contract. 0 = done (including nothing to do); 1 = at least
one per-plugin command failed — the list is still walked to the end and every
failure is reported; 2 = usage error or a missing prerequisite.

Usage: all-plugins.sh <install|uninstall|list> [--scope local|project|user]
                      [--dry-run] [--self] [--budget|--no-budget] [--marketplace NAME]

The listing budget is opt-in (--budget). Claude Code caps the skill+command listing
it sends the model at contextWindowTokens x bytesPerToken x skillListingBudgetFraction
(default 0.01 — 6,000 chars at 200k on a 3-byte model) and past it drops entries to
name-only. Every leaf here costs several times that, so `install` computes the
listing cost the way scripts/lib/plugin-checks.sh's pc_listing_entry_cost does
(name + 4 + min(description, 1536) per skill/command — and `description` is the
JOINED pair the CLI lists, `description + " - " + when_to_use` when the frontmatter
carries both, capped once after the join, not twice; see the walk near the bottom of
this file), and raises skillListingBudgetFraction
in the SCOPE's settings file to the smallest 0.01 step that covers it at the 200k
floor — a cap, not a fill, so a 1M window pays nothing extra. `uninstall` removes
the key again, but only when it still holds the value this script would set; any
other value is somebody's and is left alone. --no-budget skips the removal too.
`install` raises only under --budget; `uninstall` removes by default, so a value an
older install wrote unasked is still cleaned up.

What it does NOT do: never touches another marketplace; never
prompts — this marketplace declares no install commands, so nothing asks and `-y`
is never passed; does not reload the session (the hint names /reload-plugins).

Whether an overflowed listing changes what fires was measured once at zero delta,
n=50 (rationale/2026-09-15-listing-eviction-probe.md), so the raise is not worth
about 12,000 system-prompt tokens per turn by default; --budget buys it for whoever
wants the question moot (rationale/marketplace-taskforce-review-2026-10-11.md).

Discovery is never a hardcoded list: `claude plugin marketplace list --json`
locates the clone, its marketplace.json names the plugins, and `claude plugin
list --json` says what is installed WHERE — the same id appears once per project
at local/project scope, so an entry only counts when its projectPath is this one.

Standing: mechanism — exit code is the contract; nothing in CI runs it against a
live CLI, the harness (scripts/__tests__/all-plugins.test.sh) drives a shim.
```

### No dependencies filter

```text
No `dependencies` filter: the bundles it skipped were retired 2026-09-26 and the
repo's validate.sh now fails any plugin.json that declares the key.
```

### run_cli

```text
run_cli <verb> <name> — `claude plugin <verb> <name>@MARKETPLACE -s SCOPE`, or the
DRY line under --dry-run. On failure REASON holds the first stderr line. stdin is
/dev/null so a prompt, should the host ever grow one here, fails instead of hanging.
```

### The 1536 cap

```text
1536 is the host's skillListingMaxDescChars default. SOURCE OF TRUTH:
scripts/host-constants.sh in the marketplace repo, which re-reads it out of the
pinned CLI binary. This copy cannot source it — this script ships inside the
plugin and runs on an installer's disk where that repo path does not exist.
```

### main on the last line

```text
`main` is the last line on purpose: `uninstall --self` removes the plugin whose
cache dir holds this very file. bash parses a function body in full before running
it but reads top-level lines as it reaches them, so everything above is a function
and nothing past this point is ever read from a file that may already be gone.
```

### settings_file under CLAUDE_CONFIG_DIR (0.7.10, 2026-11-21)

User scope wrote `$HOME/.claude/settings.json` while the CLI, and this plugin's own `hooks/hint.sh`, read
`${CLAUDE_CONFIG_DIR:-$HOME/.claude}/settings.json`. With a relocated config dir, `install --budget --scope user`
wrote a file nothing read and `uninstall` reverted the wrong one. Both now use the hint's fallback.

### Outside-skill room and the host's server minimum (0.8.0, 2026-12-03)

Measured in one live session on CLI 2.1.335 (Opus 5.5, 3 bytes per token), from the
`skill_listing` attachment in its transcript: 177 entries, 50,472 chars. This marketplace
was 148 entries and 38,058 chars; Claude Code's bundled skills 7,773; project skills 2,977;
user skills 1,314; one other marketplace's plugin 351. The 0.7.11 arithmetic covered only
the first row, so a whole listing never fit the fraction it wrote.

The budget function read out of 2.1.335 is
`max(1, floor(window x bytesPerToken x (fraction ?? 0.01)), fraction === undefined ? min(flag, 100000) : 0)`,
where `flag` is the GrowthBook value `tengu_typed_pebble` (60,000 on the account measured,
cached under `cachedGrowthBookFeatures` and `cachedFeatureFlags` in `~/.claude.json`; the host
uses it only when it is an integer). 2.1.300, the CI pin, has no such flag. So with the flag
on, writing 0.07, the value 0.7.11 computed, cut a 200k session from 60,000 chars to 42,000.

OUTSIDE_CHARS is 18,000: the 12,415 measured plus about a dozen more outside skills at the
measured ~430-char average. It is a constant because the script cannot see those skills;
it is not re-measured by anything. Reading the flag cache is the only way to know the
minimum offline, and a renamed key reads as no minimum, which leaves the 0.7.11 behaviour.

## plugins/all-plugins/hooks/notice.sh

Added 2026-12-21 on branch `review/acme-opus-vs-codex`. Standing: the hook is advisory (`additionalContext`); its harness is section 12 of `scripts/__tests__/all-plugins.test.sh`.

**What shipped that made it exist.** Acme v1 (session `03143555`, 2026-12-18) began with the planning and design plugins (taskmaster, craft-layer, design-kit, code-architecture, approaches) installed but not enabled. Only all-plugins, stack-scan, plugin-updater and playwright were on at user scope, and nothing said so. `.cc-artifacts/acme-review-2026-12-21/understanding-coverage.md` § 0 and gap 1 record it: the wrong first questions, the infra-first plan and the first build all ran in that window. `hint.sh` stayed silent because it speaks only when all-plugins is the only plugin of its marketplace, and stack-scan and plugin-updater were on too.

**Why UserPromptSubmit, not SessionStart.** The trigger is the prompt: speak only when the work is a product build. SessionStart cannot see the prompt, so it would speak in every session or in none. UserPromptSubmit also reads the state at the moment of the build ask, after any `/plugin` change made earlier in the session; v1 enabled the plugins mid-session (window B).

**Why `claude plugin list --json`, not the settings files.** Each row's `enabled` is the host's own merge for the directory the CLI runs in. Measured on CLI 2.1.353: the same `api-design@…` local row read `enabled: false` from `/tmp` and `true` from this repository, whose `.claude/settings.local.json` enables it; from the Acme folder the five read false. Re-merging the settings (as `hint.sh` does) would re-implement the host's precedence, and that copy misses managed settings and the git toplevel and worktree `settings.local.json` that taskmaster's `cc_plugin_off` adds. Cost: 1.1–2.1 s on this machine, which has 6,449 install rows; 0.45 s with a fake config dir. The marker is claimed before the CLI runs, so it runs at most once per session. A list that does not show all-plugins itself enabled is not this session's view (wrong directory, a different CLI), so the hook stays silent then.

**Classifier.** The verb must open the clause or follow a word that leads one (to, please, we, you, can, let's…), so "the build" and "website design" stay nouns. A surface noun must follow within 60 characters. Two more forms: want/need + a/an/new + the noun, and the noun first with "build it" (or create/design/redesign/restyle/craft/make it) after. Clauses that open with a question word are dropped. Checked against v1's 22 short prompts: only the first speaks. "Approve, build tokens" and "Port it to the site" stay silent, and so do the five prompts in `context-budget.sh`'s corpus, so the dynamic channel still reads 0 for all-plugins.

**Limits.** `--plugin-dir` and `--settings` loads are invisible to a separate CLI process, so a plugin enabled only there is named as off. A compile ask ("build the app and run tests") speaks. An ask past the first 400 characters, or noun-first without a trailing "build it", is missed. With no `claude` on PATH, no jq, a CLI past 8 s, or an unwritable TMPDIR, the hook is silent. A headless `claude -p` run on a machine with all-plugins enabled gets the notice on a build prompt; set `CC_ALL_PLUGINS_NOTICE=off` for a control arm.

**Live check, 2026-12-21, CLI 2.1.353.** `claude -p` with v1's first prompt, `--plugin-dir plugins/all-plugins`, in an empty `/tmp` folder under the real user config (all-plugins, stack-scan, plugin-updater and playwright on at user scope, as in v1). The transcript carries one `hook_additional_context` attachment from UserPromptSubmit naming all five and the plugin-scout route. Wording "before you start, tell the user" drew no text from Opus before three tool calls (one run). Wording "open your reply, before any tool call, with one line" drew the line as Opus's first text (one run). Both n=1.

**Review fix, 2026-12-21.** "Open your reply … with one line" contradicted ask-ledger, which asks the first reply to
open with a Reading line. The notice now asks for its line before any tool call and after any Reading line. The speak
cases in `all-plugins.test.sh` assert the new phrase and the old one's absence; against the hook before: 147 pass,
3 fail. The new wording is not live-checked; the n=1 run above used the old one.

2026-12-22, review finding M4: the notice's own regex gave way to the shared `templates/blocks/build-ask.md` (`cc_build_ask`), which carries its noun-first and question-clause rules to intake and craft-layer; "build the app" is now a compile here too, and a prompt opening with IDE context is read past it instead of dropped. Standing: gate (`all-plugins.test.sh` notice cases, `build-ask.test.sh`).

2026-12-24: `ccm-work` counts as taskmaster, code-architecture and approaches, `ccm-design` as craft-layer and design-kit; without that, a project on the four `ccm-*` plugins is told its planning plugins are off.
