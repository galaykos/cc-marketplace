#!/usr/bin/env bash
# component-reuse.test.sh — scripts/component-reuse.mjs on a mixed fixture (React pages sharing a card, tier cards inside one component, Vue pages
#   sharing a block, a Blade component, a repeated class string, one unique block): inventory, candidates and props, class string, stack, --top, paths.
# Why, limits, history: rationale/derivations/plugin-ui-ux.md § plugins/ui-ux/scripts/__tests__/component-reuse.test.sh
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
S="$ROOT/scripts/component-reuse.mjs"
[ -f "$S" ] || { echo "FAIL: script not found at $S"; exit 2; }
command -v node >/dev/null 2>&1 || { echo "SKIP: node not installed"; exit 0; }

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
rc=0
pass() { printf 'PASS  %s\n' "$1"; }
fail() { printf 'FAIL  %s\n      %s\n' "$1" "$2"; rc=1; }

F="$TMP/app"
mkdir -p "$F/src/components" "$F/src/pages" "$F/resources/views/components"
printf '{"dependencies":{"react":"^19.0.0","class-variance-authority":"^0.7.0"}}\n' > "$F/package.json"
cat > "$F/src/components/Badge.tsx" <<'EOF'
export function Badge({ tone, children }: { tone?: string; children: React.ReactNode }) {
  return <span className="badge">{children}</span>
}
EOF
cat > "$F/src/components/PricingTable.tsx" <<'EOF'
export function PricingTable() {
  return (
    <ul className="tiers">
      <li className="tier"><h4>Starter</h4><strong>$9</strong><em>For one person</em></li>
      <li className="tier"><h4>Team</h4><strong>$29</strong><em>For small teams</em></li>
      <li className="tier"><h4>Scale</h4><strong>$99</strong><em>For companies</em></li>
    </ul>
  )
}
EOF
cat > "$F/src/pages/Home.tsx" <<'EOF'
import { Badge } from "../components/Badge"
import { PricingTable } from "../components/PricingTable"
export default function Home() {
  return (
    <main>
      <div className="rounded-xl border p-6 shadow-sm">
        <h3 className="text-lg font-semibold">Starter</h3>
        <p className="text-sm text-muted">For one person</p>
        <a href="/signup?plan=starter" className="mt-4 underline">Choose Starter</a>
      </div>
      <span className="inline-flex items-center gap-2 rounded-md px-3 py-1.5">New</span>
      <Badge tone="new">Fresh</Badge>
      <PricingTable />
    </main>
  )
}
EOF
cat > "$F/src/pages/Pricing.tsx" <<'EOF'
export function Pricing() {
  const ok = 1 < 2 && Array<string>(1).length >= 0
  return (
    <section>
      <div className="rounded-xl border p-6 shadow-sm">
        <h3 className="text-lg font-semibold">Team</h3>
        <p className="text-sm text-muted">For small teams</p>
        <a href="/signup?plan=team" className="mt-4 underline">Choose Team</a>
      </div>
      <span className="py-1.5 px-3 rounded-md gap-2 items-center inline-flex">Beta</span>
      <article className="promo grid gap-8">
        <header><h2>Only here</h2></header>
        <figure><img src="/a.png" alt="A" /><figcaption>Caption</figcaption></figure>
      </article>
      <PricingTable />
    </section>
  )
}
EOF
cat > "$F/src/components/UserBadge.vue" <<'EOF'
<script setup lang="ts">
defineProps<{ name: string; role?: string }>()
</script>
<template>
  <div class="user-badge"><span>{{ name }}</span><small>{{ role }}</small></div>
</template>
EOF
cat > "$F/src/pages/Plans.vue" <<'EOF'
<template>
  <main>
    <h1>Plans</h1>
    <div class="offer"><h3>Starter</h3><p>For one person</p><button @click="pick('starter')">Pick</button></div>
  </main>
</template>
EOF
cat > "$F/src/pages/Teams.vue" <<'EOF'
<template>
  <section>
    <div class="offer"><h3>Team</h3><p>For small teams</p><button @click="pick('team')">Pick</button></div>
    <p>Billed yearly</p>
  </section>
