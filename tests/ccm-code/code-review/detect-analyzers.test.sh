#!/usr/bin/env bash
# Fixture tests for detect-analyzers.sh. The contract under test is the one the
# expert agents depend on: a project with no analyzer must exit 1 so the caller
# STOPS instead of falling back to a remembered checklist, a configured project
# must name the invocation and the baseline, and a demoted rule must surface as
# a strictness record rather than passing for enforcement.
set -u
DET="$(cd "$(dirname "$0")/.." && pwd)/detect-analyzers.sh"
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
pass=0; fail=0

run() { bash "$DET" "$1" 2>&1; }

check() { # check <name> <root> <expected-exit> [grep…]
  local name="$1" root="$2" want="$3"; shift 3
  local out rc g
  out=$(run "$root"); rc=$?
  if [ "$rc" -ne "$want" ]; then
    echo "FAIL $name: exit $rc, wanted $want"; echo "$out" | sed 's/^/    /'; fail=$((fail+1)); return
  fi
  for g in "$@"; do
    if ! grep -qF -- "$g" <<<"$out"; then
      echo "FAIL $name: output missing '$g'"; echo "$out" | sed 's/^/    /'; fail=$((fail+1)); return
    fi
  done
  pass=$((pass+1))
}

uncredited() { # uncredited <name> <root> <workflow> <tool> — a mentioned record may name the tool, one that says CI runs it may not
  local out; out=$(run "$2")
  if grep -qE -- "/$3 $4 (direct|via-)" <<<"$out"; then
    echo "FAIL $1: $3 credits $4"; echo "$out" | sed 's/^/    /'; fail=$((fail+1)); return
  fi
  pass=$((pass+1))
}

refute() { # refute <name> <root> <string-that-must-not-appear>
  local name="$1" root="$2" g="$3" out
  out=$(run "$root")
  if grep -qF -- "$g" <<<"$out"; then
    echo "FAIL $name: output should not contain '$g'"; echo "$out" | sed 's/^/    /'; fail=$((fail+1)); return
  fi
  pass=$((pass+1))
}

# --- empty project: the stop signal -----------------------------------------
mkdir -p "$tmp/empty"
check "no analyzer exits 1 so the caller stops" "$tmp/empty" 1 "none no analyzer config found"

# --- a manifest with no analyzer config is still 'none' ---------------------
mkdir -p "$tmp/bare"; echo '{}' > "$tmp/bare/package.json"; echo '{}' > "$tmp/bare/composer.json"
check "manifests alone are not an analyzer" "$tmp/bare" 1 "none"

# --- PHP: level, baseline, and the CI cross-check ---------------------------
php="$tmp/php"; mkdir -p "$php/.github/workflows"
echo '{"require-dev":{"phpstan/phpstan":"^1"}}' > "$php/composer.json"
printf 'parameters:\n    level: 6\n' > "$php/phpstan.neon"
: > "$php/phpstan-baseline.neon"
echo '<?xml version="1.0"?><psalm errorLevel="4"></psalm>' > "$php/psalm.xml"
echo 'run: vendor/bin/phpstan analyse' > "$php/.github/workflows/qa.yml"
check "phpstan config, baseline, level and invocation are reported" "$php" 0 \
  "analyzer php phpstan phpstan.neon phpstan-baseline.neon" \
  "vendor/bin/phpstan analyse" \
  "strictness phpstan level 6"
check "a second configured analyzer is reported too" "$php" 0 \
  "analyzer php psalm psalm.xml" "strictness psalm errorLevel 4"
check "CI names which analyzer is authoritative" "$php" 0 \
  "ci .github/workflows/qa.yml phpstan"
phpb="$tmp/phpb"; mkdir -p "$phpb"
echo '{"require-dev":{"phpstan/phpstan":"^2"}}' > "$phpb/composer.json"
printf 'parameters:\n    level: 8\n' > "$phpb/phpstan.neon"
echo '<?php return [];' > "$phpb/phpstan-baseline.php"
check "a PHP-format phpstan baseline is reported" "$phpb" 0 \
  "analyzer php phpstan phpstan.neon phpstan-baseline.php"
refute "CI cross-check does not claim an unrun tool" "$php" "workflows/qa.yml psalm"

# --- phpstan level: `max` and an unreadable value still print a line -----------
# A numbers-only grep printed nothing for `level: max`, which read as "no level set".
pmax="$tmp/phpmax"; mkdir -p "$pmax"
echo '{"require-dev":{"phpstan/phpstan":"^2"}}' > "$pmax/composer.json"
printf 'parameters:\n    level: max\n' > "$pmax/phpstan.neon"
check "level max is reported as max" "$pmax" 0 "strictness phpstan level max"
printf 'parameters:\n    level: %%env.PHPSTAN_LEVEL%%\n' > "$pmax/phpstan.neon"
check "a level key that cannot be read says unparsed" "$pmax" 0 "strictness phpstan level unparsed"
printf "parameters:\n    level: 'max' # strictest\n" > "$pmax/phpstan.neon"
check "a quoted max with a trailing comment is still max" "$pmax" 0 "strictness phpstan level max"

# --- TS: the config-gap evidence --------------------------------------------
ts="$tmp/ts"; mkdir -p "$ts"
echo '{"devDependencies":{"typescript":"^5","eslint":"^9"}}' > "$ts/package.json"
echo '{"compilerOptions":{"strict":false}}' > "$ts/tsconfig.json"
printf 'module.exports={rules:{"react-hooks/exhaustive-deps":"warn"}};\n' > "$ts/.eslintrc.js"
check "a disabled strict flag is reported as a gap, not silence" "$ts" 0 \
  "analyzer ts tsc tsconfig.json" "strictness tsconfig strict false"
check "a demoted rule reports its real severity" "$ts" 0 \
  "strictness eslint react-hooks/exhaustive-deps warn"

# --- react/button-has-type: absent is a gap, a set rule reports its severity --
rb="$tmp/reactbtn"; mkdir -p "$rb"
echo '{"devDependencies":{"eslint":"^9","eslint-plugin-react":"^7"}}' > "$rb/package.json"
printf 'module.exports={extends:["plugin:react/recommended"],rules:{}};\n' > "$rb/.eslintrc.js"
check "eslint-plugin-react without button-has-type reports the gap" "$rb" 0 \
  "strictness eslint react/button-has-type absent"
printf 'module.exports={extends:["plugin:react/recommended"],rules:{"react/button-has-type":"error"}};\n' > "$rb/.eslintrc.js"
check "a configured button-has-type reports its severity" "$rb" 0 \
  "strictness eslint react/button-has-type error"
refute "no eslint-plugin-react, no button-has-type line" "$ts" "react/button-has-type"

# --- strict:true and an absent flag are distinguishable ---------------------
st="$tmp/strict"; mkdir -p "$st"
echo '{"devDependencies":{"typescript":"^5"}}' > "$st/package.json"
echo '{"compilerOptions":{"strict":true}}' > "$st/tsconfig.json"
check "strict true is reported as true" "$st" 0 "strictness tsconfig strict true"
ab="$tmp/absent"; mkdir -p "$ab"
echo '{"devDependencies":{"typescript":"^5"}}' > "$ab/package.json"
echo '{"compilerOptions":{"target":"es2022"}}' > "$ab/tsconfig.json"
check "an absent strict flag is distinct from an explicit false" "$ab" 0 "strictness tsconfig strict absent"

# --- Vue supersession: tsc cannot parse .vue, so vue-tsc must win -----------
vue="$tmp/vue"; mkdir -p "$vue"
echo '{"devDependencies":{"vue-tsc":"^2","typescript":"^5"}}' > "$vue/package.json"
echo '{"compilerOptions":{"strict":true}}' > "$vue/tsconfig.json"
check "vue-tsc supersedes tsc when present" "$vue" 0 "analyzer vue vue-tsc tsconfig.json"
refute "plain tsc is not offered on a vue-tsc project" "$vue" "analyzer ts tsc"

# --- Svelte and Astro: tsc parses neither component format ------------------
# Measured 2026-09-22: a SvelteKit project with svelte-check in devDependencies
# and `npm run check` in CI was reported as `npx tsc --noEmit`, with no ci line
# for the check it actually runs.
sv="$tmp/svelte"; mkdir -p "$sv/.github/workflows"
cat > "$sv/package.json" <<'JSON'
{
  "devDependencies": {"svelte": "^5", "svelte-check": "^4", "typescript": "^5"},
  "scripts": {"check": "svelte-kit sync && svelte-check --tsconfig ./tsconfig.json"}
}
JSON
echo '{"compilerOptions":{"strict":true}}' > "$sv/tsconfig.json"
echo 'jobs: { ci: { steps: [ { run: npm run check } ] } }' > "$sv/.github/workflows/check.yml"
check "svelte-check supersedes tsc on a Svelte project" "$sv" 0 \
  "analyzer svelte svelte-check tsconfig.json" \
  "npx svelte-check --tsconfig ./tsconfig.json" \
  "ci .github/workflows/check.yml svelte-check via-script"
refute "plain tsc is not offered on a Svelte project" "$sv" "analyzer ts tsc"

ast="$tmp/astro"; mkdir -p "$ast/.github/workflows"
cat > "$ast/package.json" <<'JSON'
{
  "devDependencies": {"astro": "^5", "typescript": "^5"},
  "scripts": {"check": "astro check"}
}
JSON
echo '{"compilerOptions":{"strict":true}}' > "$ast/tsconfig.json"
echo 'jobs: { ci: { steps: [ { run: npm run check } ] } }' > "$ast/.github/workflows/check.yml"
check "astro check supersedes tsc on an Astro project" "$ast" 0 \
  "analyzer astro astro-check tsconfig.json" \
  "npx astro check" \
  "ci .github/workflows/check.yml astro-check via-script"
