#!/usr/bin/env bash
# detect-analyzers.sh [project-root] — the project's OWN static-analysis setup, dependency checkers (deptrac, dependency-cruiser, import-linter, ArchUnit) included, one greppable record per line: `analyzer <lang> <tool> <config|-> <baseline|-> <invocation>`, `formatter <lang> <tool> <config>` (never graded), `strictness <tool> <key> <value>` (the config-gap evidence), `ci <workflow> <tool> direct|via-action|via-script|via-tests|mentioned` (the last no credit: a workflow names a configured tool no record credits, by a route this cannot read), `none <reason>`. Exit 0 an analyzer found, 1 none (say so and stop — no remembered checklist), 2 bad usage.
# Misses: monorepo workspaces, per-package configs below the root (ArchUnit tests excepted), an eslint `--suppressions-location` other than the root, a dependency checker with no rules file (never reported), a Gradle project whose path is not its directory, a test task outside its step's `run:` value (gradle-build-action `arguments:`), a deptrac version in neither composer.lock nor vendor/composer/installed.json (a `depfile.*` config then gets the pre-0.19 argument form), surefire includes from a parent pom (any `<include>` in the pom silences the outside-includes line), a tool run from a key other than `run:` (setup-php `tools:`, another action's inputs such as a retry action's `command:`, a matrix value behind `run: ${{ matrix.cmd }}`), through a `uses:` action outside action_tool's map (a setup-only, multi-linter or local action, a reusable workflow not named for its tool), behind a variable holding the wrapper (`$PHP vendor/bin/phpstan`), or inside a heredoc (its lines read as commands), `docker run`, `make`, `concurrently`, `npm-run-all`, tox, nox, a bare `pre-commit run` or a script file (only a command word after the wrappers cmd_words names, or after the ` -- ` of another, counts), biome run as anything but `check`, `ci` or `lint`, a Gradle test task's own `systemProperty` or `jvmArgs` overriding the JAVA_TOOL_OPTIONS ones; a reported tool may still fail to run; a run these hide reads `mentioned` only where the workflow or a script its text reaches names the tool (`make lint` does not), and so does an install or an echo; no `ci` line means "nothing in .github/workflows names it outside comments, name: values and paths: filters", never "not enforced".
# Why, limits, history: rationale/derivations/plugin-toolchain-experts.md § plugins/toolchain-experts/scripts/detect-analyzers.sh
set -u

root="${1:-.}"
while [ "$root" != / ] && [ "${root%/}" != "$root" ]; do root="${root%/}"; done
[ -d "$root" ] || { printf 'detect-analyzers: not a directory: %s\n' "$root" >&2; exit 2; }

found=0

# first_file <path…> — print the first path that exists, relative to $root.
first_file() {
  local p
  for p in "$@"; do
    [ -f "$root/$p" ] && { printf '%s' "$p"; return 0; }
  done
  return 1
}

# manifest_has <manifest> <needle> — literal grep inside a manifest file.
manifest_has() {
  [ -f "$root/$1" ] && grep -qF "$2" "$root/$1" 2>/dev/null
}

# configured collects the tools with a record, for the mentioned pass.
configured=' '
emit() { local t="${*#* }"; t="${t#* }"; configured="$configured${t%% *} "; printf '%s\n' "$*"; found=1; }

if [ -f "$root/composer.json" ]; then
  if cfg=$(first_file phpstan.neon phpstan.neon.dist phpstan.dist.neon) \
     || manifest_has composer.json phpstan; then
    cfg="${cfg:--}"
    base=$(first_file phpstan-baseline.neon phpstan-baseline.neon.dist phpstan-baseline.php) || base='-'
    emit "analyzer php phpstan ${cfg} ${base} 'vendor/bin/phpstan analyse --no-progress --error-format=raw'"
    if [ "$cfg" != '-' ] && lvl=$(grep -m1 -E '^[[:space:]]*level:' "$root/$cfg" 2>/dev/null); then
      lvl=$(printf '%s' "$lvl" | tr -d '\r' | sed -E "s/^[[:space:]]*level:[[:space:]]*//; s/[[:space:]]*(#.*)?\$//; s/^['\"]//; s/['\"]\$//")
      # phpstan loads conf/config.level<value>.neon, so `max` is a real level; anything else non-numeric is a parameter we cannot resolve.
      case "$lvl" in
        max)         printf 'strictness phpstan level max\n' ;;
        ''|*[!0-9]*) printf 'strictness phpstan level unparsed\n' ;;
        *)           printf 'strictness phpstan level %s\n' "$lvl" ;;
      esac
    fi
  fi
  if cfg=$(first_file psalm.xml psalm.xml.dist); then
    base=$(first_file psalm-baseline.xml) || base='-'
    emit "analyzer php psalm ${cfg} ${base} 'vendor/bin/psalm --no-progress --output-format=text'"
    lvl=$(grep -oE 'errorLevel="[0-9]+"' "$root/$cfg" 2>/dev/null | grep -oE '[0-9]+' | head -1)
    [ -n "${lvl:-}" ] && printf 'strictness psalm errorLevel %s\n' "$lvl"
  fi
  if cfg=$(first_file phpcs.xml phpcs.xml.dist .phpcs.xml .phpcs.xml.dist); then
    emit "analyzer php phpcs ${cfg} - 'vendor/bin/phpcs --report=emacs'"
  fi
  if cfg=$(first_file rector.php); then
    emit "analyzer php rector ${cfg} - 'vendor/bin/rector process --dry-run'"
  fi
  # A dependency checker counts only with its rules file: an installed package with no layers checks nothing.
  if cfg=$(first_file deptrac.php deptrac.yaml deptrac.yml depfile.yaml depfile.yml); then
    base=$(first_file deptrac.baseline.yaml deptrac.baseline.yml depfile.baseline.yml depfile.baseline.yaml) || base='-'
    # deptrac takes the config as an argument before 0.19, as either form in 0.19 and only as --config-file from 0.20.
    # The version comes from composer.lock, else vendor/composer/installed.json (its v1 list and v2 {packages} shapes alike).
    dv=$(for f in composer.lock vendor/composer/installed.json; do
           awk '/"name": *"(qossmic|sensiolabs-de|deptrac)\/deptrac(-shim)?"/ { f = 1; next } f && /"version":/ { sub(/^[^:]*: *"v?/, ""); sub(/".*/, ""); print; exit }' "$root/$f" 2>/dev/null
         done | head -n 1)
    case "$dv:$cfg" in
      (0.[0-9]:*|0.[0-9].*:*|0.1[0-8]:*|0.1[0-8].*:*|:depfile.*) dinv="vendor/bin/deptrac analyse ${cfg}" ;;
      (*) dinv="vendor/bin/deptrac analyse --config-file=${cfg}" ;;
    esac
    emit "analyzer php deptrac ${cfg} ${base} '${dinv} --no-progress --report-uncovered'"
  fi
  if cfg=$(first_file .php-cs-fixer.php .php-cs-fixer.dist.php .php_cs .php_cs.dist); then
    printf 'formatter php php-cs-fixer %s\n' "$cfg"
  fi
  if cfg=$(first_file pint.json); then
    printf 'formatter php pint %s\n' "$cfg"; configured="${configured}pint "
  fi
