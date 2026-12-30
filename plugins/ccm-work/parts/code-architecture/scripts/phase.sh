#!/bin/bash
# phase.sh <phase-sentinel.sh's own arguments: write <phase> … | clear …> — runs ccm-work's parts/taskmaster/scripts/phase-sentinel.sh, the one writer of a session's phase sentinel, with them and returns its status.
# Misses: an install without parts/taskmaster (bash names the missing file, exit 127, nothing is written).
# Why, limits, history: rationale/derivations/plugin-code-architecture.md § plugins/code-architecture/scripts/phase.sh
exec bash "$(dirname "$0")/../../taskmaster/scripts/phase-sentinel.sh" "$@"