refute "plain tsc is not offered on an Astro project" "$ast" "analyzer ts tsc"

# --- formatters are reported but never listed as analyzers ------------------
fmt="$tmp/fmt"; mkdir -p "$fmt"
echo '{"devDependencies":{"prettier":"^3","eslint":"^9"}}' > "$fmt/package.json"
echo '{}' > "$fmt/.prettierrc"
echo 'module.exports={};' > "$fmt/.eslintrc.js"
check "a formatter is reported on its own line" "$fmt" 0 "formatter js prettier .prettierrc"
refute "a formatter is not promoted to an analyzer" "$fmt" "analyzer js prettier"

# --- CI wrapper resolution: the case a real repo produced --------------------
# Measured 2026-09-15 on a Laravel + Inertia project: CI ran `composer ci:check`,
# which chains through npm scripts to phpstan, tsc, eslint and prettier. Grepping
# the workflow alone reported none of them and would have told the reader their
# analyzers were unenforced — the exact inversion this script exists to prevent.
wrap="$tmp/wrap"; mkdir -p "$wrap/.github/workflows"
cat > "$wrap/composer.json" <<'JSON'
{
  "require-dev": {"phpstan/phpstan": "^1"},
  "scripts": {
    "ci:check": [
      "npm run lint:check",
      "npm run types:check",
      "@test"
    ],
    "lint:check": ["pint --parallel --test"],
    "types:check": ["phpstan analyse --memory-limit=1G"],
    "test": ["@lint:check", "@types:check"]
  }
}
JSON
cat > "$wrap/package.json" <<'JSON'
{
  "devDependencies": {"typescript": "^5", "eslint": "^9"},
  "scripts": {
    "lint:check": "eslint .",
    "types:check": "tsc --noEmit"
  }
}
JSON
printf 'parameters:\n    level: 7\n' > "$wrap/phpstan.neon"
echo '{"compilerOptions":{"strict":true}}' > "$wrap/tsconfig.json"
echo 'module.exports={};' > "$wrap/.eslintrc.js"
echo 'jobs: { ci: { steps: [ { run: composer ci:check } ] } }' > "$wrap/.github/workflows/tests.yml"

check "a tool two script levels below the workflow is found" "$wrap" 0 \
  "ci .github/workflows/tests.yml phpstan via-script"
check "an npm script referenced from a composer script resolves" "$wrap" 0 \
  "ci .github/workflows/tests.yml tsc via-script" \
  "ci .github/workflows/tests.yml eslint via-script"
check "a composer @self reference resolves" "$wrap" 0 \
  "ci .github/workflows/tests.yml pint via-script"

# A tool named straight in the workflow is labelled direct, not via-script.
dir="$tmp/direct"; mkdir -p "$dir/.github/workflows"
echo '{"require-dev":{"phpstan/phpstan":"^1"}}' > "$dir/composer.json"
printf 'parameters:\n    level: 3\n' > "$dir/phpstan.neon"
echo 'run: vendor/bin/phpstan analyse' > "$dir/.github/workflows/qa.yml"
check "a directly named tool is labelled direct" "$dir" 0 \
  "ci .github/workflows/qa.yml phpstan direct"
refute "a direct hit is not also reported as via-script" "$dir" "phpstan via-script"

# An unreferenced analyzer stays unreported: absence of a ci line must still mean
# something, or the resolution above would make every tool look enforced.
un="$tmp/unenforced"; mkdir -p "$un/.github/workflows"
echo '{"require-dev":{"vimeo/psalm":"^5"}}' > "$un/composer.json"
echo '<?xml version="1.0"?><psalm errorLevel="2"></psalm>' > "$un/psalm.xml"
echo 'jobs: { ci: { steps: [ { run: echo hello } ] } }' > "$un/.github/workflows/noop.yml"
check "an analyzer no workflow reaches is reported as configured" "$un" 0 "analyzer php psalm"
refute "an analyzer no workflow reaches gets no ci record" "$un" "ci .github/workflows/noop.yml psalm"

# --- JSONC: commented-out flags must NOT read as enabled ---------------------
# Measured 2026-09-15 on a real project. tsc scaffolds a tsconfig that is ~100
# lines of commented-out flags with explanatory text; grepping it raw reported
# noUncheckedIndexedAccess and exactOptionalPropertyTypes as ON when
# `tsc --showConfig` resolves both as absent. A false "covered" is the worst
# output this script can produce, because naming what the checker cannot see IS
# the deliverable.
jsonc="$tmp/jsonc"; mkdir -p "$jsonc"
echo '{"devDependencies":{"typescript":"^5"}}' > "$jsonc/package.json"
cat > "$jsonc/tsconfig.json" <<'JSON'
{
    "compilerOptions": {
        "strict": true /* Enable all strict type-checking options. */,
        // "strictNullChecks": true,                  /* take null into account. */
        // "exactOptionalPropertyTypes": true,        /* optional props as written. */
        // "noUncheckedIndexedAccess": true,          /* add undefined on index access. */
        "skipLibCheck": true
    }
}
JSON
check "a commented-out flag is reported absent, not enabled" "$jsonc" 0 \
  "strictness tsconfig noUncheckedIndexedAccess absent" \
  "strictness tsconfig exactOptionalPropertyTypes absent"
refute "a commented-out flag is never reported true" "$jsonc" "noUncheckedIndexedAccess true"
check "an inline block comment does not hide the real value" "$jsonc" 0 \
  "strictness tsconfig strict true" "strictness tsconfig skipLibCheck true"

# --- strict implication: covered-by-strict is not the same as absent ---------
check "a flag strict turns on is labelled true-via-strict" "$jsonc" 0 \
  "strictness tsconfig strictNullChecks true-via-strict"
refute "a strict-implied flag is not reported absent" "$jsonc" "strictNullChecks absent"

# With strict off, the same implied flag must read absent, not via-strict.
nostrict="$tmp/nostrict"; mkdir -p "$nostrict"
echo '{"devDependencies":{"typescript":"^5"}}' > "$nostrict/package.json"
echo '{"compilerOptions":{"strict":false}}' > "$nostrict/tsconfig.json"
check "with strict off, an implied flag reads absent" "$nostrict" 0 \
  "strictness tsconfig strict false" "strictness tsconfig strictNullChecks absent"
refute "with strict off, nothing claims via-strict" "$nostrict" "true-via-strict"

# An explicit setting always wins over the implication.
expl="$tmp/explicit"; mkdir -p "$expl"
echo '{"devDependencies":{"typescript":"^5"}}' > "$expl/package.json"
echo '{"compilerOptions":{"strict":true,"strictNullChecks":false}}' > "$expl/tsconfig.json"
check "an explicit false overrides the strict implication" "$expl" 0 \
  "strictness tsconfig strictNullChecks false"

# --- extends is disclosed, because grep cannot follow it --------------------
ext="$tmp/extends"; mkdir -p "$ext"
echo '{"devDependencies":{"typescript":"^5"}}' > "$ext/package.json"
echo '{"extends":"./tsconfig.base.json","compilerOptions":{"strict":true}}' > "$ext/tsconfig.json"
check "an extends chain is disclosed as a limitation" "$ext" 0 \
  "strictness tsconfig extends present"

# --- the printed eslint invocation must actually run ------------------------
# ESLint 9 removed the `unix` formatter from core ("no longer part of core
# ESLint"), so the first version of this script printed a command that exits
# non-zero on every ESLint 9 project — a detector whose output cannot be run.
fmtck="$tmp/fmtck"; mkdir -p "$fmtck"
echo '{"devDependencies":{"eslint":"^9"}}' > "$fmtck/package.json"
echo 'module.exports={};' > "$fmtck/.eslintrc.js"
refute "the eslint invocation does not use the removed unix formatter" "$fmtck" "--format=unix"
check "the eslint invocation is version-portable" "$fmtck" 0 "'npx eslint .'"

# --- eslint's baseline is its bulk-suppressions file, not its cache ----------
sup="$tmp/suppress"; mkdir -p "$sup"
echo '{"devDependencies":{"eslint":"^9"}}' > "$sup/package.json"
echo 'export default [];' > "$sup/eslint.config.js"
: > "$sup/.eslintcache"
check "no suppressions file reports no baseline" "$sup" 0 "analyzer js eslint eslint.config.js - "
refute "the lint cache is never reported as a baseline" "$sup" "eslint.config.js .eslintcache"
echo '{}' > "$sup/eslint-suppressions.json"
check "eslint-suppressions.json is reported as the baseline" "$sup" 0 \
  "analyzer js eslint eslint.config.js eslint-suppressions.json"

# --- dependency checkers: reported only with a rules file -------------------
# A checker with no rules file checks nothing, so a manifest entry alone is not one.
dtnone="$tmp/deptrac-norules"; mkdir -p "$dtnone"
echo '{"require-dev":{"deptrac/deptrac":"^4"}}' > "$dtnone/composer.json"
check "deptrac in composer.json with no config is not a checker" "$dtnone" 1 "none no analyzer config found"
refute "no deptrac record without its rules file" "$dtnone" "analyzer php deptrac"