fi

if [ -f "$root/package.json" ]; then
  if cfg=$(first_file tsconfig.json tsconfig.base.json); then
    # vue-tsc, astro check and svelte-check supersede tsc, which parses none of their components; two such frameworks report the first match.
    if manifest_has package.json '"vue-tsc"'; then
      emit "analyzer vue vue-tsc ${cfg} - 'npx vue-tsc --noEmit'"
    elif manifest_has package.json '"astro"'; then
      emit "analyzer astro astro-check ${cfg} - 'npx astro check'"
    elif manifest_has package.json '"svelte"'; then
      emit "analyzer svelte svelte-check ${cfg} - 'npx svelte-check --tsconfig ./${cfg}'"
    else
      emit "analyzer ts tsc ${cfg} - 'npx tsc --noEmit'"
    fi

    # tsconfig is JSONC and tsc's scaffold is mostly commented-out flags: strip comments, or they read as enabled.
    ts_src=$(sed -e 's#^[[:space:]]*//.*##' -e 's#/\*[^*]*\*/##g' "$root/$cfg" 2>/dev/null)

    # `extends` means flags can arrive from a base config this grep never opens.
    printf '%s' "$ts_src" | grep -qE '"extends"[[:space:]]*:' \
      && printf 'strictness tsconfig extends present\n'

    strict_on=0
    if printf '%s' "$ts_src" | grep -qE '"strict"[[:space:]]*:[[:space:]]*true'; then
      printf 'strictness tsconfig strict true\n'; strict_on=1
    elif printf '%s' "$ts_src" | grep -qE '"strict"[[:space:]]*:'; then
      printf 'strictness tsconfig strict false\n'
    else
      printf 'strictness tsconfig strict absent\n'
    fi

    # Flags `strict: true` turns on implicitly: unset under strict reads true-via-strict, not a gap.
    for k in strictNullChecks noImplicitAny strictFunctionTypes noImplicitThis; do
      v=$(printf '%s' "$ts_src" | grep -oE "\"$k\"[[:space:]]*:[[:space:]]*(true|false)" | grep -oE '(true|false)$' | head -1)
      if [ -n "${v:-}" ]; then
        printf 'strictness tsconfig %s %s\n' "$k" "$v"
      elif [ "$strict_on" -eq 1 ]; then
        printf 'strictness tsconfig %s true-via-strict\n' "$k"
      else
        printf 'strictness tsconfig %s absent\n' "$k"
      fi
    done
    # NOT implied by strict: off unless named, the highest-value gap in an otherwise-strict project.
    for k in noUncheckedIndexedAccess exactOptionalPropertyTypes noImplicitReturns \
             noFallthroughCasesInSwitch noUnusedLocals noUnusedParameters; do
      v=$(printf '%s' "$ts_src" | grep -oE "\"$k\"[[:space:]]*:[[:space:]]*(true|false)" | grep -oE '(true|false)$' | head -1)
      printf 'strictness tsconfig %s %s\n' "$k" "${v:-absent}"
    done
    printf '%s' "$ts_src" | grep -qE '"skipLibCheck"[[:space:]]*:[[:space:]]*true' \
      && printf 'strictness tsconfig skipLibCheck true\n'
  fi
  if cfg=$(first_file eslint.config.js eslint.config.mjs eslint.config.cjs eslint.config.ts \
                      .eslintrc.js .eslintrc.cjs .eslintrc.json .eslintrc.yml .eslintrc.yaml .eslintrc) \
     || manifest_has package.json '"eslintConfig"'; then
    cfg="${cfg:-package.json#eslintConfig}"
    base=$(first_file eslint-suppressions.json) || base='-'
    emit "analyzer js eslint ${cfg} ${base} 'npx eslint .'"
    # react-hooks/exhaustive-deps is often present but demoted to a warning, so CI stays green while stale-closure bugs ship.
    if [ -f "$root/$cfg" ]; then
      if grep -qE 'exhaustive-deps' "$root/$cfg" 2>/dev/null; then
        sev=$(grep -oE 'exhaustive-deps"?[^,}]*' "$root/$cfg" 2>/dev/null | grep -oE '(error|warn|off)' | head -1)
        printf 'strictness eslint react-hooks/exhaustive-deps %s\n' "${sev:-unparsed}"
      fi
      grep -qE 'react-hooks' "$root/$cfg" 2>/dev/null && printf 'strictness eslint react-hooks-plugin present\n'
      # A typeless <button> in a <form> submits it; reported only where eslint-plugin-react is configured, so `absent` is the gap.
      if grep -qE 'eslint-plugin-react[^-]|plugin:react/|pluginReact|"react/' "$root/$cfg" 2>/dev/null; then
        if grep -qE 'button-has-type' "$root/$cfg" 2>/dev/null; then
          sev=$(grep -oE 'button-has-type"?[^,}]*' "$root/$cfg" 2>/dev/null | grep -oE '(error|warn|off|[012])' | head -1)
          printf 'strictness eslint react/button-has-type %s\n' "${sev:-unparsed}"
        else
          printf 'strictness eslint react/button-has-type absent\n'
        fi
      fi
      grep -qE 'plugin:vue|eslint-plugin-vue|pluginVue' "$root/$cfg" 2>/dev/null && printf 'strictness eslint vue-plugin present\n'
    fi
  fi
  if cfg=$(first_file biome.json biome.jsonc); then
    emit "analyzer js biome ${cfg} - 'npx biome check .'"
  fi
  if cfg=$(first_file .oxlintrc.json); then
    emit "analyzer js oxlint ${cfg} - 'npx oxlint'"
  fi
  if cfg=$(first_file .dependency-cruiser.js .dependency-cruiser.cjs .dependency-cruiser.mjs \
                      .dependency-cruiser.ts .dependency-cruiser.cts .dependency-cruiser.mts .dependency-cruiser.json); then
    base=$(first_file .dependency-cruiser-known-violations.json) || base='-'
    dirs=''
    for d in src lib app; do [ -d "$root/$d" ] && dirs="$dirs $d"; done
    inv="npx depcruise ${dirs# } --config ${cfg} --output-type err"
    [ -n "$dirs" ] || inv="npx depcruise <source dirs> --config ${cfg} --output-type err"
    [ "$base" = '-' ] || inv="$inv --ignore-known"
    emit "analyzer js dependency-cruiser ${cfg} ${base} '${inv}'"
    # --init writes no-circular at severity warn, and only an error fails the run: a new cycle ships with CI green.
    dc_src=$(sed -E 's#(^|[^:])//.*$#\1#' "$root/$cfg" 2>/dev/null | tr '\n' ' ')
    dc_ext=0
    if printf '%s' "$dc_src" | grep -qE "(^|[^A-Za-z_])['\"]?extends['\"]?[[:space:]]*:"; then
      dc_ext=1; printf 'strictness dependency-cruiser extends present\n'
    fi
    # The cycle rule is the one whose `to` holds `circular: true`, whatever its name.
    dc_re="circular['\"]?[[:space:]]*:[[:space:]]*true"
    if printf '%s' "$dc_src" | grep -qE "$dc_re"; then
      # Only the rule's own object, its nested from/to removed: a severity from the next rule or a nested key never counts.
      rule=$(printf '%s\n' "$dc_src" | awk -v re="$dc_re" '{
        if (!match($0, re)) exit
        d = 0; st = 0; up = 2
        for (i = RSTART; i > 0; i--) { c = substr($0, i, 1); if (c == "}") d++; else if (c == "{") { if (d > 0) d--; else if (--up == 0) { st = i; break } } }
        if (!st) exit
        d = 0
        for (i = st; i <= length($0); i++) { c = substr($0, i, 1); if (c == "{") d++; else if (c == "}" && --d == 0) { print substr($0, st + 1, i - st - 1); exit } }
      }')
      while printf '%s' "$rule" | grep -qE '\{[^{}]*\}'; do rule=$(printf '%s' "$rule" | sed -E 's/\{[^{}]*\}//g'); done
      sev=$(printf '%s' "$rule" | grep -oE "severity['\"]?[[:space:]]*:[[:space:]]*['\"](error|warn|info|ignore)" | head -1 | grep -oE '(error|warn|info|ignore)$')
      # A rule that states no severity is warn, dependency-cruiser's default.
      [ -n "$rule" ] && sev="${sev:-warn}"
      printf 'strictness dependency-cruiser no-circular %s\n' "${sev:-unparsed}"
    elif [ "$dc_ext" -eq 1 ]; then
      printf 'strictness dependency-cruiser no-circular inherited\n'
    else
      printf 'strictness dependency-cruiser no-circular absent\n'
    fi
  fi
  if cfg=$(first_file .stylelintrc .stylelintrc.json .stylelintrc.js .stylelintrc.cjs stylelint.config.js stylelint.config.cjs stylelint.config.mjs); then
    emit "analyzer ui stylelint ${cfg} - 'npx stylelint \"**/*.{css,scss,vue}\"'"
  fi
  if cfg=$(first_file .pa11yci .pa11yci.json pa11yci.json); then
    emit "analyzer ui pa11y ${cfg} - 'npx pa11y-ci'"
  fi
  if cfg=$(first_file lighthouserc.js lighthouserc.json lighthouserc.yml .lighthouserc.json); then
    emit "analyzer ui lighthouse-ci ${cfg} - 'npx lhci autorun'"
  fi
  manifest_has package.json '"@axe-core/cli"' \
    && emit "analyzer ui axe - - 'npx axe <url>'"
  manifest_has package.json '"@axe-core/playwright"' \
    && printf 'strictness axe harness playwright\n' && found=1
  if cfg=$(first_file .prettierrc .prettierrc.json .prettierrc.js prettier.config.js prettier.config.cjs); then
    printf 'formatter js prettier %s\n' "$cfg"; configured="${configured}prettier "
  fi
