#!/usr/bin/env bash
# ccm-edits-tests.sh — checks the fixes only the ccm-* build has (scripts/ccm-edits/*.txt): how the build applies them, then one check per script or hook fix from scripts/ccm-edits/tests/*.sh against a fresh build.
# Misses: text-only edits (the build's own checks read them), whether a description triggers, and Chrome, Node or ffmpeg cases on a machine without them.
set -u
cd "$(dirname "$0")/../.." || exit 2
unset CLAUDE_PROJECT_DIR CLAUDE_PLUGIN_ROOT CLAUDE_PLUGIN_DATA CLAUDE_CODE_SESSION_ID
for tool in jq git python3 node; do command -v "$tool" >/dev/null 2>&1 || { echo "FAIL: $tool not on PATH"; exit 1; }; done
REPO=$PWD
T=$(mktemp -d) || exit 2
# The guards treat a path under the temp root as scratch, so the project sits elsewhere.
mkdir -p "$HOME/.cache" && P=$(mktemp -d "$HOME/.cache/ccm-edits.XXXXXX") || exit 2
trap 'rm -rf "${T:?}" "${P:?}"' EXIT
git -C "$P" init -q
pass=0; fail=0
ok() { pass=$((pass + 1)); }
bad() { fail=$((fail + 1)); printf 'FAIL %s: %s\n' "$1" "$(printf '%s' "$2" | head -c 600)"; }

out=$(python3 scripts/build-ccm.py --out "$T/ccm" 2>&1) || { echo "FAIL build: $out"; exit 1; }
work=$T/ccm/ccm-work code=$T/ccm/ccm-code design=$T/ccm/ccm-design guard=$T/ccm/ccm-guard updater=$T/ccm/ccm-updater

# refused <name> <reason> <edits text>: a build with these edits stops and says why.
refused() {
  local say; mkdir -p "$T/edits"; printf '%s\n' "$3" > "$T/edits/x.txt"
  say=$(python3 scripts/build-ccm.py --edits "$T/edits" --out "$T/refused" 2>&1) && { bad "$1" "it built"; return; }
  case "$say" in *"$2"*) ok ;; *) bad "$1" "$say" ;; esac
}
at='@@ ccm-guard/skills/straight-talk/SKILL.md'
refused "an edit whose old text is gone stops the build" 'the old text is there 0 times' "$at"$'\n<old>\nno such words here\n<new>\nx\n<end>'
refused "an edit whose old text is ambiguous stops the build" 'times: ' "$at"$'\n<old>\nthe\n<new>\nx\n<end>'
refused "a block without an end stops the build" 'has no <end>' "$at"$'\n<old>\nthe\n<new>\nx'
refused "text outside a block stops the build" 'is outside a block' "$at"$'\nstray words'
refused "an edit to a file that is not built stops the build" 'the old text is there 0 times' $'@@ ccm-guard/skills/gone/SKILL.md\n<old>\nx\n<new>\ny\n<end>'

# route <project> <file>: what the file nudge says after an edit, in the session named by S; a skill is named once per session.
S=one
route() {
  jq -cn --arg d "$1" --arg f "$1/$2" --arg s "$S" '{session_id:$s,transcript_path:($d+"/"+$s+".jsonl"),cwd:$d,hook_event_name:"PostToolUse",tool_name:"Edit",tool_input:{file_path:$f,old_string:"a",new_string:"b"},tool_response:{success:true}}' \
    | CLAUDE_PLUGIN_ROOT="$guard/parts/skill-router" CLAUDE_PROJECT_DIR="$1" bash "$guard/parts/skill-router/hooks/route.sh" 2>&1
}
said() { # <name> <project> <file> <wanted> [<unwanted>]
  local out; out=$(route "$2" "$3"); case "$out" in *"$4"*) ;; *) bad "$1" "$out"; return ;; esac
  [ -n "${5:-}" ] && case "$out" in *"$5"*) bad "$1" "$out"; return ;; esac
  ok
}
new() { mkdir -p "$P/$1" && git -C "$P/$1" init -q; printf '%s' "$P/$1"; }
put() { mkdir -p "$(dirname "$1")"; printf '%b' "$2" > "$1"; }