dt="$tmp/deptrac"; mkdir -p "$dt/.github/workflows"
echo '{"require-dev":{"deptrac/deptrac":"^4"}}' > "$dt/composer.json"
printf 'deptrac:\n  paths: [src]\n' > "$dt/deptrac.yaml"
printf 'deptrac:\n  skip_violations: {}\n' > "$dt/deptrac.baseline.yaml"
echo 'run: vendor/bin/deptrac analyse' > "$dt/.github/workflows/arch.yml"
check "deptrac config, baseline and invocation are reported" "$dt" 0 \
  "analyzer php deptrac deptrac.yaml deptrac.baseline.yaml" \
  "'vendor/bin/deptrac analyse --config-file=deptrac.yaml --no-progress --report-uncovered'" \
  "ci .github/workflows/arch.yml deptrac direct"
dtp="$tmp/deptrac-php"; mkdir -p "$dtp"
echo '{"require-dev":{"deptrac/deptrac":"^4"}}' > "$dtp/composer.json"
echo '<?php return static function ($config): void {};' > "$dtp/deptrac.php"
check "deptrac's PHP config, its current default, is found" "$dtp" 0 \
  "analyzer php deptrac deptrac.php - 'vendor/bin/deptrac analyse --config-file=deptrac.php"

# deptrac takes its config as an argument before 0.19, either way in 0.19, and only through --config-file from 0.20.
dlock() { # dir package version
  printf '{\n    "packages-dev": [\n        {\n            "name": "%s",\n            "version": "%s",\n            "require": {\n                "php": "^8.1"\n            }\n        }\n    ]\n}\n' "$2" "$3" > "$1/composer.lock"
}
dto="$tmp/deptrac-old"; mkdir -p "$dto"
echo '{"require-dev":{"qossmic/deptrac-shim":"^0.18"}}' > "$dto/composer.json"
printf 'paths: [src]\n' > "$dto/depfile.yaml"
dlock "$dto" qossmic/deptrac-shim 0.18.0
check "deptrac 0.18 from composer.lock gets its config as an argument" "$dto" 0 \
  "analyzer php deptrac depfile.yaml - 'vendor/bin/deptrac analyse depfile.yaml --no-progress --report-uncovered'"
refute "deptrac 0.18 never gets --config-file, an option it does not have" "$dto" "--config-file"
mv "$dto/depfile.yaml" "$dto/deptrac.yaml"
dlock "$dto" sensiolabs-de/deptrac-shim v0.10.2
check "a v-prefixed old version read from composer.lock gets the argument form, whatever the config's name" "$dto" 0 \
  "'vendor/bin/deptrac analyse deptrac.yaml --no-progress"
mv "$dto/deptrac.yaml" "$dto/depfile.yaml"
dlock "$dto" qossmic/deptrac-shim 0.19.3
check "deptrac 0.19 takes --config-file, even for a depfile.yaml" "$dto" 0 \
  "'vendor/bin/deptrac analyse --config-file=depfile.yaml --no-progress --report-uncovered'"
dlock "$dto" deptrac/deptrac 2.0.1
check "a current deptrac in composer.lock outranks the old file name" "$dto" 0 \
  "'vendor/bin/deptrac analyse --config-file=depfile.yaml"
rm -f "$dto/composer.lock"
check "no composer.lock and a depfile.yaml, the pre-0.19 default, gets the argument form" "$dto" 0 \
  "'vendor/bin/deptrac analyse depfile.yaml --no-progress --report-uncovered'"
# With no composer.lock (a library), vendor/composer/installed.json carries the version: its v2 {packages} and v1 list shapes.
mkdir -p "$dto/vendor/composer"
printf '{\n    "packages": [\n        {\n            "name": "qossmic/deptrac-shim",\n            "version": "0.18.0"\n        }\n    ]\n}\n' > "$dto/vendor/composer/installed.json"
mv "$dto/depfile.yaml" "$dto/deptrac.yaml"
check "deptrac 0.18 from installed.json (v2 shape) gets the argument form" "$dto" 0 "'vendor/bin/deptrac analyse deptrac.yaml --no-progress"
mv "$dto/deptrac.yaml" "$dto/depfile.yaml"
printf '[\n    {\n        "name": "qossmic/deptrac",\n        "version": "1.0.2"\n    }\n]\n' > "$dto/vendor/composer/installed.json"
check "deptrac 1.0 from installed.json (v1 shape) gets --config-file, even for a depfile.yaml" "$dto" 0 "'vendor/bin/deptrac analyse --config-file=depfile.yaml"
rm -rf "$dto/vendor"

dc="$tmp/depcruise"; mkdir -p "$dc/src" "$dc/.github/workflows"
cat > "$dc/package.json" <<'JSON'
{
  "devDependencies": {"dependency-cruiser": "^16"},
  "scripts": {"arch": "depcruise src --config .dependency-cruiser.cjs"}
}
JSON
cat > "$dc/.dependency-cruiser.cjs" <<'JS'
module.exports = {
  forbidden: [
    {
      name: 'no-circular',
      severity: 'warn',
      from: {},
      to: { circular: true }
    }
  ]
};
JS
echo '[]' > "$dc/.dependency-cruiser-known-violations.json"
echo 'jobs: { ci: { steps: [ { run: npm run arch } ] } }' > "$dc/.github/workflows/ci.yml"
check "dependency-cruiser config, known violations and invocation are reported" "$dc" 0 \
  "analyzer js dependency-cruiser .dependency-cruiser.cjs .dependency-cruiser-known-violations.json" \
  "'npx depcruise src --config .dependency-cruiser.cjs --output-type err --ignore-known'" \
  "ci .github/workflows/ci.yml dependency-cruiser via-script"
check "a cycle rule demoted to warn reports its real severity" "$dc" 0 \
  "strictness dependency-cruiser no-circular warn"
printf "module.exports = { forbidden: [ { name: 'no-circular', severity: 'error', from: {}, to: { circular: true } } ] };\n" > "$dc/.dependency-cruiser.cjs"
check "an enforced cycle rule reports error" "$dc" 0 "strictness dependency-cruiser no-circular error"
dcn="$tmp/depcruise-nocycle"; mkdir -p "$dcn"
echo '{"devDependencies":{"dependency-cruiser":"^16"}}' > "$dcn/package.json"
echo '{"forbidden":[]}' > "$dcn/.dependency-cruiser.json"
check "no cycle rule is reported absent, and no source dir leaves a placeholder" "$dcn" 0 \
  "strictness dependency-cruiser no-circular absent" \
  "'npx depcruise <source dirs> --config .dependency-cruiser.json --output-type err'"
refute "no known-violations file, no --ignore-known" "$dcn" "--ignore-known"

# The package installed with no rules file is not a configured checker: README's gate row for dependency-cruiser and import-linter.
dcno="$tmp/depcruise-norules"; mkdir -p "$dcno/node_modules/dependency-cruiser" "$dcno/src"
echo '{"devDependencies":{"dependency-cruiser":"^16"},"scripts":{"arch":"depcruise src"}}' > "$dcno/package.json"
echo '{"name":"dependency-cruiser","version":"16.4.0"}' > "$dcno/node_modules/dependency-cruiser/package.json"
check "dependency-cruiser in package.json and node_modules with no config is not a checker" "$dcno" 1 "none no analyzer config found"
refute "no dependency-cruiser record without its rules file" "$dcno" "dependency-cruiser"

# Review of #340: grep -A4 read the next rule's severity, and an extends preset read as absent.
dcs="$tmp/depcruise-scope"; mkdir -p "$dcs"
echo '{"devDependencies":{"dependency-cruiser":"^16"}}' > "$dcs/package.json"
cat > "$dcs/.dependency-cruiser.js" <<'JS'
module.exports = {
  forbidden: [
    { name: 'no-circular', from: {}, to: { circular: true } },
    { name: 'no-orphans', severity: 'error', from: { orphan: true }, to: {} }
  ]
};
JS
check "a cycle rule with no severity reads warn, not the next rule's error" "$dcs" 0 \
  "strictness dependency-cruiser no-circular warn"
# The rule's severity differs from both the default and the next rule's, so only a backward scan reads it.
cat > "$dcs/.dependency-cruiser.js" <<'JS'
module.exports = {
  forbidden: [
    { severity: 'error', name: 'no-circular', from: {}, to: { circular: true } },
    { severity: 'warn', name: 'not-to-test', from: {}, to: { path: '^test' } }
  ]
};
JS
check "a severity written before the name is still the rule's own" "$dcs" 0 \
  "strictness dependency-cruiser no-circular error"
# Independent review of #340: the cycle rule was found by the name no-circular only.
cat > "$dcs/.dependency-cruiser.js" <<'JS'
module.exports = {
  forbidden: [
    { name: 'no-circular-deps', severity: 'error', from: {}, to: { circular: true } }
  ]
};
JS
check "a cycle rule under another name is found by its circular target" "$dcs" 0 \
  "strictness dependency-cruiser no-circular error"
cat > "$dcs/.dependency-cruiser.js" <<'JS'
module.exports = {
  forbidden: [
    { name: 'no-circular', from: { path: 'src' }, to: { circular: true }, severity: 'error' }
  ]
};
JS
check "a severity after the nested from and to objects is read" "$dcs" 0 \
  "strictness dependency-cruiser no-circular error"
echo "module.exports = { extends: 'dependency-cruiser/configs/recommended-strict', forbidden: [] };" > "$dcs/.dependency-cruiser.js"
check "a preset the config extends is disclosed, and its cycle rule reads inherited" "$dcs" 0 \
  "strictness dependency-cruiser extends present" \
  "strictness dependency-cruiser no-circular inherited"
refute "an extended preset's cycle rule is never reported absent" "$dcs" "no-circular absent"