fi

il_cfg=''
if grep -qE '^\[importlinter\]' "$root/setup.cfg" 2>/dev/null; then il_cfg=setup.cfg
elif grep -qE '^\[importlinter\]' "$root/.importlinter" 2>/dev/null; then il_cfg=.importlinter
elif grep -qE '^\[tool\.importlinter\]' "$root/pyproject.toml" 2>/dev/null; then il_cfg=pyproject.toml
fi
if [ -n "$il_cfg" ]; then
  emit "analyzer python import-linter ${il_cfg} - 'lint-imports'"
  # ignore_imports exempts named imports from a contract, so a kept contract can still hide them.
  grep -qE '^[[:space:]]*ignore_imports' "$root/$il_cfg" 2>/dev/null && printf 'strictness import-linter ignore_imports present\n'
fi

# rule_names <file> — the top-level class and object names a test file declares (Kotlin need not match its file name), else its file name.
rule_names() {
  local n
  n=$(grep -oE '^((public|internal|private|protected|open|abstract|final|sealed|data)[[:space:]]+)*(class|object)[[:space:]]+[A-Za-z_][A-Za-z0-9_]*' "$1" | awk '{ print $NF }')
  [ -n "$n" ] || { n=${1##*/}; n=${n%.*}; }
  printf '%s\n' "$n"
}

# rule_class <file> — the class carrying @AnalyzeClasses, else the one holding the first @Test, else the first declared, else the file name.
rule_class() {
  awk -v fb="${1##*/}" '
    function out(x) { if (!done) { print x; done = 1 } }
    match($0, /^((public|internal|private|protected|open|abstract|final|sealed|data)[ \t]+)*(class|object)[ \t]+[A-Za-z_][A-Za-z0-9_]*/) {
      d = substr($0, RSTART, RLENGTH); sub(/.*[ \t]/, "", d); if (first == "") first = d; if (want) out(d); last = d
    }
    /@AnalyzeClasses/ { want = 1 }
    /@Test([^A-Za-z]|$)/ && last != "" { out(last) }
    END { if (!done) { if (first == "") { first = fb; sub(/\.[^.]*$/, "", first) }; print first } }' "$1"
}

# pom_runs_failsafe <pom> — 0 when the pom names maven-failsafe-plugin outside <pluginManagement>, which only declares it.
pom_runs_failsafe() {
  [ -f "$1" ] && tr '\n' ' ' < "$1" | awk '{ s = $0
    while ((i = index(s, "<pluginManagement>")) && (j = index(s, "</pluginManagement>")) > i) s = substr(s, 1, i - 1) substr(s, j + 19)
    exit !index(s, "maven-failsafe-plugin") }'
}

au_found=0
if jvm=$(first_file pom.xml build.gradle.kts build.gradle settings.gradle.kts settings.gradle); then
  # ArchUnit has no rules file: its rules are test classes, so a test importing it is the configuration.
  # A rule holder with no test of its own runs only through a test that includes it, so only test classes are listed.
  au_files=$(find "$root" \( -name .git -o -name node_modules -o -name vendor -o -name target -o -name build -o -name .gradle \) -prune \
               -o -path '*/src/test/*' \( -name '*.java' -o -name '*.kt' \) -type f -exec grep -l 'com\.tngtech\.archunit' {} + 2>/dev/null \
             | while IFS= read -r f; do grep -qE '@AnalyzeClasses|@Test([^A-Za-z]|$)' "$f" && printf '%s\n' "$f"; done | sort)
  if [ -n "$au_files" ]; then
    au_found=1; outside=''
    pairs=$(while IFS= read -r f; do
      rel="${f#"$root"/}"
      case "$rel" in (src/test/*) mod='' ;; (*) mod="${rel%%/src/test/*}" ;; esac
      names=$(rule_names "$f")
      while IFS= read -r cls; do printf '%s\t%s\n' "$mod" "$cls"; done <<<"$names"
    done <<<"$au_files" | sort -u)
    if [ "$jvm" = pom.xml ]; then
      mvn=mvn; [ -f "$root/mvnw" ] && mvn=./mvnw
      # Surefire hands these to the test JVM, so a review run can neither re-record violations nor rewrite the freeze store.
      inv="$mvn test -Dtest=$(cut -f2 <<<"$pairs" | sort -u | paste -sd, -) -Dsurefire.failIfNoSpecifiedTests=false"
      inv="$inv -Darchunit.freeze.refreeze=false -Darchunit.freeze.store.default.allowStoreUpdate=false"
      # One line per rule file: S surefire runs its rule class (Test*, *Test, *Tests, *TestCase, or a pom lists includes), F only failsafe (IT*, *IT, *ITCase), O neither.
      runs=$(while IFS= read -r f; do
        rel="${f#"$root"/}"; case "$rel" in (src/test/*) m='' ;; (*) m="${rel%%/src/test/*}" ;; esac
        grep -qs '<include>' "$root/pom.xml" "$root/${m:+$m/}pom.xml" && { echo S; continue; }
        cls=$(rule_class "$f")
        case "$cls" in
          (Test*|*Test|*Tests|*TestCase) echo S ;;
          (IT*|*IT|*ITCase)
            if pom_runs_failsafe "$root/pom.xml" || { [ -n "$m" ] && pom_runs_failsafe "$root/$m/pom.xml"; }; then echo F; else echo "O $cls"; fi ;;
          (*) echo "O $cls" ;;
        esac
      done <<<"$au_files")
      outside=$(printf '%s\n' "$runs" | sed -n 's/^O //p' | sort -u)
      # au_found 2: only failsafe runs the rules, so only a goal reaching its phase earns via-tests; 0: no Maven step runs them.
      if printf '%s\n' "$runs" | grep -qx S; then :; elif printf '%s\n' "$runs" | grep -qx F; then au_found=2; else au_found=0; fi
    else
      gw=gradle; [ -f "$root/gradlew" ] && gw=./gradlew
      # Gradle hands no -D to the forked test JVM, which inherits the environment, so JAVA_TOOL_OPTIONS carries the overrides there.
      inv='JAVA_TOOL_OPTIONS="${JAVA_TOOL_OPTIONS:-} -Darchunit.freeze.refreeze=false -Darchunit.freeze.store.default.allowStoreUpdate=false" '
      # A bare `test --tests X` fails in every subproject without X, so each class goes to its own project's task.
      inv="$inv$gw$(awk -F'\t' '{ t = ($1 == "") ? ":test" : ":" $1 ":test"; gsub("/", ":", t); if (t != last) printf " %s", t; last = t; printf " --tests %s", $2 }' <<<"$pairs")"
    fi
    # Each module with rule classes reads its own archunit.properties, so every one counts; paths are comma-joined.
    props=''; base=''; refreeze=0; emptyok=0
    while IFS= read -r m; do
      p="${m:+$m/}src/test/resources/archunit.properties"; s=''
      if [ -f "$root/$p" ]; then
        props="${props:+$props,}$p"
        s=$(grep -E '^[[:space:]]*freeze\.store\.default\.path[[:space:]]*=' "$root/$p" | head -1 | sed -E 's/^[^=]*=[[:space:]]*//; s/[[:space:]]*$//')
        grep -qE '^[[:space:]]*freeze\.refreeze[[:space:]]*=[[:space:]]*true' "$root/$p" && refreeze=1
        grep -qE '^[[:space:]]*archRule\.failOnEmptyShould[[:space:]]*=[[:space:]]*false' "$root/$p" && emptyok=1
      fi
      # The store path is relative to the test JVM's working directory, which Maven and Gradle set to the module.
      case "$s" in
        ('') [ -d "$root/${m:+$m/}archunit_store" ] && s="${m:+$m/}archunit_store" ;;
        (/*) ;;
        (*) s="${m:+$m/}$s" ;;
      esac
      [ -n "$s" ] && base="${base:+$base,}$s"
    done <<<"$(cut -f1 <<<"$pairs" | sort -u)"
    emit "analyzer jvm archunit ${props:--} ${base:--} '${inv}'"
    [ "$refreeze" -eq 1 ] && printf 'strictness archunit freeze.refreeze true\n'
    [ "$emptyok" -eq 1 ] && printf 'strictness archunit archRule.failOnEmptyShould false\n'
    [ "$jvm" != pom.xml ] || [ -z "$outside" ] || printf 'strictness archunit outside-surefire-includes %s\n' $outside
  fi
fi

# Which of the above CI runs: script references (`composer ci:check`, `npm run types:check`) resolve transitively to depth 4, and each record names its reading.

# script_body <manifest> <script-name> — a script's definition text, scalar ("lint": "eslint .") or array (composer) shape.
script_body() {
  [ -f "$root/$1" ] || return 0
  awk -v want="\"$2\":" '
    index($0, want) && !found {
      found = 1
      rest = substr($0, index($0, want) + length(want))
      # A bare "[" opens a multi-line array; anything else is the value, a scalar or a single-line array.
      if (rest ~ /^[[:space:]]*\[[[:space:]]*$/) { arr = 1; next }
      print
      if (rest ~ /\[/ && rest !~ /\]/) { arr = 1; next }
      exit
    }
    found && arr {
      if ($0 ~ /^[[:space:]]*\][,]?[[:space:]]*$/) exit
      print
    }
  ' "$root/$1"
}

# ci_commands <workflow> — only its run: values, one command per line: a folded, plain or \-continued block joined, # lines dropped.
ci_commands() {
  awk '
    function flush() { if (cur != "") print cur; cur = ""; inrun = 0 }
    {
      line = $0; sub(/\r$/, "", line)
      match(line, /^[ \t]*/); ind = RLENGTH; body = substr(line, ind + 1)
      if (skip) { if (body == "" || ind > sind) next; skip = 0 }
      if (inrun) {
        if (body == "") next
        if (ind > rind) {
          if (body ~ /^#/) next
          # An empty run: whose first deeper line is key: value is a mapping, not a command: defaults.run skips whole, a job named run is read on.
          if (pend && body ~ /^[A-Za-z0-9_.-]+:([ \t]|$)/) { inrun = 0; cur = ""; if (body ~ /^(shell|working-directory):/) { skip = 1; sind = rind; next } }
          pend = 0
          if (inrun) {
            if (!lit) cur = cur " " body
            else if (cur ~ /\\$/) { sub(/\\$/, "", cur); cur = cur " " body }
            else { if (cur != "") print cur; cur = body }
            next
          }
        } else flush()
      }
      if (body ~ /^#/) next
      if (match(body, /^(-[ \t]+)?run:[ \t]*/)) {
        rest = substr(body, RLENGTH + 1); if (rest ~ /^#/) rest = ""; match(body, /^(-[ \t]+)?/); rind = ind + RLENGTH; inrun = 1; pend = (rest == "")
        if (rest ~ /^[|>][-+0-9]*[ \t]*(#.*)?$/) { lit = (rest ~ /^[|]/); cur = "" }
        else { lit = 0; cur = rest; if (cur ~ /^["\047]/) { cur = substr(cur, 2); sub(/["\047][ \t]*$/, "", cur) } }
        next
      }
      # A flow mapping, { run: cmd }, ends its value at the next , or }.
      s = body
      while (match(s, /[{,][ \t]*run:[ \t]*/)) { s = substr(s, RSTART + RLENGTH); v = s; sub(/[,}].*$/, "", v); sub(/[ \t]+$/, "", v); if (v ~ /^["\047]/) { v = substr(v, 2); sub(/["\047]$/, "", v) }; if (v != "") print v }
    }
    END { flush() }' "$1"
}

# cut_comments — stdin with each line's # comment cut, one inside quotes kept.
cut_comments() {
  awk '{
    q = ""; n = length($0); s = $0
    for (i = 1; i <= n; i++) {
      c = substr($0, i, 1)
      if (c == "\\" && q != "\047") i++
      else if (q != "") { if (c == q) q = "" }
      else if (c == "\"" || c == "\047") q = c
      else if (c == "#" && (i == 1 || substr($0, i - 1, 1) ~ /[ \t]/)) { s = substr($0, 1, i - 1); break }
    }
    print s
  }'
}

# ci_text <workflow> — its text without comments, name: values (kept where a matrix.name may run one) and paths: / paths-ignore: lists: what a mentioned record searches.
ci_text() {
  cut_comments < "$1" | awk -v mname="$(grep -c 'matrix[.]name' "$1")" '{
    sub(/\r$/, ""); match($0, /^[ \t]*/); lead = RLENGTH; match($0, /^[ \t]*(-[ \t]+)?/); ind = RLENGTH; body = substr($0, ind + 1)
    if (list) { if (body == "" || lead > lind || (lead == lind && $0 ~ /^[ \t]*[]-]/)) next; list = 0 }
    if (body ~ /^["\047]?paths(-ignore)?["\047]?:/) { list = 1; lind = lead; next }
    if (mname == 0 && body ~ /^(run-)?name:/) { if (body ~ /:[ \t]*[|>]/) { list = 1; lind = ind }; next }
    if (mname == 0) gsub(/[{,][ \t]*name:[ \t]*("[^"]*"|\047[^\047]*\047|[^,}]*)/, ""); gsub(/paths(-ignore)?:[ \t]*\[[^]]*\]/, "")
    print
  }'
}

# cmd_words [json] — commands on stdin (run: values; script bodies with json, whose keys go): per command, its command word and the word
# after it, assignments, shell keywords and the wrappers matched below skipped with their flags. It looks into no docker run, make, concurrently or script file.
cmd_words() {
  awk -v json="${1:-}" '
    function flags(vre) { while (i <= m && w[i] ~ /^-/) { if (vre != "" && w[i] ~ vre) i++; i++ } }
    {
      # An expansion is one word, $ for it; a $( ) runs as a command of its own, lifted to the end of the line.
      s = $0; gsub(/[$][{][^}]*[}]+/, "$", s)
      while (match(s, /[$][(][^()]*[)]/)) {
        c = substr(s, RSTART + 2, RLENGTH - 3); word = "$"
        if (c ~ /^(which|command -v) [A-Za-z0-9._-]+$/) { word = c; sub(/.* /, "", word); c = "" }
        s = substr(s, 1, RSTART - 1) word substr(s, RSTART + RLENGTH) (c == "" ? "" : " ; " c)
      }
      # A quoted assignment shrinks to one word, and a comma splits only in a script array, where the dropped quotes leave a space before it.
      gsub(/[A-Za-z_][A-Za-z0-9_]*=("[^"(`]*"|\047[^\047(`]*\047|\\"[^"(`]*\\")/, "_=", s); gsub(/\$\(/, " ; ", s)
      if (json != "") gsub(/"[^"]*"[ \t]*:/, " ", s)
      gsub(/[{}()"\047]/, " ", s); gsub(/\[/, " ", s); gsub(/\]/, " ", s)
      n = split(s, seg, /&&|\|\||[;|&]|[ \t],/)
      for (k = 1; k <= n; k++) {
        m = split(seg[k], w, /[ \t]+/); i = 1; scr = 0
        while (i <= m) {
          while (i <= m && (w[i] == "" || w[i] ~ /^[A-Za-z_][A-Za-z0-9_]*=/)) i++
          if (i > m) break
          if (w[i] ~ /^(if|then|else|elif|do|while|until|!)$/) { i++; continue }
          full = w[i]; b = full; sub(/.*\//, "", b); sub(/@[^@]*$/, "", b); sub(/[.]phar$/, "", b)
          if (full ~ /\/bin\//) sub(/[.][cm]?js$/, "", b)
          # Scoped packages whose binary is not their last path part.
          if (full ~ /^@(php|composer)$/) b = substr(full, 2); else if (full ~ /^@lhci\/cli(@|$)/) b = "lhci"; else if (full ~ /^@axe-core\/cli(@|$)/) b = "axe"
          j = i + 1
          if (b ~ /^(npm|pnpm|yarn|bun)$/) while (j <= m && w[j] ~ /^-/) { if (w[j] ~ /^(--filter|-F|-C|--dir|--prefix|--cwd|--workspace)$/ || (b == "npm" && w[j] == "-w")) j++; j++ }
          nx = w[j]
          # command -v and -V only look a name up.
          if (b ~ /^(sudo|env|cross-env|time|exec|nohup|command|corepack)$/ && !(b == "command" && nx ~ /^-[vV]$/)) { i++; flags("^(-u|-g|-C|--unset|--chdir)$"); continue }
          if (b == "xvfb-run") { i++; flags("^(-e|-f|-n|-p|-s|-w)$"); continue }
          if (b ~ /^(npx|bunx|pnpx)$/) { i++; flags("^(-p|--package|-w|--workspace|--prefix)$"); continue }
          if (b ~ /^php[0-9.]*[$]?$/) { i++; flags("^-[dcz]$"); continue }
          if (b == "node") { i++; flags("^(-r|--require|--import|--loader|--experimental-loader|-C|--conditions)$"); continue }
          if (b == "timeout") { i++; flags("^(-s|--signal|-k|--kill-after)$"); i++; continue }
          # xargs: a count or size flag takes a value; -I, -d and -E take one only when it is a short placeholder, since {} is already gone.
          if (b == "xargs") { i++; while (i <= m && w[i] ~ /^-/) { if (w[i] ~ /^-[nLPsa]$/ || (w[i] ~ /^-[IdE]$/ && length(w[i + 1]) <= 2)) i++; i++ }; continue }
          if (b ~ /^(npm|pnpm|yarn|bun)$/ && nx ~ /^(exec|dlx|x|run|run-script)$/) { if (nx ~ /^run/) scr = 1; i = j + 1; flags(b == "npm" ? "^(-w|--workspace|--prefix|-p|--package)$" : ""); continue }
          if (b == "yarn" && nx == "workspace") { i = j + 2; if (w[i] ~ /^(run|exec)$/) i++; continue }
          if (b ~ /^(pnpm|yarn|bun)$/ && nx != "" && nx !~ /^-/) { scr = 1; i = j; continue }
          if (b ~ /^(ba|da|z|k)?sh$/) {
            for (q = i + 1; q < m && w[q] ~ /^-/ && w[q] !~ /^-[a-z]*c$/; q++) if (w[q] ~ /^-[a-z]*o$/) q++
            if (q < m && w[q] ~ /^-[a-z]*c$/) { i = q + 1; continue }
          }
          if (b == "docker-compose" || (b == "docker" && nx ~ /^(compose|exec)$/)) {
            for (q = i + 1; q <= m && w[q] !~ /^(exec|run)$/; q++) if (w[q] ~ /^(up|down|build|pull|push|create|start|stop|restart|logs|ps|config|rm|kill|cp)$/) q = m
            if (q < m) {
              i = q + 1; flags("^(-e|--env|--env-file|-u|--user|-w|--workdir|-v|--volume|-p|--publish|--entrypoint|--name|-l|--label|--index)$")
              # compose run <service> runs the image of that service, so a service named for a tool is its run.
              if (w[q] == "run") print w[i] " " w[i + 1]
              i++; continue }
          }
          if (b == "composer" && nx == "exec") { i = j + 1; flags(""); continue }
          if (b ~ /^(uv|poetry|pipx|pdm|hatch)$/ && nx == "run") { i = j + 1; flags(""); continue }
          if (b ~ /^python[0-9.]*$/ && nx == "-m") { i = j + 1; continue }
          if (b == "pre-commit" && nx == "run") { i = j + 1; flags(""); continue }
          if (b == "tox") for (q = i + 1; q < m; q++) if (w[q] == "-e") { b = w[q + 1]; break }
          print b ((i < m && w[i + 1] != "") ? " " w[i + 1] : "")
          # Behind an unknown wrapper the command follows a --; behind a script or these commands an argument does.
          if (scr || b ~ /^(git|npm|pnpm|yarn|bun|composer|grep|rg|rm|mv|cp|ls|cat|find|echo|printf|diff|test|sed|touch|mkdir|chmod|which|type|command|docker)$/) break
          for (q = i + 1; q < m && w[q] != "--"; q++) ;
          if (q >= m || w[q + 1] == "" || w[q + 1] ~ /^-/) break
          i = q + 1
        }
      }
    }'
}

# mask_quotes — run: values on stdin, a separator inside a quoted string blanked, so grep -E 'eslint|prettier' names no command. A string
# after -c (bash -c "cd x && phpstan") or holding a command substitution stays as it is.
mask_quotes() {
  awk '{
    s = $0; o = ""
    while (match(s, /"[^"]*"|\047[^\047]*\047/)) {
      pre = substr(s, 1, RSTART - 1); q = substr(s, RSTART, RLENGTH); s = substr(s, RSTART + RLENGTH)
      if (q !~ /\$\(|`/ && (o pre) !~ /[ \t]-[a-z]*c[ \t]*$/) gsub(/[;|&,]/, " ", q)
      o = o pre q
    }
    print o s
  }'
}

# ci_actions <workflow> — the action each uses: key names, lower-cased, its @ref and a docker:// image's tag cut; # lines dropped.
ci_actions() {
  awk '
    function out(v) {
      sub(/[,}].*$/, "", v); sub(/[ \t]+#.*$/, "", v); sub(/[ \t]+$/, "", v); gsub(/["\047]/, "", v); v = tolower(v); sub(/@.*$/, "", v)
      if (v ~ /^docker:\/\//) sub(/:[^\/:]*$/, "", v)
      if (v != "") print v
    }
    {
      line = $0; sub(/\r$/, "", line); sub(/^[ \t]+/, "", line)
      if (line ~ /^#/) next
      if (match(line, /^(-[ \t]+)?uses:[ \t]*/)) { out(substr(line, RLENGTH + 1)); next }
      s = line
      while (match(s, /[{,][ \t]*uses:[ \t]*/)) { s = substr(s, RSTART + RLENGTH); out(s) }
    }' "$1"
}

# action_tool <action> — the closed map from an action that runs an analyzer to its tool. A setup-only action (biomejs/setup-biome,
# shivammathur/setup-php's tools:) and every other name map to nothing; a later run: of the tool earns its own credit. Beside the map, a
# docker:// image or another repository's reusable workflow named for a tool is its run; a local workflow is read as a file of its own.
action_tool() {
  case "$1" in
    (php-actions/phpstan|oskarstark/phpstan-ga|docker://oskarstark/phpstan-ga) echo phpstan ;;
    (psalm/psalm-github-actions|docker://ghcr.io/psalm/psalm-github-actions) echo psalm ;;
    (php-actions/phpcs) echo phpcs ;;
    (aglipanci/laravel-pint-action) echo pint ;;
    (epmatt/reviewdog-action-tsc) echo tsc ;;
    (reviewdog/action-eslint|sibiraj-s/action-eslint) echo eslint ;;
    (mongolyy/reviewdog-action-biome) echo biome ;;
    (oxc-project/oxlint-action) echo oxlint ;;
    (reviewdog/action-stylelint) echo stylelint ;;
    (treosh/lighthouse-ci-action) echo lighthouse-ci ;;
    (./*) ;;
    (docker://*|*/.github/workflows/*.y*ml)
      a="${1##*/}"; a="${a%.y*ml}"
      case " $ci_tools " in (*" $a "*) echo "$a" ;; esac ;;
  esac
}

# script_bodies <text> — the definitions of the scripts the text invokes, followed through composer and npm scripts to depth 4.
script_bodies() {
  local queue next name body dir seen=' ' depth=0
  queue=$(printf '%s' "$1" | script_refs)
  while [ -n "$queue" ] && [ "$depth" -lt 4 ]; do
    next=''
    for name in $queue; do
      case "$seen" in *" $name "*) continue ;; esac
      seen="$seen$name "
      # A dir|name reference (composer -d dir name) reads that directory's manifest, as do the references in its body.
      dir=''; case "$name" in *'|'*) dir="${name%%|*}/"; name="${name#*|}" ;; esac
      body=$(script_body "${dir}composer.json" "$name"; script_body "${dir}package.json" "$name")
      [ -n "$body" ] || continue
      printf '%s\n' "$body"
      next="$next $(printf '%s' "$body" | script_refs | awk -v p="${dir%/}" '{ print (p == "" || index($0, "|")) ? $0 : p "|" $0 }')"
    done
    queue="$next"
    depth=$((depth + 1))
  done
}

# script_refs — read text on stdin, print every script name it invokes, as dir|name behind composer's -d dir; a word after bare composer, pnpm or yarn that is the tool's own
# command (composer require, pnpm add) is no script, while a name after run (npm run validate, composer run-script audit) always is one.
script_refs() {
  local flags='( +(-d|--working-dir) +[^[:space:]]+| +-[^[:space:]]+)*' n='[a-z@][a-zA-Z0-9:_.-]*'
  # One grep: a second would find stdin already read.
  sed 's/"@composer /"composer /g' \
    | { grep -oE "composer$flags( +run(-script)?)?$flags +$n|(npm run-script|npm run|pnpm run|yarn run|pnpm|yarn) $n|\"@[a-z][a-zA-Z0-9:_.-]*[\"[:space:]]" || true; } \
    | awk '{ n = $NF; gsub(/"/, "", n); sub(/^@/, "", n); r = 0; d = ""
      for (f = 2; f < NF; f++) { if ($f ~ /^run(-script)?$/) r = 1; if ($f ~ /^(-d|--working-dir)$/) d = $(f + 1); if ($f ~ /^--working-dir=/) { d = $f; sub(/^[^=]*=/, "", d) } } }
    NF > 1 && !r && $1 ~ /^(composer|pnpm|yarn)$/ && n ~ /^(require|install|update|upgrade|remove|add|i|exec|dlx|global|config|validate|show|outdated|audit|dump-autoload|dumpautoload|create-project|init|why|why-not|depends|reinstall|bump|self-update|selfupdate|diagnose|clear-cache|licenses|search|status|suggests|fund|archive|browse|home|bin|check-platform-reqs)$/ { next }
    { print (d == "" ? n : d "|" n) }' | sort -u
}

au_skip='skipTests|maven\.test\.skip|-x[[:space:]]+:?([A-Za-z0-9_-]+:)*test([[:space:]]|$)'; au_goal='test|verify|install|package|deploy'
# Rules only failsafe runs need its integration-test phase: verify, install or deploy reach it, and -DskipITs skips it.
[ "$au_found" -ne 2 ] || { au_skip="$au_skip|skipITs"; au_goal='verify|install|deploy'; }
ci_tools='phpstan psalm phpcs rector pint tsc vue-tsc svelte-check astro-check eslint biome oxlint stylelint pa11y lighthouse-ci axe prettier deptrac dependency-cruiser import-linter'
if [ -d "$root/.github/workflows" ]; then
  credited=' '
  for wf in "$root/.github/workflows"/*; do
    [ -f "$wf" ] || continue
    # A tool counts only as the command word of a run: value or of a script it reaches, or as a mapped uses: action: never an argument or another key.
    cmds=$(ci_commands "$wf" | cut_comments)
    cdirect=$(printf '%s\n' "$cmds" | mask_quotes | cmd_words)
    # Text an echo, a printf or a git command carries names no script.
    refs=$(printf '%s\n' "$cmds" | mask_quotes | tr ';&|' '\n\n\n' | grep -vE '^[[:space:]]*(echo|printf|git)[[:space:]]')
    cblob=$(script_bodies "$refs" | cmd_words json)
    acts=$(ci_actions "$wf" | while IFS= read -r a; do action_tool "$a"; done)
    for tool in $ci_tools; do
      # The record says astro-check where scripts write astro check; biome format checks no rule; lhci is lighthouse-ci's binary.
      case "$tool" in
        (astro-check)        pat='^astro check$' ;;
        (biome)              pat='^biome (check|ci|lint)$' ;;
        (pa11y)              pat='^pa11y(-ci)?( |$)' ;;
        (lighthouse-ci)      pat='^lhci( |$)' ;;
        (dependency-cruiser) pat='^(depcruise|dependency-cruiser)( |$)' ;;
        (import-linter)      pat='^(lint-imports|import-linter)( |$)' ;;
        (*)                  pat="^${tool}( |\$)" ;;
      esac
      how=''
      if printf '%s\n' "$cdirect" | grep -qE "$pat"; then how=direct
      elif printf '%s\n' "$cblob" | grep -qE "$pat"; then how=via-script
      elif printf '%s\n' "$acts" | grep -qx "$tool"; then how=via-action
      fi
      [ -z "$how" ] || { printf 'ci %s %s %s\n' "${wf#"$root/"}" "$tool" "$how"; credited="$credited$tool "; }
    done
    # No workflow names ArchUnit: a Maven phase or Gradle task that runs the tests runs its rules, unless the line skips them.
    if [ "$au_found" -ne 0 ] \
       && printf '%s\n' "$cmds" | grep -vE "$au_skip" \
          | grep -qE "(^|[[:space:]/])mvnw?([[:space:]].*)?[[:space:]]($au_goal)([[:space:]]|\$)|(^|[[:space:]/])gradlew?([[:space:]].*)?[[:space:]]:?([A-Za-z0-9_-]+:)*(test|check|build)([[:space:]]|\$)"; then
      printf 'ci %s archunit via-tests\n' "${wf#"$root/"}"
    fi
  done
  # The net: a configured tool no record credits, that a workflow (or a script its text reaches) still names, reads mentioned, never nothing.
  need=''
  for tool in $ci_tools; do
    case "$configured" in (*" $tool "*) case "$credited" in (*" $tool "*) ;; (*) need="$need $tool" ;; esac ;; esac
  done
  for wf in "$root/.github/workflows"/*; do
    [ -n "$need" ] && [ -f "$wf" ] || continue
    text=$(ci_text "$wf"); text="$text
$(script_bodies "$text")"
    for tool in $need; do
      case "$tool" in
        (astro-check)        names='astro[ -]check' ;;
        (pa11y)              names='pa11y(-ci)?' ;;
        (lighthouse-ci)      names='lhci|lighthouse-ci' ;;
        (axe)                names='axe|@axe-core/cli' ;;
        (dependency-cruiser) names='depcruise|dependency-cruiser' ;;
        (import-linter)      names='lint-imports|import-linter' ;;
        (*)                  names="$tool" ;;
      esac
      # A task runner's target may hold the name inside a longer word: make run-phpstan.
      if printf '%s\n' "$text" | grep -qE "(^|[^a-zA-Z-])($names)([^a-zA-Z-]|\$)|(^|[^a-zA-Z-])(g?make|just|task|turbo|nx)[[:space:]](.*[^a-zA-Z])?($names)([^a-zA-Z]|\$)"; then
        printf 'ci %s %s mentioned\n' "${wf#"$root/"}" "$tool"
      fi
    done
  done
fi

if [ "$found" -eq 0 ]; then
  printf 'none no analyzer config found under %s\n' "$root"
  exit 1
fi
exit 0
