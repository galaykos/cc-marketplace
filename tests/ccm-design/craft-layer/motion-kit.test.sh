#!/usr/bin/env bash
# motion-kit.test.sh — node --test over the motion kit: spring physics, token reading, split-text and reduced-motion a11y on a stub DOM, the view-transition queue, useMotion's restart rule on a stub React, motion-kit.mjs's copied closure, motion-tokens.mjs on a scattered fixture; then the demo page in Chromium.
# Misses: the browser case SKIPs without a Playwright whose Chromium (bundled, or a system Chrome channel) launches, and CI installs none; useMotion SKIPs on a Node that cannot strip TypeScript (before 22.18); the other React and the Vue adapters are not run.
# Why, limits, history: rationale/derivations/plugin-craft-layer.md § plugins/craft-layer/scripts/__tests__/motion-kit.test.sh
set -u
here=$(cd "$(dirname "$0")" && pwd)
command -v node >/dev/null 2>&1 || { printf 'SKIP: node not installed\n'; exit 0; }

how_launches() { # node_modules-dir -> prints "bundled" or "chrome" for the first that starts
  node -e '
    const t = setTimeout(() => process.exit(3), 30000)
    const { chromium } = require(process.argv[1] + "/playwright")
    ;(async () => {
      for (const [how, o] of [["bundled", {}], ["chrome", { channel: "chrome" }]]) {
        try { const b = await chromium.launch(o); await b.close(); console.log(how); clearTimeout(t); process.exit(0) } catch {}
      }
      process.exit(1)
    })()
  ' "$1" 2>/dev/null
}
PW=""; HOW=""
for nm in ${CRAFT_GATES_PLAYWRIGHT:-} $(ls -dt "$HOME"/.npm/_npx/*/node_modules 2>/dev/null); do
  [ -f "$nm/playwright/cli.js" ] || continue
  if HOW=$(how_launches "$nm"); then PW="$nm"; break; fi
done
channel=""; [ "$HOW" = chrome ] && channel=chrome
[ -n "$PW" ] || printf 'SKIP: no Playwright whose Chromium launches (looked in $CRAFT_GATES_PLAYWRIGHT and ~/.npm/_npx) — the demo page did NOT run\n'

out=$(MK_PLAYWRIGHT="$PW" MK_CHANNEL="$channel" node --test --test-reporter=tap "$here/motion-kit.test.mjs" 2>&1); rc=$?
printf '%s\n' "$out" | grep -E '^(not ok|ok) '
printf '%s\n' "$out" | awk '/^not ok/{p=1; next} /^(ok|not ok) /{p=0} p && /^  /' | head -60
pass=$(printf '%s\n' "$out" | sed -n 's/^# pass //p'); fail=$(printf '%s\n' "$out" | sed -n 's/^# fail //p')
printf '\nmotion-kit: %s passed, %s failed\n' "${pass:-0}" "${fail:-?}"
[ "$rc" -eq 0 ] && [ "${fail:-1}" = 0 ]