il="$tmp/importlinter"; mkdir -p "$il/.github/workflows"
cat > "$il/pyproject.toml" <<'TOML'
[project]
name = "shop"

[tool.importlinter]
root_package = "shop"

[[tool.importlinter.contracts]]
name = "Layers"
type = "layers"
layers = ["shop.api", "shop.domain"]
ignore_imports = ["shop.domain.legacy -> shop.api.views"]
TOML
echo 'run: uv run lint-imports' > "$il/.github/workflows/lint.yml"
check "import-linter in pyproject.toml is found on a Python-only repo" "$il" 0 \
  "analyzer python import-linter pyproject.toml - 'lint-imports'" \
  "strictness import-linter ignore_imports present" \
  "ci .github/workflows/lint.yml import-linter direct"
ili="$tmp/importlinter-ini"; mkdir -p "$ili"
printf '[importlinter]\nroot_package = shop\n\n[importlinter:contract:one]\nname = One\ntype = forbidden\n' > "$ili/.importlinter"
check "an .importlinter file is found" "$ili" 0 "analyzer python import-linter .importlinter - 'lint-imports'"
refute "no ignore_imports, no ignore_imports line" "$ili" "ignore_imports"
ilno="$tmp/importlinter-none"; mkdir -p "$ilno"
printf '[project]\nname = "shop"\n\n[tool.ruff]\nline-length = 100\n' > "$ilno/pyproject.toml"
check "a pyproject.toml with no importlinter table is not a checker" "$ilno" 1 "none"
ilpkg="$tmp/importlinter-norules"; mkdir -p "$ilpkg/.venv/lib/python3.12/site-packages/importlinter"
printf '[project]\nname = "shop"\n\n[project.optional-dependencies]\ndev = ["import-linter>=2"]\n' > "$ilpkg/pyproject.toml"
echo 'import-linter==2.1' > "$ilpkg/requirements-dev.txt"
: > "$ilpkg/.venv/lib/python3.12/site-packages/importlinter/__init__.py"
check "import-linter in pyproject.toml and site-packages with no contract is not a checker" "$ilpkg" 1 "none no analyzer config found"
refute "no import-linter record without a contract" "$ilpkg" "import-linter"

# A package name, a config file name in a paths filter or a step name never reads as a run.
dci="$tmp/depcheck-ci"; mkdir -p "$dci/src" "$dci/.github/workflows"
echo '{"require-dev":{"deptrac/deptrac":"^2"}}' > "$dci/composer.json"
printf 'deptrac:\n  paths: [src]\n' > "$dci/deptrac.yaml"
echo '{"devDependencies":{"dependency-cruiser":"^16"}}' > "$dci/package.json"
echo '{"forbidden":[]}' > "$dci/.dependency-cruiser.json"
printf '[importlinter]\nroot_package = shop\n' > "$dci/.importlinter"
cat > "$dci/.github/workflows/install.yml" <<'YML'
on:
  push:
    paths: ['.dependency-cruiser.json', 'deptrac.yaml', '.importlinter']
jobs:
  a:
    steps:
      - run: npm i -D dependency-cruiser
      - run: pip install import-linter
      - run: composer require --dev deptrac/deptrac
      - name: depcruise
        run: echo later
YML
for t in deptrac dependency-cruiser import-linter; do
  uncredited "installing $t, naming its config or a step after it is not a run" "$dci" install.yml "$t"
done
cat > "$dci/.github/workflows/checks.yml" <<'YML'
jobs:
  a:
    steps:
      - run: npm i -D dependency-cruiser && npx depcruise src --config .dependency-cruiser.json
      - run: pip install import-linter && lint-imports
      - run: php deptrac.phar analyse --config-file=deptrac.yaml
YML
check "a run after an install on the same line still counts" "$dci" 0 \
  "ci .github/workflows/checks.yml deptrac direct" \
  "ci .github/workflows/checks.yml dependency-cruiser direct" \
  "ci .github/workflows/checks.yml import-linter direct"
cat > "$dci/.github/workflows/pinned.yml" <<'YML'
jobs:
  a:
    steps:
      - run: npx dependency-cruiser@16 src --config .dependency-cruiser.json
      - run: pre-commit run import-linter --all-files
      - run: vendor/bin/deptrac;
YML
check "a version-pinned npx dependency-cruiser@16 run still counts" "$dci" 0 "ci .github/workflows/pinned.yml dependency-cruiser direct"
check "a wrapper naming import-linter (pre-commit run import-linter) still counts" "$dci" 0 "ci .github/workflows/pinned.yml import-linter direct"
check "a deptrac run ended by ; still counts" "$dci" 0 "ci .github/workflows/pinned.yml deptrac direct"
cat > "$dci/.github/workflows/keys.yml" <<'YML'
jobs:
  a:
    steps:
      - uses: shivammathur/setup-php@v2
        with:
          tools: deptrac
      - uses: actions/cache@v4
        with:
          path: var/cache/deptrac
      # - run: vendor/bin/deptrac analyse
      - run: |
          # npx depcruise src
          pipx install import-linter
        working-directory: tools/deptrac
YML
for t in deptrac dependency-cruiser import-linter; do
  refute "a key other than run:, a comment and a pipx install never credit $t" "$dci" "keys.yml $t"
done
cat > "$dci/composer.json" <<'JSON'
{"require":{"php":"^8.2","deptrac/deptrac":"^2"},"scripts":{"deptrac":"vendor/bin/deptrac analyse","arch":"vendor/bin/deptrac analyse"}}
JSON
cat > "$dci/.github/workflows/queue.yml" <<'YML'
jobs:
  a:
    steps:
      - name: composer deptrac (off for now)
        run: echo skipped
      - run: composer require --dev deptrac/deptrac
YML
refute "a step name or a composer require never queues a script that credits deptrac" "$dci" "queue.yml deptrac"
echo 'run: composer arch' > "$dci/.github/workflows/script.yml"
check "a composer script a run: value invokes still credits deptrac via-script" "$dci" 0 "ci .github/workflows/script.yml deptrac via-script"
cat > "$dci/.github/workflows/cmdpos.yml" <<'YML'
jobs:
  a:
    steps:
      - run: composer bin deptrac install
      - run: composer install --working-dir=tools/deptrac
      - run: docker pull qossmic/deptrac
      - run: chmod +x deptrac.phar
      - run: echo "deptrac skipped"
      - run: pipenv install import-linter
      - run: conda install -c conda-forge import-linter
      - run: pnpm --filter web add dependency-cruiser
YML
for t in deptrac dependency-cruiser import-linter; do
  refute "$t named as an argument (install, pull, chmod, echo) is not its run" "$dci" "cmdpos.yml $t"
done
cat > "$dci/.github/workflows/wrappers.yml" <<'YML'
jobs:
  a:
    steps:
      - run: pnpm exec depcruise src
      - run: poetry run lint-imports
      - run: env APP_ENV=ci vendor/bin/deptrac analyse
YML
check "a checker behind a wrapper (pnpm exec, poetry run, env) still counts" "$dci" 0 \
  "ci .github/workflows/wrappers.yml dependency-cruiser direct" \
  "ci .github/workflows/wrappers.yml import-linter direct" \
  "ci .github/workflows/wrappers.yml deptrac direct"
cat > "$dci/.github/workflows/defaults.yml" <<'YML'
defaults:
  run:
    shell: bash
    working-directory: tools/deptrac
jobs:
  a:
    steps:
      - run: echo hi
YML
refute "a defaults: run: mapping (shell:, working-directory:) is no command" "$dci" "defaults.yml deptrac"
cat > "$dci/.github/workflows/nextline.yml" <<'YML'
jobs:
  a:
    steps:
      - run:
          vendor/bin/deptrac analyse
YML
check "a run: value starting on the next line is still read" "$dci" 0 "ci .github/workflows/nextline.yml deptrac direct"

# A script named after a package manager's own command still runs when called through run: npm run validate is a script.
sr="$tmp/scriptrun"; mkdir -p "$sr/src" "$sr/.github/workflows"
cat > "$sr/package.json" <<'JSON'
{
  "devDependencies": {"eslint": "^9", "dependency-cruiser": "^16"},
  "scripts": {
    "validate": "eslint . && depcruise src",
    "audit": "depcruise src",
    "init": "depcruise src"
  }
}
JSON
cat > "$sr/composer.json" <<'JSON'
{
    "require-dev": {"deptrac/deptrac": "^2"},
    "scripts": {
        "check": "vendor/bin/deptrac analyse"
    }
}
JSON
echo 'export default [];' > "$sr/eslint.config.js"; echo '{"forbidden":[]}' > "$sr/.dependency-cruiser.json"; printf 'deptrac:\n  paths: [src]\n' > "$sr/deptrac.yaml"
echo 'run: npm run validate' > "$sr/.github/workflows/validate.yml"
echo 'run: pnpm run audit' > "$sr/.github/workflows/audit.yml"
echo 'run: yarn run init' > "$sr/.github/workflows/init.yml"
echo 'run: composer run-script check' > "$sr/.github/workflows/check.yml"
echo 'run: pnpm audit' > "$sr/.github/workflows/builtin.yml"
check "npm run validate credits the tools its script runs" "$sr" 0 \
  "ci .github/workflows/validate.yml eslint via-script" "ci .github/workflows/validate.yml dependency-cruiser via-script"
check "pnpm run audit and yarn run init follow scripts of those names" "$sr" 0 \
  "ci .github/workflows/audit.yml dependency-cruiser via-script" "ci .github/workflows/init.yml dependency-cruiser via-script"
