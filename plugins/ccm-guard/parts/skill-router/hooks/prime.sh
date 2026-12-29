#!/bin/bash
# SessionStart: prints one line naming, as plugin:skill, the skills whose sr_repo_skills rows hold at the project root, filtered to installed plugins, and one more naming any the project shadows in .claude/skills/. Sourced (subagent-skills.sh), it only defines functions. Fails open.
# Misses a MariaDB outside an image line of a compose file, a workspace outside apps/ and packages/, a workspace's own components.json, and a shadowing skill in ~/.claude/skills.
# Why, limits, history: rationale/derivations/plugin-skill-router.md § plugins/skill-router/hooks/prime.sh

# Shared block templates/blocks/state-root.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/state-root.md
# cc_state_root <cwd> prints the root that holds hook state: the git toplevel above <cwd>, else
# CLAUDE_PROJECT_DIR when <cwd> is under it, else <cwd>. A <cwd> that no longer exists: no output, status 1.
# --show-cdup, not --show-toplevel: git resolves a symlinked /tmp there, breaking the caller's path-prefix compares. A <cwd> that is a link into
# a work tree: the parent of <cwd> that is git's toplevel, as <cwd> spells it, else (a link from outside it) its real path.
cc_state_root() {
  [ -n "$1" ] && [ -d "$1" ] || return 1
  local up top d pd="${CLAUDE_PROJECT_DIR:-}"; pd="${pd%/}"
  if up=$(git -C "$1" rev-parse --show-cdup 2>/dev/null); then
    [ -n "$up" ] || { printf '%s\n' "$1"; return 0; }
    if top=$(CDPATH= cd -- "$1/$up" 2>/dev/null && pwd); then
      # The shell's .. leaves a link by the link's own path, git's by the directory it names.
      if ! [ "$top" -ef "$1/$up" ]; then
        d="$1"
        while [[ "$d" == ?*/* ]]; do
          d="${d%/*}"
          [ "$d" -ef "$1/$up" ] && { printf '%s\n' "$d"; return 0; }
        done
        top=$(CDPATH= cd -P -- "$1/$up" 2>/dev/null && pwd -P) || top="$1"
      fi
      printf '%s\n' "$top"; return 0
    fi
  fi
  if [ -n "$pd" ] && [ -d "$pd" ]; then
    case "$1/" in "$pd"/*) printf '%s\n' "$pd"; return 0 ;; esac
  fi
  printf '%s\n' "$1"
}

has()     { find "$SR_ROOT" -maxdepth 3 \( -name node_modules -o -name vendor -o -name .git \) -prune -o -name "$1" -print -quit 2>/dev/null | grep -q . ; }
has_dir() { find "$SR_ROOT" -maxdepth 3 \( -name node_modules -o -name vendor -o -name .git \) -prune -o -type d -name "$1" -print -quit 2>/dev/null | grep -q . ; }
dep() { # $1 manifest at SR_ROOT or in an apps/ or packages/ workspace, $2 ERE
  grep -qsE "$2" "$SR_ROOT/$1" "$SR_ROOT"/apps/*/"$1" "$SR_ROOT"/packages/*/"$1"
}

# sr_repo_skills <project-root> calls the caller's `add <skill> <owning_plugin>` per row whose evidence holds; the rows stay here, where pc_prime_coverage and validate.sh read them by path, mirroring coding-entry's skill-map.md.
sr_repo_skills() {
  SR_ROOT="$1"
  [ -f "$SR_ROOT/composer.json" ] && add package-hygiene ccm-code
  [ -f "$SR_ROOT/package.json" ]  && add package-hygiene ccm-code
  if has '*.sql' || has_dir migrations || has '*.prisma' || has_dir alembic || [ -d "$SR_ROOT/db/migrate" ]; then add sql-best-practices ccm-code; fi
  if has '*.tsx' || has '*.jsx' || has '*.vue' || has '*.svelte' || has '*.astro' || [ -d "$SR_ROOT/resources/views" ] || [ -d "$SR_ROOT/app/views" ] || dep package.json '"(react|vue|svelte|astro)"'; then add a11y-audit ccm-design; fi

  if dep composer.json '"laravel/framework"'; then add laravel-best-practices ccm-code
  fi
  { dep composer.json '"inertiajs/inertia-laravel"' || dep package.json '"@inertiajs/'; } \
    && add inertia-best-practices ccm-code

  if dep package.json '"react-native"'; then add react-native-best-practices ccm-code
  fi

  if dep package.json '"next"'; then add nextjs-best-practices ccm-code
  fi
  if dep package.json '"vite"'; then add vite-best-practices ccm-code
  fi

  if dep package.json '"tailwindcss"' || has 'tailwind.config.*'; then
    add tailwind-best-practices ccm-design
  fi
  [ -f "$SR_ROOT/components.json" ] && add shadcn-best-practices ccm-design
  if has 'Dockerfile*' || has 'docker-compose*.yml' || has 'compose*.yml' || has 'docker-compose*.yaml' || has 'compose*.yaml'; then add docker-best-practices ccm-code; fi
  if [ -d "$SR_ROOT/.github/workflows" ] || [ -f "$SR_ROOT/.gitlab-ci.yml" ] || [ -f "$SR_ROOT/Jenkinsfile" ] || [ -d "$SR_ROOT/.circleci" ] || has '*.tf' || has Chart.yaml; then add devops-practices ccm-code; fi
  { dep docker-compose.yml 'image:[[:space:]]*"?[a-z0-9./-]*mariadb' \
    || dep docker-compose.yaml 'image:[[:space:]]*"?[a-z0-9./-]*mariadb' \
    || dep compose.yaml 'image:[[:space:]]*"?[a-z0-9./-]*mariadb' \
    || dep compose.yml 'image:[[:space:]]*"?[a-z0-9./-]*mariadb'; } \
    && add mariadb-best-practices ccm-code
  if has_dir tests || has_dir __tests__ || has_dir spec || has '*.test.*' || has '*.spec.*' || has '*_test.go' || has 'test_*.py'; then add testing-best-practices ccm-work; fi
  dep package.json '"@mui/material"' && add mui-best-practices ccm-design
  dep package.json '"(primereact|@primereact/[a-z-]+)"' && add primereact-best-practices ccm-design
  dep package.json '"@astryxdesign/' && add astryx-best-practices ccm-design
  dep package.json '"(antd|@mantine/core|@chakra-ui/react|@heroui/react|primevue|vuetify|element-plus|naive-ui|quasar|@nuxt/ui)"' && add component-libraries ccm-design
  return 0
}

# Sourced (subagent-skills.sh): stop here, with the functions defined and stdin untouched.
[ "${BASH_SOURCE[0]}" = "$0" ] || return 0

{
  input=$(cat)
  command -v jq >/dev/null 2>&1 || exit 0
  cwd=$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null) || exit 0
  [ -n "$cwd" ] || exit 0
  [ -d "$cwd" ] || exit 0
  root=$(cc_state_root "$cwd") || exit 0

  PLUGINS_DIR=""; PLUGIN_LAYOUT="flat"
  . "$(dirname "$0")/plugins-dir.sh" 2>/dev/null
  command -v pr_resolve_plugins_dir >/dev/null 2>&1 && pr_resolve_plugins_dir
  installed() { # $1 owning_plugin — include-if-uncertain
    command -v pr_plugin_installed >/dev/null 2>&1 || return 0
    pr_plugin_installed "$1"
  }

  # Qualified names: a bare Skill(name) loads a project's own .claude/skills copy of the same name, so a shadowed name draws one more line.
  skills=""; shadowed=""; guides=""
  add() { # $1 skill, $2 owning_plugin
    installed "$2" || return 0
    local f=""
    command -v pr_skill_file >/dev/null 2>&1 && f=$(pr_skill_file "$(pr_plugin_root "$2")" "$1")
    case "$f" in */guide.md) guides="$guides, $f"; set -- "$(pr_guide_host "$f")" "$2" ;; esac
    case " $skills " in *" $2:$1 "*) return 0 ;; esac
    skills="$skills $2:$1"
    [ -f "$root/.claude/skills/$1/SKILL.md" ] && shadowed="$shadowed, $1"
  }
  sr_repo_skills "$root"

  skills="${skills# }"
  more="when a description names the situation of a request, a question or a plan included, load that skill before you answer."
  [ -n "$skills" ] || { installed ccm-work || installed ccm-design || installed ccm-code; } || exit 0
  [ -n "$skills" ] || { printf '[ccm-guard] Check the skill list: %s\n' "$more"; exit 0; }
  csv=$(printf '%s' "$skills" | tr ' ' ',' | sed 's/,/, /g')
  printf '[ccm-guard] Skills that match this repo: %s. Load each one before you work on what it covers. The skill list holds more: %s\n' "$csv" "$more"
  [ -z "$guides" ] || printf '[ccm-guard] Read these guides too, for the same reason: %s\n' "${guides#, }"
  [ -z "$shadowed" ] || printf '[ccm-guard] Load %s by the plugin:skill name above: a bare name loads the project copy in .claude/skills instead.\n' "${shadowed#, }"
} 2>/dev/null
exit 0
