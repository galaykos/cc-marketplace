#!/usr/bin/env bash
# scan.sh [project-root] — ccm-code's mechanical core: required-vs-installed inventory from manifests, lockfiles, runtimes and container files, one markdown report on stdout; deterministic parses only (upgrade advice and EOL judgment stay with the skill). Exit 0 always — a report, not a gate.
# Misses: Go/Rust/.NET/JVM/Ruby (rules in references/ecosystems.md as instructions; such a repo gets a "not covered by scan.sh" line, never a silent zero); a framework missing from the list below (no row at all).
# Why, limits, history: rationale/derivations/plugin-stack-scan.md § plugins/stack-scan/scripts/scan.sh
set -u
root="${1:-.}"
cd "$root" 2>/dev/null || { echo "ccm-code: bad root '$root'"; exit 0; }

j() { command -v jq >/dev/null 2>&1; }
have() { command -v "$1" >/dev/null 2>&1; }
row() { printf '| %s | %s | %s | %s |\n' "$1" "$2" "$3" "$4"; }

echo "# Stack scan — $(basename "$(pwd)")"
echo
echo "| Component | Required (manifest) | Resolution or runtime | Source |"
echo "|---|---|---|---|"

flags=()

# ---------------- Node ----------------
if [[ -f package.json ]] && j; then
  eng=$(jq -r '.engines.node // "—"' package.json 2>/dev/null)
  inst="not probed"
  [[ ${CC_SCAN_RUNTIMES:-0} == 1 ]] && inst=$(have node && node -v 2>/dev/null || echo "unavailable")
  row "node runtime" "$eng" "$inst" "package.json engines"
  # engines-vs-installed major check (coarse: first integer of each).
  if [[ "$eng" != "—" && "$inst" == v* ]]; then
    imaj="${inst#v}"; imaj="${imaj%%.*}"
    emaj=$(grep -oE '[0-9]+' <<<"$eng" | head -1)
    [[ -n "$emaj" && "$imaj" -lt "$emaj" ]] \
      && flags+=("node $inst is below the engines floor '$eng'")
  fi
  locks=()
  [[ -f package-lock.json ]] && locks+=("package-lock.json")
  [[ -f yarn.lock ]] && locks+=("yarn.lock")
  [[ -f pnpm-lock.yaml ]] && locks+=("pnpm-lock.yaml")
  if [[ -f bun.lock ]]; then locks+=("bun.lock"); elif [[ -f bun.lockb ]]; then locks+=("bun.lockb"); fi
  case ${#locks[@]} in
    0) flags+=("package.json with NO lockfile — installs are nondeterministic") ;;
    1) row "js lockfile" "—" "${locks[0]}" "filesystem" ;;
    *) flags+=("MULTIPLE js lockfiles (${locks[*]}) — resolver choice is nondeterministic") ;;
  esac
  [[ -f package.json && -n "${locks[0]:-}" && package.json -nt "${locks[0]}" ]] \
    && flags+=("package.json is newer than ${locks[0]} — lock may be stale")
  # The frameworks the report NAMES: one missing here is invisible, not misreported — add the name.
  for dep in react vue nuxt next vite express fastify "@nestjs/core" livewire \
             svelte "@sveltejs/kit" astro "@angular/core" \
             "@remix-run/react" react-router hono "@prisma/client" drizzle-orm; do
    req=$(jq -r --arg d "$dep" '.dependencies[$d] // .devDependencies[$d] // empty' package.json 2>/dev/null)
    [[ -z "$req" ]] && continue
    res="—"
    if [[ -f node_modules/$dep/package.json ]]; then
      res=$(jq -r '.version // "—"' "node_modules/$dep/package.json" 2>/dev/null)
    elif [[ -f package-lock.json ]]; then
      res=$(jq -r --arg d "$dep" '.packages["node_modules/"+$d].version // "—"' package-lock.json 2>/dev/null)
    fi
    row "$dep" "$req" "$res" "package.json / lock"
  done
fi