check "composer run-script check follows the composer script" "$sr" 0 "ci .github/workflows/check.yml deptrac via-script"
refute "bare pnpm audit is pnpm's own command, no script" "$sr" "builtin.yml dependency-cruiser"

au="$tmp/archunit"; mkdir -p "$au/src/test/java/com/acme" "$au/src/test/resources" "$au/archunit_store" "$au/.github/workflows"
echo '<project><dependency><groupId>com.tngtech.archunit</groupId><artifactId>archunit-junit5</artifactId></dependency></project>' > "$au/pom.xml"
printf 'package com.acme;\nimport com.tngtech.archunit.junit.AnalyzeClasses;\n@AnalyzeClasses(packages = "com.acme")\npublic class LayerRulesTest {}\n' > "$au/src/test/java/com/acme/LayerRulesTest.java"
printf 'package com.acme;\nclass PlainTest {}\n' > "$au/src/test/java/com/acme/PlainTest.java"
printf 'freeze.refreeze=true\narchRule.failOnEmptyShould=false\n' > "$au/src/test/resources/archunit.properties"
echo 'run: mvn -B verify' > "$au/.github/workflows/build.yml"
echo 'run: mvn -B -DskipTests package' > "$au/.github/workflows/release.yml"
check "ArchUnit tests, their properties, the freeze store and a Maven invocation are reported" "$au" 0 \
  "analyzer jvm archunit src/test/resources/archunit.properties archunit_store" \
  "'mvn test -Dtest=LayerRulesTest -Dsurefire.failIfNoSpecifiedTests=false -Darchunit.freeze.refreeze=false -Darchunit.freeze.store.default.allowStoreUpdate=false'" \
  "strictness archunit freeze.refreeze true" \
  "strictness archunit archRule.failOnEmptyShould false"
refute "a test that does not import ArchUnit is not run" "$au" "PlainTest"
check "a build step that runs the tests runs the ArchUnit rules" "$au" 0 \
  "ci .github/workflows/build.yml archunit via-tests"
refute "a build step that skips the tests is not credited" "$au" "release.yml archunit"

aug="$tmp/archunit-gradle"; mkdir -p "$aug/app/src/test/kotlin" "$aug/lib/core/src/test/java"
echo 'include("app", "lib:core")' > "$aug/settings.gradle.kts"
: > "$aug/gradlew"
printf 'import com.tngtech.archunit.core.importer.ClassFileImporter\nclass AppArchTest {\n  @Test fun layers() {}\n}\n' > "$aug/app/src/test/kotlin/AppArchTest.kt"
printf 'import com.tngtech.archunit.lang.ArchRule;\n@AnalyzeClasses(packages = "core")\nclass CoreArchTest {}\n' > "$aug/lib/core/src/test/java/CoreArchTest.java"
JTO='JAVA_TOOL_OPTIONS="${JAVA_TOOL_OPTIONS:-} -Darchunit.freeze.refreeze=false -Darchunit.freeze.store.default.allowStoreUpdate=false"'
check "each Gradle subproject's ArchUnit class goes to that project's test task, the overrides riding JAVA_TOOL_OPTIONS" "$aug" 0 \
  "analyzer jvm archunit - - '$JTO ./gradlew :app:test --tests AppArchTest :lib:core:test --tests CoreArchTest'"
# Review of #340: a root ending in / left `${f#"$root"/}` unstripped, so the task read :.:app:test.
check "a root given with a trailing slash still yields project task paths" "$aug/" 0 \
  " ./gradlew :app:test --tests AppArchTest :lib:core:test --tests CoreArchTest'"

# Review of #340: the filter took the file name, and Kotlin need not match it to the class.
printf 'import com.tngtech.archunit.junit.AnalyzeClasses\n@AnalyzeClasses(packages = ["app"])\nclass LayeredArchitectureTest\n' > "$aug/app/src/test/kotlin/ArchitectureRules.kt"
printf 'import com.tngtech.archunit.junit.ArchTest\nobject SharedRules {\n  @ArchTest val noCycles = 1\n}\n' > "$aug/app/src/test/kotlin/SharedRules.kt"
check "a Kotlin test class is named from its declaration, not its file" "$aug" 0 \
  "--tests LayeredArchitectureTest"
refute "the file name of a renamed class is never a filter" "$aug" "--tests ArchitectureRules"
refute "a rule holder with no test of its own is never a filter" "$aug" "--tests SharedRules"
mkdir -p "$aug/.github/workflows"; echo 'run: ./gradlew build' > "$aug/.github/workflows/build.yml"
check "a Gradle build step runs the ArchUnit rules" "$aug" 0 "ci .github/workflows/build.yml archunit via-tests"

# Independent review of #340: only the first module's properties were read, and the store path was printed root-relative.
aum="$tmp/archunit-modules"; mkdir -p "$aum/core/src/test/java" "$aum/core/src/test/resources" "$aum/web/src/test/java" "$aum/web/src/test/resources"
echo 'include("core", "web")' > "$aum/settings.gradle.kts"
for m in core web; do
  printf 'import com.tngtech.archunit.junit.AnalyzeClasses;\n@AnalyzeClasses(packages = "%s")\nclass %sArchTest {}\n' "$m" "$m" > "$aum/$m/src/test/java/${m}ArchTest.java"
done
echo 'freeze.store.default.path=frozen' > "$aum/core/src/test/resources/archunit.properties"
echo 'freeze.refreeze=true' > "$aum/web/src/test/resources/archunit.properties"
check "every module's properties count, and a store path is module-relative" "$aum" 0 \
  "analyzer jvm archunit core/src/test/resources/archunit.properties,web/src/test/resources/archunit.properties core/frozen" \
  "strictness archunit freeze.refreeze true"

# A Groovy settings.gradle with several includes, run where the shell already sets JAVA_TOOL_OPTIONS: the record keeps the variable literal.
agm="$tmp/archunit-gradle-multi"; mkdir -p "$agm/api/src/test/java" "$agm/core/src/test/java" "$agm/web/src/test/kotlin" "$agm/docs"
printf "rootProject.name = 'shop'\ninclude 'api', 'core'\ninclude 'web'\ninclude 'docs'\n" > "$agm/settings.gradle"
: > "$agm/gradlew"
for m in api core; do
  printf 'import com.tngtech.archunit.junit.AnalyzeClasses;\n@AnalyzeClasses(packages = "%s")\nclass %sRulesTest {}\n' "$m" "$m" > "$agm/$m/src/test/java/${m}RulesTest.java"
done
printf 'import com.tngtech.archunit.junit.AnalyzeClasses\n@AnalyzeClasses(packages = ["web"])\nclass WebArchitecture\n' > "$agm/web/src/test/kotlin/WebArchitecture.kt"
jto_set=${JAVA_TOOL_OPTIONS+set}; jto_old=${JAVA_TOOL_OPTIONS-}
export JAVA_TOOL_OPTIONS='-Dfile.encoding=UTF-8'
check "a multi-module Gradle build gets one task per module and the overrides once" "$agm" 0 \
  "analyzer jvm archunit - - '$JTO ./gradlew :api:test --tests apiRulesTest :core:test --tests coreRulesTest :web:test --tests WebArchitecture'"
refute "the shell's own JAVA_TOOL_OPTIONS is never expanded into the record" "$agm" "file.encoding"
if [ "$jto_set" = set ]; then JAVA_TOOL_OPTIONS=$jto_old; else unset JAVA_TOOL_OPTIONS; fi
refute "Gradle finds test classes by scanning, so no surefire-includes line" "$agm" "outside-surefire-includes"

# Surefire's default includes are Test*, *Test, *Tests and *TestCase: `mvn verify` never runs a rule class named otherwise.
aus="$tmp/archunit-surefire"; mkdir -p "$aus/src/test/java/com/acme"
echo '<project><artifactId>archunit-junit5</artifactId></project>' > "$aus/pom.xml"
printf 'package com.acme;\nimport com.tngtech.archunit.junit.AnalyzeClasses;\n@AnalyzeClasses(packages = "com.acme")\npublic class ArchitectureRules {}\n' > "$aus/src/test/java/com/acme/ArchitectureRules.java"
check "a Maven rule class outside surefire's default includes is flagged" "$aus" 0 \
  "strictness archunit outside-surefire-includes ArchitectureRules"
refute "a rule class named *Test is inside the default includes" "$au" "outside-surefire-includes"
echo '<project><build><plugins><plugin><artifactId>maven-surefire-plugin</artifactId><configuration><includes><include>**/*Rules.java</include></includes></configuration></plugin></plugins></build></project>' > "$aus/pom.xml"
refute "a pom naming its own includes is left to the reader" "$aus" "outside-surefire-includes"
echo '<project><artifactId>archunit-junit5</artifactId></project>' > "$aus/pom.xml"
mkdir -p "$aus/.github/workflows"; echo 'run: mvn -B verify' > "$aus/.github/workflows/build.yml"
refute "a Maven repo whose every rule class is outside the includes gets no via-tests credit" "$aus" "build.yml archunit"
rm -f "$aus/src/test/java/com/acme/ArchitectureRules.java"
printf 'package com.acme;\nimport com.tngtech.archunit.junit.AnalyzeClasses;\n@AnalyzeClasses(packages = "com.acme")\npublic class ArchitectureIT {}\n' > "$aus/src/test/java/com/acme/ArchitectureIT.java"
check "without failsafe, an *IT rule class is outside the includes" "$aus" 0 "strictness archunit outside-surefire-includes ArchitectureIT"
echo '<project><build><plugins><plugin><artifactId>maven-failsafe-plugin</artifactId></plugin></plugins></build></project>' > "$aus/pom.xml"
refute "a pom naming maven-failsafe-plugin runs *IT classes under verify" "$aus" "outside-surefire-includes"
check "and its via-tests credit stands" "$aus" 0 "ci .github/workflows/build.yml archunit via-tests"
echo 'run: mvn -B package' > "$aus/.github/workflows/pkg.yml"
echo 'run: mvn -B verify -DskipITs' > "$aus/.github/workflows/skipits.yml"
refute "rules only failsafe runs are not run by mvn package" "$aus" "pkg.yml archunit"
refute "-DskipITs skips the failsafe-run rules" "$aus" "skipits.yml archunit"
cat > "$aus/pom.xml" <<'XML'
<project>
  <build>
    <pluginManagement>
      <plugins>
        <plugin><artifactId>maven-failsafe-plugin</artifactId></plugin>
      </plugins>
    </pluginManagement>
  </build>
