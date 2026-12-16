#!/usr/bin/env bash
# config-guard.test.sh — asserts hooks/config-guard.sh asks on Edit and Bash writes to the agent's existing settings, hooks and strict file
#   and on a Bash removal or replacement of one, notes (no prompt) the other listed configs, stays silent on the rest, and checks its
#   marketplace self-exemption, both off-switches and fail-open.
# Why, limits, history: rationale/derivations/plugin-command-guard.md § plugins/command-guard/scripts/__tests__/config-guard.test.sh
set -u
HOOK="$(cd "$(dirname "$0")/../.." && pwd)/hooks/config-guard.sh"
BASH_BIN="${BASH:-bash}"
pass=0; fail=0
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT

ok()  { pass=$((pass+1)); printf 'PASS  %s\n' "$1"; }
bad() { fail=$((fail+1)); printf 'FAIL  %s\n      %s\n' "$1" "$2"; }

fire() { # path [tool]
  python3 -c "
import json,sys
print(json.dumps({'session_id':'cg','cwd':sys.argv[2],'tool_name':sys.argv[3],
  'tool_input':{'file_path':sys.argv[1],'old_string':'a','new_string':'b'}}))
" "$1" "$T" "${2:-Edit}" | "$BASH_BIN" "$HOOK" 2>/dev/null
}
asks()   { out=$(fire "$1"); case "$out" in *'"permissionDecision":"ask"'*) ok "$2" ;; *) bad "$2" "expected ask, got: ${out:-<silent>}" ;; esac; }
allows() { out=$(fire "$1"); [ -z "$out" ] && ok "$2" || bad "$2" "expected silence, got: $out"; }
# 0.11.0: a check's config (lint, test, CI, git hook, baseline, manifest) draws a note the user sees and no decision.
is_note() { case "$1" in *'"systemMessage":"command-guard: noted, not asked'*) case "$1" in *permissionDecision*) return 1 ;; esac; return 0 ;; esac; return 1; }
notes()  { out=$(fire "$1"); is_note "$out" && ok "$2" || bad "$2" "expected a note and no decision, got: ${out:-<silent>}"; }

mkdir -p "$T/.claude" "$T/hooks" "$T/plugins/x/.claude-plugin" "$T/src"
for f in .claude/settings.json .claude/settings.local.json hooks/hooks.json .eslintrc.json \
         tsconfig.json .rubocop.yml phpstan.neon .golangci.yml pytest.ini biome.json \
         plugins/x/.claude-plugin/plugin.json hooks/guard.sh src/app.ts README.md; do
  printf '{}\n' > "$T/$f"
done

asks "$T/.claude/settings.json"        "settings.json asks"
asks "$T/.claude/settings.local.json"  "settings.local.json asks"
asks "$T/hooks/hooks.json"             "a hooks manifest asks"
asks "$T/hooks/guard.sh"               "a hook script asks"
notes "$T/plugins/x/.claude-plugin/plugin.json" "a plugin manifest is a note"
notes "$T/.eslintrc.json"               "eslint config is a note"
notes "$T/tsconfig.json"                "tsconfig is a note"
notes "$T/.rubocop.yml"                 "rubocop config is a note"
notes "$T/phpstan.neon"                 "phpstan config is a note"
notes "$T/.golangci.yml"                "golangci config is a note"
notes "$T/pytest.ini"                   "pytest config is a note"
notes "$T/biome.json"                   "biome config is a note"
r=$(fire "$T/tsconfig.json" | jq -r '.systemMessage // empty' 2>/dev/null)
[ "$r" = 'command-guard: noted, not asked — the agent is editing a lint, type-check or test config (`tsconfig.json`); review the change if a failing check went green. CC_CONFIG_GUARD=off turns this note off.' ] \
  && ok "the note names the file, its kind and one off switch" \
  || bad "the note names the file, its kind and one off switch" "$r"
r=$(fire "$T/.claude/settings.json" | jq -r '.hookSpecificOutput.permissionDecisionReason // empty' 2>/dev/null)
[ "$r" = 'command-guard: editing a Claude Code settings file (`settings.json`). Confirm this change is intended: it changes what the agent may do or which guards run. CC_CONFIG_GUARD=off turns this prompt off.' ] \
  && ok "the ask names the file, its kind, why it asks and one off switch" \
  || bad "the ask names the file, its kind, why it asks and one off switch" "$r"
# 0.11.0: a hook script is one under the hooks/ that holds a hooks.json; a React app's src/hooks/ is ordinary source.
mkdir -p "$T/src/hooks" "$T/plugins/x/hooks/lib"; printf 'x\n' > "$T/src/hooks/useAuth.js"
printf '{}\n' > "$T/plugins/x/hooks/hooks.json"; printf 'x\n' > "$T/plugins/x/hooks/lib/util.sh"
allows "$T/src/hooks/useAuth.js"            "a React hook under src/hooks/ is silent"
asks "$T/plugins/x/hooks/lib/util.sh"       "a script nested under a plugin's hooks/ asks"

# 0.9.4: test, coverage, CI and git-hook configs, which lane.tsv named and config_kind did not
mkdir -p "$T/.github/workflows" "$T/.husky" "$T/.git/hooks"
for f in phpunit.xml phpunit.xml.dist jest.config.js vitest.config.ts .mocharc.yml karma.conf.js .coveragerc .nycrc.json \
         codecov.yml mypy.ini .stylelintrc.json .github/workflows/ci.yml .github/workflows/release.yaml .gitlab-ci.yml \
         .pre-commit-config.yaml lefthook.yml .husky/pre-commit .git/hooks/pre-commit .github/dependabot.yml jest.setup.js; do
  printf 'x\n' > "$T/$f"
