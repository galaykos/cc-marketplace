# patterns.sh — sourced, never run, by hooks/scan.sh, hooks/output-scan.sh and scripts/scan-range.sh: the one reader of hooks/patterns.tsv. load_patterns <file> fills pat_kind/pat_label/pat_flags/pat_re and ph_i/ph_c, or returns 1 with pat_bad set.
# placeholder <value> [<kind>]: 0 when the value announces itself as fake; kind secret reads a URL credential from its password on. pat_value <kind> <match>: sets pat_v to the value a match is judged on. pat_fake_key <path> <root> <header ERE> <text>: 0 when <path> is a test, fixture or .cc-artifacts/*.md path and each private key header in <text> heads no body, under 64 base64 characters, or one character repeated. pat_fixture_key <path> <cwd> <header ERE> <text>: pat_fake_key once until the caller empties pat_fk, a relative <path> joined to <cwd>, its root from the caller's cc_state_root. pat_pin, then pat_grep <args>: grep under a fixed UTF-8 locale. A dialect the checks below do not name is not refused.
# Why, limits, history: rationale/derivations/plugin-secret-scanning.md § plugins/secret-scanning/hooks/patterns.sh

load_patterns() {
  local line rest kind label flags re tabs n=0 nsecret=0 tab=$'\t' cr=$'\r'
  # Matched after dropping `\\` pairs, so an escaped backslash before a digit is not read as a backreference.
  local dialect='\[\[(:|\.|=)|\[:[[:alpha:]]+:\]|(^|[^\\])\(\?|\\[1-9]'
  # GNU grep reads \d as d and JavaScript as a digit; \b \B \w \W differ on non-ASCII letters, \s \S on U+00A0 and U+FEFF.
  local escape='\\[^].[+*?(){}|^$/-]'
  # No placeholder word, and every character class an assigned value can carry.
  local probe='Kq7Zt9_Wm2-Rp4/Lx8+Vn3=Bc6'
  pat_file=$1; pat_bad=""; pat_kind=(); pat_label=(); pat_flags=(); pat_re=(); ph_i=""; ph_c=""
  [ -f "$pat_file" ] && [ -r "$pat_file" ] || { pat_bad="missing or unreadable"; return 1; }
  while IFS= read -r line || [ -n "$line" ]; do
    n=$((n + 1))
    case "$line" in *"$cr"*) pat_bad="line $n carries a carriage return"; return 1 ;; '' | '#'*) continue ;; esac
    tabs=${line//[!$tab]/}
    [ "${#tabs}" -eq 3 ] || { pat_bad="line $n has $((${#tabs} + 1)) fields, not 4"; return 1; }
    kind=${line%%"$tab"*}; rest=${line#*"$tab"}
    label=${rest%%"$tab"*}; rest=${rest#*"$tab"}
    flags=${rest%%"$tab"*}; re=${rest#*"$tab"}
    [ -n "$label" ] && [ -n "$re" ] || { pat_bad="line $n has an empty label or pattern"; return 1; }
    case "$re" in ' '* | *' ') pat_bad="line $n has a pattern that starts or ends with a space; write an edge space as [ ]"; return 1 ;; esac
    case "$flags" in - | i) ;; *) pat_bad="line $n has flags '$flags', not - or i"; return 1 ;; esac
    case "$kind" in secret | assigned | placeholder) ;; *) pat_bad="line $n has kind '$kind', not secret, assigned or placeholder"; return 1 ;; esac
    [[ ${re//\\\\/} =~ $dialect ]] && { pat_bad="line $n uses [[:, [[., [[=, a [:class:], (? or a backreference, which grep and JavaScript read differently"; return 1; }
    [[ ${re//\\\\/} =~ $escape ]] && { pat_bad="line $n escapes a character other than ] . [ + * ? ( ) { } | ^ \$ / -, which grep and JavaScript read differently"; return 1; }
    grep -qE -- "$re" <<<'' 2>/dev/null
    case $? in
      0) pat_bad="line $n has a pattern that matches the empty string"; return 1 ;;
      1) ;;
      *) pat_bad="line $n has a pattern grep -E cannot compile"; return 1 ;;
    esac
    if [ "$kind" = placeholder ] && LC_ALL=C grep -qiE -- "$re" <<<"$probe" 2>/dev/null; then
      pat_bad="line $n: a placeholder row matches a secret-shaped value"; return 1
    fi
    case "$kind" in
      placeholder) if [ "$flags" = i ]; then ph_i="$ph_i${ph_i:+|}($re)"; else ph_c="$ph_c${ph_c:+|}($re)"; fi ;;
      *) [ "$kind" = secret ] && nsecret=$((nsecret + 1))
         pat_kind+=("$kind"); pat_label+=("$label"); pat_flags+=("$flags"); pat_re+=("$re") ;;
    esac
  done < "$pat_file"
  [ "$nsecret" -gt 0 ] || { pat_bad="no secret row"; return 1; }
  return 0
}