</project>
XML
check "a failsafe only under pluginManagement runs nothing: the *IT class is outside" "$aus" 0 "strictness archunit outside-surefire-includes ArchitectureIT"
refute "and no step earns via-tests" "$aus" "build.yml archunit"
auk="$tmp/archunit-kotlin-maven"; mkdir -p "$auk/src/test/kotlin"
echo '<project><artifactId>archunit-junit5</artifactId></project>' > "$auk/pom.xml"
printf 'import com.tngtech.archunit.junit.AnalyzeClasses\n@AnalyzeClasses(packages = ["app"])\nclass ArchitectureTest\nobject Layers\n' > "$auk/src/test/kotlin/ArchitectureTest.kt"
refute "a helper object beside a test class in its file is never flagged" "$auk" "outside-surefire-includes"
printf 'import com.tngtech.archunit.junit.AnalyzeClasses\nprivate object Layers\n@AnalyzeClasses(packages = ["app"])\nclass ArchitectureRules\n' > "$auk/src/test/kotlin/ArchitectureTest.kt"
check "the outside line names the class carrying @AnalyzeClasses, not a helper above it" "$auk" 0 "strictness archunit outside-surefire-includes ArchitectureRules"
refute "never the helper object" "$auk" "outside-surefire-includes Layers"

# Independent review of #340: a case pattern inside $(…) ended the substitution under bash 3.2 (macOS /bin/bash).
# Runs only where a bash:3.2 image is already present; it never pulls one.
if command -v docker >/dev/null 2>&1 && docker image inspect bash:3.2 >/dev/null 2>&1; then
  if out=$(docker run --rm -i bash:3.2 bash -n < "$DET" 2>&1); then
    pass=$((pass+1))
  else
    echo "FAIL the detector parses under bash 3.2"; echo "$out" | sed 's/^/    /'; fail=$((fail+1))
  fi
else
  echo "skip: no bash:3.2 image, so the bash 3.2 parse check did not run"
fi

# Review of #340: any substring after mvn or gradle read as a goal, so lint and action steps counted.
cat > "$au/.github/workflows/lint.yml" <<'YML'
jobs:
  lint:
    steps:
      - run: mvn -B spotless:check
      - run: mvn -B test-compile
      - uses: gradle/gradle-build-action@v2
      - run: ./gradlew build -x test
YML
refute "a step running no test phase or task does not credit ArchUnit" "$au" "lint.yml archunit"

# A skip on another line of the step withholds the credit, and a step's name is never its command.
cat > "$au/.github/workflows/named.yml" <<'YML'
jobs:
  b:
    steps:
      - name: mvn package
        run: mvn -B -DskipTests package
YML
cat > "$au/.github/workflows/folded.yml" <<'YML'
jobs:
  b:
    steps:
      - run: >
          mvn -B package
          -DskipTests
YML
cat > "$au/.github/workflows/literal.yml" <<'YML'
jobs:
  b:
    steps:
      - run: |
          mvn -B verify \
            -DskipTests
YML
cat > "$au/.github/workflows/plain.yml" <<'YML'
jobs:
  b:
    steps:
      - name: Package
        run: mvn -B package
          -Dmaven.test.skip=true
YML
cat > "$au/.github/workflows/multi.yml" <<'YML'
jobs:
  b:
    steps:
      - name: Test
        run: |
          echo building
          mvn -B verify
        working-directory: app
YML
for w in named folded literal plain; do
  refute "a skip on another line of the step ($w.yml) is not credited" "$au" "$w.yml archunit"
done
check "a literal run block's own test command still credits ArchUnit" "$au" 0 "ci .github/workflows/multi.yml archunit via-tests"

aun="$tmp/archunit-notests"; mkdir -p "$aun/src/test/java"
echo '<project><artifactId>archunit-junit5</artifactId></project>' > "$aun/pom.xml"
printf 'class PlainTest {}\n' > "$aun/src/test/java/PlainTest.java"
check "ArchUnit on the classpath with no rule class is not a checker" "$aun" 1 "none"

# --- CI credit for every analyzer: run: values, the scripts they reach and mapped uses: actions --------
cic="$tmp/ci-credit"; mkdir -p "$cic/.github/workflows"
cat > "$cic/composer.json" <<'JSON'
{
    "require-dev": {"phpstan/phpstan": "^2", "vimeo/psalm": "^6", "squizlabs/php_codesniffer": "^3", "laravel/pint": "^1"},
    "scripts": {
        "analyse": "@php vendor/bin/phpstan analyse --memory-limit=1G",
        "cs": [
            "@php vendor/bin/phpcs"
        ]
    }
}
JSON
cat > "$cic/package.json" <<'JSON'
{
  "devDependencies": {"typescript": "^5", "eslint": "^9", "@biomejs/biome": "^2", "stylelint": "^16", "pa11y-ci": "^3", "@lhci/cli": "^0.14"},
  "scripts": {"typecheck": "cross-env NODE_OPTIONS=--max-old-space-size=4096 tsc --noEmit", "lint": "eslint ."}
}
JSON
printf 'parameters:\n    level: 8\n' > "$cic/phpstan.neon"
echo '<?xml version="1.0"?><psalm errorLevel="3"></psalm>' > "$cic/psalm.xml"
echo '<ruleset/>' > "$cic/phpcs.xml"; echo '{}' > "$cic/pint.json"
echo '{"compilerOptions":{"strict":true}}' > "$cic/tsconfig.json"; echo 'export default [];' > "$cic/eslint.config.js"
echo '{}' > "$cic/biome.json"; echo '{}' > "$cic/.stylelintrc.json"; echo '{}' > "$cic/.pa11yci"; echo '{}' > "$cic/lighthouserc.json"
cat > "$cic/.github/workflows/noise.yml" <<'YML'
on:
  push:
    paths: ['phpstan.neon', 'psalm.xml', 'eslint.config.js', 'tsconfig.json']
  pull_request:
    paths-ignore:
      - 'phpcs.xml'
      - '.stylelintrc.json'
jobs:
  a:
    steps:
      - name: Run phpstan, psalm, tsc and eslint
        run: echo "phpstan psalm tsc stylelint are off for now"
      - uses: shivammathur/setup-php@v2
        with:
          tools: phpstan, psalm, phpcs
      - uses: biomejs/setup-biome@v2
      - uses: actions/cache@v4
        with:
          path: var/cache/phpstan
          key: tsc-${{ hashFiles('tsconfig.json') }}
      # - uses: php-actions/phpcs@v3
      # - run: vendor/bin/pint --test
      - run: composer require --dev phpstan/phpstan vimeo/psalm laravel/pint
      - run: npm i -D eslint stylelint typescript pa11y-ci @lhci/cli
YML
for t in phpstan psalm phpcs pint tsc eslint biome stylelint pa11y lighthouse-ci; do
  uncredited "a paths filter, a step name, an echo, an install, a cache key, a setup action or a comment never credits $t" "$cic" noise.yml "$t"
done
cat > "$cic/.github/workflows/lookup.yml" <<'YML'
jobs:
  a:
    steps:
      - run: command -v vendor/bin/phpstan || composer install
      - run: curl -LO https://github.com/phpstan/phpstan/releases/latest/download/phpstan.phar && chmod +x phpstan.phar
      - run: which psalm
YML
for t in phpstan psalm; do
  uncredited "looking $t up, downloading it or making it executable is not its run" "$cic" lookup.yml "$t"
done
cat > "$cic/.github/workflows/matrix.yml" <<'YML'
jobs:
  a:
    strategy:
      matrix:
        cmd: ['vendor/bin/phpstan analyse', 'vendor/bin/psalm', 'npx eslint .']
    steps:
      - run: ${{ matrix.cmd }}
YML
for t in phpstan psalm eslint; do
  uncredited "a matrix value behind run: \${{ matrix.cmd }} is not read, so it never credits $t" "$cic" matrix.yml "$t"
done
cat > "$cic/.github/workflows/block.yml" <<'YML'
jobs:
  a:
    steps:
      - name: Static analysis
        run: |
          set -e
          if [ -f phpstan.neon ]; then
            vendor/bin/phpstan analyse --no-progress
          fi
      - run: >
          php -d memory_limit=-1
          vendor/bin/psalm --no-progress
YML
check "a literal run: | block and a folded run: > block credit the tool they run" "$cic" 0 \
  "ci .github/workflows/block.yml phpstan direct" "ci .github/workflows/block.yml psalm direct"