</template>
EOF
cat > "$F/resources/views/components/alert.blade.php" <<'EOF'
@props(['type' => 'info', 'message'])
<div {{ $attributes->merge(['class' => 'alert border p-4']) }} role="alert"><p>{{ $message }}</p></div>
EOF
cat > "$F/resources/views/welcome.blade.php" <<'EOF'
<x-alert type="error" message="Oops" />
<x-alert message="Saved" />
<span class="inline-flex items-center gap-2 rounded-md px-3 py-1.5">Blade</span>
EOF
if node "$S" "$F" --json > "$TMP/report.json" 2> "$TMP/err" && node "$S" "$F/src" --json > "$TMP/src.json" 2>> "$TMP/err"; then pass "exit 0 with a JSON report"
else fail "exit 0 with a JSON report" "$(cat "$TMP/err")"; fi
node - "$TMP/report.json" "$TMP/src.json" <<'EOF' || rc=1
const [path, srcPath] = process.argv.slice(-2)
const read = (p) => JSON.parse(require('fs').readFileSync(p, 'utf8'))
const j = read(path)
const s = read(srcPath)
const d = j.duplicates
const at = (x) => x.occurrences.map((o) => o.path).sort().join()
const card = d.filter((x) => at(x) === 'src/pages/Home.tsx,src/pages/Pricing.tsx')
const offer = d.find((x) => at(x) === 'src/pages/Plans.vue,src/pages/Teams.vue')
const tiers = d.find((x) => at(x) === Array(3).fill('src/components/PricingTable.tsx').join())
const checks = [
  ['inventory: a React, a Vue and a Blade component with their props and uses',
    j.inventory.some((c) => c.name === 'Badge' && c.props.join() === 'tone,children' && c.uses === 1)
    && j.inventory.some((c) => c.name === 'UserBadge' && c.props.join() === 'name,role')
    && j.inventory.some((c) => c.name === 'x-alert' && c.props.join() === 'type,message' && c.uses === 2)],
  ['the card both pages hand-write is one extract candidate whose props are the text and href that differ',
    card.length === 1 && card[0].action === 'extract' && ['title', 'description', 'href', 'label'].every((n) => card[0].props.some((p) => p.name === n))],
  ['Vue copies whose @click handlers differ get an onClick prop', !!offer && offer.props.some((p) => p.name === 'onClick')],
  ['three tier cards inside one component used on two pages are an extract candidate', !!tiers && tiers.action === 'extract'],
  ['those three are the only candidates: the block that occurs once is not one', d.length === 3],
  ['each component directory and candidate names its framework',
    j.stack.componentDirs.some((x) => x.kind === 'blade' && x.dir === 'resources/views/components') && card[0]?.kind === 'react' && offer?.kind === 'vue'],
  ['a scan of src/ reads the manifest at the project root and prints root-relative paths',
    s.stack.cva === true && s.stack.frameworks.includes('react') && s.scanned.dir === 'src' && s.duplicates.some((x) => at(x) === 'src/pages/Home.tsx,src/pages/Pricing.tsx')],
  ['a six-class string in three places, in any order and across stacks, is a class candidate',
    j.classStrings.some((c) => c.classes === 'gap-2 inline-flex items-center px-3 py-1.5 rounded-md' && c.count === 3)],
]
for (const [name, ok] of checks) console.log((ok ? 'PASS  ' : 'FAIL  ') + name + (ok ? '' : '\n      ' + JSON.stringify(d).slice(0, 300)))
process.exitCode = checks.every((c) => c[1]) ? 0 : 1
EOF
if node "$S" "$F" --inventory | grep -qF '| <x-alert> | resources/views/components/alert.blade.php:1 | type, message | 2 |'; then pass "--inventory prints the compact table"
else fail "--inventory prints the compact table" "$(node "$S" "$F" --inventory 2>&1 | head -12)"; fi
out=$(node "$S" "$F" --inventory --top 2 2>&1)
if [ "$(printf '%s\n' "$out" | grep -c '^| ')" = 3 ] && printf '%s' "$out" | grep -qF 'more; --inventory without --top lists every one'; then pass "--inventory --top 2 lists the two most used and counts the rest"
else fail "--inventory --top 2 lists the two most used and counts the rest" "$out"; fi
if command -v git >/dev/null 2>&1; then
  G="$TMP/ignored"; mkdir -p "$G/gen"; git -C "$G" init -q; printf 'gen/\n' > "$G/.gitignore"
  printf '<div class="card"><h2>A</h2><p>B</p></div>\n' > "$G/gen/a.html"
  out=$(node "$S" "$G/gen" --json 2>&1)
  if printf '%s' "$out" | node -e 'process.exit(JSON.parse(require("fs").readFileSync(0, "utf8")).scanned.files === 1 ? 0 : 1)' 2>/dev/null; then pass "a directory git ignores is scanned when named"
  else fail "a directory git ignores is scanned when named" "$(printf '%s' "$out" | head -c 300)"; fi
fi

printf '\n'
[ "$rc" -eq 0 ] && printf 'component-reuse.test: all cases passed\n' || printf 'component-reuse.test: FAILURES above\n'
exit "$rc"
