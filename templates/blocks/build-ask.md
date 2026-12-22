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