printf 'jobs:\n  a:\n    steps:\n      - uses: php-actions/phpstan@v3\n' > "$cic/.github/workflows/action-bare.yml"
cat > "$cic/.github/workflows/action-with.yml" <<'YML'
jobs:
  a:
    steps:
      - uses: actions/checkout@v4
      - name: PHPStan
        uses: php-actions/phpstan@v3
        with:
          level: 5
          configuration: phpstan.neon
YML
check "uses: php-actions/phpstan@v3, with and without with: inputs, credits phpstan via-action" "$cic" 0 \
  "ci .github/workflows/action-bare.yml phpstan via-action" "ci .github/workflows/action-with.yml phpstan via-action"
cat > "$cic/.github/workflows/actions.yml" <<'YML'
jobs:
  a:
    steps:
      - uses: "docker://ghcr.io/psalm/psalm-github-actions:6.20.6"
      - { uses: aglipanci/laravel-pint-action@2.4, with: { testMode: true } }
      - uses: EPMatt/reviewdog-action-tsc@v1 # pinned
      - uses: reviewdog/action-eslint@v1
        with:
          fail_level: error
      - uses: mongolyy/reviewdog-action-biome@v2
      - uses: reviewdog/action-stylelint@v1
      - uses: treosh/lighthouse-ci-action@v12
YML
check "a docker:// image, a flow mapping, a mixed-case name and a pinned action credit their tool via-action" "$cic" 0 \
  "ci .github/workflows/actions.yml psalm via-action" "ci .github/workflows/actions.yml pint via-action" \
  "ci .github/workflows/actions.yml tsc via-action" "ci .github/workflows/actions.yml eslint via-action" \
  "ci .github/workflows/actions.yml biome via-action" "ci .github/workflows/actions.yml stylelint via-action" \
  "ci .github/workflows/actions.yml lighthouse-ci via-action"
printf 'jobs:\r\n  a:\r\n    steps:\r\n      - uses: docker://oskarstark/phpstan-ga\r\n' > "$cic/.github/workflows/crlf.yml"
check "a CRLF workflow's uses: still credits its tool" "$cic" 0 "ci .github/workflows/crlf.yml phpstan via-action"
cat > "$cic/.github/workflows/unmapped.yml" <<'YML'
jobs:
  a:
    uses: ./.github/workflows/phpstan.yml
  b:
    steps:
      - uses: wearerequired/lint-action@v2
        with:
          eslint: true
          stylelint: true
YML
for t in phpstan eslint stylelint; do
  refute "a reusable workflow or an action outside the map never credits $t" "$cic" "unmapped.yml $t"
done
printf 'jobs:\n  a:\n    steps:\n      - uses: biomejs/setup-biome@v2\n      - run: biome ci .\n' > "$cic/.github/workflows/biome.yml"
check "setup-biome followed by a biome run credits biome from the run" "$cic" 0 "ci .github/workflows/biome.yml biome direct"
echo 'run: npx @biomejs/biome format --write .' > "$cic/.github/workflows/biomefmt.yml"
refute "biome format runs no lint rule, so it never credits biome" "$cic" "biomefmt.yml biome"
cat > "$cic/.github/workflows/both.yml" <<'YML'
jobs:
  a:
    steps:
      - run: vendor/bin/phpstan analyse
      - uses: php-actions/phpstan@v3
YML
check "a run: beside a mapped action reads direct" "$cic" 0 "ci .github/workflows/both.yml phpstan direct"
refute "and is not reported twice" "$cic" "both.yml phpstan via-action"
cat > "$cic/.github/workflows/scripts.yml" <<'YML'
jobs:
  a:
    steps:
      - run: |
          composer analyse
          npm run typecheck
          composer cs
YML
check "a script a run: block invokes keeps via-script: @php, cross-env and a composer array" "$cic" 0 \
  "ci .github/workflows/scripts.yml phpstan via-script" "ci .github/workflows/scripts.yml tsc via-script" \
  "ci .github/workflows/scripts.yml phpcs via-script"
echo 'run: npx pa11y-ci' > "$cic/.github/workflows/pa11y.yml"
check "pa11y-ci, the binary the detector prints, credits pa11y" "$cic" 0 "ci .github/workflows/pa11y.yml pa11y direct"
echo 'run: npx @lhci/cli@0.14 autorun' > "$cic/.github/workflows/lhci.yml"
check "a lighthouse-ci run reads lighthouse-ci, the analyzer record's name" "$cic" 0 "ci .github/workflows/lhci.yml lighthouse-ci direct"
refute "never lhci" "$cic" "lhci.yml lhci"
echo 'run: npx vue-tsc --noEmit && npx astro build' > "$cic/.github/workflows/near.yml"
refute "vue-tsc never credits tsc" "$cic" "near.yml tsc"
refute "astro build never credits astro-check" "$cic" "near.yml astro-check"
wcase() { printf 'jobs:\n  a:\n    steps:\n      - run: %s\n' "$2" > "$cic/.github/workflows/$1.yml"; }
wcase w-filter 'pnpm --filter web exec eslint .'
wcase w-node 'node --max-old-space-size=4096 node_modules/typescript/bin/tsc --noEmit'
wcase w-timeout 'timeout 10m vendor/bin/pint --test'
wcase w-npxp 'npx -p typescript tsc --noEmit'
wcase w-cexec 'composer exec phpstan -- analyse'
wcase w-phpd 'php -d xdebug.mode=off vendor/bin/psalm'
wcase w-xargs 'git diff --name-only | xargs -n 50 vendor/bin/phpcs'
wcase w-yarnws 'yarn workspace web stylelint "**/*.css"'
wcase w-if 'if [ -f phpstan.neon ]; then vendor/bin/phpstan analyse; fi'
wcase w-nodeopts '|
          NODE_OPTIONS="--max-old-space-size=8192 --trace-warnings" npx tsc --noEmit'
wcase w-subst '|
          out="$(vendor/bin/phpstan analyse | tail -n 1)"'
wcase w-php83 'php8.3 vendor/bin/pint --test'
wcase w-bun 'bun eslint .'
wcase w-npmw 'npm exec -w web eslint .'
wcase w-xvfb 'xvfb-run -a -n 99 npx pa11y-ci'
wcase w-corepack 'corepack pnpm stylelint "**/*.css"'
wcase w-dcexec 'docker compose exec -T app vendor/bin/phpstan analyse'
wcase w-dcrun 'docker-compose run --rm -e CI=1 app php vendor/bin/psalm'
wcase w-dexec 'docker exec -t app vendor/bin/phpcs'
wcase w-shc 'bash -c "cd api && vendor/bin/phpstan analyse"'
wcase w-ghexpr '${{ github.workspace }}/vendor/bin/phpstan analyse'
wcase w-ghenv 'GITHUB_TOKEN=${{ secrets.T }} npx eslint .'
wcase w-ghflag 'pnpm --filter ${{ matrix.package }} exec tsc'
wcase w-phpq 'php -d memory_limit="1G" vendor/bin/phpstan analyse'
wcase w-dcenv 'docker compose exec -e XDEBUG_MODE="off" app vendor/bin/psalm'
wcase w-dsub 'docker exec $(docker compose ps -q app) vendor/bin/phpcs'
wcase w-npmbin '$(npm bin)/eslint .'
wcase w-which '$(which php) vendor/bin/phpstan analyse'
wcase w-service 'docker compose run --rm phpstan analyse'
wcase w-yarnrun 'yarn workspace web run tsc --noEmit'
wcase w-npxw 'npx -w web eslint .'
printf 'jobs:\n  a:\n    steps:\n      - { name: x, run: "composer install && vendor/bin/psalm" }\n' > "$cic/.github/workflows/w-flow.yml"
for c in w-ghexpr:phpstan w-ghenv:eslint w-ghflag:tsc w-phpq:phpstan w-dcenv:psalm w-dsub:phpcs w-npmbin:eslint w-which:phpstan w-service:phpstan w-yarnrun:tsc \
         w-npxw:eslint w-flow:psalm w-nodeopts:tsc w-subst:phpstan w-php83:pint w-bun:eslint w-npmw:eslint w-xvfb:pa11y w-corepack:stylelint w-dcexec:phpstan w-dcrun:psalm w-dexec:phpcs w-shc:phpstan \
         w-filter:eslint w-node:tsc w-timeout:pint w-npxp:tsc w-cexec:phpstan w-phpd:psalm w-xargs:phpcs w-yarnws:stylelint w-if:phpstan; do
  check "a tool behind a wrapper still counts (${c%%:*}.yml)" "$cic" 0 "ci .github/workflows/${c%%:*}.yml ${c#*:} direct"
done

wcase q-grep "grep -qE 'phpstan|psalm' composer.json"
wcase q-echo '|
          echo "skipping phpstan; psalm runs nightly"'
wcase q-tools 'composer bin install --tools=phpstan,psalm'
wcase q-glob 'npx prettier --check "{src,eslint}/**"'
wcase q-bunadd 'bun add -d eslint'
wcase q-dcup 'docker compose up -d phpstan'
wcase q-dcexec 'docker compose exec phpstan sh'
wcase q-script '|
          echo "Run npm run lint before tagging"'
wcase q-test '[ -x vendor/bin/phpstan ] || composer install'
for c in q-grep:psalm q-echo:psalm q-tools:psalm q-glob:eslint q-bunadd:eslint q-dcup:phpstan q-dcexec:phpstan q-script:eslint q-test:phpstan; do
  refute "an argument that looks like a command never credits its tool (${c%%:*}.yml)" "$cic" "${c%%:*}.yml ${c#*:}"
