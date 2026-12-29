#!/bin/bash
# Stop: one systemMessage line to the person, "skills used: a, b (+ subagents: c)", naming each skill loaded since the previous stop or prompt — a Skill call or a SKILL.md Read that did not fail, plugin:skill from the path — and the subagents' loads stamped in that span, read from their own transcripts. Never blocks; fails open.
# Off: CC_SKILLS_USED=off (unset: /config option cc_skills_used); CC_SKILLS_USED=always also prints "skills used: none". CC_REMIND does not mute it: it reports, it does not remind.
# Misses a SKILL.md read through Bash or Grep, a skill a typed slash command started, a subagent load stamped after this stop (the next stop lists it); one skill named bare and as plugin:skill is listed twice. Loaded is not followed.
# Why, limits, history: rationale/derivations/plugin-skill-router.md § plugins/skill-router/hooks/skills-used.sh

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


{
  mode=$(cc_option CC_SKILLS_USED on)
  case "$mode" in off) exit 0 ;; esac
  command -v jq >/dev/null 2>&1 || exit 0
  input=$(cat)
  tp=$(printf '%s' "$input" | jq -r '.transcript_path // empty' 2>/dev/null) || exit 0
  [ -n "$tp" ] && [ -f "$tp" ] && [ -r "$tp" ] || exit 0

  # The span opens after the last stop summary or real prompt; grep drops tool-result and meta lines before jq parses any.
  # Meta entries (skill bodies, stop feedback, hand-backs), compactions and queued messages open nothing.
  bound=$(grep -n -e '"subtype":"stop_hook_summary"' -e '"type":"user"' "$tp" | grep -v -e '"type":"tool_result"' -e '"isMeta":true' | tail -n 1000 \
    | jq -rR '(index(":")) as $i | .[0:$i] as $n | (.[$i + 1:] | fromjson? // empty) as $e
        | select(($e.type == "system" and $e.subtype == "stop_hook_summary")
            or ($e.type == "user" and $e.isMeta != true and $e.isSidechain != true and $e.isCompactSummary != true
                and (($e.message.content | type) == "string"
                     or (($e.message.content | type) == "array" and all($e.message.content[]; type == "object" and .type != "tool_result")))))
        | ($e.timestamp // "" | tostring) as $t
        | ($t | sub("\\.[0-9]+Z$"; "Z") | fromdateiso8601? // null) as $s
        | "\($n)\t\($t)\t\(if $s == null then "" else ([((now - $s) / 60 | floor) + 2, 2] | max) end)"' 2>/dev/null | tail -n 1)
  line=0; ts=""; mins=""
  [ -z "$bound" ] || IFS=$'\t' read -r line ts mins <<EOF
$bound
EOF
  case "$line" in '' | *[!0-9]*) line=0 ;; esac
  case "$mins" in '' | *[!0-9]*) mins="" ;; esac

  # Main-thread lines after the boundary, tagged M; subagent lines, tagged S, filtered by stamp in jq (find's -mmin only narrows the files).
  sub="${tp%.jsonl}/subagents"
  {
    tail -n +"$((line + 1))" "$tp" | grep -E '"name":"Skill"|SKILL\.md|/guide\.md|"is_error":true' | sed 's/^/M/'
    if [ -n "$ts" ] && [ -n "$mins" ] && [ -d "$sub" ]; then
      find "$sub" -maxdepth 1 -type f -name 'agent-*.jsonl' -mmin -"$mins" \
        -exec grep -h -E '"name":"Skill"|SKILL\.md|/guide\.md|"is_error":true' {} + | sed 's/^/S/'
    fi
  } | jq -cnR --arg ts "$ts" --arg mode "$mode" '
    def skname:
      if test("(^|/)plugins/cache/[^/]+/[^/]+/[^/]+/skills/[^/]+/SKILL\\.md$") then
        capture("plugins/cache/[^/]+/(?<p>[^/]+)/[^/]+/skills/(?<s>[^/]+)/SKILL\\.md$") | "\(.p):\(.s)"
      elif test("(^|/)plugins/cache/[^/]+/[^/]+/[^/]+/skills/[^/]+/references/[^/]+/guide\\.md$") then
        capture("plugins/cache/[^/]+/(?<p>[^/]+)/[^/]+/skills/(?<h>[^/]+)/references/(?<g>[^/]+)/guide\\.md$") | "\(.p):\(.h) (\(.g) guide)"
      elif test("(^|/)\\.claude/skills/[^/]+/SKILL\\.md$") then
        capture("\\.claude/skills/(?<s>[^/]+)/SKILL\\.md$") | .s
      elif test("(^|/)plugins/[^/]+/skills/[^/]+/SKILL\\.md$") then
        capture("plugins/(?<p>[^/]+)/skills/(?<s>[^/]+)/SKILL\\.md$") | "\(.p):\(.s)"
      elif test("(^|/)skills/[^/]+/SKILL\\.md$") then
        capture("skills/(?<s>[^/]+)/SKILL\\.md$") | .s
      else "" end;
    [inputs | .[0:1] as $tag | (.[1:] | fromjson? // empty) as $e
      | select($tag == "M" or (($e.timestamp // "" | tostring) >= $ts)) | {tag: $tag, e: $e}] as $all
    | ([$all[].e | select(.type == "user") | .message.content[]?
        | select(type == "object" and .type == "tool_result" and .is_error == true)
        | {key: (.tool_use_id // "" | tostring), value: true}] | from_entries) as $bad
    | [$all[] | (.tag == "S" or .e.isSidechain == true) as $side | .e | select(.type == "assistant")
        | .message.content[]? | select(type == "object" and .type == "tool_use")
        | select(($bad[.id // "" | tostring] // false) | not)
        | (if .name == "Skill" then (.input.skill // .input.command // "" | tostring | ltrimstr("/"))
           elif .name == "Read" then (.input.file_path // "" | tostring | skname)
           else "" end) as $n
        | select($n != "") | {side: $side, n: $n}]
    | reduce .[] as $x ({m: [], s: [], seen: {}};
        (if $x.side then "s" else "m" end) as $k
        | if .seen[$k + ":" + $x.n] then . else .seen[$k + ":" + $x.n] = true | .[$k] += [$x.n] end)
    | if (.m | length) == 0 and (.s | length) == 0 then
        (if $mode == "always" then "skills used: none" else empty end)
      else "skills used: " + (if (.m | length) > 0 then (.m | join(", ")) else "none" end)
        + (if (.s | length) > 0 then " (+ subagents: " + (.s | join(", ")) + ")" else "" end)
      end
    | {systemMessage: .}' 2>/dev/null
} 2>/dev/null
exit 0