done
for f in phpunit.xml phpunit.xml.dist jest.config.js vitest.config.ts .mocharc.yml karma.conf.js .coveragerc .nycrc.json \
         codecov.yml mypy.ini .stylelintrc.json .github/workflows/ci.yml .github/workflows/release.yaml .gitlab-ci.yml \
         .pre-commit-config.yaml lefthook.yml .husky/pre-commit .git/hooks/pre-commit; do
  notes "$T/$f" "$f is a note"
done
allows "$T/.github/dependabot.yml" "a .github file outside workflows/ is silent"
allows "$T/jest.setup.js"          "a test setup file is not its config: silent"

allows "$T/src/app.ts"      "ordinary source is silent"
allows "$T/README.md"       "a README is silent"
allows "$T/.prettierrc"     "an unlisted config is silent (the list is literal)"
allows "$T/.claude/settings.json.new" "a path that only resembles a target is silent"

# creating a config is not relaxing one
rm -f "$T/.flake8"
allows "$T/.flake8" "a config that does not exist yet is silent (nothing to weaken)"

fire_bash() { # command
  python3 -c "
import json,sys
print(json.dumps({'session_id':'cg','cwd':sys.argv[2],'tool_name':'Bash','tool_input':{'command':sys.argv[1]}}))
" "$1" "$T" | "$BASH_BIN" "$HOOK" 2>/dev/null
}
bash_asks()   { out=$(fire_bash "$1"); case "$out" in *'"permissionDecision":"ask"'*"(\`$3\`)"*) ok "$2" ;; *) bad "$2" "expected ask naming $3, got: ${out:-<silent>}" ;; esac; }
bash_allows() { out=$(fire_bash "$1"); [ -z "$out" ] && ok "$2" || bad "$2" "expected silence, got: $out"; }
bash_notes() { out=$(fire_bash "$1"); case "$out" in *"(\`$3\`)"*) is_note "$out" && ok "$2" || bad "$2" "expected a note naming $3, got: $out" ;; *) bad "$2" "expected a note naming $3, got: ${out:-<silent>}" ;; esac; }

printf 'x\n' > "$T/notes.txt"
bash_notes $'cat > tsconfig.json <<\'EOF\'\n{}\nEOF' "bash: heredoc overwrite of an existing tsconfig is a note" tsconfig.json
bash_notes "sed -i '' 's/a/b/' .eslintrc.json" "bash: sed -i on an existing eslint config is a note" .eslintrc.json
bash_notes "sed -i 's/a/b/' .eslintrc.json 2>/dev/null" "bash: sed -i with a trailing 2>/dev/null onto an existing eslint config is a note" .eslintrc.json
bash_allows "ls -la && git status" "bash: non-write command is silent"
bash_allows $'cat > notes.txt <<\'EOF\'\necho {} > tsconfig.json\nEOF' "bash: a config path only inside a heredoc body is silent"
rm -f "$T/.flake8"
bash_allows "echo '[flake8]' > .flake8" "a Bash write creating a config is silent (nothing to weaken)"
bash_notes "echo x > .flake8; sed -i '' s/a/b/ tsconfig.json" "a missing config target does not hide a later existing one" tsconfig.json
bash_notes "echo x & sed -i s/a/b/ tsconfig.json" "bash: a config written after a lone & is a note" tsconfig.json
bash_allows "sed -i s/a/b/ notes.txt & cat tsconfig.json" "bash: a config only named after a lone & is allowed"
bash_notes "echo 'exit 0' > .git/hooks/pre-commit" "bash: a redirect over an existing git hook is a note" pre-commit
bash_notes "sed -i 's/npm test/true/' .github/workflows/ci.yml" "bash: sed -i on an existing CI workflow is a note" ci.yml
bash_notes "printf 'x' | tee .husky/pre-commit" "bash: tee over an existing husky hook is a note" pre-commit
bash_asks "sed -i s/a/b/ tsconfig.json; echo '{}' > .claude/settings.json" "bash: a settings write after a config write asks, naming the settings file" settings.json
mkdir -p "$T/home/.claude" && printf '{}\n' > "$T/home/.claude/settings.json"
HOME="$T/home" bash_asks "echo '{}' > ~/.claude/settings.json" "a ~/ target expands to HOME" settings.json

# 0.9.5: analyzer baselines, as files and as the flags that write their entries
for f in phpstan-baseline.neon phpstan-baseline.neon.dist phpstan-baseline.php psalm-baseline.xml eslint-suppressions.json baseline.md; do
  printf 'x\n' > "$T/$f"
done
for f in phpstan-baseline.neon phpstan-baseline.neon.dist phpstan-baseline.php psalm-baseline.xml eslint-suppressions.json; do
  notes "$T/$f" "$f is a note"
done
r=$(fire "$T/phpstan-baseline.neon" | jq -r '.systemMessage // empty' 2>/dev/null)
[ "$r" = 'command-guard: noted, not asked — the agent is editing an analyzer baseline (`phpstan-baseline.neon`); review the change if a failing check went green. CC_CONFIG_GUARD=off turns this note off.' ] \
  && ok "the baseline note names its kind and the file" || bad "the baseline note names its kind and the file" "$r"
