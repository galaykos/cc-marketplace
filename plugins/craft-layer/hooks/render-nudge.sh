#!/bin/bash
# render-nudge.sh — PostToolUse on Write|Edit|MultiEdit: once per session whose typed prompts ask to build or redesign a site, landing page, app or design system (cc_build_ask, or ran /craft-layer:craft), when a written .html/.astro/.jsx/.tsx/.vue/.svelte file (not under dist/ build/ .next/ .astro/ node_modules/) holds a hero id or class and no .webp/.png/.jpg/.avif image, <picture> or 3D model, runs find-blender.sh once and, if Blender is found, names it and the render-kit steps. Advisory; exits 0. Off: CC_RENDER_NUDGE=off (or CC_REMIND=off for every nudge).
# Misses: Bash writes; a build ask cc_build_ask misses (its block names them: past 400 characters, in the passive, question-led); a <Hero> component, Astro class:list or Svelte class:hero; art the page gets from CSS or another file (it fires anyway); every later hero file once the session spoke or found no Blender.
# Why, limits, history: rationale/derivations/plugin-craft-layer.md § plugins/craft-layer/hooks/render-nudge.sh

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

# Shared block templates/blocks/plugin-state.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/plugin-state.md
# cc_plugin_state <root> <name> prints the plugin's own state dir for <root>, a cc_state_root result:
# CLAUDE_PLUGIN_DATA/<basename>-<cksum>/<name> if non-empty, else <root>/.cc-artifacts/<name>. Status 0; creates nothing.
# The host keeps one data dir per plugin id, not per project (2.1.282); LC_ALL=C: a UTF-8 tr stops at an invalid byte.
# Misses: state another plugin, a skill or the user reads must not use it; an event lacking the variable uses the repo.
cc_plugin_state() {
  local key sum
  if [ -n "${CLAUDE_PLUGIN_DATA:-}" ]; then
    key=$(printf '%s' "$(basename -- "$1")" | LC_ALL=C tr -c 'A-Za-z0-9_-' '-')
    sum=$(printf '%s' "$1" | cksum | cut -d' ' -f1)
    printf '%s/%s-%s/%s\n' "${CLAUDE_PLUGIN_DATA%/}" "$key" "$sum" "$2"
  else
    printf '%s/.cc-artifacts/%s\n' "$1" "$2"
  fi
  return 0
}

# Shared block templates/blocks/option-resolver.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/option-resolver.md
# cc_option <ENV_NAME> <default> [<level-file>] prints, status 0, the first non-empty of: variable ENV_NAME,
# <level-file>'s first word, option CLAUDE_PLUGIN_OPTION_<ENV_NAME> (true/false as on/off), <default>.
# With <default> on (an on/off switch) false, 0, no or off in any case, spaces around it dropped, prints off; any other <default> (a level, a number) changes nothing.
# The host exports only SAVED options, so <default> must equal the manifest's default.
# Misses: a malformed name, which yields <default>; a variable passed instead of a literal name; a value outside the vocabulary.
cc_option() {
  local v="" opt
  case "${1:-}" in '' | [0-9]* | *[!A-Za-z0-9_]*) printf '%s\n' "${2:-}"; return 0 ;; esac
  v="${!1:-}"
  if [ -z "$v" ] && [ -n "${3:-}" ] && [ -f "$3" ] && [ -r "$3" ]; then
    read -r v _ 2>/dev/null < "$3" || :
  fi
  if [ -z "$v" ]; then
    opt="CLAUDE_PLUGIN_OPTION_$1"; v="${!opt:-}"
    case "$v" in true) v=on ;; false) v=off ;; esac
  fi
  [ -n "$v" ] || v="${2:-}"
  if [ "${2:-}" = on ]; then
    opt="${v#"${v%%[![:space:]]*}"}"; opt="${opt%"${opt##*[![:space:]]}"}"
    case "$opt" in [Ff][Aa][Ll][Ss][Ee] | 0 | [Nn][Oo] | [Oo][Ff][Ff]) v=off ;; esac
  fi
  printf '%s\n' "$v"
  return 0
}

