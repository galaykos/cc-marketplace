# ccm-guard

Session guards: blocks secrets, checks claims before a turn ends, tracks what was asked, points at the skill a file needs and shows a status display.

## Install

```
/plugin install ccm-guard --marketplace galaykos/cc-marketplace
```

With the marketplace already added: `/plugin install ccm-guard@cc-plugins-marketplace`. Do not keep one of the old plugins listed below enabled beside it: every hook would run twice.

On a 200k context window Claude Code keeps every skill's name in view but drops the descriptions of the ones you use least. If a skill you expect does not load, set `"skillListingBudgetFraction": 0.08` in `settings.json` to keep them all, for about 8,000 tokens of context. `/doctor` shows the result.

Outside auto mode Claude Code asks before it reads a plugin's guide or reference file, and `claude -p` refuses the read. This rule in `~/.claude/settings.json` allows it:

```json
{ "permissions": { "allow": ["Read(~/.claude/plugins/cache/cc-plugins-marketplace/**)"] } }
```

Made from these older plugins: secret-scanning, candor, ask-ledger, skill-router, session-hud, one hook of plugin-updater. Its files are edited here now; [ARCHIVE.md](https://github.com/galaykos/cc-marketplace/blob/master/ARCHIVE.md) says what changed with the move and how to bring an old one back.

## Asking first

Claude does not decide or assume for you. Every choice that affects you comes to you first: scope, behaviour, design, copy, data, packages, architecture, deletions, skipped checks. Each question gives two to four options, says what each gains and costs, and marks one as recommended with the reason. No answer means no work on what depends on it.

- **With `ccm-work` on, no project file is written until you have answered a question about the request.** A small fix asks you to confirm the reading. Turn it off with `cc_clarify_gate`.
- **To skip the questions for one request,** say so in it: "no questions", "just do it" or "you decide".
- **To hand every choice over,** type a hands-off mode in the request: `--hands-off`, `--run-to-end`, or `goal` as the first word after a command that takes it. Claude then decides and logs each choice. A mention, an old marker file or a run with nobody there does not switch it on.

## Commands

| Name | Arguments | What it does |
|---|---|---|
| `/ccm-guard:check` | `[--session-file PATH] [--last N] [--examples N] [--brevity] [--tokens] [--all] [--since Nd]` | Measure this session's transcript |
| `/ccm-guard:level` | `[lite \| full \| ultra \| wenyan-lite \| wenyan-full \| wenyan-ultra \| newcomer \| expert \| on-call \| off \| status]` | Set or report the terse output level |
| `/ccm-guard:scan` | `[path-or-diff]` | Sweep a path, diff, or the whole repo for already-committed secrets against the secret-scanning patterns |
| `/hud` |  | Show or hide the session HUD pane: context, rate limits, cost |

## Skills

| Name | What it does |
|---|---|
| `ccm-guard:secret-scanning` | Use when a secret may be entering the codebase (writing config or .env, wiring an API client, pasting an API key, token or hardcoded credential) |
| `ccm-guard:straight-talk` | Use when a claim is challenged or about to be reversed ("are you sure", "that's wrong", "I disagree", "you made that up") |
| `ccm-guard:terse-output` | Use when the user asks for shorter, denser replies |

## Hooks

29 hooks on 9 events, in `hooks/hooks.json`. Most only add a note. These can hold a tool call or a turn:

| What | When | Turn it off with |
|---|---|---|
| A write that carries a secret | refused | `cc_secret_scan` |
| A `git commit` or `git push` whose added lines hold a secret | refused | `cc_secret_commit_scan` |
| `claude plugin install` or `update` with a flag that accepts new commands unread | refused | none |
| A reply that claims work is done with nothing run since the last edit, cites a line that does not exist, gives in to bare pushback, claims a whole set was read, or leaves a run or a lockfile unfinished | sent back once per reason | `cc_candor_gate`, `cc_evidence_gate`, `cc_lockfile_gate`, `task_runner_stop_gate`, `CC_COVERAGE_GATE` |
| A final reply that does not say what happened to something you named, or that swaps or drops it without your yes; a first reply to a request that has no `Reading:` line, does not say what is open or asks you nothing | sent back once per name, once a session for the first reply | `cc_ask_ledger`, `cc_ask_ledger_reading` |
| A write, command or dispatch that does less than you asked for a reason you never gave | asks, again after a refusal | `cc_avert` |

## Options

Set one under `/config`, or with its environment variable, which wins. When an old plugin moved here, the options saved for the first one that moved are kept: set those of the others again.

| Option | Variable | Default | What it does |
|---|---|---|---|
| `cc_ask_ledger` | `CC_ASK_LEDGER` | `on` | Ledger what a prompt names and have the Stop gate ask for an accounting line for each, with your yes on the line for anything swapped or dropped: on or off. |
| `cc_ask_ledger_reading` | `CC_ASK_LEDGER_READING` | `on` | Have the session's first reply to a work request open with one line restating the ask and what is still open, then ask you about it, and send it back once when either is missing: on or off. |
| `cc_avert` | `CC_AVERT` | `on` | A write, command or dispatch that carries a hedge you never raised: on (ask you first, once per term after you allow it), notify (a note to you and the model) or off. |
| `cc_candor_gate` | `CC_CANDOR_GATE` | `block` | The whole candor Stop gate: block, warn (print, never block) or off. |
| `cc_compact_steer` | `CC_COMPACT_STEER` | `on` | When a phase sentinel, task-runner run or taskmaster ledger is on disk, tell the compaction summarizer to keep the phase, run, card in progress, scope lock, done list, your answers and the questions still open: on or off. |
| `cc_evidence_gate` | `CC_EVIDENCE_GATE` | `block` | Stop-gate clause for a completion claim with nothing run since the last edit: block, warn or off. |
| `cc_hud_hint` | `CC_HUD_HINT` | `off` | Add the HUD segments to the dim hint line under the prompt: on or off. |
| `cc_hud_pin` | `CC_HUD_PIN` | `off` | Reopen the /hud pane after you close it by hand; under 144 terminal columns it waits until the terminal widens or you run /hud: on or off. |
| `cc_hud_segments` | `CC_HUD_SEGMENTS` | `context,limits,cost,time,git` | Which segments the hint and status lines show, comma-separated, in order: context, limits, cost, time, git. Unknown names are ignored. |
| `cc_hud_status` | `CC_HUD_STATUS` | `off` | Also pin the HUD segments as a status line under the prompt, which the engine prefixes with a warning mark: on or off. |
| `cc_hud_subagents` | `CC_HUD_SUBAGENTS` | `on` | Draw each subagent row as its type, model, effort, context use and age instead of the default row: on or off. |
| `cc_hud_turn` | `CC_HUD_TURN` | `off` | Add a turn's output tokens, cost and context growth to the line that closes it: on or off. |
| `cc_lockfile_gate` | `CC_LOCKFILE_GATE` | `on` | Stop-gate clause for a dependency manifest changed with its lockfile untouched: on or off. |
| `cc_preamble` | `CC_PREAMBLE` | `on` | Inject the six working moves, asking you first among them, before the first edit of a session and of each subagent: on or off. |
| `cc_remind` | `CC_REMIND` | `on` | Reminder hooks that add guidance to the session: on or off. Here it covers these parts: secret-scanning, skill-router. |
| `cc_route` | `CC_ROUTE` | `on` | Hand the model command-picking rules: on or off. |
| `cc_secret_commit_scan` | `CC_SECRET_COMMIT_SCAN` | `on` | Refuse a git commit or push whose added lines hold a high-confidence secret: on or off. |
| `cc_secret_output_scan` | `CC_SECRET_OUTPUT_SCAN` | `on` | Name, by its label and never its value, a secret found in a tool's output, after the call: on or off. |
| `cc_secret_prompt` | `CC_SECRET_PROMPT` | `on` | Mark a secret typed or pasted into the prompt box and ask before sending it (mask, send as typed, or cancel; no answer keeps the prompt back); keep out an @-mentioned file holding one, mask one in an attached file, and refuse a write of the [REDACTED:…] marker: on or off. |
| `cc_secret_scan` | `CC_SECRET_SCAN` | `on` | Refuse a file write, or a shell heredoc or echo into a file, that carries a high-confidence secret: on or off. |
| `cc_skills_used` | `CC_SKILLS_USED` | `on` | After each reply, show one line naming the skills it loaded, with subagents' loads apart: on or off. CC_SKILLS_USED=always also shows the line when none loaded. |
| `cc_subagent_skills` | `CC_SUBAGENT_SKILLS` | `on` | Hand a plugin subagent the paths of the best-practice skills its frontmatter declares, and a general-purpose or claude subagent whose task names repo files the paths of this repo's stack skills: on or off. |
| `cc_surfaced_log` | `CC_SURFACED_LOG` | `on` | Append the session's surfaced routing signals to a machine-local ledger at session end: on or off. |
| `cc_terse` | `CC_TERSE` | `off` | Terse reply level: off, lite, full, ultra, wenyan-lite, wenyan-full, wenyan-ultra, or a reader name: newcomer, expert or on-call. A level other than off set with /ccm-guard:level also overrides this; /ccm-guard:level off clears only that level. |
| `cc_unicode_scan` | `CC_UNICODE_SCAN` | `on` | Warn when written or read text carries zero-width or bidirectional-override characters: on or off. |
| `task_runner_stop_gate` | `TASK_RUNNER_STOP_GATE` | `block` | Stop-gate clause for a task-runner run stopping without its recorded gate pass: block, warn or off. |
| (variable only) | `CC_COVERAGE_GATE` | `block` | Stop-gate clause for a reply that claims a whole set was read when part was never opened: block, warn or off. |

## Evals

`evals/` holds paid test prompts for whoever maintains this plugin; nothing runs them by itself. The first command only checks, for free, that they load. The second runs each case with and without the plugin:

```bash
claude plugin eval ./plugins/ccm-guard --max-cost-usd 0 --no-publish --trust-plugin
claude plugin eval ./plugins/ccm-guard --ablation with-without --runs 5 --allow-tools Write Edit Bash --scaffold --no-publish --trust-plugin
```

`--allow-tools` grants the tools a case asks for; without it such a case measures nothing. `--scaffold` builds the folder a case works in; without it the case runs on the folder you are in. Results of earlier runs, where a case has any, are in the README or CHANGELOG of the older plugin it came from: `git show old-plugins:plugins/<name>/README.md`, or `CHANGELOG.md` in the same folder.