r=$(fire "$T/phpstan.neon" | jq -r '.systemMessage // empty' 2>/dev/null)
case "$r" in *'editing a lint, type-check or test config (`phpstan.neon`)'*) ok "phpstan.neon keeps its lint-config kind" ;;
  *) bad "phpstan.neon keeps its lint-config kind" "${r:-<silent>}" ;; esac
allows "$T/baseline.md" "a file merely named baseline.md is silent"
bash_notes "cat new.neon > phpstan-baseline.neon" "bash: a redirect over an existing baseline is a note" phpstan-baseline.neon
bash_allows "echo x > baseline.md" "bash: a write to baseline.md is silent"
bash_notes "vendor/bin/phpstan analyse --generate-baseline" "bash: phpstan --generate-baseline is a note" --generate-baseline
bash_notes "php -d memory_limit=1G vendor/bin/phpstan analyse -b" "bash: phpstan's short -b is a note" "phpstan -b"
bash_notes "composer phpstan -- --generate-baseline=phpstan-baseline.php" "bash: --generate-baseline through a composer script is a note" --generate-baseline
bash_notes "vendor/bin/psalm --set-baseline=psalm-baseline.xml" "bash: psalm --set-baseline is a note" --set-baseline
bash_notes "npx eslint . --suppress-all" "bash: eslint --suppress-all is a note" --suppress-all
bash_notes "npx eslint src --suppress-rule no-unused-vars" "bash: eslint --suppress-rule is a note" --suppress-rule
bash_notes "npm run lint -- --suppress-all" "bash: --suppress-all through an npm script is a note" --suppress-all
r=$(fire_bash "vendor/bin/phpstan analyse --generate-baseline" | jq -r '.systemMessage // empty' 2>/dev/null)
[ "$r" = 'command-guard: noted, not asked — the agent is regenerating an analyzer baseline (`--generate-baseline`); review the change if a failing check went green. CC_CONFIG_GUARD=off turns this note off.' ] \
  && ok "the regenerate note names the flag" || bad "the regenerate note names the flag" "$r"
bash_allows "vendor/bin/phpstan analyse" "bash: phpstan analyse without the flag is silent"
bash_allows "vendor/bin/phpstan analyse -c phpstan.neon --memory-limit=1G" "bash: phpstan with other flags is silent"
bash_allows "vendor/bin/psalm --update-baseline" "bash: psalm --update-baseline (drops fixed entries only) is silent"
bash_allows "npx eslint . --prune-suppressions" "bash: eslint --prune-suppressions (drops fixed entries only) is silent"
bash_allows "grep -b phpstan composer.json" "bash: a -b before any phpstan word is silent"
bash_allows 'git commit -m "phpstan: stop running --generate-baseline in CI"' "bash: a regenerate flag inside quotes is silent"
bash_allows $'cat > notes.txt <<\'EOF\'\nnpx eslint . --suppress-all\nEOF' "bash: a regenerate flag inside a heredoc body is silent"
bash_allows "vendor/bin/phpstan analyse # add --generate-baseline later" "bash: a regenerate flag after a # comment is silent"
bash_allows $'git commit -m "$(cat <<\'EOF\'\nci: stop running --generate-baseline\n\nIt hid new findings.\nEOF\n)"' "bash: a regenerate flag in a \$(cat <<'EOF') commit message is silent"
bash_allows $'git commit -m "ci: lint\n\nStop running --generate-baseline in CI."' "bash: a regenerate flag on a later line of a quoted message is silent"
bash_notes $'docker compose exec -T app sh <<\'EOF\'\nvendor/bin/phpstan analyse --generate-baseline\nEOF' "bash: a regenerate flag in a heredoc a shell reads is a note" --generate-baseline
bash_notes $'cat > notes.txt <<\'EOF\'\nnotes\nEOF\nnpx eslint . --suppress-all' "bash: a regenerate flag after a heredoc terminator is a note" --suppress-all
bash_notes $'# don\'t keep the old baseline\nnpx eslint . --suppress-all' "bash: a quote inside a # comment does not mask the next line" --suppress-all
out=$(CC_CONFIG_GUARD=off fire_bash "npx eslint . --suppress-all")
[ -z "$out" ] && ok "CC_CONFIG_GUARD=off silences the regenerate note" || bad "CC_CONFIG_GUARD=off silences the regenerate note" "$out"

# 0.11.4: the dependency checkers' baselines (deptrac, dependency-cruiser, an ArchUnit freeze store), their configs and their writers.
mkdir -p "$T/dc/archunit_store" "$T/dc/frozen" "$T/dc/config" "$T/dc/src/test/resources" "$T/dc/plain"
for f in deptrac.baseline.yaml deptrac.baseline.yml depfile.baseline.yml depfile.baseline.yaml .dependency-cruiser-known-violations.json \
         archunit_store/stored.rules archunit_store/6fc2fd04-b3ab-44e0-8f78-215c66f2174a frozen/stored.rules frozen/0a1b2c3d config/known.json \
         deptrac.yaml deptrac.php depfile.yaml .dependency-cruiser.cjs .dependency-cruiser.json .importlinter src/test/resources/archunit.properties \
         plain/known.json plain/data.yaml plain/0a1b2c3d; do
  printf 'x\n' > "$T/dc/$f"