pat_userinfo='^[A-Za-z][A-Za-z0-9+]*://[^:/@ ]+:'
# LC_ALL=C: under UTF-8, grep -i also folds U+017F and U+212A into s and k.
placeholder() {
  local v="$1" tok=""
  if [ "${2:-}" = secret ]; then
    if [[ $v =~ $pat_userinfo ]]; then v=${v#"${BASH_REMATCH[0]}"}; else tok=1; fi
  fi
  [ -n "$ph_i" ] && printf '%s' "$v" | LC_ALL=C grep -qiE -- "$ph_i" && return 0
  [ -n "$ph_c" ] && printf '%s' "$v" | grep -qE -- "$ph_c" && return 0
  [ -n "$tok" ] && case "$v" in *0123456789*) return 0 ;; esac
  [ "$(printf '%s' "$v" | fold -w1 | sort -u | wc -l | tr -d ' ')" -le 1 ] && return 0
  return 1
}

# An assigned row is judged on what follows its first : or =, never the variable name; a match with nothing after it, on itself.
pat_value() {
  pat_v=$2
  [ "$1" = assigned ] && pat_v=$(printf '%s' "$2" | sed -E 's/^[^:=]*[:=]["'"'"' ]*//')
  pat_v=${pat_v:-$2}
}

# grep -i folds by the locale: tr_TR and az_AZ pair I with a dotless ı, not i. pat_pin sets pat_lc to the first of C.UTF-8 and
#   en_US.UTF-8 this grep reads as UTF-8 (U+017F is one character), else empty; pat_grep runs grep under it, else under the caller's.
pat_pin() {
  local lc
  pat_lc=""
  for lc in C.UTF-8 en_US.UTF-8; do
    printf '\305\277' | LC_ALL=$lc grep -qx . 2>/dev/null && { pat_lc=$lc; return 0; }
  done
  return 0
}
pat_grep() { if [ -n "${pat_lc:-}" ]; then LC_ALL=$pat_lc grep "$@"; else grep "$@"; fi; }

# Paths whose private key header may be a fixture's: tests, fixtures and task docs; a path outside <root> is none.
pat_fake_key() {
  local p=$1 b
  case "$p" in
    /*) [ -n "$2" ] || return 1
        case "$p" in "${2%/}"/*) p=${p#"${2%/}"/} ;; *) return 1 ;; esac ;;
  esac
  case "/$p" in
    */.cc-artifacts/*.md | */test/* | */tests/* | */__tests__/* | */spec/* | */fixtures/* | */__fixtures__/* | */testdata/*) ;;
    *) case "${p##*/}" in
         *.test.* | *.spec.* | *_test.* | *_spec.* | test_*.py | *Test.php | *Test.java | *Test.kt | *.bats) ;;
         *) return 1 ;;
       esac ;;
  esac
  while IFS= read -r b; do
    b=$(printf '%s' "$b" | tr -d =)
    [ "${#b}" -lt 64 ] && continue
    [ -z "$(printf '%s' "$b" | tr -d "${b:0:1}")" ] && continue
    return 1
  done < <(printf '%s\n' "$4" | pk_re=$3 awk '
    BEGIN { re = ENVIRON["pk_re"] }
    function close_() { if (on) print b; on = 0; b = "" }
    # A body is the words of 16 or more base64 characters, quotes, a leading ([{ and a trailing ,;)}\ aside, after a header, up to -----END, another header or 12 lines.
    {
      gsub(/\\n/, "\n"); gsub(/\\r/, ""); gsub(/\\\//, "/"); n = split($0, part, "\n")
      for (i = 1; i <= n; i++) {
        s = part[i]
        if (on && --left < 0) close_()
        while (1) {
          if (!on) { if (!match(s, re)) break; on = 1; b = ""; left = 12; s = substr(s, RSTART + RLENGTH) }
          e = index(s, "-----"); t = e ? substr(s, 1, e - 1) : s
          nw = split(t, w)
          for (j = 1; j <= nw; j++) { g = w[j]; gsub(/["\047`]/, "", g); sub(/^[([{]+/, "", g); sub(/[),;}\\]+$/, "", g); if (length(g) >= 16 && g ~ /^[A-Za-z0-9+\/=]+$/) b = b g }
          if (!e) break
          close_(); s = substr(s, e)
          if (!match(s, "^(" re ")")) s = substr(s, 6)
        }
      }
    }
    END { close_() }')
  return 0
}
pat_fixture_key() {
  local p=$1 root=""
  if [ -z "${pat_fk:-}" ]; then
    pat_fk=2
    if [ -n "$p" ]; then
      [ -n "$2" ] && root=$(cc_state_root "$2")
      case "$p" in /*) ;; *) [ -n "$2" ] && p="$2/$p" ;; esac
      pat_fake_key "$p" "$root" "$3" "$4" && pat_fk=1
    fi
  fi
  [ "$pat_fk" = 1 ]
}
