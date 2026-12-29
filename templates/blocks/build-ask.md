# Shared block templates/blocks/build-ask.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/build-ask.md
# cc_build_ask <text>: status 0 when <text>, one prompt, asks to build or redesign a product surface. Its cc_build_ask_head is read lowercased,
#   a sentence opening with a question word (how, what, is, do, should…) skipped. An ask: a making verb (build create design redesign re-design
#   rebuild revamp restyle reskin overhaul develop craft plan; want or need before a, an or new; make generate scaffold implement before those,
#   me, us or landing) reaches a surface noun within four words, no clause break or preposition between, the noun no modifier (app config). A comma
#   after a listed or hyphenated adjective or "a new" (a clean, modern site) passes and adds two words, unless a surface noun follows it. A page,
#   screen, dashboard or ui counts only after a rework verb, home, marketing, whole or entire, or a fresh-folder signal. With no fresh-folder
#   signal a design for or of something counts only when that is a surface, and "build the app" or "rebuild the site", platform words between or
#   not (the iOS app), is a compile. A verb near a negation (don't redesign it), or one that is also a noun after an article, an owner or a surface
#   noun (the new design breaks the app), is read as no ask.
#   Or noun first: a site, landing, homepage, app, storefront or portfolio, then within ten words of that sentence build, create, design,
#   redesign, restyle or craft it, one, this or that, no engineering noun (bug, migration, config…) between; a page, screen, dashboard or ui with
#   redesign or restyle; "build it" after app, site or website with no fresh-folder signal is a compile. A prompt whose first verb is fix, debug
#   or repair is no ask without a fresh or rework signal.
#   Or no verb at all: a first sentence of 12 words or fewer that is a site, landing page, app, storefront or portfolio, plain adjectives
#   before it, then "for a|an|my|our" or "with my|our", and no bug, engineering or state word (is, returns, broken) after that.
# cc_build_ask_head: filter; each \003-ended record of stdin (all of it when there is none) as one line: <ide_…> and <system-reminder> spans,
#   fenced code and backtick spans cut, blank runs one space, the first 400 bytes; a record still opening with < (a harness frame) prints nothing.
# cc_build_ask_lines: filter; status 0 when a line of stdin is an ask by cc_build_ask's test, or is \004 (a caller's marker).
# cc_build_ask_seen <transcript> [<command>]: status 0 when a typed prompt in <transcript> (type user, not isMeta or a compaction summary, no
#   tool_result) is an ask, or ran slash command <command>. Needs jq.
# Misses: an ask in the passive, after improve, write or another verb not listed, past 400 bytes or 5+ words from its noun; a question-led ask
#   ("should we build a site?"); a product no surface word names (a job board, a design for my bakery); "a website for my bakery, build it" with
#   no fresh-folder signal; a verbless ask with neither of those owners ("landing page for coffee lovers"); a fix-led prompt that also asks for a new surface; "and" before the noun (a Node.js and React app).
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
    function engineering(t) {
      if (t in stop) return 1
      if (t ~ /(ss|sh)es$/) sub(/es$/, "", t); else if (!sub(/ies$/, "y", t)) sub(/s$/, "", t)
      return (t in stop)
    }
    function gated(verb1, next1) {
      if (verb1 ~ /^(want|need)s?$/) return (next1 !~ /^(a|an|new)$/)
      return (verb1 ~ /^(make|generate|scaffold|implement)$/ && next1 !~ /^(a|an|new|me|us|landing)$/)
    }
    function listed(j) { return w[j] == "," && ((w[j - 1] in adj) || w[j - 1] ~ /.-./ || (w[j - 1] == "new" && w[j - 2] ~ /^an?$/)) && !(w[j + 1] in noun) }
    function negated(i,  g, far) {
      far = (w[i - 1] == "to") ? 4 : (w[i - 1] ~ /^n?or$/) ? 6 : 2
      for (g = i - 1; g > 0 && g >= i - far && w[g] !~ /^([|,]|how|wait|only|hesitate|forget|so|but|then)$/; g--)
        if (w[g] ~ /^(not|never|without|avoid|cannot|(do|ca|wo|did|does|should|would)nt)$|n(\047|’)t$/ || (w[g] == "no" && w[g + 1] == "need")) return 1
      return 0
    }
    function as_noun(i,  p) {
      p = w[i - 1]
      if (!(w[i] in dual) || p == "," || p == "|") return 0
      if ((p in mark) || (p ~ /(\047|’)s$/ && p !~ /^let/)) return 1
      if (!(p in noun) && (!(w[i - 2] in mark) || w[i - 2] ~ /^th(is|at)$/)) return 0
      return !((w[i + 1] in opens) || (w[i + 1] in noun) || (w[i + 1] in part))
    }
    function visual(j,  g) {
      if (fresh || w[j] != "design" || w[j + 1] !~ /^(for|of)$/) return 1
      for (g = j + 2; g <= n && g <= j + 7; g++) {
        if (listed(g)) continue
        if ((w[g] in brk) || engineering(w[g])) return 0
        if ((w[g] in noun) || (w[g] in part)) return !engineering(w[g + 1])
      }
      return 0
    }
    # "landing page for a gym", "a portfolio site with my photos": the first sentence names a surface and its owner, and holds no verb.
    function noun_ask(  k, i, j, m, u) {
      for (k = 1; k <= ns && sen[k] !~ /[a-z]/; k++) ;
      if (k > ns || !asked[k]) return 0
      x = sen[k]; sub(/^[^a-z]+/, "", x); sub(/[^a-z0-9]+$/, "", x)
      m = split(x, u, /[^a-z0-9\047-]+/)
      if (m > 12) return 0
      for (i = 1; i <= 5 && !(u[i] in lead); i++) if (!(u[i] in plain) && !(u[i] in adj)) return 0
      if (!(u[i] in lead)) return 0
      while ((u[i + 1] in lead) || u[i + 1] == "page") i++
      if (!((u[i + 1] == "for" && u[i + 2] ~ /^(an?|my|our)$/) || (u[i + 1] == "with" && u[i + 2] ~ /^(my|our)$/)) || i + 3 > m) return 0
      for (j = i + 3; j <= m; j++) if ((u[j] in state) || u[j] ~ /^[45][0-9][0-9]s?$/) return 0
      return 1
    }
    BEGIN {
      n = split("a an another new marketing personal business company corporate one-page single-page multi-page online product promo event static", a, " "); for (i = 1; i <= n; i++) plain[a[i]] = 1
      n = split("is are was were be been isn isn\047t aren\047t has have had does do did don\047t doesn\047t didn\047t will won\047t can can\047t cannot could should would keeps keep shows show returns return throws throw looks look loads works work worked fails fail failed failing breaks break broke broken down slow slower stopped stops stuck takes needs says gives gets got went goes crashes crashed overflows flickers jumps missing wrong live done finished ready shipped launched deployed merged bug bugs crash error errors issue issues typo typos test tests testing config migration migrations deploy deployment debugging staging server endpoint api route schema queue worker webhook pipeline container leak hotfix ticket branch commit log logs refactor regression redirects redirected freezes hangs hanging times loops scrolls stutters overlaps uses rename remove replace swap move delete change update upgrade translate merge review explain analysis fix", a, " "); for (i = 1; i <= n; i++) state[a[i]] = 1
      n = split("build create design redesign re-design rebuild revamp restyle reskin overhaul develop craft plan make generate scaffold implement want wants need needs", a, " "); for (i = 1; i <= n; i++) verb[a[i]] = 1
      n = split("website websites site sites homepage homepages landing app apps webapp application ux frontend front-end storefront portfolio logo logos branding design crm saas landing-page web-app", a, " "); for (i = 1; i <= n; i++) noun[a[i]] = 1
      n = split("page pages screen screens dashboard dashboards ui", a, " "); for (i = 1; i <= n; i++) part[a[i]] = 1
      n = split("redesign re-design rebuild revamp restyle reskin overhaul", a, " "); for (i = 1; i <= n; i++) rework[a[i]] = 1
      n = split("home marketing whole entire", a, " "); for (i = 1; i <= n; i++) whole[a[i]] = 1
      n = split(", | for of to in on with from into by at via about that which who when where if because so then but or and than as", a, " "); for (i = 1; i <= n; i++) brk[a[i]] = 1
      n = split("bug crash error issue test spec config configuration server endpoint api route build log schema model migration service class object doc document review pattern decision note file performance architecture token store state deploy deployment pipeline container bundle package repo repository folder directory layer module middleware permission setting filter header footer nav navbar menu sidebar modal form button widget component section card table chart panel tab field feature queue cache worker job webhook hook script scraper crawler backend gateway backup report icon query integration contact load zone uptime password id rollout map", a, " "); for (i = 1; i <= n; i++) stop[a[i]] = 1
      n = split("app apps webapp web-app frontend front-end application site sites website websites", a, " "); for (i = 1; i <= n; i++) compiled[a[i]] = 1
      n = split("website websites site sites landing landing-page landing-pages homepage homepages webapp web-app app apps application storefront portfolio", a, " "); for (i = 1; i <= n; i++) lead[a[i]] = 1
      n = split("build create design redesign re-design restyle craft", a, " "); for (i = 1; i <= n; i++) doit[a[i]] = 1
      n = split("it one this that", a, " "); for (i = 1; i <= n; i++) obj[a[i]] = 1
      n = split("fix debug repair", a, " "); for (i = 1; i <= n; i++) mend[a[i]] = 1
      n = split("build rebuild design redesign re-design revamp overhaul craft plan restyle reskin", a, " "); for (i = 1; i <= n; i++) dual[a[i]] = 1
      n = split("the a an this that our my your its their his her new last latest previous recent current old", a, " "); for (i = 1; i <= n; i++) mark[a[i]] = 1
      n = split("the a an our my your their me us new it one this", a, " "); for (i = 1; i <= n; i++) opens[a[i]] = 1
      n = split("ios android macos mac windows linux web mobile desktop native electron tauri expo react react-native next.js nextjs vue nuxt svelte angular vite astro laravel flutter docker production prod staging release debug dev", a, " "); for (i = 1; i <= n; i++) plat[a[i]] = 1
      n = split("clean modern simple sleek slick minimal minimalist minimalistic bold fast quick responsive beautiful pretty playful fun cool nice elegant polished professional friendly dark light bright colorful colourful warm cozy calm stylish fancy premium luxurious unique creative interactive animated accessible lightweight static small tiny little big full complete basic", a, " "); for (i = 1; i <= n; i++) adj[a[i]] = 1
    }
    $0 == "\004" { found = 1; exit }
    {
      line = tolower($0)
      fresh = (line ~ /from scratch|greenfield|(fresh|new|empty) (folder|repo|repository|project|directory)/)
      x = line; gsub(/[!?;]+|[.]+[")\047]*( |$)/, "\n", x)
      ns = split(x, sen, "\n"); fv = ""
      for (k = 1; k <= ns; k++) {
        asked[k] = (sen[k] !~ /^[^a-z]*(how|what|why|where|when|which|who|whether|is|are|does|do|did|should|shall)([^a-z]|$)/)
        m = split(sen[k], v, /[^a-z-]+/)
        for (i = 1; i <= m && asked[k] && fv == ""; i++) if (!(v[i - 1] in mark) && ((v[i] in mend) || ((v[i] in verb) && !gated(v[i], v[i + 1])))) fv = v[i]
      }
      if ((fv in mend) && !fresh && line !~ /(^|[^a-z-])(redesign|re-design|rebuild|revamp|restyle|reskin|overhaul)/) next
      if (noun_ask()) { found = 1; exit }
      for (k = 1; k <= ns; k++) {
        if (!asked[k]) continue
        x = sen[k]; gsub(/[:()<>{}"]+|\[|\]/, " | ", x); gsub(/,+/, " , ", x)
        n = split(x, w, /[ \t]+/)
        for (i = 1; i <= n; i++) {
          if (((w[i] in lead) || (w[i] in part)) && !engineering(w[i + 1]))
            for (j = i + 1; j < n && j <= i + 10; j++) {
              if ((w[j] in doit) && (w[j + 1] in obj) && ((w[i] in lead) || (w[j] in rework)) && (fresh || w[j] != "build" || w[j + 1] == "one" || !(w[i] in compiled)) && !negated(j) && !as_noun(j)) { found = 1; exit }
              if (engineering(w[j])) break
            }
          if (!(w[i] in verb) || gated(w[i], w[i + 1]) || negated(i) || as_noun(i)) continue
          q = fresh || (w[i] in rework); lim = i + 4; after = 0
          compile = (!fresh && w[i] ~ /^(re)?build$/ && w[i + 1] == "the")
          for (j = i + 1; j <= n && j <= lim; j++) {
            t = w[j]
            if (listed(j)) { lim += 2; after = 1; continue }
            if ((t in brk) || (after && t ~ /^(the|an?|my|our|your|its|this|that)$/)) break
            if (t in whole) q = 1
            if (!((t in noun) || ((t in part) && q))) { if (j > i + 1 && !(t in plat)) compile = 0; continue }
            if ((j < n && engineering(w[j + 1])) || !visual(j)) continue
            if (compile && (t in compiled)) { compile = 0; continue }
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
