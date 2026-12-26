#!/bin/bash
# session-start.sh — SessionStart startup and resume: report the last background update run once, then start scripts/update-all.sh detached for the local-scope installs of the session's folder (payload cwd), every time unless CC_PLUGIN_UPDATER_INTERVAL sets hours between runs (one lock per project); returns at once.
# A project with no local install it can update starts nothing, and neither does CC_PLUGIN_UPDATER_AUTO=off. Never updates in-line, never passes -y. Fails open: no python3 or any error prints nothing.
# Why, limits, history: rationale/derivations/plugin-plugin-updater.md § plugins/plugin-updater/hooks/session-start.sh
{
  command -v python3 >/dev/null 2>&1 || exit 0
  root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) || exit 0
  python3 -I "$root/scripts/plugin_updates.py" hook
} 2>/dev/null
exit 0