# ---------------- PHP ----------------
if [[ -f composer.json ]] && j; then
  req=$(jq -r '.require.php // "—"' composer.json 2>/dev/null)
  inst="not probed"
  [[ ${CC_SCAN_RUNTIMES:-0} == 1 ]] && inst=$(have php && php -r 'echo PHP_VERSION;' 2>/dev/null || echo "unavailable")
  row "php runtime" "$req" "$inst" "composer.json require.php"
  [[ -f composer.lock ]] || flags+=("composer.json with NO composer.lock — installs are nondeterministic")
  for dep in laravel/framework livewire/livewire inertiajs/inertia-laravel symfony/framework-bundle; do
    creq=$(jq -r --arg d "$dep" '.require[$d] // empty' composer.json 2>/dev/null)
    [[ -z "$creq" ]] && continue
    res="—"
    [[ -f composer.lock ]] && res=$(jq -r --arg d "$dep" '[.packages[]?, ."packages-dev"[]? | select(.name==$d)][0].version // "—"' composer.lock 2>/dev/null)
    row "$dep" "$creq" "$res" "composer.json / lock"
  done
fi

# ---------------- Python ----------------
if [[ -f pyproject.toml ]]; then
  req=$(grep -E '^\s*requires-python' pyproject.toml | head -1 | sed 's/.*=\s*//; s/["'"'"']//g')
  inst="not probed"
  [[ ${CC_SCAN_RUNTIMES:-0} == 1 ]] && inst=$(have python3 && python3 -V 2>&1 | awk '{print $2}' || echo "unavailable")
  row "python runtime" "${req:-—}" "$inst" "pyproject.toml"
elif [[ -f requirements.txt ]]; then
  inst="not probed"
  [[ ${CC_SCAN_RUNTIMES:-0} == 1 ]] && inst=$(have python3 && python3 -V 2>&1 | awk '{print $2}' || echo "unavailable")
  row "python runtime" "requirements.txt (no floor)" "$inst" "requirements.txt"
fi

# ---------------- Containers ----------------
for df in Dockerfile Dockerfile.*; do
  [[ -f "$df" ]] || continue
  while IFS= read -r img; do
    row "container base" "$img" "—" "$df FROM"
    [[ "$img" == *:latest || "$img" != *:* ]] \
      && flags+=("$df uses unpinned image '$img' — pin a digest or version tag")
  done < <(awk 'toupper($1) == "FROM" { i = 2; while ($i ~ /^--/) i++; if (!(tolower($i) in stage) && $i != "scratch") print $i
    for (j = i + 1; j < NF; j++) if (toupper($j) == "AS") stage[tolower($(j + 1))] = 1 }' "$df" | sort -u)
done
for cf in docker-compose.yml docker-compose.yaml compose.yml compose.yaml; do
  [[ -f "$cf" ]] || continue
  # A service with its own build: names the image it produces, so that name needs no pin.
  while IFS=$'\t' read -r how img; do
    row "compose image" "$img" "—" "$cf"
    [[ "$how" == pulled && "$img" != \$* && ( "$img" == *:latest || "$img" != *:* ) ]] \
      && flags+=("$cf uses unpinned image '$img' — pin a digest or version tag")
  done < <(awk '/^[[:space:]]*(#|$)/ { next }
    { match($0, /^ */); ind = RLENGTH; key = substr($0, ind + 1)
      while (n && at[n] >= ind) n--
      up = n ? id[n] : 0; at[++n] = ind; id[n] = NR
      if (key ~ /^build:/) built[up] = 1
      if (sub(/^image:[[:space:]]*/, "", key)) { sub(/[[:space:]]+#.*$/, "", key); gsub(/["\047]/, "", key); img[up] = key } }
    END { for (s in img) print (s in built ? "built" : "pulled") "\t" img[s] }' "$cf" | sort -u)
done

# ---------------- Not covered ----------------
for f in go.mod Cargo.toml global.json build.gradle pom.xml Gemfile project.godot ProjectSettings/ProjectVersion.txt *.uproject *.blend; do
  [[ -f "$f" && ( "$f" != ProjectSettings/* || -d Assets ) ]] && flags+=("$f present — ecosystem not covered by scan.sh; apply references/ecosystems.md by hand")
done
j || flags+=("jq not installed — node/php sections skipped")

echo
if [[ ${#flags[@]} -gt 0 ]]; then
  echo "## Red flags"
  for f in "${flags[@]}"; do echo "- $f"; done
else
  echo "## Red flags"; echo "- none detected by the mechanical pass"
fi
exit 0