m=$(new mui); put "$m/package.json" '{"dependencies":{"@mui/material":"7.0.0","react":"19.0.0"}}'; put "$m/src/Grid.tsx" 'import { Box } from "@mui/material"\nexport const G = () => <Box/>\n'
said "a manifest that lists MUI draws package hygiene, not the MUI guide" "$m" package.json package-hygiene mui-best-practices
said "a component that imports MUI draws the MUI guide" "$m" src/Grid.tsx mui-best-practices
g=$(new golang); put "$g/go.mod" 'module x\n'; put "$g/q.sql" 'select 1;\n'; put "$g/compose.yaml" 'services:\n  db:\n    image: postgres:18\n'
said "a Postgres project draws the SQL skill without the MariaDB guide" "$g" q.sql sql-best-practices mariadb
said "compose.yaml draws the Docker skill" "$g" compose.yaml docker-best-practices
put "$g/main.tf" 'resource "x" "y" {}\n'; put "$g/.gitlab-ci.yml" 'build: {}\n'
said "Terraform draws the DevOps skill" "$g" main.tf devops-practices
S=two said "GitLab CI draws the DevOps skill" "$g" .gitlab-ci.yml devops-practices
put "$g/store_test.go" 'package x\n'; said "a Go test draws the testing skill" "$g" store_test.go testing-best-practices
put "$g/src/admin/service.py" 'x = 1\n'; out=$(route "$g" src/admin/service.py); case "$out" in *information-design*) bad "a script under admin/ is no dense screen" "$out" ;; *) ok ;; esac
w=$(new workspace); put "$w/package.json" '{"private":true}'; put "$w/apps/web/package.json" '{"dependencies":{"next":"16.0.0"}}'; put "$w/apps/web/app/page.tsx" 'export default () => null\n'
said "a workspace app draws its own stack's skill" "$w" apps/web/app/page.tsx nextjs-best-practices

# silent_on <name> <project> <file>...: a new session per file, and none of them draws the skill named by the first word.
silent_on() { local name=$1 d=$2 skill=$3 f out miss=""; shift 3; for f in "$@"; do put "$d/$f" 'x: 1\n'; out=$(S="s-$f" route "$d" "$f"); case "$out" in *"$skill"*) miss="$miss $f" ;; esac; done; [ -z "$miss" ] && ok || bad "$name" "$miss"; }
draws() { local name=$1 d=$2 skill=$3 f out miss=""; shift 3; for f in "$@"; do [ -f "$d/$f" ] || put "$d/$f" 'x: 1\n'; out=$(S="s-$f" route "$d" "$f"); case "$out" in *"$skill"*) ;; *) miss="$miss $f" ;; esac; done; [ -z "$miss" ] && ok || bad "$name" "$miss"; }
put "$g/k8s/app.yaml" 'apiVersion: v1\nkind: Deployment\n'
draws "infrastructure files draw the DevOps skill" "$g" devops-practices Jenkinsfile bitbucket-pipelines.yml azure-pipelines.yml .circleci/config.yml .github/workflows/ci.yml charts/api/values.yaml charts/api/templates/svc.tpl k8s/app.yaml
silent_on "their neighbours do not" "$g" devops-practices src/workflows/order.ts src/charts/bar.yaml config/app.yaml
draws "container files draw the Docker skill" "$g" docker-best-practices docker-compose.prod.yaml api.Dockerfile Containerfile
silent_on "composer.yaml is no compose file" "$g" docker-best-practices config/composer.yaml
draws "schema files draw the SQL skill" "$g" sql-best-practices schema.prisma db/migrate/1_a.rb alembic/versions/a.py
draws "API contracts draw the API skill" "$g" api-design schema.gql openapi.json swagger.yaml
draws "tests of any stack draw the testing skill" "$g" testing-best-practices src/__tests__/x.js test_models.py models_test.py order_spec.rb login.cy.ts login.e2e.ts playwright.config.ts vitest.config.ts jest.config.js
silent_on "a Welsh locale file is no test" "$g" testing-best-practices lang/messages.cy.json
x=$(new next); put "$x/package.json" '{"dependencies":{"next":"16.0.0","tailwindcss":"4"}}'; put "$x/components.json" '{"aliases":{"ui":"@/components/ui"}}'
put "$x/components/ui/button.tsx" 'import { Slot } from "@radix-ui/react-slot"\n'; put "$x/components/Card.test.tsx" 'import { test } from "vitest"\n'
S=button said "a shadcn component draws shadcn, not the library skill" "$x" components/ui/button.tsx shadcn-best-practices component-libraries
S=test said "a component test draws the testing skill at once" "$x" components/Card.test.tsx testing-best-practices
draws "the pages router draws Next.js and the API skill" "$x" nextjs-best-practices pages/index.tsx
draws "a pages/api route draws the API skill" "$x" api-design pages/api/order.ts
i=$(new inertia); put "$i/package.json" '{"dependencies":{"@inertiajs/react":"3.0.0"}}'; silent_on "an Inertia page folder named api is no endpoint" "$i" api-design resources/js/Pages/api/x.ts
e=$(new expo); put "$e/package.json" '{"dependencies":{"expo":"58.0.0","react-native":"0.88.0"}}'; draws "Expo and Metro config and jsx screens draw React Native" "$e" react-native-best-practices app.json metro.config.js src/Home.jsx

