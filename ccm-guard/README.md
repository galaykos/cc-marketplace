# ccm-guard

Session guards: blocks secrets, checks claims before a turn ends, tracks what was asked, points at the skill a file needs, shows a status display and keeps plugins updated.

Built by `scripts/build-ccm.py` from: secret-scanning, candor, ask-ledger, skill-router, session-hud, plugin-updater. Edit those plugins, not this folder.

## Commands

| Name | What it does |
|---|---|
| `/ccm-guard:check` | Measure this session's transcript |
| `/ccm-guard:level` | Set or report the terse output level |
| `/ccm-guard:scan` | Sweep a path, diff, or the whole repo for already-committed secrets against the secret-scanning patterns |

## Skills

| Name | What it does |
|---|---|
| `ccm-guard:secret-scanning` | Use when a secret may be entering the codebase (writing config or .env, wiring an API client, pasting an API key, token or hardcoded credential) |
| `ccm-guard:straight-talk` | Use when a claim is challenged or about to be reversed ("are you sure", "that's wrong", "I disagree", "you made that up") |
| `ccm-guard:terse-output` | Use when the user asks for shorter, denser replies |
| `ccm-guard:update-plugins` | Update the Claude Code plugins installed for the current project folder and at user scope, one install at a time, through this plugin's update-all.sh |

## Hooks

28 hooks on 9 events, in `hooks/hooks.json`. Each can be turned off under `/config` or with the environment variable its option names.