done
printf 'deptrac:\n  skip_violations:\n    App\\Billing\\Invoice:\n      - App\\Http\\Request\n' > "$T/dc/config/arch-baseline.yaml"
printf 'x\n' > "$T/dc/config/base.json"; mkdir -p "$T/dc/perf"; printf 'x\n' > "$T/dc/perf/base.json"
printf '{"scripts":{\n"arch":"depcruise src --ignore-known ./config/known.json",\n"arch:base":"depcruise src --baseline config/base.json",\n"bench":"some-bench --baseline perf/base.json"\n}}\n' > "$T/dc/package.json"
for f in deptrac.baseline.yaml deptrac.baseline.yml depfile.baseline.yml depfile.baseline.yaml .dependency-cruiser-known-violations.json \
         archunit_store/stored.rules archunit_store/6fc2fd04-b3ab-44e0-8f78-215c66f2174a frozen/stored.rules; do
  notes "$T/dc/$f" "$f is a note"
done
notes "$T/dc/frozen/0a1b2c3d"       "a violation file beside stored.rules (a store under its configured path) is a note"
notes "$T/dc/config/known.json"     "the file a package.json script passes to --ignore-known is a note"
notes "$T/dc/config/base.json"      "the file a package.json script passes to dependency-cruiser's --baseline is a note"
allows "$T/dc/perf/base.json"       "a file another tool's script passes to --baseline is silent"
out=$(cd "$T/dc" && jq -cn --arg d "$T/dc" '{session_id:"cg",cwd:$d,tool_name:"create_new_file",tool_input:{pathInProject:"config/known.json",text:"x"}}' | "$BASH_BIN" "$HOOK" 2>/dev/null)
is_note "$out" && ok "a relative path walks up to the package.json that names it" || bad "a relative path walks up to the package.json that names it" "${out:-<silent>}"
notes "$T/dc/config/arch-baseline.yaml" "a YAML holding deptrac's skip_violations, whatever its name, is a note"
r=$(fire "$T/dc/deptrac.baseline.yaml" | jq -r '.systemMessage // empty' 2>/dev/null)
case "$r" in *'editing an analyzer baseline (`deptrac.baseline.yaml`)'*) ok "a deptrac baseline is named as an analyzer baseline" ;;
  *) bad "a deptrac baseline is named as an analyzer baseline" "${r:-<silent>}" ;; esac
for f in deptrac.yaml deptrac.php depfile.yaml .dependency-cruiser.cjs .dependency-cruiser.json .importlinter src/test/resources/archunit.properties; do
  out=$(fire "$T/dc/$f" | jq -r '.systemMessage // empty' 2>/dev/null)
  case "$out" in *'editing a lint, type-check or test config'*) ok "$f is a config note" ;; *) bad "$f is a config note" "${out:-<silent>}" ;; esac
done
allows "$T/dc/plain/known.json"     "a JSON of the same name in another directory is silent"
allows "$T/dc/plain/data.yaml"      "a YAML without skip_violations is silent"
allows "$T/dc/plain/0a1b2c3d"       "a file in a directory with no stored.rules is silent"
rm -f "$T/dc/archunit_store/new-uuid"
allows "$T/dc/archunit_store/new-uuid" "a store file that does not exist yet is silent (nothing to weaken)"
ln -s ../.dependency-cruiser-known-violations.json "$T/dc/plain/kv.json"
notes "$T/dc/plain/kv.json"         "a symlink to a known-violations file is a note"
ln -s missing.yaml "$T/dc/plain/gone.yaml"
allows "$T/dc/plain/gone.yaml"      "a dangling symlink is silent"
bash_notes "echo x > ./dc/deptrac.baseline.yaml" "bash: a ./-led baseline target is a note" deptrac.baseline.yaml
bash_notes "echo x > ./dc/config/known.json" "bash: a ./-led target only the package.json walk resolves is a note" known.json
bash_notes "echo x >> $T/dc/archunit_store/stored.rules" "bash: an absolute store target appended to is a note" stored.rules
bash_notes $'cat > dc/depfile.baseline.yml <<\'EOF\'\nskip_violations: {}\nEOF' "bash: a heredoc over a deptrac baseline is a note" depfile.baseline.yml
bash_notes "sed -i 's/a/b/' dc/.dependency-cruiser-known-violations.json" "bash: sed -i on the known violations is a note" .dependency-cruiser-known-violations.json
bash_notes "printf x | tee dc/config/known.json" "bash: tee over the script-named known violations is a note" known.json
bash_allows $'cat > notes.txt <<\'EOF\'\necho x > dc/deptrac.baseline.yaml\nEOF' "bash: a baseline named only inside a heredoc body is silent"
for c in "vendor/bin/deptrac analyse --formatter=baseline" "vendor/bin/deptrac analyse --config-file=deptrac.yaml --formatter baseline" \
         "vendor/bin/deptrac analyse -f baseline -o deptrac.baseline.yaml" "php deptrac.phar analyse depfile.yaml --formatter=baseline --baseline-dump=x.yml"; do
  bash_notes "$c" "bash: $c is a note" --formatter=baseline
done
for c in "npx depcruise src --baseline" "npx dependency-cruiser src test --baseline my-baseline.json" "npx dependency-cruiser@16 src --baseline" "node_modules/.bin/depcruise src --baseline-mode full --baseline"; do
  bash_notes "$c" "bash: $c is a note" --baseline
done
bash_notes "npx depcruise-baseline src test" "bash: depcruise-baseline is a note" depcruise-baseline
for c in "npx depcruise src -T baseline -f known.json" "npx depcruise src --output-type=baseline" "npm run arch -- --output-type baseline" "npx depcruise-fmt -T baseline result.json"; do
  bash_notes "$c" "bash: $c is a note" "--output-type baseline"
