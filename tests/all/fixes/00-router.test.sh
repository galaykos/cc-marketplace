#!/usr/bin/env bash
# The file nudge, the shell nudge and the session-start list of ccm-guard: which file, command or project draws which skill, and which draws none.
. "$(dirname "$0")/setup.sh"

# route <project> <file>: what the file nudge says after an edit, in the session named by S; a skill is named once per session.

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

miss=""
for c in 'npm i react' 'npm install -D vitest' 'npm install --save-dev @types/node' 'pnpm add zod' 'yarn upgrade' 'composer require laravel/horizon' 'bun add hono'; do case "$(ran "$c")" in *package-hygiene*) ;; *) miss="$miss[silent: $c]" ;; esac; done
for c in 'npm install' 'npm install 2>&1 | tail -20' 'npm i > log' 'npm install --prefix apps/web' 'npm install # deps' 'npm ci' 'npm run update-docs'; do case "$(ran "$c")" in *package-hygiene*) miss="$miss[spoke: $c]" ;; esac; done
[ -z "$miss" ] && ok || bad "adding a package draws package hygiene, a bare install does not" "$miss"

primes "a Go service with compose, Terraform, SQL and tests" "$g" docker-best-practices devops-practices sql-best-practices testing-best-practices
primes "an MUI app" "$m" mui-best-practices a11y-audit package-hygiene
primes "a workspace app" "$w" nextjs-best-practices
v=$(new vue); put "$v/package.json" '{"dependencies":{"vue":"3.5.0","primevue":"4.0.0"}}'; put "$v/src/App.vue" '<template/>\n'; primes "a PrimeVue app" "$v" a11y-audit component-libraries
q=$(new express); put "$q/package.json" '{"dependencies":{"express":"5.0.0"}}'; put "$q/node_modules/jasmine-x/spec/a.js" 'x\n'; put "$q/node_modules/vue-x/Comp.vue" '<template/>\n'; put "$q/node_modules/vue-x/x.tf" 'x\n'
primes "what sits in node_modules is not the project" "$q" package-hygiene -a11y-audit -devops-practices -testing-best-practices
for d in "$m" "$(new empty)"; do out=$(prime "$d"); case "$out" in *'a question or a plan included, load that skill before you answer.'*) ok ;; *) bad "a session starts with the rule for questions" "$out" ;; esac; done

finish