# Shared block templates/blocks/build-ask.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/build-ask.md
# cc_build_ask <text>: status 0 when <text>, one prompt, asks to build or redesign a product surface. Its cc_build_ask_head is read lowercased,
#   a sentence opening with a question word (how, what, is, do, should…) skipped. An ask: a making verb (build create design redesign re-design
#   rebuild revamp restyle reskin overhaul develop craft plan; want or need before a, an or new) reaches a surface noun within four words, no
#   comma, clause break or preposition between, the noun no modifier (app config); a page, screen, dashboard or ui counts only after a rework
#   verb, home, marketing, whole or entire, or a fresh-folder signal; "build the app" or "build the site" with no fresh-folder signal is a compile.
#   Or noun first: a site, landing, homepage, app, storefront or portfolio, then within ten words of that sentence build, create, design,
#   redesign, restyle or craft it, one, this or that, no engineering noun (bug, migration, config…) between; "build it" after app, site or
#   website with no fresh-folder signal is a compile. A prompt whose first verb is fix, debug or repair is no ask without a fresh or rework signal.
# cc_build_ask_head: filter; each \003-ended record of stdin (all of it when there is none) as one line: <ide_…> and <system-reminder> spans,
#   fenced code and backtick spans cut, blank runs one space, the first 400 characters; a record still opening with < (a harness frame) prints nothing.
# cc_build_ask_lines: filter; status 0 when a line of stdin is an ask by cc_build_ask's test, or is \004 (a caller's marker).
# cc_build_ask_seen <transcript> [<command>]: status 0 when a typed prompt in <transcript> (type user, not isMeta or a compaction summary, no
#   tool_result) is an ask, or ran slash command <command>. Needs jq.
# Misses: an ask in the passive, after make or improve, past 400 characters or 5+ words from its noun; a question-led ask ("should we build a site?");
#   "a website for my bakery, build it" with no fresh-folder signal; a fix-led prompt that also asks for a new surface.
cc_build_ask() {
  printf '%s' "${1:-}" | cc_build_ask_head | cc_build_ask_lines
}
cc_build_ask_head() {
  LC_ALL=C awk 'BEGIN { RS = "\003" } {
    s = $0
    while (match(s, /<(ide_[a-z_]+|system-reminder)>/)) {
      t = substr(s, RSTART + 1, RLENGTH - 2); r = substr(s, RSTART + RLENGTH); e = index(r, "</" t ">")
      s = substr(s, 1, RSTART - 1) " " (e ? substr(r, e + length(t) + 3) : "")
    }
    n = split(s, l, "\n"); s = ""; f = 0
    for (i = 1; i <= n; i++) { if (l[i] ~ /^[ \t]*```/) { f = !f; continue }; if (!f) s = s " " l[i] }
    gsub(/`[^`]*`/, " ", s); gsub(/[ \t\r]+/, " ", s); sub(/^ /, "", s)
    if (s != "" && substr(s, 1, 1) != "<") print substr(s, 1, 400) }'
}
cc_build_ask_lines() {
  LC_ALL=C awk '
    BEGIN {
      n = split("build create design redesign re-design rebuild revamp restyle reskin overhaul develop craft plan want wants need needs", a, " "); for (i = 1; i <= n; i++) verb[a[i]] = 1
      n = split("website websites site sites homepage homepages landing app apps webapp application ux frontend front-end storefront portfolio logo branding design", a, " "); for (i = 1; i <= n; i++) noun[a[i]] = 1
      n = split("page pages screen screens dashboard dashboards ui", a, " "); for (i = 1; i <= n; i++) part[a[i]] = 1
      n = split("redesign re-design rebuild revamp restyle reskin overhaul", a, " "); for (i = 1; i <= n; i++) rework[a[i]] = 1
      n = split("home marketing whole entire", a, " "); for (i = 1; i <= n; i++) whole[a[i]] = 1
      n = split("for of to in on with from into by at via about that which who when where if because so then but or and than as", a, " "); for (i = 1; i <= n; i++) brk[a[i]] = 1
      n = split("bug bugs crash error errors issue issues test tests spec specs config configuration server endpoint endpoints api route routes build builds log logs schema model models migration service services class object doc docs document review pattern patterns decision decisions note notes file files performance architecture token tokens store state deploy deployment pipeline container bundle package repo repository folder directory layer module middleware permission permissions setting settings filter filters header footer nav navbar menu sidebar modal form forms button buttons widget widgets component components section sections card cards table tables chart charts panel panels tab tabs field fields feature features", a, " "); for (i = 1; i <= n; i++) stop[a[i]] = 1
      n = split("app apps frontend front-end application site sites website websites", a, " "); for (i = 1; i <= n; i++) compiled[a[i]] = 1
      n = split("website websites site sites landing homepage homepages webapp app apps application storefront portfolio", a, " "); for (i = 1; i <= n; i++) lead[a[i]] = 1
      n = split("build create design redesign re-design restyle craft", a, " "); for (i = 1; i <= n; i++) doit[a[i]] = 1
      n = split("it one this that", a, " "); for (i = 1; i <= n; i++) obj[a[i]] = 1
      n = split("fix debug repair", a, " "); for (i = 1; i <= n; i++) mend[a[i]] = 1
    }
    $0 == "\004" { found = 1; exit }
    {
      line = tolower($0)
      fresh = (line ~ /from scratch|greenfield|(fresh|new|empty) (folder|repo|repository|project|directory)/)
      ns = split(line, sen, /[.!?;]+/); fv = ""
      for (k = 1; k <= ns; k++) {
        asked[k] = (sen[k] !~ /^[^a-z]*(how|what|why|where|when|which|who|whether|is|are|does|do|did|should|shall)([^a-z]|$)/)
        m = split(sen[k], v, /[^a-z-]+/)
        for (i = 1; i <= m && asked[k] && fv == ""; i++) if ((v[i] in mend) || ((v[i] in verb) && (v[i] !~ /^(want|need)s?$/ || v[i + 1] ~ /^(a|an|new)$/))) fv = v[i]
      }
      if ((fv in mend) && !fresh && line !~ /(^|[^a-z-])(redesign|re-design|rebuild|revamp|restyle|reskin|overhaul)/) next
      for (k = 1; k <= ns; k++) {
        if (!asked[k]) continue
        x = sen[k]; gsub(/[,:()<>{}"]+|\[|\]/, " | ", x)
        n = split(x, w, /[ \t]+/)
        for (i = 1; i <= n; i++) {
          if ((w[i] in lead) && !(w[i + 1] in stop))
            for (j = i + 1; j < n && j <= i + 10; j++) {
              if ((w[j] in doit) && (w[j + 1] in obj) && (fresh || w[j] != "build" || !(w[i] in compiled))) { found = 1; exit }
              if (w[j] in stop) break
            }
          if (!(w[i] in verb)) continue
          if (w[i] ~ /^(want|need)s?$/ && !(w[i + 1] == "a" || w[i + 1] == "an" || w[i + 1] == "new")) continue
          q = fresh || (w[i] in rework)
          for (j = i + 1; j <= n && j <= i + 4; j++) {
            t = w[j]
            if (t == "|" || (t in brk)) break
            if (t in whole) q = 1
            if (!((t in noun) || ((t in part) && q)) || ((j < n) && (w[j + 1] in stop))) continue
            if (!fresh && (w[i] == "build" || w[i] == "rebuild") && j == i + 2 && w[i + 1] == "the" && (t in compiled)) continue
            found = 1; exit
          }
        }
      }
    }
    END { exit !found }'
}
cc_build_ask_seen() {
  [ -f "${1:-}" ] && [ -r "$1" ] || return 1
  LC_ALL=C grep -E '"type": ?"user"' "$1" 2>/dev/null | LC_ALL=C grep -vE '"type": ?"tool_result"' \
    | jq -jR --arg c "${2:-}" 'fromjson? | select(.type == "user" and (.isMeta | not) and (.isCompactSummary | not)) | .message.content
        | if type == "string" then . elif type == "array" then ([.[]? | select(type == "object" and .type == "text") | .text] | join("\n")) else empty end
        | if $c != "" and contains("<command-name>" + $c + "</command-name>") then "\u0004" else . end | . + "\u0003"' 2>/dev/null \
    | cc_build_ask_head | cc_build_ask_lines
}

{
  [ "$(cc_option CC_REMIND on)" = off ] && exit 0
  [ "$(cc_option CC_RENDER_NUDGE on)" = off ] && exit 0
  command -v jq >/dev/null 2>&1 || exit 0
  input=$(cat) || exit 0
  [ -n "$input" ] || exit 0

  fp=$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty' 2>/dev/null)
  case "$fp" in *.html|*.astro|*.jsx|*.tsx|*.vue|*.svelte) ;; *) exit 0 ;; esac
  tool=$(printf '%s' "$input" | jq -r '.tool_name // empty' 2>/dev/null)
  case "$tool" in Write|Edit|MultiEdit) ;; *) exit 0 ;; esac
  [ -f "$fp" ] && [ -r "$fp" ] || exit 0

  # skill-router's former hero row: the word in an id, class or className value, not inside another word.
  hero_re="(^|[[:space:]:])(class|className|id)[[:space:]]*=[[:space:]]*([\"']([^\"']*[^\"'[:alnum:]])?|\\{([^}]*[^}[:alnum:]])?)[Hh]ero([^a-z]|\$)"
  grep -qE "$hero_re" "$fp" 2>/dev/null || exit 0
  # A favicon or og:image in <link>/<meta> is not hero art.
  sed -E 's/<(link|meta)[[:space:]][^>]*>//g' "$fp" 2>/dev/null \
    | grep -qiE '\.(webp|png|jpe?g|avif|glb)([^a-z0-9]|$)|<picture|<model-viewer' && exit 0

  cwd=$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null)
  [ -n "$cwd" ] && [ -d "$cwd" ] || exit 0
  root=$(cc_state_root "$cwd") || exit 0
  rel=${fp#"$root"/}
  case "/$rel" in */dist/*|*/build/*|*/.next/*|*/.astro/*|*/node_modules/*) exit 0 ;; esac

  sid=$(printf '%s' "$input" | jq -r '.transcript_path // .session_id // empty' 2>/dev/null)
  [ -n "$sid" ] || exit 0
  ctx=$(printf '%s' "$sid" | cksum 2>/dev/null | cut -d' ' -f1)
  [ -n "$ctx" ] || exit 0
  dir=$(cc_plugin_state "$root" craft-layer)
  marker="$dir/render-nudge-$ctx"
  [ -e "$marker" ] && exit 0
  cc_build_ask_seen "$(printf '%s' "$input" | jq -r '.transcript_path // empty' 2>/dev/null)" /craft-layer:craft || exit 0
  mkdir -p "$dir" 2>/dev/null || exit 0
  [ -w "$dir" ] || exit 0
  [ -e "$dir/.gitignore" ] || printf '*\n' > "$dir/.gitignore" 2>/dev/null
  # Claimed before the search (noclobber is an atomic create): a killed or parallel run stays silent rather than searching again.
  ( set -C; : > "$marker" ) 2>/dev/null || exit 0

  plugin="${CLAUDE_PLUGIN_ROOT:-$(cd "$(dirname "$0")/.." 2>/dev/null && pwd)}"
  kit="$plugin/template/render-kit"
  [ -f "$kit/find-blender.sh" ] || exit 0
  if command -v timeout >/dev/null 2>&1; then found=$(timeout 8 bash "$kit/find-blender.sh" 2>/dev/null)
  else found=$(bash "$kit/find-blender.sh" 2>/dev/null); fi
  printf '%s\n' "${found:-none}" > "$marker" 2>/dev/null
  tab=$(printf '\t')
  case "$found" in *"$tab"*) ;; *) exit 0 ;; esac
  blender=${found%%"$tab"*} version=${found##*"$tab"}

  msg=$(printf '%s\n' \
    "craft-layer: $rel has a hero section with no rendered art in it (no .webp/.png/.jpg/.avif image, <picture> or 3D model). Blender $version is installed on this machine ($blender), so render the hero's product art now with craft-layer's render kit: first-party 3D layers that move." \
    "A demo, diagram or CSS/SVG visual shows how the product works; it is not hero art. Keep it, and put the rendered object behind or beside it (move the demo to the next section if the two crowd). In the review this kit came from, the build whose hero was a Blender render read as premium and the one with hand-drawn SVG read flat." \
    "Cost, measured 2026-12-21: the two fresh sessions that rendered their hero this way spent \$3.94 and \$3.55 (13.5 and 12.5 minutes) on the whole landing page, against \$2.10-3.30 and 7-11 minutes for six that drew only CSS and SVG; Blender renders a draft layer in seconds." \
    "Skip only if the user asked for no imagery. A demo already in the hero is not a reason to skip." \
    "Next tool call: Read $plugin/skills/asset-sourcing/references/render-kit.md. Then:" \
    "2. Copy kit.py, render.sh and find-blender.sh from $kit/ into artwork/render-kit/, and layer-motion.css and layer-motion.js from there beside the page's own CSS and JS." \
    "3. Write artwork/hero.py starting from $kit/examples/hero-dock.py: an object that stands for this product, its --accent the brand accent." \
    "4. From the project root: bash artwork/render-kit/render.sh --size 400 --samples 32 artwork/hero.py <assets dir> -- --accent '<brand hex>'. Read the PNGs in .cc-artifacts/craft-layer/renders/hero/, fix the scene, then render at full size (drop --size and --samples)." \
    "5. Place the WebP layers in the hero with layer-motion.css and layer-motion.js, as the reference's \"On the page\" block shows (the base layer fetchpriority=\"high\")." \
    "6. Provenance: render.sh records each WebP in ASSETS.md with artwork/hero.py as its source; keep the scene and kit.py in the project." \
    "Said once per session; CC_RENDER_NUDGE=off silences it.")
  jq -cn --arg ctx "$msg" '{hookSpecificOutput:{hookEventName:"PostToolUse",additionalContext:$ctx}}'
} 2>/dev/null
exit 0