done
for c in "mvn test -Darchunit.freeze.refreeze=true" "JAVA_TOOL_OPTIONS=-Darchunit.freeze.refreeze=TRUE ./gradlew test" \
         "JAVA_TOOL_OPTIONS='-Dfile.encoding=UTF-8 -Darchunit.freeze.refreeze=true' ./gradlew test" 'env _JAVA_OPTIONS="-Darchunit.freeze.refreeze=true" mvn test'; do
  bash_notes "$c" "bash: $c is a note" archunit.freeze.refreeze=true
done
bash_notes "mvn test -Darchunit.freeze.store.default.allowStoreCreation=true" "bash: allowing ArchUnit to create its store is a note" archunit.freeze.store.default.allowStoreCreation=true
for c in "npx depcruise src --baseline --baseline-mode shrink-only" "npx depcruise src --baseline-mode=format --baseline" "vendor/bin/deptrac analyse --formatter=table" \
         "npx depcruise src -T err" "mvn test -Darchunit.freeze.refreeze=false" "docker compose exec -T baseline sh -c true" "ktlint -f baseline" \
         "some-linter --baseline" 'git commit -m "stop running deptrac --formatter=baseline"' \
         'git commit -m "JAVA_TOOL_OPTIONS='"'"'-Darchunit.freeze.refreeze=true'"'"' ./gradlew test rewrote the store"' \
         "JAVA_TOOL_OPTIONS='-Darchunit.freeze.refreeze=false' ./gradlew test" \
         $'cat > notes.txt <<\'EOF\'\nnpx depcruise src --baseline\nEOF'; do
  bash_allows "$c" "bash: $(printf '%s' "$c" | head -n 1) is silent"
done
for c in "grep -rn depcruise-baseline ." "which depcruise-baseline" "grep -n deptrac package.json -f baseline.txt"; do
  bash_allows "$c" "bash: $c names a tool outside command position: silent"
done
bash_asks "grep -rn depcruise-baseline .; sed -i s/a/b/ .claude/settings.json" "bash: a tool word outside command position does not hide a settings write" settings.json
bash_asks "mvn test -Darchunit.freeze.refreeze=true; echo {} > .claude/settings.json" "bash: a regenerate before a settings write still asks about the settings" settings.json
bash_notes "npx eslint . --suppress-all; sed -i s/a/b/ tsconfig.json" "bash: a regenerate outranks another config's note" --suppress-all
ln -s .claude/settings.json "$T/settings-link.json"
asks "$T/settings-link.json" "a symlink to a settings file asks like the file it names"

# 0.10.0: the strictness file only adds asks and denies, so creating it is silent; editing an existing one (which can drop a line) asks.
rm -f "$T/.claude/command-guard-strict"
allows "$T/.claude/command-guard-strict" "creating command-guard-strict is silent (it can only add strictness)"
printf 'ask ^npm publish\n' > "$T/.claude/command-guard-strict"
asks "$T/.claude/command-guard-strict" "an Edit of an existing command-guard-strict asks"
out=$(fire "$T/.claude/command-guard-strict" Write)
case "$out" in *'"permissionDecision":"ask"'*"command-guard's strictness file"*) ok "a Write over an existing command-guard-strict asks, naming its kind" ;;
  *) bad "a Write over an existing command-guard-strict asks, naming its kind" "${out:-<silent>}" ;; esac
bash_asks "printf '' > .claude/command-guard-strict" "bash: truncating an existing command-guard-strict asks" command-guard-strict
bash_asks "sed -i '/npm publish/d' .claude/command-guard-strict" "bash: sed -i on an existing command-guard-strict asks" command-guard-strict
printf 'x\n' > "$T/.claude/command-guard-strict.bak"
allows "$T/.claude/command-guard-strict.bak" "a file only named like it is silent"
bash_allows "cat .claude/command-guard-strict" "bash: reading command-guard-strict is silent"
# 0.10.0 review: removing it only loosens, and its deny reason names it, so rm, unlink, mv, git rm and git mv of it ask.
for c in "rm .claude/command-guard-strict" "rm -f ./.claude/command-guard-strict" "sudo rm .claude/command-guard-strict" \
         "unlink .claude/command-guard-strict" "mv .claude/command-guard-strict /tmp/cg-old" "git rm .claude/command-guard-strict" \
         "git -C . mv .claude/command-guard-strict x" "rm '$T/.claude/command-guard-strict'"; do
  bash_asks "$c" "bash: $c asks" command-guard-strict
done
out=$(fire_bash "rm .claude/command-guard-strict" | jq -r '.hookSpecificOutput.permissionDecisionReason // empty' 2>/dev/null)
case "$out" in 'command-guard: removing command-guard'"'"'s strictness file (`command-guard-strict`).'*) ok "the removal ask says removing" ;;
  *) bad "the removal ask says removing" "${out:-<silent>}" ;; esac
for c in "rm .claude/command-guard-strict.bak" "cp .claude/command-guard-strict /tmp/cg-copy" 'echo "rm .claude/command-guard-strict"' \
         'git commit -m "x; rm .claude/command-guard-strict"' $'cat > notes.txt <<\'EOF\'\nrm .claude/command-guard-strict\nEOF' \
         "ls # rm .claude/command-guard-strict"; do
  bash_allows "$c" "bash: $c is silent"
