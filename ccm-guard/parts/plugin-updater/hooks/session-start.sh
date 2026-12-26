#!/bin/bash
# session-start.sh — SessionStart startup: report the last background update run once, then count the outdated installs of the session's folder (payload cwd) and user scope from JSON files; returns at once.
# Only with CC_PLUGIN_UPDATER_AUTO=on (unset: /config option cc_plugin_updater_auto, off) does it start scripts/update-all.sh detached for them instead, when that folder's last completed run is older than the interval (lock-guarded). Never updates in-line, never passes -y. Fails open: no python3 or any error prints nothing.
# Why, limits, history: rationale/derivations/plugin-plugin-updater.md § plugins/plugin-updater/hooks/session-start.sh
{
  command -v python3 >/dev/null 2>&1 || exit 0
  root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) || exit 0
  python3 -I "$root/scripts/plugin_updates.py" hook
} 2>/dev/null
exit 0