done
# A script body's own quotes: an escaped NODE_OPTIONS value before the tool, two commands in one array.
cat > "$cic/package.json" <<'JSON'
{"scripts": {
  "types": "NODE_OPTIONS=\"--max-old-space-size=4096\" tsc --noEmit",
  "lint": "eslint ."
}}
JSON
wcase s-nodeopts 'npm run types'
check "an escaped quoted assignment in an npm script still reaches its tool" "$cic" 0 "ci .github/workflows/s-nodeopts.yml tsc via-script"
cat > "$cic/composer.json" <<'JSON'
{"scripts": {
    "ci": ["@php vendor/bin/pint --test","vendor/bin/psalm"],
    "all": ["@cs"],
    "style": ["@cs --report=full", "@stan --no-progress"],
    "cs": "phpcs",
    "stan": "phpstan analyse"
}}
JSON
wcase s-array 'composer ci'
check "a compact composer script array credits every command in it" "$cic" 0 "ci .github/workflows/s-array.yml pint via-script" "ci .github/workflows/s-array.yml psalm via-script"

wcase s-ref 'composer all'
check "a composer @script reference is followed" "$cic" 0 "ci .github/workflows/s-ref.yml phpcs via-script"
wcase s-args 'composer style'
check "a composer @script reference with arguments is followed" "$cic" 0 "ci .github/workflows/s-args.yml phpcs via-script" "ci .github/workflows/s-args.yml phpstan via-script"
cat > "$cic/.github/workflows/s-both.yml" <<'YML'
jobs:
  a:
    steps:
      - uses: reviewdog/action-eslint@v1
      - run: npm run lint
YML
check "a script run beside an action that may not fail the step reads via-script" "$cic" 0 "ci .github/workflows/s-both.yml eslint via-script"

# --- the mentioned record: a run the script cannot read is named, never dropped ---
net="$tmp/net"; mkdir -p "$net/.github/workflows" "$net/api"
printf 'parameters:\n    level: 8\n' > "$net/phpstan.neon"; echo '<psalm errorLevel="3"/>' > "$net/psalm.xml"
echo '{"compilerOptions":{"strict":true}}' > "$net/tsconfig.json"; echo 'export default [];' > "$net/eslint.config.js"; echo '{}' > "$net/biome.json"
cat > "$net/composer.json" <<'JSON'
{"scripts": {
    "ci": ["@composer phpstan"],
    "phpstan": "vendor/bin/phpstan analyse"
}}
JSON
cat > "$net/api/composer.json" <<'JSON'
{"scripts": {
    "static": ["@stan"],
    "stan": "vendor/bin/phpstan analyse"
}}
JSON
cat > "$net/package.json" <<'JSON'
{"devDependencies": {"typescript": "^5", "@axe-core/cli": "^4"},
 "scripts": {
  "eslint": "eslint .",
  "lint": "dotenv -e .env -- eslint .",
  "both": "concurrently \"eslint .\" \"tsc --noEmit\"",
  "e2e": "start-server-and-test start 3000 \"axe http://localhost:3000\""
}}
JSON
# shape <what> <tool> <record|nothing> <workflow> — the workflow alone in the project yields that record for the tool.
shape() {
  printf '%s\n' "$4" > "$net/.github/workflows/w.yml"
  if [ "$3" = nothing ]; then refute "$1 earns $2 nothing" "$net" "w.yml $2"
  else check "$1 reads $2 $3" "$net" 0 "ci .github/workflows/w.yml $2 $3"; fi
}
step() { shape "$1" "$2" "$3" "$(printf 'jobs:\n  a:\n    steps:\n      - %s' "$4")"; }
step "a composer script's @composer reference" phpstan via-script 'run: composer ci'
shape "a job whose id is run" phpstan direct 'jobs:
  run:
    runs-on: ubuntu-latest
    steps:
      - run: vendor/bin/phpstan analyse'
step "a lone command in a sh -c string" phpstan direct 'run: docker compose exec -T app sh -c "vendor/bin/phpstan analyse"'
step "a bash -c string behind flags" psalm direct "run: bash -e -o pipefail -c 'vendor/bin/psalm'"
step "composer run with a flag" phpstan via-script 'run: composer run --timeout=0 phpstan'
step "composer run-script with a flag" phpstan via-script 'run: composer run-script --no-interaction phpstan'
step "composer -d, read from that directory's manifest" phpstan via-script 'run: composer -d api static'
step "composer -d naming a script its manifest lacks" phpstan mentioned 'run: composer -d app phpstan'
step "npm run-script" eslint direct 'run: npm run-script eslint'
step "an unknown wrapper's -- in a script" eslint via-script 'run: npm run lint'
step "lerna exec --" eslint direct 'run: lerna exec -- eslint .'
step "mise exec -- npx" eslint direct 'run: mise exec -- npx eslint .'
step "a docker:// image named for the tool" phpstan via-action 'uses: docker://phpstan/phpstan:latest'
shape "another repository's reusable workflow named for the tool" phpstan via-action 'jobs:
  a:
    uses: doctrine/.github/.github/workflows/phpstan.yml@12'
step "a quoted string before a colon pair in shell text" phpstan direct '{ run: x }
      - run: |
          cd "$DIR" && vendor/bin/phpstan || { echo "::error::failed"; }'
step "make phpstan" phpstan mentioned 'run: make phpstan'
step "make run-phpstan" phpstan mentioned 'run: make run-phpstan'
step "just phpstan" phpstan mentioned 'run: just phpstan'
step "turbo run" tsc mentioned 'run: npx turbo run eslint tsc'
step "nx run-many" eslint mentioned 'run: npx nx run-many -t eslint'
step "yarn workspaces foreach" tsc mentioned 'run: yarn workspaces foreach -A run tsc'
step "ddev exec" phpstan mentioned 'run: ddev exec vendor/bin/phpstan'
step "symfony php" phpstan mentioned 'run: symfony php vendor/bin/phpstan'
step "start-server-and-test in a script" axe mentioned 'run: npm run e2e'
step "concurrently in a script" tsc mentioned 'run: npm run both'
step "a local action" phpstan mentioned 'uses: ./.github/actions/phpstan'
shape "a matrix tool" psalm mentioned 'jobs:
  a:
    strategy:
      matrix:
        tool: [phpstan, psalm]
    steps:
      - run: vendor/bin/${{ matrix.tool }}'
shape "a matrix entry's name: run as the tool" phpstan mentioned 'jobs:
  a:
    strategy:
      matrix:
        include:
          - name: phpstan
    steps:
      - run: vendor/bin/${{ matrix.name }}'
step "docker run of an image" phpstan mentioned 'run: docker run --rm -v "$PWD:/app" ghcr.io/phpstan/phpstan analyse'
step "a retry action running a script" eslint mentioned 'uses: nick-fields/retry@v3
        with:
          command: npm run lint'
step "a variable holding the wrapper" phpstan mentioned 'run: ${{ env.PHP }} vendor/bin/phpstan analyse'
step "a flag before the subcommand" biome mentioned 'run: npx @biomejs/biome --error-on-warnings ci'
step "yarn dlx -p" tsc mentioned 'run: yarn dlx -p typescript tsc'
step "bun run --filter" tsc mentioned 'run: bun run --filter web tsc'
step "a Windows path" phpstan mentioned 'run: vendor\bin\phpstan'
step "a backtick substitution" phpstan mentioned 'run: out=`vendor/bin/phpstan analyse`'
step "a YAML anchor on the block" phpstan direct 'run: &stan |
          vendor/bin/phpstan analyse'
step "a case arm" phpstan mentioned 'run: |
          case "$T" in
            stan) vendor/bin/phpstan ;;
          esac'
step "an argument of a script, after --" tsc mentioned 'run: npm run eslint -- tsc'
step "a pathspec after git --" phpstan mentioned 'run: git checkout main -- phpstan'
step "setup-php's tools:" phpstan mentioned 'uses: shivammathur/setup-php@v2
        with:
          tools: phpstan'
step "a command in a trailing comment" eslint nothing 'run: npm test # && npx eslint .'
shape "paths: and paths-ignore: alone" phpstan nothing "on:
  push:
    paths: ['phpstan.neon', 'src/**']
  pull_request:
    paths-ignore:
    - phpstan.neon
  merge_group: { paths: ['phpstan.neon'] }
  workflow_call:
    paths: [
      'phpstan.neon'
    ]
jobs:
  a:
    steps:
      - run: true"
shape "name: values alone" phpstan nothing 'name: phpstan
run-name: phpstan
jobs:
  a:
    name: "phpstan"
    steps:
      - name: Run phpstan
        run: true
      - name: >-
          Run phpstan
        run: true
      - { name: phpstan, run: true }'
step "a comment alone" phpstan nothing 'run: true # phpstan
      # vendor/bin/phpstan'
step "a tool the project does not configure" rector nothing 'run: make rector'
step "make beside a run elsewhere" phpstan mentioned 'run: make phpstan'
printf 'jobs:\n  a:\n    steps:\n      - run: vendor/bin/phpstan\n' > "$net/.github/workflows/z.yml"
refute "a tool another workflow runs is not mentioned as well" "$net" "phpstan mentioned"

# --- usage ------------------------------------------------------------------
out=$(bash "$DET" "$tmp/does-not-exist" 2>&1); rc=$?
if [ "$rc" -eq 2 ] && grep -qF 'not a directory' <<<"$out"; then
  pass=$((pass+1))
else
  echo "FAIL missing root exits 2: exit $rc"; fail=$((fail+1))
fi

echo "detect-analyzers: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