done
# 0.12.0: the other files whose Edit asks are held the same way, and so is what a cp, mv, truncate or redirect puts over one.
printf 'x\n' > "$T/new.json"; printf 'x\n' > "$T/settings.json"; printf 'x\n' > "$T/.claude/settings.json.bak"
for c in "rm .claude/settings.json" "cp /dev/null .claude/settings.json" "cp new.json .claude/settings.json" "mv .claude/settings.json /tmp/cg-old" \
         "git rm .claude/settings.json" "git -C .claude rm settings.json" "truncate -s 0 .claude/settings.json" "cp settings.json .claude/" \
         "cp -t .claude settings.json" "cp <(echo {}) .claude/settings.json" "jq . .claude/settings.json > /tmp/cg-new && mv /tmp/cg-new .claude/settings.json" \
         ": >| .claude/settings.json" "echo {} 1> .claude/settings.json" "rm -f a b c d e f g h 2>/dev/null .claude/settings.json" \
         "if [ -f new.json ]; then rm .claude/settings.json; fi" $'cp new.json .claude/settings.json \\\n && echo ok' 'cp new.json .claude/settings.json ""' \
         "mv .claude/settings.json{,.bak}" "rm .claude/settings.{json,local.json}" "sudo -u bob rm .claude/settings.json" "command -p rm .claude/settings.json" \
         "cp --target-directory .claude settings.json" "cp --target-directory=.claude settings.json" "git rm --cached .claude/settings.json" "env rm .claude/settings.json" \
         "/bin/rm .claude/settings.json" "X=1 rm .claude/settings.json"; do
  bash_asks "$c" "bash: $(printf '%s' "$c" | tr '\n' ' ') asks" settings.json
done
bash_asks "rm .claude/settings.local.json" "bash: rm .claude/settings.local.json asks" settings.local.json
bash_asks "unlink hooks/hooks.json" "bash: removing a hooks manifest asks" hooks.json
bash_asks "cp new.json hooks/hooks.json" "bash: a cp onto a hooks manifest asks" hooks.json
bash_asks "mv hooks/guard.sh /tmp/cg-old" "bash: moving a hook script away asks" guard.sh
bash_asks "rm plugins/x/hooks/lib/util.sh" "bash: removing a script nested under a plugin's hooks/ asks" util.sh
bash_asks "cp new.json .claude/command-guard-strict" "bash: a cp onto command-guard-strict asks" command-guard-strict
bash_asks "cp new.json settings-link.json" "bash: a cp through a link to a settings file asks" settings-link.json
out=$(fire_bash "cp new.json .claude/settings.json" | jq -r '.hookSpecificOutput.permissionDecisionReason // empty' 2>/dev/null)
case "$out" in 'command-guard: replacing a Claude Code settings file (`settings.json`).'*) ok "the ask for a cp onto a file says replacing" ;;
  *) bad "the ask for a cp onto a file says replacing" "${out:-<silent>}" ;; esac
for c in "rm .claude/settings.json.bak" "rm .claude/settings.absent.json" "cp .claude/settings.json /tmp/cg-copy" "cp .claude/settings.json .claude/settings.json.bak" "cp .claude/settings.json{,.bak}" \
         "rm tsconfig.json" "cp new.json tsconfig.json" "mv tsconfig.json /tmp/cg-old" "rm src/hooks/useAuth.js" "rm .git/hooks/pre-commit" \
         "git rm --cached .claude/settings.local.json" "grep rm .claude/settings.json" "diff <(cat new.json) .claude/settings.json" \
         'git commit -m "say \"x\"; rm .claude/settings.json now"' $'cat > notes.txt <<\'EOF\'\nrm .claude/settings.json\nEOF'; do
  bash_allows "$c" "bash: $(printf '%s' "$c" | head -n 1) is silent"
done
# 0.12.0: configs the list lacked; a name is matched whole, so a look-alike is silent.
for f in playwright.config.ts playwright.config.js playwright.config.mjs phpstan.dist.neon tsconfig.app.json pint.json biome.jsonc Jenkinsfile; do
  printf 'x\n' > "$T/$f"; notes "$T/$f" "$f is a note"
done
for f in Jenkinsfile.md playwright.config.helper.ts phpstan.dist.neon.bak tsconfig.app.json.bak src/a.ts; do
  printf 'x\n' > "$T/$f"; allows "$T/$f" "$f is silent"
done

mv "$T/.claude/command-guard-strict" "$T/strict.keep"
bash_allows "rm .claude/command-guard-strict" "bash: removing an absent command-guard-strict is silent"
bash_allows "printf 'ask ^npm publish\\n' > .claude/command-guard-strict" "bash: creating command-guard-strict is silent"
bash_notes "rm .claude/command-guard-strict; sed -i s/a/b/ tsconfig.json" "bash: an absent strict file does not hide a later write" tsconfig.json
mv "$T/strict.keep" "$T/.claude/command-guard-strict"

# 0.10.2: an Edit of pyproject.toml or setup.cfg draws its note (an ask before 0.11.0) only when it touches a lint or test section; a Write or
# Bash write always does.
PY="$T/py"; mkdir -p "$PY"
cat > "$PY/pyproject.toml" <<'EOF'
[build-system]
requires = ["hatchling"]

[project]
name = "demo"
version = "1.2.3"
dependencies = [
  "requests>=2",
]

[tool.ruff]
line-length = 100

[[tool.mypy.overrides]]
module = "x.*"
ignore_errors = false

[tool.pytest.ini_options]
addopts = "-q"
EOF
cat > "$PY/setup.cfg" <<'EOF'
[metadata]
name = demo
version = 1.2.3

