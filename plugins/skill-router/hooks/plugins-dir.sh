# plugins-dir.sh — sourced, never run, by route.sh, prime.sh and subagent-skills.sh: resolves the installed-plugins root from CLAUDE_PLUGIN_ROOT under a flat (<plugins>/<plugin>) or versioned (<marketplace>/<plugin>/<version>) layout, and which plugins there are installed and enabled.
# Misses server-managed settings and managed-settings.d (a plugin enabled only there is filtered out once another layer enables any plugin); pr_plugin_root's version is the highest it can order, not necessarily the one Claude Code loaded.
# Why, limits, history: rationale/derivations/plugin-skill-router.md § plugins/skill-router/hooks/plugins-dir.sh

# Sets PLUGINS_DIR (empty when undeterminable) and PLUGIN_LAYOUT (flat|versioned).
pr_resolve_plugins_dir() {
  PLUGINS_DIR=""
  PLUGIN_LAYOUT="flat"
  [ -n "${CLAUDE_PLUGIN_ROOT:-}" ] || return 0

  local self parent
  self=$(basename "$CLAUDE_PLUGIN_ROOT" 2>/dev/null) || return 0
  case "$self" in
    [0-9]*|v[0-9]*)
      # A version carries only digits, dots and `v`, so a plugin named `2fa-helper` stays on the flat branch.
      case "$self" in
        *[!0-9.v]*) ;;
        *) PLUGIN_LAYOUT="versioned" ;;
      esac
      ;;
  esac

  if [ "$PLUGIN_LAYOUT" = "versioned" ]; then
    parent=$(dirname "$CLAUDE_PLUGIN_ROOT" 2>/dev/null) || return 0
    PLUGINS_DIR=$(dirname "$parent" 2>/dev/null) || PLUGINS_DIR=""
  else
    PLUGINS_DIR=$(dirname "$CLAUDE_PLUGIN_ROOT" 2>/dev/null) || PLUGINS_DIR=""
  fi

  [ -n "$PLUGINS_DIR" ] && [ -d "$PLUGINS_DIR" ] || PLUGINS_DIR=""
  pr_load_enabled
  return 0
}

# Sets PR_ENABLED and PR_DISABLED, bare names, from the enabledPlugins of every settings file: managed beats local beats project beats user, per name@marketplace; a name is on when any of its marketplaces is. Both empty (filters nothing) when unreadable.
pr_load_enabled() {
  PR_ENABLED=""; PR_DISABLED=""
  command -v jq >/dev/null 2>&1 || return 0

  local f all top main cfg="${CLAUDE_CONFIG_DIR:-$HOME/.claude}" proj="${CLAUDE_PROJECT_DIR:-.}"
  cfg="${cfg%/}"
  # The settings govern only a PLUGINS_DIR under <config>: a scratch, vendored or second-marketplace tree keeps every plugin.
  case "${PLUGINS_DIR:-}/" in "$cfg"/*) ;; *) return 0 ;; esac

  # The host reads settings.local.json at the git toplevel and in a worktree's main checkout too (CLI 2.1.341).
  top=$(git -C "$proj" rev-parse --show-toplevel 2>/dev/null) || top=$proj
  main=$(CDPATH= cd -- "$proj" 2>/dev/null && f=$(git rev-parse --git-common-dir 2>/dev/null) && CDPATH= cd -- "$f/.." 2>/dev/null && pwd -P) || main=$top

  all=$(
    { printf '%s\n' "$cfg/settings.json" "$proj/.claude/settings.json" "$main/.claude/settings.local.json" "$top/.claude/settings.local.json" "$proj/.claude/settings.local.json"; pr_managed_settings; } |
      while IFS= read -r f; do
        [ -f "$f" ] && jq -c '.enabledPlugins? | objects' "$f" 2>/dev/null
      done |
      jq -rs 'add // {} | to_entries | map({n: (.key | split("@")[0] // ""), on: (.value != false)} | select(.n != ""))
        | group_by(.n)[] | (if any(.[]; .on) then "+" else "-" end) + .[0].n' 2>/dev/null
  )
  PR_ENABLED=$(printf '%s\n' "$all" | sed -n 's/^+//p')
  PR_DISABLED=$(printf '%s\n' "$all" | sed -n 's/^-//p')
  return 0
}

# Where the host reads managed settings: the Linux path, then the macOS one.
pr_managed_settings() {
  printf '%s\n' /etc/claude-code/managed-settings.json '/Library/Application Support/ClaudeCode/managed-settings.json'
}

# $1 plugin name → 0 when the plugin is enabled OR enablement is undeterminable; one turned off is never undeterminable.
pr_is_enabled() {
  if [ -n "${PR_DISABLED:-}" ]; then
    printf '%s\n' "$PR_DISABLED" | grep -qxF -- "$1" && return 1
  fi
  [ -n "${PR_ENABLED:-}" ] || return 0
  printf '%s\n' "$PR_ENABLED" | grep -qxF -- "$1"
}

# $1 owning_plugin → 0 when the plugin is installed OR the layout is unknown.
pr_plugin_installed() {
  [ -z "${PLUGINS_DIR:-}" ] && return 0
  [ -d "$PLUGINS_DIR/$1" ] || return 1
  pr_is_enabled "$1" || return 1
  return 0
}

# $1 owning_plugin → prints its content root (holding skills/, commands/, agents/), or nothing; versioned, one level below the plugin dir.
pr_plugin_root() {
  [ -n "${PLUGINS_DIR:-}" ] || return 0
  local base="$PLUGINS_DIR/$1"
  [ -d "$base" ] || return 0

  if [ "${PLUGIN_LAYOUT:-flat}" != "versioned" ]; then
    printf '%s\n' "$base"
    return 0
  fi

  # `sort -V` is absent on some BSD userlands; the lexical fallback may pick 0.9.0 over 0.10.0, a worse guess but a real path.
  local pick
  pick=$(ls -1 "$base" 2>/dev/null | sort -V 2>/dev/null | tail -1)
  [ -n "$pick" ] || pick=$(ls -1 "$base" 2>/dev/null | sort | tail -1)
  [ -n "$pick" ] && [ -d "$base/$pick" ] || return 0
  printf '%s\n' "$base/$pick"
}

# $1 content root, $2 skill → its SKILL.md, else the guide a merged plugin ships it as (skills/<host>/references/<skill>/guide.md); status 1 when neither exists.
pr_skill_file() {
  local g
  for g in "$1/skills/$2/SKILL.md" "$1"/skills/*/references/"$2"/guide.md; do
    [ -f "$g" ] && { printf '%s\n' "$g"; return 0; }
  done
  return 1
}

# $1 a guide path from pr_skill_file → the skill that hosts it.
pr_guide_host() {
  local h="${1%/references/*}"
  printf '%s\n' "${h##*/}"
}

# Prints one line per installed plugin: `<plugin-name>\t<content-root>`.
pr_plugin_roots() {
  [ -n "${PLUGINS_DIR:-}" ] || return 0
  local d name root
  for d in "$PLUGINS_DIR"/*; do
    [ -d "$d" ] || continue
    name=$(basename "$d")
    pr_is_enabled "$name" || continue
    root=$(pr_plugin_root "$name")
    [ -n "$root" ] || continue
    printf '%s\t%s\n' "$name" "$root"
  done
}
