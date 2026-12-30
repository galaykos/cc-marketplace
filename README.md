# cc-plugins-marketplace

A Claude Code plugin marketplace with **five plugins**: plan and finish work, review code, design interfaces, guard a
session, and keep the plugins current.

Every plugin here exists to change what Claude Code *does*, not to describe what it already knows. A plugin earns its
place by carrying a rule the model gets wrong from memory (a version inversion, a footgun, a house convention) or by
shipping a mechanism prose cannot replace: a hook that fires unasked, a script with an exit code, a gate that blocks a
turn.

**Codex and ChatGPT:** the same groups as four plugins, [install and update them here](openai/README.md#build-and-use). The
rest of this page is about Claude Code.

## Install

Run this in the project where you want the plugins:

```bash
claude plugin marketplace add galaykos/cc-marketplace
for p in work code design guard; do claude plugin install ccm-$p@cc-plugins-marketplace --scope local; done
claude plugin install ccm-updater@cc-plugins-marketplace --scope user
```

- Each one also works alone, but some steps hand over to another of them.
- `--scope local` is this project only. `ccm-updater` is needed once per machine: it keeps the plugins of every project you
  open current, but not itself. Turn on auto-update for the marketplace (`/plugin`, Marketplaces) for that.
- In a running session, `/reload-plugins` loads them.
- Outside auto mode Claude Code asks before it reads a plugin's guide file, and `claude -p` refuses. To allow it, add
  `"Read(~/.claude/plugins/cache/cc-plugins-marketplace/**)"` to `permissions.allow` in `~/.claude/settings.json`.

## The five plugins

| Plugin | What it is for | Start with |
|---|---|---|
| **[ccm-work](plugins/ccm-work)** | Plan, build, debug, test, research and ship: from a vague request to a merged branch, or a whole product milestone by milestone | `/ccm-work:work <what you want done>` |
| **[ccm-code](plugins/ccm-code)** | Review any diff, and the rules for security, APIs, databases, Docker, Laravel, React, Next.js and React Native | `/ccm-code:review` |
| **[ccm-design](plugins/ccm-design)** | Screens, themes, components, accessibility, landing pages with motion, decks, films and design boards | `/ccm-design:craft <product>` |
| **[ccm-guard](plugins/ccm-guard)** | Works by itself: keeps secrets out, checks claims before a turn ends, points Claude at the right skill, shows context and cost | `/ccm-guard:scan` |
| **[ccm-updater](plugins/ccm-updater)** | Updates the plugins installed for the project you open, at every session start | nothing to type |

[practice.md](practice.md) shows what to type: example prompts, which command to reach for when, and the common workflows.
Each plugin's README lists all its commands, skills, hooks and options.

**They ask, they do not decide.** With `ccm-work` on, no project file is written until you have answered a question about the
request. Say "no questions" or "you decide" in a request to skip that. A `claude -p` job is held the same way.

## Moving from the older plugins

Until 2026-12-29 this marketplace had 31 small plugins. They are folded into these five, and an old install moves by itself:

1. The marketplace is refreshed: automatically if auto-update is on, or with
   `claude plugin marketplace update cc-plugins-marketplace`.
2. The next session start in each project swaps every old plugin for the one that holds it now. This needs **Claude Code
   2.1.193 or later**.

Good to know:

- You get the whole group: a project that had only `laravel` gets all of `ccm-code`. A plugin you switched off stays off, but
  if another one of its group was on, its part comes back with the group.
- Two checks are stricter: `cc_clarify_gate` (a question before the first file change) was off, and `cc_avert` (asks before Claude
  does less than you asked) only left a note. [ARCHIVE.md](ARCHIVE.md) says how to switch them off.
- `ccm-updater` updates only what is installed for the open project alone, not account-wide or project-wide plugins.
- When several old plugins become one, the saved options of the first are kept. Set the others again.
- A plugin installed for a whole project (`--scope project`) changes its name in `.claude/settings.json` but may have to be
  installed once by hand.
- A plugin vanished and nothing took its place? Claude Code was older than 2.1.193. Update it, then install the new plugin.

[ARCHIVE.md](ARCHIVE.md) has the full list, the switch for each part that can stop your work, and how to bring an old plugin
back. Old and new command names are in [practice.md](practice.md#old-and-new-names).

## Turning things off

- **One option:** `/config` in a session, or its environment variable, which wins. Every option is in the plugin's README.
- **What can stop a write or a turn** is in the Hooks table of each README, with its switch. The two you will meet first are
  `cc_clarify_gate` (`ccm-work`: asks before the first file change) and `cc_candor_gate` (`ccm-guard`: sends back an unproven
  "done").
- **One plugin in one project:** `claude plugin disable ccm-guard@cc-plugins-marketplace --scope local`.
- **Is it working at all?** Most guards stay silent and let work go on when they fail. `/skill-doctor` shows which skills Claude
  can reach, and `bash scripts/turn-cost.sh --skills` in a clone of this repository shows which ones ever fired for you.

## Block destructive commands in your settings

No plugin here judges shell commands. Claude Code's
[auto mode](https://code.claude.com/docs/en/permission-modes#eliminate-prompts-with-auto-mode) already blocks
most destructive ones: `rm -rf` of files that existed before the session, `git reset --hard`, dropped or
truncated tables, `terraform destroy`. For commands that must never run in any mode, add
[deny rules](https://code.claude.com/docs/en/permissions#manage-permissions) yourself, in
`~/.claude/settings.json` for every project or `.claude/settings.json` for one. Merge them into the
`permissions.deny` list you already have:

```json
{
  "permissions": {
    "deny": [
      "Bash(*artisan migrate:fresh*)",
      "Bash(*artisan db:wipe*)",
      "Bash(*docker compose *down* -v*)",
      "Bash(*docker compose *down* --volumes*)",
      "Bash(*docker-compose *down* -v*)",
      "Bash(*docker-compose *down* --volumes*)",
      "Bash(*terraform destroy*)",
      "Bash(*terraform * destroy*)",
      "Bash(*gh repo delete*)"
    ]
  }
}
```

- A deny rule wins over auto mode and over your own request in chat. To run such a command, type it
  yourself with `!` in front.
- The rule reads the command's text. The leading `*` also catches `docker exec app php artisan migrate:fresh`
  and `bash -c '…'`; it misses a command inside a script or Makefile, and it blocks a search for the same text.
- Checked on Claude Code 2.1.356 and 2.1.357 (2026-12-22 and 23): the risky spellings were denied, `terraform -chdir=infra destroy`
  and `docker-compose -f a.yml down --volumes` among them, while `artisan migrate`, `docker-compose down` and `terraform plan` ran. Add lines for your own stack, such as `Bash(*prisma migrate reset*)`.

## Words we use

The plugin READMEs and skill descriptions use these words in a narrow sense.

| Word | What it means here |
|------|--------------------|
| agent-graded | A reviewer agent checks the rule; no script does, so the result can vary between runs. |
| boost | A stronger-than-standard run, also called Extreme Boost. Reasoning subagents use the stronger of your session model and opus, at xhigh effort, and a red-team is added. It lasts one run, and it is not Claude Code's `max` effort. |
| card | A task card: one task written so a fresh session can do it in one sitting. `/ccm-work:task` writes cards; `/ccm-work:run` runs them. |
| control arm | The same eval run without the plugin. Only that comparison shows the plugin helped; "no control-arm eval" means it was never run. |
| fan-in | One pass that gathers several reviews or subagent results into one list. `/ccm-code:review` is the fan-in for stack reviews: it loads every matching stack skill at once. |
| fan-out | Running several subagents in parallel, each on one part of the job. |
| footgun | A trap: something that looks right and causes harm when used. |
| gate | A check that can stop work, not just advise: it fails the build, refuses a tool call, waits for your yes, or sends the turn back. As a standing, it means a script enforces the rule. |
| `goal` | Typed as the first word after a `ccm-work` command that takes it (`/ccm-work:task goal …`). Same as `ultra-goal`: boost plus hands-off. Not Claude Code's own `/goal`. |
| `goal-lean` | Typed as the first word after such a command: hands-off without the boost. Subagents are not escalated, and no code red-team runs. |
| hands-off | Claude takes each recommended answer itself instead of asking you. It logs every pick to a goal ledger and runs on to a green test suite. It never merges or opens a PR. In `/ccm-work:start` it also works out each clarifying answer and records it as an ASSUMED decision. |
| kill-trigger | A condition, named up front, that means you drop the chosen approach if it happens. |
| lane | Which hook, skill, agent or command owns a job in one phase of work, and which one it gives way to; each plugin declares its lanes in `lane.tsv`. A plugin may also call one of its own routes a lane, as in `/ccm-work:work --lane quick\|spec\|program`. A "fix lane" is something else: the kind of fix a finding needs. |
| ledger | A file a plugin keeps for one job and reads back later: every requirement and whether it is settled (ambiguity ledger), names the final reply must still account for (ask-ledger), every auto-taken pick (goal ledger). |
| mod | A hook written as a TypeScript or JavaScript module, listed under `modules` in `hooks.json`, instead of a shell script. |
| nudge | A short reminder a hook adds to the conversation. It advises and does not block. |
| one-shot | Happens once. A one-shot hook message fires once, then stays quiet. A one-shot run goes start to finish without stopping to ask. |
| recorded | Written down only. No script or reviewer checks it. |
| red-team | A reviewer told to find holes, such as edge cases, wrong assumptions or security gaps, before the work is trusted. |
| residual | What a check still misses after it runs, stated so nobody trusts the check for more than it does. |
| rigour | `/ccm-work:start`'s review level for one milestone: `lean`, `standard` or `adversarial`. It decides whether the milestone buys the boost and its code red-team. |
| sentinel | A small file a run writes while in progress, such as a session's phase sentinel `.cc-artifacts/cc-phase/<session>.json`. Hooks read their own session's to know the current phase. |
| standing | How a rule is enforced: gate, agent-graded, recorded, or unenforceable (it cannot be checked as written). |
| `ultra` | As the first word after such a command or `/ccm-design:craft`, it boosts that run. Elsewhere it is a different setting: the tersest reply level of `/ccm-guard:level`, `/ccm-work:research --ultra`, or the built-in `/code-review`'s cloud pass. |
| `ultra-assess` | Typed near the start of a prompt: boosts an assessment run (audit, inventory, gap analysis), which returns findings, not task cards. From `ccm-work`; `ultraassess` and `ultra-assessment` work too. |
| `ultra-craft` | Typed near the start of a prompt, or anywhere in `/ccm-design:craft`'s arguments: boosts a craft run. It aims higher, researches live dated sources, uses stronger reviewers and adds a red-team. From `ccm-design`; `ultracraft` works too. |
| `ultra-goal` | Typed near the start of a prompt, or anywhere in the arguments of `/ccm-work:task` and the commands beside it: boost plus hands-off. Same as a first-word `goal`; `ultragoal` works too. |
| `ultra-task` | Typed near the start of a prompt, or anywhere in the arguments of `/ccm-work:task` and the commands beside it: a boost for one run. Same as a first-word `ultra`; `ultratask` works too. |

## What this marketplace will not do

- **It does not make a weak model strong.** Most skills here add version pins, footguns and house conventions on top of what
  the model can do. On a task it already handles well, expect no difference; a first comparison of two stack skills measured
  exactly that (`rationale/eval-ablation-2026-08-20.md`).
- **Skills cost context whether or not they fire.** Their descriptions are always loaded; `scripts/context-budget.sh` prints
  what each plugin costs.
- **Most rules are agent-graded, not enforced.** A handful are gates. Recount them instead of trusting a list:

  ```bash
  grep -lE 'permissionDecision[": ]+deny' plugins/*/parts/*/hooks/*.sh  # refuses a tool call
  grep -lE 'permissionDecision[": ]+ask'  plugins/*/parts/*/hooks/*.sh  # stops it until you answer
  grep -lE 'decision[": ]+block' plugins/*/parts/*/hooks/*.sh           # sends a turn back
  ```

  This misses hooks written as TypeScript modules, such as the one that masks a secret in a prompt. Everything else is an
  instruction the model chooses to follow.

## Contributing

[CLAUDE.md](CLAUDE.md) holds the rules for this repository and the commands to run before a push. The plugins are edited in
`plugins/ccm-*/`; their tests are in `tests/` and run with `bash scripts/plugin-tests.sh`. Why things are the way they are, with
the measurements behind the claims above, is in [rationale/](rationale).

Pages that quote a library's documentation carry a `Last verified` line. `bash scripts/check-doc-staleness.sh --live --inventory`
lists them by age and by the library's newest version; `/digest-refresh` in this repository re-reads and rewrites them.

## Licence

MIT, see [LICENSE](LICENSE). It covers every plugin in this repository.