[flake8]
max-line-length = 100

[tool:pytest]
addopts = -q

[mypy-x.*]
ignore_errors = False

[coverage:run]
branch = True
EOF
fire_edit() { # tool tool_input-json
  jq -cn --arg c "$PY" --arg t "$1" --argjson i "$2" '{session_id:"cg",cwd:$c,tool_name:$t,tool_input:$i}' | "$BASH_BIN" "$HOOK" 2>/dev/null
}
py_edit() { # want file old new label
  local out; out=$(fire_edit Edit "$(jq -cn --arg f "$PY/$2" --arg o "$3" --arg n "$4" '{file_path:$f,old_string:$o,new_string:$n}')")
  case "$1:$out" in note:*'"systemMessage":"command-guard: noted, not asked'*|silent:) ok "$5" ;; *) bad "$5" "want $1, got: ${out:-<silent>}" ;; esac
}
py_edit silent pyproject.toml 'version = "1.2.3"' 'version = "1.2.4"' "pyproject: a [project] version edit is silent"
py_edit silent pyproject.toml '"requests>=2",' '"requests>=3",' "pyproject: a dependency edit is silent"
py_edit silent pyproject.toml 'requires = ["hatchling"]' 'requires = ["hatchling>=1"]' "pyproject: a [build-system] edit is silent"
py_edit note pyproject.toml 'line-length = 100' 'line-length = 200' "pyproject: a [tool.ruff] edit is a note"
py_edit note pyproject.toml 'ignore_errors = false' 'ignore_errors = true' "pyproject: a [[tool.mypy.overrides]] edit is a note"
py_edit note pyproject.toml 'addopts = "-q"' 'addopts = ""' "pyproject: a [tool.pytest.ini_options] edit is a note"
py_edit note pyproject.toml $'  "requests>=2",\n]' $'  "requests>=2",\n]\n\n[tool.ruff.lint]\nignore = ["E501"]' "pyproject: a [project] edit that adds a lint header is a note"
py_edit note pyproject.toml 'tool.ruff]' 'tool.rufx]' "pyproject: renaming a lint header is a note"
py_edit note pyproject.toml 'not in the file' 'x' "pyproject: an old_string not in the file is a note"
py_edit note pyproject.toml ' = ' '=' "pyproject: an old_string found more than once is a note"
mkdir -p "$PY/root"; printf 'top = 1\n[project]\nname = "x"\n' > "$PY/root/pyproject.toml"
out=$(fire_edit Edit "$(jq -cn --arg f "$PY/root/pyproject.toml" '{file_path:$f,old_string:"top = 1",new_string:"top = 2"}')")
case "$out" in *'"systemMessage":"command-guard: noted, not asked'*) ok "pyproject: an edit above every header (the root table) is a note" ;; *) bad "pyproject: an edit above every header (the root table) is a note" "${out:-<silent>}" ;; esac
py_edit silent setup.cfg 'version = 1.2.3' 'version = 1.2.4' "setup.cfg: a [metadata] edit is silent"
py_edit note setup.cfg 'max-line-length = 100' 'max-line-length = 200' "setup.cfg: a [flake8] edit is a note"
py_edit note setup.cfg 'addopts = -q' 'addopts =' "setup.cfg: a [tool:pytest] edit is a note"
py_edit note setup.cfg 'ignore_errors = False' 'ignore_errors = True' "setup.cfg: a [mypy-x.*] edit is a note"
py_edit note setup.cfg 'branch = True' 'branch = False' "setup.cfg: a [coverage:run] edit is a note"
out=$(fire_edit MultiEdit "$(jq -cn --arg f "$PY/pyproject.toml" '{file_path:$f,edits:[{old_string:"version = \"1.2.3\"",new_string:"version = \"2\""},{old_string:"addopts = \"-q\"",new_string:"addopts = \"\""}]}')")
case "$out" in *'"systemMessage":"command-guard: noted, not asked'*) ok "pyproject: a MultiEdit with one lint edit is a note" ;; *) bad "pyproject: a MultiEdit with one lint edit is a note" "${out:-<silent>}" ;; esac
out=$(fire_edit MultiEdit "$(jq -cn --arg f "$PY/pyproject.toml" '{file_path:$f,edits:[{old_string:"version = \"1.2.3\"",new_string:"version = \"2\""},{old_string:"name = \"demo\"",new_string:"name = \"demo2\""}]}')")
[ -z "$out" ] && ok "pyproject: a MultiEdit only in [project] is silent" || bad "pyproject: a MultiEdit only in [project] is silent" "$out"
out=$(fire_edit Write "$(jq -cn --arg f "$PY/pyproject.toml" '{file_path:$f,content:"x"}')")
case "$out" in *'"systemMessage":"command-guard: noted, not asked'*) ok "pyproject: a whole-file Write still is a note" ;; *) bad "pyproject: a whole-file Write still is a note" "${out:-<silent>}" ;; esac
out=$(jq -cn --arg c "$PY" '{session_id:"cg",cwd:$c,tool_name:"Bash",tool_input:{command:"sed -i s/1.2.3/1.2.4/ pyproject.toml"}}' | "$BASH_BIN" "$HOOK" 2>/dev/null)
case "$out" in *'"systemMessage":"command-guard: noted, not asked'*) ok "pyproject: a Bash sed -i still is a note" ;; *) bad "pyproject: a Bash sed -i still is a note" "${out:-<silent>}" ;; esac