# ran <command>: what the nudge says after a shell command.
ran() { jq -cn --arg d "$g" --arg c "$1" '{session_id:("c"+$c),transcript_path:($d+"/"+($c|@base64)+".jsonl"),cwd:$d,hook_event_name:"PostToolUse",tool_name:"Bash",tool_input:{command:$c},tool_response:{stdout:"",stderr:"",interrupted:false}}' | CLAUDE_PLUGIN_ROOT="$guard/parts/skill-router" CLAUDE_PROJECT_DIR="$g" bash "$guard/parts/skill-router/hooks/route.sh" 2>&1; }
miss=""
for c in 'npm i react' 'npm install -D vitest' 'npm install --save-dev @types/node' 'pnpm add zod' 'yarn upgrade' 'composer require laravel/horizon' 'bun add hono'; do case "$(ran "$c")" in *package-hygiene*) ;; *) miss="$miss[silent: $c]" ;; esac; done
for c in 'npm install' 'npm install 2>&1 | tail -20' 'npm i > log' 'npm install --prefix apps/web' 'npm install # deps' 'npm ci' 'npm run update-docs'; do case "$(ran "$c")" in *package-hygiene*) miss="$miss[spoke: $c]" ;; esac; done
[ -z "$miss" ] && ok || bad "adding a package draws package hygiene, a bare install does not" "$miss"

prime() { jq -cn --arg d "$1" '{session_id:"p",cwd:$d,source:"startup",hook_event_name:"SessionStart"}' | CLAUDE_PLUGIN_ROOT="$guard/parts/skill-router" CLAUDE_PROJECT_DIR="$1" bash "$guard/parts/skill-router/hooks/prime.sh" 2>&1; }
primes() { local name=$1 d=$2 out s miss=""; shift 2; out=$(prime "$d"); for s in "$@"; do case "$s" in -*) case "$out" in *"${s#-}"*) miss="$miss $s" ;; esac ;; *) case "$out" in *"$s"*) ;; *) miss="$miss $s" ;; esac ;; esac; done; [ -z "$miss" ] && ok || bad "$name" "$miss in $out"; }
primes "a Go service with compose, Terraform, SQL and tests" "$g" docker-best-practices devops-practices sql-best-practices testing-best-practices
primes "an MUI app" "$m" mui-best-practices a11y-audit package-hygiene
primes "a workspace app" "$w" nextjs-best-practices
v=$(new vue); put "$v/package.json" '{"dependencies":{"vue":"3.5.0","primevue":"4.0.0"}}'; put "$v/src/App.vue" '<template/>\n'; primes "a PrimeVue app" "$v" a11y-audit component-libraries
q=$(new express); put "$q/package.json" '{"dependencies":{"express":"5.0.0"}}'; put "$q/node_modules/jasmine-x/spec/a.js" 'x\n'; put "$q/node_modules/vue-x/Comp.vue" '<template/>\n'; put "$q/node_modules/vue-x/x.tf" 'x\n'
primes "what sits in node_modules is not the project" "$q" package-hygiene -a11y-audit -devops-practices -testing-best-practices
for d in "$m" "$(new empty)"; do out=$(prime "$d"); case "$out" in *'a question or a plan included, load that skill before you answer.'*) ok ;; *) bad "a session starts with the rule for questions" "$out" ;; esac; done

for t in "$REPO"/scripts/ccm-edits/tests/*.sh; do before=$((pass + fail)); . "$t"; [ $((pass + fail)) -gt "$before" ] || bad "${t##*/}" "it ran no check"; cd "$REPO" || exit 2; done

printf '\n%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