printf '\n[tool.importlinter]\nroot_package = "demo"\n' >> "$PY/pyproject.toml"
printf '\n[importlinter:contract:layers]\nname = Layers\n' >> "$PY/setup.cfg"
py_edit note pyproject.toml 'root_package = "demo"' 'root_package = "demo2"' "pyproject: a [tool.importlinter] edit is a note"
py_edit note setup.cfg 'name = Layers' 'name = None' "setup.cfg: an [importlinter:contract:…] edit is a note"

printf '{}\n' > "$T/.claude-plugin-marker-absent"
mkdir -p "$T/.claude-plugin" && printf '{"plugins":[]}\n' > "$T/.claude-plugin/marketplace.json"
out=$(fire "$T/.claude/settings.json")
[ -z "$out" ] && ok "silent inside a marketplace repo (it edits these files as its product)" \
  || bad "silent inside a marketplace repo" "asked anyway: $out"
out=$(fire_bash "vendor/bin/phpstan analyse --generate-baseline")
[ -z "$out" ] && ok "a regenerate is silent inside a marketplace repo" || bad "a regenerate is silent inside a marketplace repo" "$out"
rm -rf "$T/.claude-plugin"

out=$(python3 -c "
import json
print(json.dumps({'session_id':'cg','cwd':'$T','tool_name':'Edit','tool_input':{'file_path':'$T/.claude/settings.json','old_string':'a','new_string':'b'}}))
" | CC_CONFIG_GUARD=off "$BASH_BIN" "$HOOK" 2>/dev/null)
[ -z "$out" ] && ok "CC_CONFIG_GUARD=off silences it" || bad "CC_CONFIG_GUARD=off silences it" "$out"

for v in off deny-only DENY-ONLY Off; do
  out=$(python3 -c "
import json
print(json.dumps({'session_id':'cg','cwd':'$T','tool_name':'Edit','tool_input':{'file_path':'$T/.claude/settings.json','old_string':'a','new_string':'b'}}))
" | CLAUDE_DESTRUCTIVE_GUARD="$v" "$BASH_BIN" "$HOOK" 2>/dev/null)
  [ -z "$out" ] && ok "CLAUDE_DESTRUCTIVE_GUARD=$v silences config-guard" \
    || bad "CLAUDE_DESTRUCTIVE_GUARD=$v silences config-guard" "$out"
done
out=$(python3 -c "
import json
print(json.dumps({'session_id':'cg','cwd':'$T','tool_name':'Edit','tool_input':{'file_path':'$T/.claude/settings.json','old_string':'a','new_string':'b'}}))
" | CLAUDE_DESTRUCTIVE_GUARD=ask "$BASH_BIN" "$HOOK" 2>/dev/null)
[ -n "$out" ] && ok "CLAUDE_DESTRUCTIVE_GUARD=ask leaves config-guard running" \
  || bad "CLAUDE_DESTRUCTIVE_GUARD=ask leaves config-guard running" "silenced"

out=$(printf 'garbage' | "$BASH_BIN" "$HOOK" 2>/dev/null); rc=$?
[ "$rc" -eq 0 ] && [ -z "$out" ] && ok "fail-open on malformed input" || bad "fail-open on malformed input" "rc=$rc"
out=$(fire "$T/.claude/settings.json" Bash)
[ -z "$out" ] && ok "a Bash payload with no command is silent" || bad "a Bash payload with no command is silent" "$out"

# The entry run as the host runs it (/bin/sh -c, the root in the env) on a copy whose shebang names no interpreter:
# on a host without /bin/bash (NixOS) the path form errored and the ask never came.
HJ="$(dirname "$HOOK")/hooks.json"
SB="$T/noshebang"; mkdir -p "$SB/hooks"
{ printf '#!/nonexistent/bash\n'; tail -n +2 "$HOOK"; } > "$SB/hooks/config-guard.sh"; chmod +x "$SB/hooks/config-guard.sh"
n=0
while IFS= read -r c; do
  n=$((n+1))
  out=$(python3 -c "
import json,sys
print(json.dumps({'session_id':'cg','cwd':sys.argv[1],'tool_name':'Edit',
  'tool_input':{'file_path':sys.argv[1]+'/.claude/settings.json','old_string':'a','new_string':'b'}}))
" "$T" | CLAUDE_PLUGIN_ROOT="$SB" /bin/sh -c "$c" 2>/dev/null)
  case "$out" in *'"permissionDecision":"ask"'*) ok "hooks.json starts config-guard.sh through PATH bash, not its shebang" ;;
    *) bad "hooks.json starts config-guard.sh through PATH bash, not its shebang" "got: ${out:-<silent>} command=$c" ;; esac
done < <(jq -r '.hooks.PreToolUse[].hooks[] | select(.command | test("config-guard\\.sh")) | .command' "$HJ" 2>/dev/null)
[ "$n" -gt 0 ] || bad "hooks.json registers config-guard.sh" "no entry found in $HJ"
for t in Bash Write Edit MultiEdit NotebookEdit; do
  jq -e --arg t "$t" 'any(.hooks.PreToolUse[] | select(any(.hooks[]; .command | test("config-guard\\.sh"))); .matcher as $m | $t | test("^(" + $m + ")$"))' "$HJ" >/dev/null 2>&1 \
    && ok "hooks.json starts config-guard.sh for $t" || bad "hooks.json starts config-guard.sh for $t" "its matcher does not select $t"
done

printf '\n%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ] || exit 1
