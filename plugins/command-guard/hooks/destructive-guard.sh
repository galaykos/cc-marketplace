#!/bin/bash
# PreToolUse on Bash and MCP shell/SQL tools: denies irreversible data loss; asks on production-facing commands (cluster, cloud, deploy, publish, gh review text, migrate --force) and on local destruction only when git or the disk cannot restore it (uncommitted, untracked or ignored work, commits no other ref holds, a path outside the task's folder); passes SQL in a docker container whose data directory is tmpfs and a docker volume rm of volumes not there yet (Bash only), a remote branch delete the user's latest typed message asks for by name, and an rm of an env file this session made (PostToolUse records its device:inode:birth); notes a git hook or signing bypass; denies a write to the allow-file, asks before a Write replaces a live .env; .claude/command-guard-strict only raises a verdict. --check '<command>' prints the tier whatever the mode and exits 0/1/2 = allow/ask/deny.
# Misses an allow-file path built from a variable, glob, script or git-config program; unlisted MCP tools; a heredoc body fed to anything but a shell or SQL client; a substitution in a quoted $(( )), after a case pattern's ) or in an escaped backtick; some wrapper, git and CLI option spellings; a bypass set by export, git alias or GIT_CONFIG_*; review text a script or a query file posts; a reset target an earlier fetch in the same command moves; a DOCKER_HOST only the Bash shell's profile exports, unseen by the tmpfs and volume reads, as are a FEDERATED or foreign table in a tmpfs database and client config inside the container (an option file an earlier call wrote); an in-place edit of a file this session made, which keeps its rm pass. Fails open on its own errors; past GUARD_DEADLINE it asks. CLAUDE_DESTRUCTIVE_GUARD (else /config): deny-only, ask, off. hooks.json starts it with PATH bash and onFailure: block, so a run that cannot start or overruns 15 s blocks the call.
# Why, limits, history: rationale/derivations/plugin-command-guard.md § plugins/command-guard/hooks/destructive-guard.sh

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

GUARD_VERSION=0.13.2

# Quotes and backslashes go so a quoted evasion (artisan "migrate:fresh") meets the rule the plain form does.
norm_cmd() {
  printf '%s' "$1" \
    | tr '\n\t' '  ' \
    | sed -e "s/[\"'\\\\]//g" -e 's/>/ > /g' -e 's/  */ /g' -e 's/^ //' -e 's/ $//'
}

# The CLIs whose rows name a verb right after them, read with an option between too. kubectl and aws rows name two words, the dotnet row three, and an option can stand between those.
OPTION_CLIS='kubectl|helm|aws|terraform|tofu|docker|podman|sail|pulumi|cdk|dotnet|npm|pnpm|yarn|cargo|twine|gem|poetry|artisan'
OPTION_FIRST_RE="[^a-z0-9_.-](($OPTION_CLIS) -|cargo [+]|(kubectl|aws) [^ -][^ ]* -|dotnet ef( database)? -)"

# git's own options that take a value, in = or spaced form.
GIT_VALUE_OPTIONS='git-dir|work-tree|namespace|config-env|attr-source|super-prefix|shallow-file'

# takes(wr, w): 1 when w is an option of that wrapper, CLI or CLI verb whose value is the next word; env -S is absent: it splits its string into the utility and its arguments.
TAKES_AWK='
    function takes(wr, w,   l, s, x) {
      if (wr == "env") { l = "unset|chdir|argv0"; s = "uCPa"; x = "uCPSa" }
      else if (wr == "sudo") { l = "user|group|host|prompt|chdir"; s = "ughpCDrtUT"; x = s }
      else if (wr == "doas") { l = ""; s = "aCu"; x = s }
      else if (wr == "nice") { l = "adjustment"; s = "n"; x = s }
      else if (wr == "ionice") { l = ""; s = "cnp"; x = s }
      else if (wr == "time") { l = ""; s = "fo"; x = s }
      else if (wr == "timeout") { l = "kill-after|signal"; s = "ks"; x = s }
      else if (wr == "stdbuf") { l = "error|input|output"; s = "eio"; x = s }
      else if (wr == "exec") { l = ""; s = "a"; x = s }
      else if (wr == "kubectl") { l = "as|as-group|as-uid|as-user-extra|cache-dir|certificate-authority|client-certificate|client-key|cluster|context|kubeconfig|kuberc|log-flush-frequency|namespace|password|profile|profile-output|request-timeout|server|tls-server-name|token|user|username|v|vmodule"; s = "nsv"; x = s }
      else if (wr == "helm") { l = "burst-limit|colou?r|content-cache|kube-apiserver|kube-as-group|kube-as-user|kube-ca-file|kube-context|kube-tls-server-name|kube-token|kubeconfig|namespace|qps|registry-config|repository-cache|repository-config"; s = "n"; x = s }
      else if (wr == "aws") { l = "ca-bundle|cli-binary-format|cli-connect-timeout|cli-error-format|cli-read-timeout|color|endpoint-url|output|profile|query|region"; s = "" }
      else if (wr == "docker") { l = "config|context|host|log-level|tlscacert|tlscert|tlskey"; s = "cHl"; x = s }
      else if (wr == "podman") { l = "cdi-spec-dir|cgroup-manager|config|conmon|connection|events-backend|hooks-dir|identity|imagestore|log-level|module|network-cmd-path|network-config-dir|out|root|runroot|runtime|runtime-flag|ssh|storage-driver|storage-opt|tls-ca|tls-cert|tls-key|tmpdir|url|volumepath"; s = "c"; x = s }
      else if (wr == "sail") { l = "ansi|env-file|file|parallel|profile|progress|project-directory|project-name"; s = "fp"; x = s }
      else if (wr == "cdk") { l = "app|build|ca-bundle-path|context|output|plugin|profile|proxy|region|role-arn|telemetry-file|unstable"; s = "acopr"; x = s }
      else if (wr == "dotnet") { l = "configuration|context|file|framework|msbuildprojectextensionspath|project|runtime|startup-file|startup-project"; s = "cps"; x = s }
      else if (wr == "pulumi") { l = "color|cwd|memprofilerate|otel-traces|profiling|stack|tracing|verbose"; s = "Csv"; x = s }
      else if (wr == "npm") { l = "access|auth-type|before|ca|cache|cafile|cert|fetch-retries|fetch-timeout|globalconfig|https-proxy|include|key|location|loglevel|logs-dir|node-options|noproxy|omit|otp|prefix|preid|provenance-file|proxy|reg|registry|scope|script-shell|tag|umask|user-agent|userconfig|workspace"; s = "CLw"; x = s }
      else if (wr == "pnpm") { l = "access|dir|env-file|filter|filter-prod|new-version|otp|publication-name|publish-branch|publish-wait-timeout|registry|release-notes|reporter|resume-from|tag|workspace-concurrency|workspace-packages"; s = "CF"; x = s }
      else if (wr == "yarn") { l = "cache-folder|cwd|global-folder|https-proxy|link-folder|modules-folder|mutex|network-concurrency|network-timeout|otp|preferred-cache-folder|proxy|registry|use-yarnrc"; s = "" }
      else if (wr == "cargo") { l = "color|config"; s = "CZ"; x = s }
      else if (wr == "gem") { l = ""; s = "C"; x = s }
      else if (wr == "poetry") { l = "directory|project"; s = "CP"; x = s }
      else if (wr ~ /^(twine upload|poetry publish)$/) { l = "repository|repository-url"; s = "r"; x = s }
      else if (wr == "artisan") { l = "env"; s = "" }
      else if (wr == "git") { l = "'"$GIT_VALUE_OPTIONS"'"; s = "Cc"; x = s }
      else if (wr == "kubectl delete") { l = "field-selector|filename|grace-period|kustomize|output|raw|selector|timeout"; s = "fklo"; x = s }
      else if (wr ~ /^helm (uninstall|delete)$/) { l = "cascade|description|timeout"; s = "" }
      else if (wr == "git push") { l = "exec|push-option|receive-pack|recurse-submodules|repo"; s = "o"; x = s }
      else return 0
      if (l != "" && w ~ ("^--(" l ")$")) return 1
      return s != "" && w ~ ("^-[^-" x "]*[" s "]$")
    }
    # The index in a[1..n] of the word that is run, behind wrappers, their options and VAR= words, or 0; more: further words to pass over, as |timeout.
    function lead_at(a, n, vals, more,   i, w, wr) {
      wr = ""
      for (i = 1; i <= n; i++) {
        w = a[i]
        if (w ~ ("^(sudo|doas|nohup|time|command|builtin|exec|nice|ionice" more ")$")) { wr = w; continue }
        if (w ~ /^(.*\/)?env$/) { wr = "env"; continue }
        if (w ~ /^[A-Za-z_][A-Za-z0-9_]*=/) continue
        if (w ~ /^-/) { if ((vals || wr == "env") && takes(wr, w)) i++; continue }
        if (wr == "timeout" && w ~ /^[0-9]/) continue
        return i
      }
      return 0
    }
'

# Git rules are written ` git <subcommand>`, so the global options before it are dropped; where git does not lead only the short list goes, so quoted prose is not read as git.
# cli prints each command of a raw command line that has an option before the words a row names, without it (artisan's goes behind the verb: --env and --force decide a verdict; so does a dry-run flag).
# It reads words, so a quoted mention is one word; only a string a shell's -c, eval, ssh, su or trap runs is read as a command.
strip_global_options() { # normalised segment, lead word | raw command (heredoc bodies stripped), cli, 1 when a shell reads the output
  if [ "$2" = cli ]; then
    printf '%s' "$1" | LC_ALL=C awk -v lone_brace=1 -v bare_subst=1 -v clis="^($OPTION_CLIS)$" -v piped="$3" "$SHELL_WORDS_AWK$TAKES_AWK"'
      # A word that held more than one stays one, so a later reading takes no flag out of a quoted string.
      function quoted(w) { if (w !~ /[ \t\n;|&()<>#\047]/) return w; gsub(/["\\]/, "", w); return "\"" w "\"" }
      function judge(   j, k, n, c, w, o, p, v, t, moved) {
        word()
        for (j = 1; j <= nw; j++) {
          t = t " " quoted(wv[j]); c = tolower(base(wv[j]))
          if (c !~ clis) continue
          o = ""; p = ""; v = ""; n = c == "dotnet" ? 3 : c ~ /^(kubectl|aws)$/ ? 2 : 1
          for (k = j + 1; k <= nw && n; k++) {
            w = wv[k]
            if (w !~ /^-./ && (c != "cargo" || w !~ /^[+]/)) { v = v " " quoted(w); n--; continue }
            if (w == "--") break
            # These print and lose nothing: the command stays as typed.
            if (w ~ /^(-h|--?help|--?version)$/) { o = ""; break }
            # Behind the kubectl verb an unlisted option may hold a value: in delete -k ns, ns is a directory and no namespace.
            if (v != "" && c == "kubectl" && !takes(c, w ~ /^--/ ? substr(w, 1, index(w "=", "=") - 1) : substr(w, 1, 2))) break
            # npm and pnpm read a true or false behind any flag as its value.
            if (k < nw && (takes(c, w) || c ~ /npm$/ && wv[k + 1] ~ /^(true|false)$/)) w = w " " quoted(wv[++k])
            o = o " " w; if (w ~ /^--?(no-)*dr/) p = p " " w
          }
          if (o != "") { t = t v (c == "artisan" ? o : p); j = k - 1; moved = 1 }
        }
        gsub(/\n/, " ", t)
        if (moved && !(t in seen)) { seen[t] = 1; print t }
        queue(); queue_strings(piped ? "|echo|printf" : "")
        nw = 0; redir = 0
      }
      END { nq = 1; q[1] = buf; for (qi = 1; qi <= nq; qi++) scan(q[qi], 0) }'
    return
  fi
  local o='-C[[:space:]]+[^[:space:]]+|-c[[:space:]]+[^[:space:]]+|--(git-dir|work-tree|namespace)(=[^[:space:]]+|[[:space:]]+[^[:space:]]+)|--no-pager|--no-optional-locks|--literal-pathspecs|--bare' n=6
  [ "$2" = git ] && { o='-C[[:space:]]+[^[:space:]]+|-c[[:space:]]+[^[:space:]]+|--('"$GIT_VALUE_OPTIONS"')(=[^[:space:]]+|[[:space:]]+[^[:space:]]+)|--exec-path=[^[:space:]]+|-p|-P|--paginate|--no-pager|--no-optional-locks|--no-replace-objects|--no-lazy-fetch|--no-advice|--(literal|glob|noglob|icase)-pathspecs|--bare'; n=7; }
  printf '%s' "$1" | sed -E "s/(^|[[:space:]])git([[:space:]]+($o))+([[:space:]])/\\1git\\$n/g"
}

# braces(w): the words bash makes of one word with a brace list, blank-separated; a range, or more than 64 words, is a *.
BRACES_AWK='
    function braces(w,   n, i, j, k, c, d, np, part, res) {
      n = length(w)
      for (i = 1; i <= n; i++) {
        c = substr(w, i, 1)
        if (c == "\\") { i++; continue }
        if (c == "\047" || c == "\"") { j = index(substr(w, i + 1), c); if (!j) return w; i += j; continue }
        if (c != "{") continue
        d = np = 0; k = i + 1
        for (j = i; j <= n; j++) {
          c = substr(w, j, 1)
          if (c == "\\") j++
          else if (c == "{") d++
          else if (c == "}" && !--d) break
          else if (c == "," && d == 1) { part[++np] = substr(w, k, j - k); k = j + 1 }
        }
        if (j > n) return w
        if (substr(w, i - 1, 1) == "$") { i = j; continue }
        if (np) part[++np] = substr(w, k, j - k)
        else if (substr(w, i, j - i + 1) ~ /^\{[^{}]+\.\.[^{}]+\}$/) part[np = 1] = "*"
        else continue
        if ((made += np) > 64) return substr(w, 1, i - 1) "*" substr(w, j + 1)
        for (k = 1; k <= np; k++) res = res (k > 1 ? " " : "") braces(substr(w, 1, i - 1) part[k] substr(w, j + 1))
        return res
      }
      return w
    }
'

# One segment per line, read quote-aware off the RAW string: dequoting first would turn `grep -E "a|rm -rf /"` into a fake rm segment. A line break in quotes is \037, and a text over several lines that is only recorded or searched is _; a $( ) keeps its place in the word, masked, and its text follows as segments of its own; after $$' bash and zsh disagree, so `raw` splits on every separator.
split_segments() { # raw command; reads classify's pipe_to_shell
  printf '%s' "$1" | LC_ALL=C awk -v piped="${pipe_to_shell:-0}" "$SHELL_WORDS_AWK$BRACES_AWK"'
    function judge() { }
    # Where the ${ } whose brace is at i ends; 0 when it does not on this line, or when it is the ${ cmd; } that runs a command.
    function param_end(s, i,   n, k, c, d) {
      if (substr(s, i + 1, 1) !~ /[A-Za-z0-9_#!@*?$-]/) return 0
      n = length(s)
      for (k = i + 1; k <= n; k++) {
        c = substr(s, k, 1)
        if (c == "\n") return 0
        if (c == "\\") k++
        else if (c == "\047" || c == "\"") { c = index(substr(s, k + 1), c); if (!c) return 0; k += c }
        else if (c == "`" || c == "$" && substr(s, k + 1, 1) == "(") k = cs_end(s, k)
        else if (c == "$" && substr(s, k + 1, 1) == "{") { d++; k++ }
        else if (c == "}" && !d--) return k
      }
      return 0
    }
    # 1 when the string that opens behind t is only recorded or searched: the message of a git commit, tag, merge, note or stash, the title, body or notes gh writes to a pr, issue or release (-t of view and list is a template it prints), a search pattern. Git hands other texts to a shell (foreach, --exec, an alias).
    function recorded(t) {
      if (piped) return 0
      gsub(/\\./, "x", t); gsub(/\047[^\047]*\047|"[^"]*"/, "_", t); sub(/[$]$/, "", t); gsub(/[ \t]+/, " ", t)
      while (sub(/^ ?(then|do|else|!|time|command|nohup|sudo|env|[A-Za-z_][A-Za-z0-9_]*=[^ ]*) /, "", t)) ;
      sub(/^ /, "", t)
      if (t ~ /^gh ((-R|--repo)[ =][^ ]+ )?(pr|issue|release) (create|new|edit|comment|review|merge|revert) (.* )?(-[tbn] ?|--(title|body|notes)[= ])$/) return 1
      if (t ~ /^([ef]?grep|rg|ag) ((-[A-Za-z0-9]+|--|[0-9]+) )*(--regexp[= ])?$/) return 1
      if (!sub(/^git ((-[Cc] [^ ]+|-[pP]|--no-pager|--git-dir[= ][^ ]+|--work-tree[= ][^ ]+) )*/, "", t)) return 0
      return t ~ /^(commit|tag|merge|notes|stash push) (.* )?(-[A-Za-z]*m ?|--message[= ])$/ || t ~ /^log (.* )?--grep[= ]$/ || t ~ /^grep ((-[A-Za-z0-9]+|--|[0-9]+) )*$/
    }
    function walk(s,   n, i, c, nx, d, e, x, sq, dq, ans, raw, dl, cm, seg, ws, br, keep, np, pw, qs, lines) {
      n = length(s); ws = 1
      for (i = 1; i <= n + 1; i++) {
        c = i > n ? "" : substr(s, i, 1); nx = substr(s, i + 1, 1)
        d = dl; dl = (c == "$" && !sq && !dq ? d + 1 : 0)
        if (cm && c == "\n") cm = sq = dq = 0
        if (c == "\n" && (sq || dq)) { seg = seg "\037"; lines = 1; continue }
        if (c == "\\" && nx == "\n" && !raw) {
          if (cm || sq) { seg = seg c; continue }
          if (dq) { seg = seg "\037"; lines = 1 }
          i++; continue
        }
        if (c == "\\" && !raw && (!sq || ans)) { seg = seg c nx; i += (nx != ""); continue }
        if (c == "\047" && !dq && !raw) {
          if (!sq && d > 1) { raw = 1; seg = seg c; continue }
          sq = !sq; if (sq) { ans = (d == 1); qs = seg; lines = 0 }
          else if (lines && !cm && recorded(qs)) seg = qs c "_"
          seg = seg c; continue
        }
        if (c == "\"" && !sq && !raw) {
          dq = !dq; if (dq) { qs = seg; lines = 0 }
          else if (lines && !cm && recorded(qs)) seg = qs c "_"
          seg = seg c; continue
        }
        if (!sq && !dq && c != "") {
          if (c == "#" && !raw && (seg == "" || substr(s, i - 1, 1) ~ /[ \t]/)) cm = 1
          if (!cm && !raw && c == "$" && nx == "(" && substr(s, i + 2, 1) != "(" && (e = cs_end(s, i)) <= n) {
            x = pw[++np] = substr(s, i + 2, e - i - 2); x = substr(x, 1, 200); gsub(/[^A-Za-z0-9_.\/-]/, "_", x)
            seg = seg "$(" x ")"; i = e; dl = 0; continue
          }
          if (!cm && !raw && i > keep) {
            if (c == "$" && nx == "{" && (e = param_end(s, i + 1))) keep = e
            # {} is xargs or find putting a path in, which check_rm reads off the cut.
            else if (c == "{" && match(substr(s, i, 4096), /^\{[^ \t\n;&|()<>`]*\}/) && (x = substr(s, i, RLENGTH)) ~ /,|\.\./ && x !~ /\{\}/) { keep = i + RLENGTH - 1; br = 1 }
          }
          if (i > keep) {
            if (c == " " || c == "\t") { if (br) { made = 0; seg = substr(seg, 1, ws - 1) braces(substr(seg, ws)); br = 0 }; seg = seg c; ws = length(seg) + 1; continue }
            if (c ~ /[;\n|&(){}]/) { if (c ~ /[|&]/ && nx == c) i++; c = "" }
          }
        }
        if (c == "") {
          if (br) { made = 0; seg = substr(seg, 1, ws - 1) braces(substr(seg, ws)); br = 0 }
          print seg; seg = ""; ws = 1
          e = np; np = 0; for (x = 1; x <= e; x++) walk(pw[x])
          continue
        }
        seg = seg c
      }
    }
    END { walk(buf) }'
}

# Shared block templates/blocks/heredoc-bodies.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/heredoc-bodies.md
# cc_strip_heredoc_bodies <mode> <command> [<reader ERE>] prints the command without the heredoc bodies the scan can place,
# their terminators dropped with them. Mode all drops every such body. Mode inert keeps a body a reader may run: its opener's line
# names a shell (rbash, mksh too), ssh, su, sudo -i/-s, runuser, chroot, exec, xargs, eval, source or `.`, or matches <reader ERE>
# (tested lowercased, unquoted, space-padded), or the reader can sit off that line: a `\` continuation, a trailing | ( { do then
# else, an unquoted $( ) ( ) <( ) but x=$( ), an fd number, a $ or quoted command word, a done/fi/esac/}/) lead. Once it drops a
# body, inert keeps every line if a later line pipes into a reader (other words may sit before it, but a grep or rg lead is a filter
# whatever its pattern names; `.`, source, eval or a $ command word first), or runs eval, a shell's -c or a $ command word after an
# x=$( ) or x="$( )" body. Mode cd is inert with eval, source, `.` and the ERE the only named readers, for a cd test: a body this
# shell runs is kept, one a named subshell runs is not. Every mode keeps every line after a `<<` the scan cannot place (quoted,
# after a #, in arithmetic, ${ } or $[ ], an odd delimiter, a quote or ${ open across its line, a backtick, $$', an unmatched ),
# a terminator with stray blanks) and a body with no terminator.
# Misses: inert drops a body fed to anything else (python3 -, node, at, a function, alias or coproc), written to a script a later
# line runs, or read into a variable by read; a case pattern's ) inside $( ) closes it early.
cc_strip_heredoc_bodies() {
  printf '%s\n' "$2" | heredoc_readers="${3:-}" LC_ALL=C awk -v how="$1" '
    BEGIN {
      rd = ENVIRON["heredoc_readers"]; sw = "((ba|z|da|k|c|tc|a|rba|mk|ok|ya)?sh|fish)"; hr = "[ /](eval|source|\\.) "
      sh = "[ /](" sw "|ssh|su|runuser|chroot|exec|xargs) |[ /](sudo|doas) ([^;&|()]* )?(-[a-z]*[is][a-z]*|--login|--shell) "
      shc = "[ /]" sw "( -[-a-z]+)* -[a-z]*c "
    }
    function reads(w) { return rd != "" && w ~ rd || w ~ hr || how != "cd" && w ~ sh }
    function norm(s) { s = tolower(s); gsub(/\\[^a-z0-9_]/, "", s); gsub(/["\047\\]/, "", s); gsub(/[<>|;&()]/, " & ", s); gsub(/[ \t]+/, " ", s); return " " s " " }
    function delim(s, j,   c, q, w) {
      q = ""; w = ""
      for (; j <= length(s); j++) {
        c = substr(s, j, 1)
        if (q != "") { if (c == q) q = ""; else w = w c; continue }
        if (c ~ /[ \t;&|<>()]/) break
        if (c == "\\") { j++; w = w substr(s, j, 1) } else if (c == "\047" || c == "\"") q = c; else w = w c
      }
      return q == "" ? w : ""
    }
    # One physical line; quote and $( ) state (st: p plain, v after =, q in "", w in ="", a/b arithmetic, e ${, s $[) carry across lines. 1 = ends in \.
    function scan(s,   n, i, c, nx, d, t, w, j) {
      n = length(s); cc = 0
      for (i = 1; i <= n; i++) {
        c = substr(s, i, 1); nx = substr(s, i + 1, 1); d = dl; dl = 0
        if (sq) {
          if (c == "<" && nx == "<") { off = 1; return 0 }
          if (c == "\\" && ans) i++; else if (c == "\047") sq = 0
          continue
        }
        if (c == "\\") { if (i == n) { dl = d; return 1 }; i++; pc = "x"; cs = 0; continue }
        if (dq) {
          if (c == "\"") { dq = 0; pc = c }
          else if (c == "`" || c == "<" && nx == "<") { off = 1; return 0 }
          else if (c == "$" && nx == "(") {
            if (substr(s, i + 2, 1) == "(") { st = st "b"; i += 2 } else { st = st (dq > 1 ? "w" : "q"); i++ }
            dq = 0; pc = "("; cs = 1
          }
          continue
        }
        if (cs && c !~ /[ \t]/) {
          if (c ~ /[$"`\047]/) cw = 1
          else if (c == ")" || match(substr(s, i, 6), /^(done|fi|esac|[}])([ \t;&|<>)]|$)/)) cl = 1
          else if (match(substr(s, i, 7), /^([{!]|then|do|else|elif|if|while|until)[ \t]/)) { i += RLENGTH - 1; pc = " "; continue }
          cs = 0
        }
        if (c == "\047") { if (d > 1) { off = 1; return 0 }; sq = 1; ans = (d == 1); pc = c; continue }
        if (c == "\"") { dq = 1 + (pc == "="); pc = c; continue }
        if (c == "`") { off = 1; return 0 }
        if (c == "#") {
          if (pc ~ /[ \t\n;&|()<>]/) { cc = i; if (index(substr(s, i), "<<") || substr(s, n, 1) == "\\") off = 1; return 0 }
          hash = 1
        }
        if (c == "$") {
          dl = d + 1
          if (nx == "(") {
            if (substr(s, i + 2, 1) == "(") { st = st "a"; i += 2 } else { st = st (pc == "=" ? "v" : "p"); i++ }
            pc = "("; cs = 1; continue
          }
          if (nx ~ /[{[]/) { st = st (nx == "{" ? "e" : "s"); i++; pc = nx; continue }
        }
        t = substr(st, length(st))
        if (c ~ /[]}[]/ && t == (c == "}" ? "e" : "s")) { if (c == "[") st = st t; else { st = substr(st, 1, length(st) - 1); pc = "x" }; continue }
        if (c == "(") { if (nx == "(") { st = st "a"; i++ } else st = st "p"; pc = c; cs = 1; continue }
        if (c == ")") {
          if (t ~ /^[es]?$/) { off = 1; return 0 }
          if (t ~ /[ab]/) { if (nx != ")") { off = 1; return 0 }; i++ }
          st = substr(st, 1, length(st) - 1); if (t ~ /[qbw]/) dq = 1 + (t == "w")
          pc = "x"; continue
        }
        if (c == "<" && nx == "<") {
          if (substr(s, i + 2, 1) == "<") { i += 2; pc = "<"; continue }
          if (hash || st ~ /[abes]/) { off = 1; return 0 }
          if (st ~ /p/ || sd0 != "" || substr(s, i - 1, 1) ~ /[0-9]/) k2 = 1
          j = i + 2; t = (substr(s, j, 1) == "-"); j += t
          while (substr(s, j, 1) ~ /[ \t]/) j++
          w = delim(s, j)
          if (w !~ /^[A-Za-z0-9_.-]+$/) { off = 1; return 0 }
          term[++nc] = w; tdash[nc] = t
          i++; pc = "<"; continue
        }
        if (c ~ /[;&|]/) cs = 1
        pc = c
      }
      return 0
    }
    { all[++na] = $0 }
    mode == 2 { out[++no] = $0; next }
    mode == 1 {
      t = $0; if (tdash[qi]) sub(/^\t+/, "", t)
      if (t == term[qi]) { if (keep) out[++no] = $0; else held[++nh] = $0; if (++qi > nc) { mode = 0; if (!keep) cut = 1; nh = 0 }; next }
      t = $0; gsub(/^[ \t]+|[ \t]+$/, "", t)
      if (t == term[qi]) { for (k = 1; k <= nh; k++) out[++no] = held[k]; nh = 0; out[++no] = $0; mode = 2; next }
      if (keep) out[++no] = $0; else held[++nh] = $0
      next
    }
    {
      out[++no] = $0
      if (cont) cflag = 1
      else { sd0 = st; startq = sq || dq; nc = 0; hash = 0; cw = 0; cl = 0; k2 = 0; cflag = 0; pc = "\n"; cs = 1; lw = ""; dl = 0 }
      lw = lw " " $0
      cont = scan($0)
      if (off) { mode = 2; next }
      if (cont || !nc) next
      if (startq || sq || dq || st ~ /[es]/) { mode = 2; next }
      t = cc ? substr($0, 1, cc - 1) : $0; sub(/[ \t]+$/, "", t)
      keep = how != "all" && (k2 || cw || cl || cflag || st ~ /[pab]/ || t ~ /(\|&?|[({]|(^|[ \t;&|])(do|then|else|elif))$/ || reads(norm(lw)))
      if (!keep && !c0) c0 = no; if (!keep && st ~ /[vw]/) cv = 1
      qi = 1; mode = 1; nh = 0
      next
    }
    END {
      if (mode == 1 && !keep) for (k = 1; k <= nh; k++) out[++no] = held[k]
      for (k = c0; cut && how != "all" && k <= no; k++) {
        t = out[k]; if (t ~ /[|(]&?[ \t]*$/ && k < no) t = t " " out[k + 1]
        u = t = norm(t); r = cv && (t ~ / eval |(^|[;&|]) \$/ || how != "cd" && t ~ shc)
        while (!r && match(u, /\|/)) { u = substr(u, RSTART + 1); p = u; sub(/^( [&(])+ /, " ", p); sub(/[;&|()].*/, " ", p); r = p !~ /^ ([ef]?grep|rg) / && (rd != "" && p ~ rd || how != "cd" && p ~ sh || p ~ /^ (\$[a-z_{]|(\.|source|eval) )/) }
        if (r) { for (k = 1; k <= na; k++) print all[k]; exit }
      }
      for (k = 1; k <= no; k++) print out[k]
    }'
}

lead_word() {
  printf '%s' "$1" | awk "$TAKES_AWK"'
    # A value skip that leaves no command word (sudo -u rm -rf /) falls back to the unskipped reading, so a misread value keeps the old verdict.
    function lead(vals,   i, w) { i = lead_at(a, n, vals, ""); w = i ? a[i] : ""; sub(/^.*\//, "", w); return w }
    { n = split($0, a, " "); l = lead(1); if (l == "") l = lead(0); print l }'
}


READERS=' echo printf cat grep egrep fgrep rg ag ack less more head tail wc sort uniq jq yq column ls tree stat file diff comm man which type printenv true false date basename dirname pwd '

is_reader() {
  local w="$1"
  case "$w" in
    git) return 1 ;;  # `git` is decided by its subcommand, not by being git
    "") return 0 ;;
  esac
  case "$READERS" in *" $w "*) return 0 ;; esac
  return 1
}

# commit can lose nothing, and its message is prose: "remove the drop table step" would otherwise trip the SQL rules.
git_safe_subcmd() {
  case "$1" in
    log|show|diff|status|blame|ls-files|ls-remote|rev-parse|describe|config|remote|fetch|shortlog|grep|cat-file|whatchanged) return 0 ;;
    commit|add|tag|merge|revert|cherry-pick|rebase|pull|clone|init|apply|am|submodule|bisect|notes|mv) return 0 ;;
  esac
  return 1
}

SQL_CLIENTS='mysql|mysqldump|mariadb|psql|pgcli|sqlite3|sqlcmd|mongosh|mongo|redis-cli|clickhouse-client|cockroach|snowsql|usql|sqlplus|dbmate|tinker|artisan|rails|sequelize|knex|prisma|wrangler|supabase|pscale|planetscale|bq|duckdb|influx|cqlsh|turso|libsql|flyway|liquibase|doctrine|alembic|typeorm'

# Matched against the whole command: a heredoc body (mysql <<SQL, DROP TABLE x;) splits into segments that no longer name the client.
SQL_CLIENT_RE=" ($SQL_CLIENTS) "

# A client run by its path too (/usr/bin/mysql, ./bin/psql, ~/bin/mysql), matched only on a command's own words, where a quoted
# "see /docs/mysql" is one word that opens with no path.
SQL_RUN_RE=" (([.][.]?|~)?/([^ /]+/)*)?($SQL_CLIENTS) "

# The same in the whole normalised command, where a bracket, a separator or a path may stand before the client.
SQL_NAMED_RE="[ (\`;&|/]($SQL_CLIENTS) "

# A pipe into a name that ends in sh, as curl … | sh is written.
PIPE_SHELL_RE='[|] *(sudo )?[a-z]*sh'

# What can open a statement with no space before its first word: a ;, a flag that carries SQL, the bracket of a call that runs it. Not every = or bracket: --message= and Log::info( hold prose.
SQL_OPENER='(;|--?[a-z-]*(command|execute|eval|query|sql)=| -[a-z0-9]*[ceq]|(statement|unprepared|exec[a-z_]*|query[a-z_]*|raw|select|insert|update|delete)[(])'
SQL_VERB='(drop|truncate|alter|delete|update) '

# Puts a space before each statement such an opener is glued to, where the SQL rows read one; a quoted message, name, title, body or description stays as typed.
space_sql() { # raw command
  printf '%s' "$1" | LC_ALL=C awk -v opener="$SQL_OPENER" -v verb="$SQL_VERB" '
    { buf = (NR == 1 ? $0 : buf "\n" $0) }
    END {
      prose = " (--?(message|name|title|body|description)|-m)[= ]?[\\\\]?(\"[^\"]*\"|\047[^\047]*\047)"
      glued = opener "([\\\\]*[\"\047])*" verb
      low = tolower(buf); gsub(/[\t\n]/, " ", low)
      while (match(low, glued)) {
        at = RSTART; len = RLENGTH
        if (match(low, prose) && RSTART < at) cut = RSTART + RLENGTH - 1
        else { match(substr(low, at, len), verb "$"); cut = at + RSTART - 2; sp = " " }
        out = out substr(buf, 1, cut) sp; sp = ""
        buf = substr(buf, cut + 1); low = substr(low, cut + 1)
      }
      printf "%s", out buf
    }'
}

# Each statement over several lines in a here-document whose opening line names a SQL client, on one line.
sql_heredocs() { # raw command, heredoc bodies stripped
  printf '%s\n' "$1" | LC_ALL=C awk -v client="$SQL_RUN_RE" '
    function statements(   n, i, p) {
      n = split(sql, p, ";")
      for (i = 1; i <= n; i++) if (p[i] ~ /[^\037 ].*\037.*[^\037 ]/ && tolower(p[i]) ~ /drop|truncate|alter|delete|update/) { gsub(/\037/, " ", p[i]); print p[i] }
      sql = stop = ""
    }
    stop != "" { t = $0; sub(/^\t+/, "", t); if (t == stop) statements(); else sql = sql "\037" $0; next }
    {
      gsub(/<<</, " "); t = " " tolower($0) " "; gsub(/["\047\\|;&<>()]/, " ", t); gsub(/[ \t]+/, " ", t)
      if (t ~ client && match($0, /<<-?[ \t]*["\047\\]?[A-Za-z0-9_.-]+/)) { stop = substr($0, RSTART, RLENGTH); sub(/^<<-?[ \t]*["\047\\]?/, "", stop) }
    }
    END { statements() }'
}

# TAB-separated: tier (deny or ask; +sql fires only in SQL context, +word only where the command's own words say it, not a quoted mention), ERE over the space-padded segment, what it does, the alternative.
# The cloud row reads wrangler's words up to execute: a delete behind `d1 execute` is its statement, which the SQL rows judge.
rules() {
  cat <<'RULES'
deny	[ /]artisan (migrate:(fresh|reset|refresh)|db:wipe)	drops every table in the configured database and re-runs migrations	`php artisan migrate` applies pending migrations without touching existing rows
deny	[ /](rails|rake) db:(drop|reset|schema:load|structure:load|migrate:reset)	drops or reloads the whole schema, discarding every row	`rails db:migrate` for pending migrations
deny	manage.py (flush|sqlflush)( |$)	deletes all rows from every table	a targeted queryset delete, or a fixture load into a test database
deny	manage.py migrate [a-z_]+ zero( |$)	unapplies every migration for the app, dropping its tables	migrate to a named migration instead of `zero`
deny	prisma migrate reset	drops the database and replays all migrations	`prisma migrate dev` for a new migration; `prisma migrate deploy` in CI
deny	prisma db push .*(--force-reset|--accept-data-loss)	rewrites the schema accepting row loss	generate a migration and review its SQL first
deny	sequelize[a-z-]* db:drop	drops the database	`db:migrate:undo` unapplies one migration
deny	db:migrate:undo:all	unapplies every migration, dropping the schema	undo a single migration by name
deny	typeorm schema:drop	drops every table the entities map to	generate and review a migration
deny	knex migrate:rollback .*--all	rolls back every migration, dropping the schema	roll back one batch
deny	alembic downgrade base	unapplies every migration, dropping the schema	downgrade to a named revision
deny	supabase db reset	drops the local/linked database and replays migrations	`supabase migration up`
deny	doctrine:(schema:drop|database:drop)	drops the schema or the database	`doctrine:migrations:migrate`
deny	doctrine:fixtures:load( |$)	purges every table before loading fixtures	add `--append` to load without purging
deny	flyway clean	drops every object in the configured schemas	`flyway migrate`
deny	liquibase (drop-all|dropall)	drops every object in the schema	`liquibase update`
deny	[ /]wp db (reset|drop)	drops the WordPress database	`wp db export` first, then a scoped query
denysql	 drop (table|database|schema)( |$)	an executed DROP removes the object and its data outright	take a dump first, and scope the statement
denysql	 alter table [^;]* drop column 	an executed DROP COLUMN removes the column and every value in it	take a dump first, and scope the statement
denysql	 truncate (table )?[a-z_`\[]	TRUNCATE empties the table and is not transactional on every engine	a DELETE with a WHERE clause inside a transaction
deny	[ /]dropdb( |$)	drops a PostgreSQL database	dump it first
deny	mysqladmin .*drop	drops a MySQL database	dump it first
denysql	(flushall|flushdb)( |$)	empties the Redis keyspace, including anything persisted	delete the specific keys or use a scoped pattern
denysql	dropdatabase\(	drops the MongoDB database	drop the specific collection, after a dump
denysql	\.drop\( *\)	drops the MongoDB collection and every document in it	`deleteMany` with a filter, after a dump
denysql	deletemany\( *\{ *\}	an empty filter matches every document in the collection	pass a filter
deny	 git (filter-branch|filter-repo)	rewrites every commit; old objects become unreachable	work on a copy of the repo, or a scratch clone
deny	 git reflog expire	discards the reflog, which is the recovery path for a bad reset	leave the reflog alone; it expires on its own
deny	 git gc .*--prune=now	prunes unreachable objects immediately, destroying the recovery path	plain `git gc`
deny	 git push( [^ ]+)* (--force|-[a-eg-z]*f[a-z]*)( |$)	overwrites remote history for everyone who has pulled it	`--force-with-lease`, and only on a branch you own
deny	 git push .* [+][a-z0-9_./*-]+( |$|:)	a leading + on the refspec is a force push under another name	`--force-with-lease`, and only on a branch you own
deny	 git push( [^ ]+)* --m(i(r(r(or?)?)?)?)?( |$)	deletes every remote ref the local repository lacks	push the branches you mean by name
ask	 git push( [^ ]+)* (--de(l(e(te?)?)?)?|-[a-ce-z]*d[a-z]*)( |$)	deletes a branch on the shared remote; its commits survive only where another branch or tag holds them	confirm it is merged, or delete it in the host UI where it is reviewable
ask	 git push( [^ ]+)* :[^ :]+( |$)	an empty source before the colon deletes the branch on the shared remote, as --delete does	confirm it is merged, or delete it in the host UI where it is reviewable
deny	 git update-ref -d	deletes a ref directly, bypassing the reflog protections	`git branch -d`
deny	 git clean ((([^ -][^ ]*|-|-[^ -][^ ]*|--[^ ]+) )*(--force|--interactive|--[^ =]+=[^ ]*|[^ -][^ ]*|-([^ e-]|[^ -][^ ]*[^ e-])|--([^ e-]|[^ e-][^ ]*[^ e-])) )?-[a-df-z]*x[a-z]*( |$)	-x also removes IGNORED files: .env, local configs, credentials	`git clean -fd` (leaves ignored files), or `git stash -u`
deny	 > \.env( |$)	truncates .env to empty; the credentials are gone	write to a temp file and move it into place
deny	docker(-| )compose .*down .*(-v( |$)|--volumes)	removes named volumes, which is where the database lives	`docker compose down` keeps volumes
deny	 docker volume (rm|prune)	deletes container volumes and everything stored in them	inspect first; remove one volume by name after a dump
deny	 docker system prune .*(-a|--all|--volumes)	removes volumes and all unused images across the machine	prune images only, or scope to one project
deny	 kubectl delete (ns|namespace|pvc|persistentvolumeclaim|statefulset|sts)( |$)	deletes persistent storage or the whole namespace	scale to zero, or delete a single pod
deny	 terraform destroy	tears down every managed resource, including databases	`terraform plan -destroy` and read it
denyword	 tofu destroy	tears down every managed resource, including databases	`tofu plan -destroy` and read it
denyword	 cdk destroy( |$)	deletes the stacks and every resource in them without a retain policy	`cdk list` and `cdk diff` show what is deployed; delete a stack in the console
denyword	[ /]sail down .*(-v( |$)|--volumes)	removes named volumes, which is where the database lives	`sail down` keeps volumes
denyword	 podman(-| )compose .*down .*(-v( |$)|--volumes)	removes named volumes, which is where the database lives	`podman compose down` keeps volumes
denyword	 podman volume (rm|remove|prune)	deletes container volumes and everything stored in them	`podman volume export` it first, and let the user remove it
denyword	 dotnet ef database drop( |$)	drops the database the DbContext points at	`dotnet ef database drop --dry-run` names it; `dotnet ef database update` applies pending migrations
denyword	 mix (do .*)?ecto\.(drop|reset)( |,|$)	drops the repository's database; ecto.reset then creates an empty one	`mix ecto.migrate` applies pending migrations; `mix ecto.rollback` undoes one
deny	 pulumi destroy	tears down every resource in the stack	`pulumi preview --diff`
deny	 aws s3 (rb |rm .*--recursive|sync .*--delete)	deletes bucket contents; versioning may not be on	list the keys first, delete a prefix explicitly
deny	 (gsutil|gcloud storage)( [^ ]+)* rm( [^ ]+)* (-[a-z]*r[a-z]*|--recursive)( |$)	deletes every object under the prefix; versioning may not be on	list the objects first, delete a prefix explicitly
deny	 aws [a-z0-9-]+ (delete|terminate|purge)[a-z-]*	an AWS delete/terminate call is not undoable from the CLI	do it in the console where the confirmation names the resource
deny	 (gcloud|az|doctl|pscale|flyctl|fly|heroku) .*(delete|destroy)( |$)| wrangler (([^e ]|e[^x ]|ex[^e ]|exe[^c ]|exec[^u ]|execu[^t ]|execut[^e ]|execute[^ ])[^ ]* |(e|ex|exe|exec|execu|execut) )*(delete|destroy)( |$)	a cloud delete removes a live resource for everyone	do it in the provider console
deny	 heroku pg:reset	drops every table in the Heroku Postgres database	`heroku pg:backups:capture` first
deny	 gh (repo|release|secret) delete	deletes a GitHub resource for the whole repository	delete it in the web UI
deny	 gh api( [^ ]+)* (-x ?|--method[ =]?)delete( [^ ]+)* (https?://[^ /]+)?/?repos/[^/ ]+/[^/ ]+/?( |$)| gh api( [^ ]+)* (https?://[^ /]+)?/?repos/[^/ ]+/[^/ ]+/?( [^ ]+)* (-x ?|--method[ =]?)delete( |$)	deletes the whole repository through the API, as gh repo delete does	delete it in the web UI
deny	 firebase( [^ ]+)* firestore:delete( [^ ]+)* --all-collections	deletes every document in every Firestore collection	export first (`gcloud firestore export`), then delete one collection path
deny	 npm unpublish	removes a published package version other projects may depend on	deprecate it instead
deny	[ /]mkfs(\.[a-z0-9]+)?( |$)	formats a filesystem	nothing about this belongs in an agent session
deny	 dd .*of= */dev/	writes directly over a block device	nothing about this belongs in an agent session
deny	 > /dev/(sd|nvme|disk|hd)	writes over a raw disk	nothing about this belongs in an agent session
ask	 git stash (clear|drop)	discards stashed work with no reflog to recover it	`git stash list` and drop one entry by index
ask	 git push .*--force-with-lease	rewrites remote history, but only if nobody else pushed	confirm the branch is yours
ask	[ /]artisan migrate .*--force	runs pending migrations in production, including destructive ones	read the pending migrations first
ask	 docker system prune	removes unused containers, networks and images	scope it to one project
ask	 kubectl delete 	removes a live cluster object	`--dry-run=client` first
ask	 helm (uninstall|delete) 	removes a release and possibly its storage	`helm get manifest` first
ask	 (terraform|tofu) apply .*-auto-approve	applies without showing the plan, which may include destroys	apply without -auto-approve and read the plan
ask	 vagrant destroy	deletes the VM and its disk	`vagrant halt`
ask	 (vercel|railway|netlify) (remove|rm|down)( |$)	removes a deployment or project	do it in the dashboard
ask	 gh api( [^ ]+)* (-x|--method)( |=)?delete( |$)	sends a DELETE to the GitHub API, removing whatever the endpoint names	read the endpoint first; a repo, release or secret is better deleted in the web UI
ask	 npm publish	publishes to a public registry; the version can never be reused	`npm publish --dry-run`
askword	 pnpm publish( |$)	publishes to a public registry; the version can never be reused	`pnpm publish --dry-run`
askword	 yarn (workspace [^ ]+ )?publish( |$)	publishes to a public registry; the version can never be reused	`yarn pack` builds the tarball without publishing it
askword	 cargo publish( |$)	publishes to a public registry; a version can be yanked, never deleted or reused	`cargo publish --dry-run`
askword	 twine upload( |$)	uploads to PyPI, where a file name can never be reused	`twine check dist/*`, then `twine upload --repository testpypi dist/*`
askword	 gem push( |$)	publishes to a public gem server; a yanked version can never be reused	`gem build` it and `gem install --local` the file first
askword	 poetry publish( |$)	uploads to PyPI, where a file name can never be reused	`poetry publish --dry-run`
ask	 crontab -r( |$)	removes every cron job for the user with no confirmation and no backup	`crontab -l > crontab.bak` first, or `crontab -e` to remove one line
RULES
}

# Prints -, then |CLI for each CLI whose every ruled command here is a preview by that CLI's own flag (for tofu, podman, cdk, dotnet and the publishers behind npm a help call too, for twine and poetry an upload to Test PyPI). The last such flag wins; a spelling other than the exact one (--dry-run=none, --no-dry) turns it off.
# With fed it prints the CLIs that run for real on what a pipe, a substitution or a variable hands them, which may be a preview's output.
previewed() { # raw segment, or the raw command and fed
  printf '%s' "$1" | LC_ALL=C awk -v lone_brace=1 -v bare_subst=1 -v fed="${2:-}" "$SHELL_WORDS_AWK$TAKES_AWK"'
    BEGIN {
      flag["npm"] = flag["helm"] = "^--dry-run(=true)?$"; flag["kubectl"] = "^--dry-run=(client|server)$"
      flag["aws s3"] = "^--dryrun$"; flag["aws ec2"] = "^--dry-run$"; flag["git push"] = "^(--dry-run|-n)$"
      # cdk destroy has no dry run and ignores an option it does not know, so --dry-run there destroys.
      flag["tofu"] = "^-(-?help|h)$"; flag["podman"] = "^--help$"; flag["cdk"] = "^(--help|-h)$"; flag["dotnet"] = flag["cargo"] = flag["poetry"] = "^(--dry-run|--help|-h)$"
      flag["pnpm"] = "^(--dry-run(=true)?|--help)$"; flag["yarn npm"] = "^(--dry-run|-n)$"
      # Yarn 1 has no dry run either: yarn publish --dry-run publishes.
      flag["yarn"] = flag["twine"] = flag["gem"] = "^(--help|-h)$"
    }
    # twine and poetry: test and url are 1 for Test PyPI, -1 for another; a URL outranks a name, in twine as here.
    function repository(w) {
      sub(/^TWINE_REPOSITORY_URL=/, "--repository-url=", w); sub(/^(TWINE_REPOSITORY=|-r=?)/, "--repository=", w)
      if (w ~ /^--repository=/) test = w ~ /=testpypi$/ ? 1 : -1
      else if (w ~ /^--repository-/) url = w ~ /^--repository-url=https:\/\/test\.pypi\.org(\/|$)/ ? 1 : -1
    }
    function judge(   j, k, c, w, a, v, f, on, yarn, dyn) {
      word()
      for (j = 1; j <= nw; j++) if (wv[j] ~ /[$`]/) dyn = 1
      for (j = 1; j <= nw; j++) {
        c = tolower(base(wv[j]))
        if (c !~ /^(npm|kubectl|helm|aws|git|tofu|podman|cdk|dotnet|pnpm|yarn|cargo|twine|gem|poetry)$/) continue
        a = ""; v = ""; on = 0; test = 0; url = 0; if (c == "yarn") yarn = 1
        if (c == "twine") for (k = 1; k < j; k++) repository(wv[k])
        # A second command of find -exec starts behind an escaped ; or at the CLI name.
        for (k = j + 1; k <= nw && wv[k] !~ /^(--|;)$/ && tolower(base(wv[k])) != c; k++) {
          w = wv[k]
          if (w !~ /^-./) { if (a == "") a = tolower(w); v = v " " tolower(w); continue }
          if (k < nw && c ~ /^(twine|poetry)$/ && takes(c " " a, w)) w = w "=" wv[++k]
          if (c ~ /^(twine|poetry)$/) repository(w)
          f = c ~ /^(aws|git)$/ ? c " " a : c == "npm" && yarn ? "yarn npm" : c
          if (f in flag && w ~ flag[f]) on = !(c ~ /npm$/ && w !~ /=/ && wv[k + 1] ~ /^false$|[$`]/ && k < nw)
          else if (w ~ /^--?(no-)*dr/) on = 0
          if (c ~ /npm$/ && wv[k + 1] ~ /^(true|false)$/ || takes(c, w) && (c != "npm" || wv[k + 1] !~ /^-/) || takes(c " " a, w)) k++
        }
        if (c ~ /^(twine|poetry)$/ && (url ? url > 0 : test > 0)) on = 1
        if ((c v " ") ~ /^(npm (un)?publish |(pnpm|cargo|poetry) publish |yarn (workspace [^ ]* )?publish |twine upload |gem push |kubectl delete |helm (uninstall|delete) |git push |aws [^ ]* (rb|rm|sync|delete|terminate|purge)|(tofu|cdk) destroy |podman (compose|volume (rm|remove|prune)) |dotnet ef database drop )/) {
          if (c == "git") c = "git push"
          if (!on && (fed == "" || c != "git push" && (dyn || last == "|"))) wet[c] = 1
          if (on) dry[c] = 1
        }
      }
      queue(); queue_strings("")
      # A group or a line break behind a | is still fed by it; a second | makes it an or.
      if (nw || last != "|" || sep !~ /^[({&\n]$/) last = !nw && last == "|" && sep == "|" ? "" : sep
      nw = 0; redir = 0
    }
    END {
      nq = 1; q[1] = buf; for (qi = 1; qi <= nq; qi++) { last = ""; scan(q[qi], 0) }
      printf "-"
      if (fed != "") { for (c in wet) printf "|%s", c } else for (c in dry) if (!(c in wet)) printf "|%s", c
    }'
}

# Each command's words on a line, lowercased and padded, a word that holds a blank as one: the text of a command the shell runs, without the prose its arguments quote.
command_words() { # raw segment, 1 when a shell reads the output
  printf '%s' "$1" | LC_ALL=C awk -v lone_brace=1 -v bare_subst=1 -v piped="$2" "$SHELL_WORDS_AWK"'
    function judge(   j, x, t) {
      word()
      for (j = 1; j <= nw; j++) { x = wv[j]; gsub(/[ \t\n]/, "_", x); t = t " " x }
      if (nw) print tolower(t) " "
      queue(); queue_strings(piped ? "|echo|printf" : "")
      nw = 0; redir = 0
    }
    END { nq = 1; q[1] = buf; for (qi = 1; qi <= nq; qi++) scan(q[qi], 0) }'
}

# Shared block templates/blocks/human-prompt.md — edit there, re-paste byte-for-byte.
# Why, limits, history: rationale/derivations/templates-and-blocks.md § templates/blocks/human-prompt.md
# cc_human_jq prints jq definitions over one transcript entry, for a filter to put first: atext (its text blocks, joined),
#   utext (its text, a string or blocks), lead (utext less one leading space or newline), ide_skip (a user entry with its leading
#   <ide_…>…</ide_…> context cut, kept whole when that is all it holds), human (a message the user typed: type user, not isMeta,
#   no isCompactSummary or tool_result, and lead opening with no harness frame: a task notification, a slash or local command's tags,
#   a system reminder, a relayed <hc from=…> or <relay from=…> prompt, IDE context alone, the Create PR button, a ! shell line or its
#   output, another session's or a CI event, [SYSTEM NOTIFICATION, Stop hook feedback:, Caveat:), cmd_args (a slash command's
#   <command-args> text) and typed (a slash command: no compaction summary, lead opening with <command-message> or <command-name>,
#   cmd_args holding more than blanks): `human or typed` is the person asking. ide_skip goes first.
# Misses: a harness frame not in that list, read as typed; a subagent's prompt (isSidechain), which a caller that can see one rules out.
cc_human_jq() {
  printf '%s\n' '
  def atext: [(.message.content // [])[]? | select(type == "object" and .type == "text") | .text] | join("\n");
  def utext: if (.message.content | type) == "string" then .message.content else atext end;
  def lead: utext | ltrimstr(" ") | ltrimstr("\n");
  def human: .type == "user" and (.isMeta != true) and (.isCompactSummary | not)
    and ([(.message.content // [])[]? | select(type == "object" and .type == "tool_result")] | length) == 0
    and (lead as $l | any("<task-notification", "<command-name>", "<command-message>", "<command-args>", "<local-command-",
      "<system-reminder>", "<hc from=", "<relay from=", "<ide_", "<create-pr-command>", "<bash-input>", "<bash-stdout>", "<bash-stderr>",
      "<agent-message", "<cross-session-message", "<ci-monitor-event", "<side-sessions-event", "[SYSTEM NOTIFICATION",
      "Stop hook feedback:", "Caveat:", "Another Claude session sent"; . as $p | $l | startswith($p)) | not);
  def cmd_args: [utext | capture("<command-args>(?<a>[\\s\\S]*?)</command-args>") | .a] | first // "";
  def typed: .type == "user" and (.isMeta != true) and (.isCompactSummary | not) and (.message.content | type == "string")
    and (lead | startswith("<command-message>") or startswith("<command-name>")) and (cmd_args | test("\\S"));
  def ide_skip: if .type == "user" and (.message.content | if type == "string" then contains("<ide_")
      elif type == "array" then any(.[]; type == "object" and .type == "text" and (.text | type == "string" and contains("<ide_")))
      else false end) then .message.content |= (
      def strip: sub("^\\s*(<ide_[a-z_]+>[\\s\\S]*?</ide_[a-z_]+>\\s*)+"; "");
      if type == "string" then (strip as $s | if $s == "" then . else $s end)
      elif type == "array" then ([ .[] | if type == "object" and .type == "text" then .text |= strip else . end
          | select((type == "object" and .type == "text" and .text == "") | not) ] as $s | if ($s | length) == 0 then . else $s end)
      else . end) else . end;'
}

# 0 when the user's latest typed message (cc_human_jq's human or typed after ide_skip, no subagent's prompt; a human one opening with <
# reads as empty) holds, outside the branch names, no negation, condition (if, unless, should) or take-back word (keep, leave, locally,
# wait, cancel, hold off, nevermind, stop), and for each branch this push deletes has a clause (a sentence cut again at commas and "but")
# naming that exact branch, delete, remove or drop, and the remote by its own name, or by the word remote when $rw lists the branch. A
# question asks only with can, could, would or will you, or please. remote/branch names a remote-tracking ref, so it names neither.
ASKED_JQ='
  def words: [splits("[\\s`\"\u0027(),]+") | sub("[.:!?;]+$"; "") | select(. != "")];
  def esc: gsub("(?<c>[.*+?^${}()|\\[\\]\\\\])"; "\\\(.c)");
  def asks($b): words as $w | any($rw | splits(" "); . == $b) as $bare
    | any($w[]; . == $b or . == "refs/heads/" + $b or . == ":" + $b)
      and test("\\b(delet(e|ing)|remov(e|ing)|drop(ping)?)\\b"; "i")
      and any($w[]; . == $r or ($bare and ascii_downcase == "remote"));
  ($b | split(" ")) as $bs
  | (last(inputs | fromjson? | select(type == "object") | ide_skip | select((human or typed) and .isSidechain != true)) // {}
    | if typed then cmd_args elif (lead | startswith("<")) then "" else utext end) as $m
  | [$m | scan("(?:[^.!?;\\n]|[.!?;](?=\\S))+[.!?;]*")
      | select((test("[?]\\s*$") | not) or test("\\b(can|could|would|will) you\\b|\\bplease\\b"; "i"))
      | splits(",|\\bbut\\b"; "i")] as $cl
  | ($bs | length) > 0
    and (reduce $bs[] as $b ($m; gsub("(?<![\\w.@+-])" + ($b | esc) + "(?![\\w@+/-])"; " "))
      | test("n[\u0027\u2019]t\\b|\\b(not|never|no|nor|cannot|if|unless|should|keep\\w*|kept|leav\\w*|locally|wait\\w*|cancel\\w*|hold\\s+off|nevermind|stop)\\b"; "i") | not)
    and all($bs[]; . as $b | any($cl[]; asks($b)))'
user_asked_branch_delete() { # case-preserved padded segment, the raw segment; reads the transcript's last 8 MiB once per remote and branch list
  local w words i f remote="" refs=() del=0 val=0 at=0 bs="" key rw="" one d
  [ -n "${GUARD_TRANSCRIPT:-}" ] && [ -f "$GUARD_TRANSCRIPT" ] && [ "${JUDGED_TOOL:-Bash}" = Bash ] && [ "${RUN_BY:--}" != away ] || return 1
  read -ra words <<< "$1"
  for ((i = 0; i < ${#words[@]}; i++)); do
    w=${words[$i]}
    if [ "$at" -eq 0 ]; then [ "$w" = push ] && [ "${words[$((i - 1))]:-}" = git ] && at=1; continue; fi
    if [ "$val" -eq 1 ]; then val=0; continue; fi
    case "$w" in
      -d|--de|--del|--dele|--delet|--delete) del=1 ;;
      -o|--push-option|--repo|--receive-pack|--exec) val=1 ;;
      --*) ;;
      # A short-flag group (-qd): after an o, the rest of the group or else the next word is the push option's value.
      -*) f=${w%%o*}; case "$f" in *d*) del=1 ;; esac; [ "$f" = "${w%o}" ] && [ "$f" != "$w" ] && val=1 ;;
      *) [[ $w =~ ^:?[A-Za-z0-9._/@+-]+$ ]] || return 1
         if [ -z "$remote" ]; then remote=$w; else refs+=("$w"); fi ;;
    esac
  done
  for w in ${refs[@]+"${refs[@]}"}; do
    if [ "$del" -eq 1 ]; then case "$w" in *:*) return 1 ;; esac
    else case "$w" in :*) w=${w#:} ;; *) continue ;; esac
    fi
    bs="$bs ${w#refs/heads/}"
  done
  [ -n "$remote" ] && [ -n "$bs" ] || return 1
  key="$remote$bs"
  [ "${ASKED_KEY:-}" = "$key" ] && return "$ASKED_RC"
  ASKED_KEY=$key; ASKED_RC=1
  # The word remote counts only for a push typed as git push in the command's own cwd, to that repo's one remote or the branch's upstream.
  read -r w f _ <<< "${2:-}"
  if [ "${CWD_MOVED:-0}" -eq 0 ] && [ "$w $f" = "git push" ] && d=$(command_cwd_abs) && [ -n "$d" ]; then
    one=$(repo_git "$d" remote 2>/dev/null)
    for w in $bs; do
      { [ "$one" = "$remote" ] || [ "$(repo_git "$d" config --get "branch.$w.remote" 2>/dev/null)" = "$remote" ]; } && rw="$rw $w"
    done
  fi
  tail -c 8388608 "$GUARD_TRANSCRIPT" 2>/dev/null | jq -nRe --arg r "$remote" --arg b "${bs# }" --arg rw "${rw# }" "$(cc_human_jq)$ASKED_JQ" >/dev/null 2>&1 && ASKED_RC=0
  return "$ASKED_RC"
}

# An uppercase letter makes a rule case-sensitive, matched on the case-preserved form: git branch -D is not -d.
match_rule_table() { # padded segment, the same lowercased, sql_ctx 0|1, the raw segment, line or whole for judge_lines, sql for a statement; reads classify's body and piped
  local segn="$1" segn_lc="$2" sql_ctx="$3" part="${5:-}" tier re what alt skip="" fed="" words="" w ok='^-(\|[a-z0-9 ]+)*$'
  while IFS=$'\t' read -r tier re what alt; do
    [ -n "$tier" ] || continue
    # A builtin test first: a command with an option before its verb walks the table twice, at a grep per row.
    [[ $segn =~ $re || $segn_lc =~ $re ]] || continue
    # As in judge_segment: another machine's .env is not this one.
    [ "$RUN_BY" = away ] && [[ $what == 'truncates .env '* ]] && continue
    case "$part:$tier" in line:*word|sql:*word|whole:deny|whole:ask|sql:deny|sql:ask) continue ;; esac
    case "$tier" in
      *sql) [ "$sql_ctx" -eq 1 ] || continue
            tier="${tier%sql}"
            [ "$tier" = deny ] && tmpfs_db "$4" && continue ;;
      *word)
        [ -n "$words" ] || words=$(command_words "$4" "${piped:-0}") || words=$segn_lc
        while IFS= read -r w; do [[ $w =~ $re ]] && break; done <<< "$words"
        [[ $w =~ $re ]] || continue
        tier="${tier%word}" ;;
    esac
    [ "$tier" = deny ] && [[ $what == 'deletes container volumes '* ]] && absent_volumes "$4" && continue
    [ "$tier" = ask ] && [[ $what == *' on the shared remote'* ]] && user_asked_branch_delete "$1" "$4" && continue
    case "$body" in *dry*|*help*|*' -h'*|*test*pypi*|*git*' -n'*|*yarn*' -n'*)
      # Anything but its own -|CLI form, an awk that failed above all, skips nothing.
      [ -n "$skip" ] || { skip=$(previewed "$4"); [[ $skip =~ $ok ]] || skip=-; }
      if [[ $re =~ ^\ ($skip)[\ \(] ]]; then
        [ -n "$fed" ] || fed=$(previewed "$body" fed)
        [[ $fed =~ $ok ]] && ! [[ $re =~ ^\ ($fed)[\ \(] ]] && continue
      fi ;;
    esac
    if printf '%s' "$re" | grep -q '[A-Z]'; then
      [[ $segn =~ $re ]] && set_verdict "$tier" "$what" "$alt" "$segn"
    else
      [[ $segn_lc =~ $re ]] && set_verdict "$tier" "$what" "$alt" "$segn_lc"
    fi
    [ "$VERDICT" = "deny" ] && break
  done < <(rules)
}

VERDICT=allow   # allow | ask | deny
CWD_MOVED=0     # 1 when the command cds: its relative paths do not resolve against this process's cwd
RUN_BY=-        # what runs the string judge_nested is in, as nested_commands names it
CD_RE='[ ;&|(](cd|pushd)[ ;&|)]|[ ;&|(/]env( -[upa] [^ ]+| -[^ ]*| [a-z_][a-z0-9_]*=[^ ]*)* (-[a-z]*c|--chdir)[ =]'
V_WHAT=""       # what the command does
V_ALT=""        # the non-destructive alternative
V_MATCH=""      # the segment that matched

V_KIND=""      # "cd" for a failing-cd deny, whose reason invites the corrected retry
V_NOTE=""      # a note for the user (systemMessage), never a prompt: a hook or signing bypass

note() { [ -n "$V_NOTE" ] || V_NOTE="command-guard: noted, not asked — $1."; }

set_verdict() { # tier what alt match [kind]
  [ "$VERDICT" = "deny" ] && return 0
  [ "$VERDICT" = "ask" ] && [ "$1" = "ask" ] && return 0
  VERDICT="$1"; V_WHAT="$2"; V_ALT="$3"; V_MATCH="$4"; V_KIND="${5:-}"
}

# Regenerated by a build, so rm -rf on them is ordinary work; a prompt here trains the user to click through prompts.
ARTIFACT_DIR='^(\./)?(node_modules|vendor|dist|build|out|target|coverage|\.next|\.nuxt|\.turbo|\.cache|\.parcel-cache|__pycache__|\.pytest_cache|\.venv|venv|tmp|temp|\.tmp|storage/framework/(cache|views|sessions)|bootstrap/cache)'
ARTIFACT_RE="$ARTIFACT_DIR/?\*?$"

# Prints what sits under an OS temp root (scratch, so deleting it is ordinary work), nothing when the path is not under one; the roots themselves stay denied.
temp_remainder() { # lowercased token
  local p="$1"
  case "$p" in /private/*) p="${p#/private}" ;; esac   # macOS: /private/tmp IS /tmp
  case "$p" in
    /tmp/*)     printf '%s' "${p#/tmp/}" ;;
    /var/tmp/*) printf '%s' "${p#/var/tmp/}" ;;
    # /var/folders/<ab>/<hash>/<T|C> is the macOS per-user root itself: only awk's field 7 onward is inside it.
    /var/folders/*)
      printf '%s' "$p" | awk -F/ '{ if (NF >= 7 && $7 != "") { s = $7; for (i = 8; i <= NF; i++) s = s "/" $i; print s } }' ;;
  esac
}

is_temp_path() { # lowercased token -> 0 scratch, 1 not
  local p="$1" root="" rest="" first
  # `..` can walk back out of the root, so the prefix stops proving containment.
  case "$p" in *..*) return 1 ;; esac
  # The hook's own TMPDIR/TMP is the Bash tool shell's; unset means unresolvable, so rm -rf $TMPDIR/build falls to the variable ask.
  case "$p" in
    '$tmpdir/'*|'${tmpdir}/'*) root="${TMPDIR:-}"; rest="${p#*/}" ;;
    '$tmp/'*|'${tmp}/'*)       root="${TMP:-}";    rest="${p#*/}" ;;
  esac
  if [ -n "$rest" ]; then
    [ -n "$root" ] || return 1
    p=$(printf '%s/%s' "${root%/}" "$rest" | tr '[:upper:]' '[:lower:]')
  fi
  case "$p" in *'$'*) return 1 ;; esac   # any other variable: expansion unknown
  rest=$(temp_remainder "$p")
  [ -n "$rest" ] || return 1
  # A glob as the first component is the root emptied under another spelling (/tmp/*).
  first="${rest%%/*}"
  case "$first" in ''|'*'|'?'|'.'|'..') return 1 ;; esac
  return 0
}

# "name<TAB>byte offset<TAB>guard" per variable whose every assignment is a lone mktemp substitution, one of them a top-level
# unconditional command (not in ( ), $( ), { }, a block, a heredoc body, a pipeline or after && ||); guard 1 when that is its only
# assignment and a failed mktemp exits instead of emptying it.
mktemp_vars() { # raw command, heredoc bodies stripped; the raw command
  local r="${2:-}"
  [ "$r" != "$1" ] || r=""   # an environment string over 128 KiB fails exec, and then nothing is credited
  printf '%s' "$1" | mk_raw="$r" LC_ALL=C awk '
    { buf = (NR == 1 ? $0 : buf "\n" $0) }
    # The heredoc delimiter at j in s, quotes and backslashes removed, "" when a quote stays open; sets de past it.
    function delim(s, j,   c, q, w) {
      q = ""; w = ""
      for (; j <= length(s); j++) {
        c = substr(s, j, 1)
        if (q != "") { if (c == q) q = ""; else w = w c; continue }
        if (c ~ /[ \t\n;&|<>()]/) break
        if (c == "\\") { j++; w = w substr(s, j, 1) } else if (c == "\047" || c == "\"") q = c; else w = w c
      }
      de = j
      return q == "" ? w : ""
    }
    # Past the heredoc bodies opened on the line ending at p: the last terminator'"'"'s end, p if the strip dropped them, -1 if one may run to the end.
    function body(p,   h, q, r, s) {
      for (h = 1; h <= nh; h++) {
        for (q = p; q <= n; q = r) {
          r = index(substr(buf, q + 1), "\n"); r = r ? q + r : n + 1
          s = substr(buf, q + 1, r - q - 1); if (ht[h]) sub(/^\t+/, "", s)
          if (s == hd[h]) break
        }
        if (q <= n) p = r; else if (unterm) return -1
      }
      nh = 0; return p
    }
    # 1 when t opens with || exit [N] or || { ...; exit [N]; }, exit a command word of a flat group: no nesting, pipe, &, && ||, heredoc.
    function exits(t,   m, i, c, cs, f, k, w) {
      if (!sub(/^\|\|[ \t]*/, "", t)) return 0
      if (sub(/^exit([ \t]+[^ \t\n;&|<>(){}`\\"\047]+)?/, "", t)) return t ~ /^[ \t]*($|[\n#;]|&&|\|\|)/
      if (!sub(/^\{[ \t\n]/, "", t)) return 0
      m = length(t); cs = 1; f = 0
      for (i = 1; i <= m; i++) {
        c = substr(t, i, 1)
        if (c == " " || c == "\t") continue
        if (c == "\n" || c == ";") { if (substr(t, i + 1, 1) == ";") return 0; cs = 1; continue }
        if (c == "#" && (cs || substr(t, i - 1, 1) ~ /[ \t]/)) { k = index(substr(t, i), "\n"); if (!k) return 0; i += k - 1; cs = 1; continue }
        if (c == "}" && cs) return f && substr(t, i + 1) ~ /^[ \t]*($|[\n#;]|&&|\|\|)/
        if (c == "&" && (substr(t, i - 1, 1) == ">" || substr(t, i + 1, 1) == ">")) { cs = 0; continue }
        if (c ~ /[|&()<{`]/ || c == "$" && substr(t, i + 1, 1) ~ /[({\047]/) return 0
        if (c == "\047") { k = index(substr(t, i + 1), "\047"); if (!k) return 0; i += k; cs = 0; continue }
        if (c == "\"") {
          for (i++; i <= m && (c = substr(t, i, 1)) != "\""; i++) { if (c == "`" || c == "$" && substr(t, i + 1, 1) == "(") return 0; if (c == "\\") i++ }
          if (i > m) return 0
          cs = 0; continue
        }
        if (c == "\\") { i++; cs = 0; continue }
        if (cs) {
          match(substr(t, i), /^[^ \t\n;&|<>(){}`"\047\\]*/); w = substr(t, i, RLENGTH)
          if (w ~ /^(if|then|else|elif|fi|while|until|do|done|for|select|case|esac|function|coproc)$/) return 0
          if (w == "exit" && (i + 4 > m || substr(t, i + 4, 1) ~ /[ \t\n;]/)) f = 1
          cs = 0; i += RLENGTH - 1 + !RLENGTH
          continue
        }
      }
      return 0
    }
    # 1 when the and-or list going on at k ends in a lone &, which runs all of it in a subshell; 1 too past an if/while/case it does not parse.
    function bg(k,   c, nx, d, op, cs, m) {
      d = 0; op = 0; cs = 0
      for (; k <= n; k++) {
        c = substr(buf, k, 1); nx = substr(buf, k + 1, 1)
        if (c == "\\") { k++; op = cs = 0; continue }
        if (c == "\047") { m = index(substr(buf, k + 1), c); if (!m) return 1; k += m; op = cs = 0; continue }
        if (c == "\"" || c == "`") { for (k++; k <= n && substr(buf, k, 1) != c; k++) if (substr(buf, k, 1) == "\\") k++; if (k > n) return 1; op = cs = 0; continue }
        if (c == "#" && (k == 1 || substr(buf, k - 1, 1) ~ /[ \t\n;&|]/)) { m = index(substr(buf, k), "\n"); if (!m) return 0; k += m - 2; continue }
        if (c == "(" || c == "{") { d++; op = 0; cs = 1; continue }
        if (c == ")" || c == "}") { if (!d) return 0; d--; cs = 0; continue }
        if (d || c == " " || c == "\t") continue
        if (c == "\n") { if (!op) return 0; cs = 1; continue }
        if (c == ";") return 0
        if (c == "&") {
          if (nx == "&") { k++; op = cs = 1; continue }
          if (nx == ">" || substr(buf, k - 1, 1) ~ /[<>]/) { op = cs = 0; continue }
          return 1
        }
        if (c == "|") { k += (nx == "|" || nx == "&"); op = cs = 1; continue }
        if (cs && match(substr(buf, k), /^(if|while|until|for|select|case|function|coproc)([ \t\n;&|()]|$)/)) return 1
        op = cs = 0
      }
      return 0
    }
    # The $( ) or backtick opener at j holds only mktemp (|| mktemp fallbacks, 2>/dev/null), not -u: sets e past it and a closing " when q.
    function lone(j, q,   o, k, c, s, p, np, x) {
      o = substr(buf, j, 1) == "`" ? "`" : ")"; k = j + (o == "`" ? 1 : 2); s = ""
      for (; k <= n; k++) { c = substr(buf, k, 1); if (c == o) break; if (c ~ /[(`\n]/) return 0; s = s c }
      if (k > n) return 0
      e = k + 1
      if (q) { if (substr(buf, e, 1) != "\"") return 0; e++ }
      gsub(/2>[ \t]*\/dev\/null/, " ", s)
      np = split(s, p, /\|\|/)
      for (x = 1; x <= np; x++) if (p[x] !~ /^[ \t]*mktemp([ \t][^;&|<>]*)?$/ || p[x] ~ /[ \t]-[A-Za-z]*u|--dr/) return 0
      return 1
    }
    function kw(w, re) { return match(w, "^(" re ")") && (RLENGTH == length(w) || substr(w, RLENGTH + 1, 1) ~ /[ \t\n;&|)]/) ? RLENGTH : 0 }
    END {
      n = length(buf)
      if (buf ~ /(^|[;&|({\n \t])(eval|source)[ \t]|(^|[;&|({\n])[ \t]*\.[ \t]|mktemp[ \t]*\([ \t]*\)|(function|alias)[ \t]+mktemp/) exit
      # A quoted-delimiter heredoc whose body survived the strip feeds another shell that never sees this one'"'"'s variables.
      np = split(buf, p, "\n")
      for (x = 1; x <= np; x++) if (match(p[x], /<<-?[ \t]*(\\|["\047])[A-Za-z0-9_.-]+/)) {
        t = substr(p[x], RSTART, RLENGTH); sub(/^<<-?[ \t]*(\\|["\047])/, "", t)
        for (k = x + 1; k <= np; k++) { s = p[k]; sub(/^\t+/, "", s); if (s == t) exit }
      }
      # Any << the raw command never terminates (read loosely, so a false one only costs credit) makes a missing terminator ambiguous.
      nr = split(ENVIRON["mk_raw"] != "" ? ENVIRON["mk_raw"] : buf, rl, "\n")
      for (x = 1; x <= nr && !unterm; x = y + 1) {
        s = rl[x]; y = x
        while (!unterm && (k = index(s, "<<"))) {
          s = substr(s, k + 2); if (substr(s, 1, 1) == "<") { s = substr(s, 2); continue }
          t = sub(/^-/, "", s); z = s; sub(/^[ \t]+/, "", z); w = delim(z, 1)
          for (y++; y <= nr; y++) { z = rl[y]; if (t) sub(/^\t+/, "", z); if (z == w) break }
          unterm = w == "" || y > nr
        }
      }
      for (pos = 1; pos <= n && match(substr(buf, pos), /(^|[^A-Za-z0-9_])[A-Za-z_][A-Za-z0-9_]*="?(\$\(|`)/); ) {
        b = pos + RSTART - 1; if (substr(buf, b, 1) !~ /[A-Za-z_]/) b++
        match(substr(buf, b), /^[A-Za-z_][A-Za-z0-9_]*=/); j = b + RLENGTH; q = substr(buf, j, 1) == "\""
        if (lone(j + q, q)) { ns++; sn[ns] = substr(buf, b, RLENGTH - 1); sb[ns] = b; se[ns] = e; at[b] = ns; pos = e } else pos = j + 1
      }
      if (!ns) exit
      sq = 0; dq = 0; bq = 0; ans = 0; st = ""; bd = 0; cs = 1; sp = ";"; nh = 0
      for (i = 1; i <= n; i++) {
        c = substr(buf, i, 1); nx = substr(buf, i + 1, 1)
        if (sq) { if (c == "\\" && ans) i++; else if (c == "\047") sq = 0; continue }
        if (c == "\\") { i++; cs = 0; continue }
        if (dq) { if (c == "\"") dq = 0; else if (c == "$" && nx == "(") { st = st "q"; dq = 0; i++; cs = 1; sp = "(" }; continue }
        if (c == " " || c == "\t") continue
        if (c == "#" && (cs || substr(buf, i - 1, 1) ~ /[ \t]/)) { k = index(substr(buf, i), "\n"); if (!k) break; i += k - 2; continue }
        if (c == "\047") { sq = 1; ans = substr(buf, i - 1, 1) == "$"; cs = 0; continue }
        if (c == "\"") { dq = 1; cs = 0; continue }
        if (c == "`") { bq = !bq; cs = bq; sp = "("; continue }
        # A heredoc body is the reading program'"'"'s text, an unquoted one expanded here first: nothing in it assigns in this shell.
        if (c == "<" && nx == "<") {
          if (substr(buf, i + 2, 1) == "<") { i += 2; cs = 0; continue }
          k = i + 2; t = substr(buf, k, 1) == "-"; k += t
          while (substr(buf, k, 1) ~ /[ \t]/) k++
          if ((x = delim(buf, k)) == "") break
          nh++; hd[nh] = x; ht[nh] = t; i = de - 1; cs = 0; continue
        }
        if (c == "\n" && nh) { if ((k = body(i)) < 0) break; if (k > i) { i = k - 1; continue } }
        if (c == "\n" || c == ";") { cs = 1; sp = ";"; continue }
        if (c == "&" || c == "|") {
          if (c == "&" && (substr(buf, i - 1, 1) == ">" || nx == ">")) { cs = 0; continue }
          if (nx == c) { i++; sp = c c } else sp = c
          cs = 1; continue
        }
        if (c == "$" && nx == "{") { k = 1; for (i += 2; i <= n && k > 0; i++) { x = substr(buf, i, 1); k += (x == "{") - (x == "}") }; i--; cs = 0; continue }
        if (c == "(" || c == "$" && nx == "(") {
          if (substr(buf, i + 1 + (c == "$"), 1) == "(") { k = index(substr(buf, i), "))"); if (!k) break; i += k; cs = 0; continue }
          i += (c == "$"); st = st "p"; cs = 1; sp = "("; continue
        }
        if (c == ")") { x = substr(st, length(st)); st = substr(st, 1, length(st) - (st != "")); if (x == "q") dq = 1; cs = 0; continue }
        # A function body is a { } group that may never run, so { opens a block wherever it stands.
        if (c == "{" && nx ~ /[ \t\n]/) { bd++; cs = 1; continue }
        if (!cs) continue
        w = substr(buf, i)
        if ((k = kw(w, "if|while|until|case|for|select"))) { bd++; i += k - 1; continue }
        if ((k = kw(w, "then|do|else|elif|!|time"))) { i += k - 1; continue }
        if ((k = kw(w, "fi|done|esac|}"))) { bd -= (bd > 0); i += k - 1; cs = 0; continue }
        cs = 0
        if (st != "" || bq || bd || sp != ";") continue
        # local outside a function fails and assigns nothing; export/declare return 0 whatever mktemp did, so || exit never fires.
        pre = match(w, /^(export|declare|typeset|readonly)([ \t]+-[A-Za-z]+)*[ \t]+/) ? RLENGTH : 0
        if (!((x = at[i + pre]) > 0)) continue
        # -n, -i, -a and -A make the value a nameref, a number or an array: a path fails as the first two.
        if (substr(w, 1, pre) ~ /[ \t]-[A-Za-z]*[niaA]/) continue
        t = substr(buf, se[x]); k = sub(/^[ \t]+/, "", t)
        if (t != "" && t !~ /^(\n|;|&&|\|\|)/ && !(k && t ~ /^#/)) continue
        if (t ~ /^(&&|\|\|)/ && bg(se[x])) continue
        ok[x] = 1; g[x] = !pre && exits(t)
        if (!(sn[x] in first)) first[sn[x]] = sb[x]
        i = se[x] - 1
      }
      bl = buf
      # A second assignment whose || exit fires runs an EXIT trap (or a function it calls) with the variable empty.
      for (x = 1; x <= ns; x++) { bl = substr(bl, 1, sb[x] - 1) sprintf("%" (se[x] - sb[x]) "s", "") substr(bl, se[x]); if (!ok[x] || !g[x] || ++na[sn[x]] > 1) ng[sn[x]] = 1 }
      for (v in first) {
        if (v ~ /^(HOME|TMPDIR|PWD|OLDPWD|REPLY|OPTARG|OPTIND|RANDOM|SECONDS|LINENO|MAPFILE|_|BASH.*)$/) continue
        if (bl ~ ("(^|[^A-Za-z0-9_$.-])" v "([[][^]]*[]])?[+]?=") || bl ~ ("[$][{]" v ":?=") || bl ~ ("-v[ \t]*[\"\047]?" v "([^A-Za-z0-9_]|$)")) continue
        bad = 0
        for (s = bl; !bad && match(s, /(^|[^A-Za-z0-9_])(read|mapfile|readarray|unset|getopts|for|select|let|local|declare|typeset|readonly)[ \t][^;&|\n)]*/); s = substr(s, RSTART + RLENGTH))
          bad = substr(s, RSTART, RLENGTH) ~ ("[ \t=\"\047]" v "([^A-Za-z0-9_]|$)")
        for (s = bl; !bad && match(s, /[(][(][^)]*[)][)]/); s = substr(s, RSTART + RLENGTH))
          bad = substr(s, RSTART, RLENGTH) ~ ("(^|[^A-Za-z0-9_])" v "([^A-Za-z0-9_]|$)")
        if (!bad) printf "%s\t%d\t%d\n", v, first[v], !(v in ng)
      }
    }'
}

# The byte offsets become segment ordinals: split_segments on the prefix (plus a sentinel, so a trailing newline still counts) ends inside that segment.
mktemp_ordinals() { # raw command, mktemp_vars output
  local LC_ALL=C v o g
  while IFS=$'\t' read -r v o g; do
    [ -n "$v" ] || continue
    printf '%s\t%s\t%s\n' "$v" "$(split_segments "${1:0:o-1}x" | wc -l | tr -d ' ')" "$g"
  done <<EOF
$2
EOF
}

# 0 when an rm target is this command's own mktemp path, used after its assignment: $v or ${v} alone (empty is a no-op), or a path
# under it with no `..` when a failed mktemp cannot leave it empty ($v/* would be /*): ${v:?}, or the only assignment's || exit.
mktemp_target() { # case-preserved rm target, raw segment
  local t="$1" v q rest n o g
  [ -n "$MKTEMP_VARS" ] || return 1
  case "$t" in *..*) return 1 ;; esac
  # A single-quoted or escaped $ is expanded by whatever runs the text (bash -c, ssh, docker exec) in its own environment; trap runs it here, unless its string starts such a shell.
  case "${2:-}" in *"'"*|*'\$'*)
    if [ "$RUN_BY" = trap ]; then ! [[ " $2" =~ $SHELL_STRING_RE ]] || return 1
    else [[ $2 =~ ^[[:space:]]*trap[[:space:]] ]] || return 1; fi ;;
  esac
  if [[ $t =~ ^\$\{([A-Za-z_][A-Za-z0-9_]*)(:\?[^}]*)?\}(/.*)?$ ]]; then v=${BASH_REMATCH[1]}; q=${BASH_REMATCH[2]}; rest=${BASH_REMATCH[3]}
  elif [[ $t =~ ^\$([A-Za-z_][A-Za-z0-9_]*)(/.*)?$ ]]; then v=${BASH_REMATCH[1]}; q=""; rest=${BASH_REMATCH[2]}
  else return 1; fi
  case "$rest" in *'$'*|*'`'*) return 1 ;; esac
  while IFS=$'\t' read -r n o g; do
    [ "$n" = "$v" ] || continue
    [ "$SEG_I" -gt "$o" ] || return 1
    [ -z "$rest" ] || [ -n "$q" ] || [ "$g" = 1 ]
    return
  done <<EOF
$MKTEMP_VARS
EOF
  return 1
}

# 0 when <var> is one of this command's mktemp variables, assigned in a segment before the one being judged.
mktemp_set_before() { # var
  local n o g
  [ -n "$MKTEMP_VARS" ] || return 1
  while IFS=$'\t' read -r n o g; do
    [ "$n" = "$1" ] && [ "$SEG_I" -gt "$o" ] && return 0
  done <<EOF
$MKTEMP_VARS
EOF
  return 1
}

# git as the guard runs it, in any repository a command names: no fsmonitor, no hook on an index refresh, no external diff and no clean filter of that repository's own config runs.
repo_git() { # directory, git subcommand and its arguments
  local dir="$1" sub="$2" k off=()
  shift 2
  [ "$sub" = diff ] && set -- --no-ext-diff --no-textconv "$@"
  case "$sub" in status|diff)
    while IFS= read -r k; do k=${k%.*}; off+=(-c "$k.clean=" -c "$k.process=" -c "$k.required=false"); done \
      < <(git -C "$dir" config --local --includes --name-only --get-regexp '^filter\..+\.(clean|process)$' 2>/dev/null) ;;
  esac
  GIT_OPTIONAL_LOCKS=0 git -C "$dir" -c core.fsmonitor=false -c core.hooksPath=/dev/null ${off[@]+"${off[@]}"} "$sub" "$@"
}

# Fails closed: a relative path after a cd, a glob, no git or repo, or untracked, modified or IGNORED content (a .env git has no copy of) asks.
git_recoverable() { # path as typed, relative to the command's cwd or absolute -> 0 recoverable, 1 ask
  local p="$1" d b st
  case "$p" in *'*'*|*'?'*|*'['*) return 1 ;; esac
  case "$p" in
    /*) ;;
    *) [ "$CWD_MOVED" -eq 1 ] && return 1
       case "$p" in '~/'*) p="$HOME/${p#\~/}" ;; *) p="$(command_cwd)/$p" ;; esac ;;
  esac
  [ -e "$p" ] || return 0
  command -v git >/dev/null 2>&1 || return 1
  # The pathspec is relative to -C's directory, so it is the last component, not the path as typed (src/a.txt under -C src missed).
  d=$(dirname "$p"); b=$(basename "$p")
  repo_git "$d" rev-parse --is-inside-work-tree >/dev/null 2>&1 || return 1
  repo_git "$d" ls-files --error-unmatch -- "$b" >/dev/null 2>&1 || return 1
  st=$(repo_git "$d" status --porcelain --untracked-files=all --ignored=matching -- "$b" 2>/dev/null) || return 1
  [ -z "$st" ]
}

# The Bash call's cwd from the payload; --check has no payload, so this process's.
command_cwd() {
  local d=""
  [ -n "${input:-}" ] && d=$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null)
  printf '%s' "${d:-.}"
}

command_cwd_abs() {
  local d
  d=$(command_cwd)
  case "$d" in /*) printf '%s' "$d" ;; *) (cd "$d" 2>/dev/null && pwd) ;; esac
}

# The task's folder is the command cwd's git work tree, or the cwd itself outside git; never the filesystem root.
in_task_folder() { # absolute path with no ..
  local c r
  c=$(command_cwd_abs) || return 1
  [ -n "$c" ] || return 1
  r=$(repo_git "$c" rev-parse --show-toplevel 2>/dev/null) || r=$c
  r=${r%/}
  [ -n "$r" ] || return 1
  case "${1%/}/" in "$r"/*) return 0 ;; esac
  return 1
}

# The path relative to the command's cwd when an absolute path lies under it, so build output there is judged by name.
under_cwd() { # absolute path with no ..
  local c p="${1%/}"
  c=$(command_cwd_abs) || return 1
  c=${c%/}
  [ -n "$c" ] || return 1
  case "$p" in "$c"/?*) printf '%s' "${p#"$c"/}" ;; *) return 1 ;; esac
}

# The word reader rm_backslash_target, git_gh_bypass and nested_commands prepend; each defines judge(). Quote removal as bash does it ($'…'
# decodes \\ and \' only, any other escape reads as $), a redirection target is no word, and a $( ) or backtick substitution, an eval's words
# and a shell's -c script are queued for a scan of their own. judge() may read sep, the separator that ended the command, rdir, the last redirection operator, here, a here-string's text, doc, a here-document's delimiter, and dest, the file it writes. -v lone_brace=1 splits on a brace only standing alone, as bash does; 0 on every brace. -v bare_subst=1 keeps an unquoted $( ) inside its word; else it splits there.
SHELL_WORDS_AWK='
    { buf = (NR == 1 ? $0 : buf "\n" $0) }
    function word() { if (inw) { if (redir) { redir = 0; if (rdir == "<<<") here = w; else if (rdir == "<<") doc = w; else if (rdir ~ /^>/ && w !~ /^(\/dev\/|[0-9-]+$)/) dest = w } else wv[++nw] = w }; w = ""; inw = 0 }
    function base(x) { sub(/^.*\//, "", x); return x }
    function queue(   j, k, x, c) {
      for (j = 1; j <= nw; j++) {
        x = base(wv[j])
        if (x == "eval") { x = ""; for (k = j + 1; k <= nw; k++) x = x " " wv[k]; q[++nq] = x; return }
        if (x !~ /^((ba|z|da|k|c|tc|a|rba|mk|ok|ya)?sh|fish)$/) continue
        c = 0
        for (k = j + 1; k <= nw && wv[k] ~ /^[-+]./ && wv[k] != "--"; k++) {
          if (wv[k] ~ /^-[A-Za-z]*c/) c = 1
          if (wv[k] ~ /^[-+][A-Za-z]*[oO]$|^--(rcfile|init-file)$/) k++
        }
        if (c && wv[k] == "--") k++
        if (c && k <= nw) { q[++nq] = wv[k]; return }
      }
    }
    # ssh, su -c and trap hand a quoted string to a shell; more adds words that do, as |echo.
    function queue_strings(more,   j) {
      for (j = 1; j <= nw; j++)
        if (base(wv[j]) ~ ("^(ssh|su|runuser|trap" more ")$") && wv[j - 1] !~ /^-/) while (++j <= nw) if (wv[j] ~ /[ \t\n]/) q[++nq] = wv[j]
    }
    # Where the $( or backtick substitution opening at i ends; n + 1 when it never closes.
    function cs_end(s, i,   n, k, c, d, j) {
      n = length(s)
      if (substr(s, i, 1) == "`") { for (k = i + 1; k <= n && (c = substr(s, k, 1)) != "`"; k++) { if (c == "\\") k++ }; return k }
      for (k = i + 1; k <= n; k++) {
        c = substr(s, k, 1)
        if (c == "\\") k++
        else if (c == "\047") { j = index(substr(s, k + 1), "\047"); if (!j) return n + 1; k += j }
        else if (c == "\"") {
          for (k++; k <= n && (c = substr(s, k, 1)) != "\""; k++) { if (c == "\\") k++; else if (c == "`" || c == "$" && substr(s, k + 1, 1) == "(") k = cs_end(s, k) }
          if (k > n) return n + 1
        }
        else if (c == "`") k = cs_end(s, k)
        else if (c == "(") d++
        else if (c == ")" && !--d) return k
      }
      return n + 1
    }
    function cmdsub(s, i,   e) {
      e = cs_end(s, i)
      if (substr(s, i, 1) == "`") q[++nq] = substr(s, i + 1, e - i - 1)
      else if (substr(s, i + 2, 1) != "(") q[++nq] = substr(s, i + 2, e - i - 2)
      w = w substr(s, i, e - i + 1); inw = 1
      return e
    }
    function scan(s, lit,   n, i, c, nx, j) {
      n = length(s); nw = 0; w = ""; inw = 0; redir = 0
      for (i = 1; i <= n; i++) {
        c = substr(s, i, 1); nx = substr(s, i + 1, 1)
        if (c == "\\") {
          if (i == n) { if (lit) { w = w c; inw = 1 }; continue }
          i++; if (nx != "\n") { w = w nx; inw = 1 }; continue
        }
        if (c == "\047") {
          j = index(substr(s, i + 1), "\047"); if (j == 0) { j = n - i + 1; torn = 1 }
          w = w substr(s, i + 1, j - 1); i += j; inw = 1; continue
        }
        if (c == "\"") {
          for (i++; i <= n && (c = substr(s, i, 1)) != "\""; i++) {
            nx = substr(s, i + 1, 1)
            if (c == "\\" && nx ~ /[$`"\\\n]/) { i++; if (nx != "\n") w = w nx }
            else if (c == "`" || c == "$" && nx == "(") i = cmdsub(s, i)
            else w = w c
          }
          if (i > n) torn = 1
          inw = 1; continue
        }
        if (c == "`" || bare_subst && c == "$" && nx == "(") { i = cmdsub(s, i); continue }
        if (c == "$" && nx == "\047") {
          for (i += 2; i <= n && (c = substr(s, i, 1)) != "\047"; i++) {
            if (c == "\\") { c = substr(s, ++i, 1); if (c != "\\" && c != "\047") c = "$" }
            w = w c
          }
          inw = 1; continue
        }
        if (c == " " || c == "\t") { word(); continue }
        if (c == "#" && !inw) { while (i < n && substr(s, i + 1, 1) != "\n") i++; continue }
        if (c == "<" || c == ">") {
          if (w ~ /^[0-9]+$/) inw = 0
          word(); rdir = c; while (substr(s, i + 1, 1) ~ /[<>&|]/) rdir = rdir substr(s, ++i, 1); redir = 1; continue
        }
        if (c ~ /[;&|()\n]/ || c ~ /[{}]/ && (!lone_brace || !inw && (nx == "" || nx ~ /[ \t\n;&|]/))) { at = i; sep = c; judge(); continue }
        w = w c; inw = 1
      }
      at = n + 1; sep = ""; judge()
    }
'

# 0 when a recursive rm's operand is backslashes only, in rm's raw words or a shell -c / eval argument; a lone trailing \ is a word only at the command's end (arg 2 = 1). Misses a variable holding \, ssh's or su -c's command.
rm_backslash_target() { # raw segment, 1 when it ends the command
  printf '%s' "$1" | LC_ALL=C awk -v tail="${2:-0}" -v lone_brace=0 "$SHELL_WORDS_AWK"'
    function judge(   j, k, opts, rec, bs) {
      word()
      for (j = 1; j <= nw && tolower(wv[j]) != "rm"; j++) ;
      rec = 0; bs = 0; opts = 1
      for (k = j + 1; k <= nw; k++) {
        if (opts && wv[k] == "--") opts = 0
        else if (opts && wv[k] ~ /^-./) { if (wv[k] ~ /^-[^-]*[rR]/ || wv[k] == "--recursive") rec = 1 }
        else if (wv[k] ~ /^\\+$/) bs = 1
      }
      if (rec && bs) found = 1
      queue()
      nw = 0; redir = 0
    }
    END { nq = 1; q[1] = buf; for (qi = 1; qi <= nq && qi <= 16 && !found; qi++) scan(q[qi], qi > 1 || tail); exit !found }'
}

# "<offset>\t<run by>\t<text>" per "$( )" or backtick substitution and string a shell runs (-c, eval, ssh, su, trap, one piped into it) at any depth; offset: where its top-level segment ends; run by: trap, away for another machine or a container, else -; newline: \037.
nested_commands() { # raw command, heredoc bodies stripped; reads classify's piped
  printf '%s' "$1" | LC_ALL=C awk -v lone_brace=0 -v piped="${piped:-0}" -v readers="$READERS" "$SHELL_WORDS_AWK"'
    # What runs the strings of this command, by the first word that runs one.
    function run_by(   j, x, box) {
      for (j = 1; j <= nw; j++) {
        x = base(wv[j])
        if (x ~ /^(docker|docker-compose|podman|podman-compose|kubectl)$/) box = 1
        else if (x == "ssh" || box && x ~ /^(exec|run)$/) return "away"
        else if (x == "trap") return x
        else if (x ~ /^(eval|su|runuser|fish|(ba|z|da|k|c|tc|a|rba|mk|ok|ya)?sh)$/) return "-"
      }
      return "-"
    }
    function judge(   k, own, seen) {
      word(); seen = nq; own = by[qi] == "away" ? "away" : run_by()
      # What a printer or a search is given names no shell, unless a shell reads it.
      if (piped || !index(readers, " " base(wv[1]) " ")) { queue(); queue_strings(piped ? "|echo|printf" : "") }
      # A substitution is expanded where the command itself runs.
      for (k = ql + 1; k <= nq; k++) { qat[k] = qi == 1 ? at : qat[qi]; by[k] = k > seen ? own : by[qi] }
      ql = nq; nw = 0; redir = 0
    }
    END {
      nq = 1; q[1] = buf; by[1] = "-"
      for (qi = 1; qi <= nq; qi++) {
        ql = nq; scan(q[qi], 0)
        if (qi > 1) { s = q[qi]; gsub(/\n/, "\037", s); print qat[qi] "\t" by[qi] "\t" s }
      }
    }'
}

# Not a table rule: whether rm -rf is catastrophic depends on each target, not on the flags.
check_rm() { # normalised segment (lowercased, padded), the same case-preserved, the raw segment, the command it came from
  local seg="$1" flags="" targets="" tok sp recursive=0 t
  case "$seg" in *" rm "*) ;; *) return 0 ;; esac

  # Each target lowercased, then as typed for the filesystem tests: on a case-sensitive disk docs is not Docs.
  # git rm is git's: it never touches untracked or ignored files, refuses uncommitted ones without -f, and check_git_discard judges -f.
  # find's -exec rm is check_find's, judged by its start paths. aws s3 rm takes URLs and filters, no local path.
  targets=$(printf '%s\n%s\n' "$seg" "${2:-$seg}" | awk 'NR == 1 { n = split($0, l, " "); next }
    { if (split($0, c, " ") != n) for (i = 1; i <= n; i++) c[i] = l[i]
      seen = 0; for (i = 1; i <= n; i++) { if (!seen) { if (l[i] == "rm" && l[i - 1] != "s3") { if (i > 1 && l[i - 1] ~ /^(git|-exec|-execdir|-ok|-okdir)$/) exit; seen = 1 }; continue }; print l[i] "\t" c[i] } }')
  flags=$(printf '%s\n' "$targets" | awk -F'\t' '/^-/ { printf "%s", $1 }')
  case "$flags" in *r*|*R*) recursive=1 ;; esac
  [ "$recursive" -eq 1 ] || return 0

  # The splitter cuts on {, so xargs -I{} rm -rf {} leaves an rm with no operand right before one.
  if [ -n "${3:-}" ] && ! printf '%s\n' "$targets" | grep -q '^[^-]'; then
    case "${4:-}" in *"$3{"*)
      set_verdict ask "recursively deletes each path substituted for {}, none of which the command shows" \
        "run it without the rm, read the list, then delete named paths" "$seg"
      return 0 ;;
    esac
  fi

  # norm_cmd drops backslashes, so a target that is only backslashes is judged on the raw words.
  t=0; [ -n "${3:-}" ] && [ "${4%"$3"}" != "${4:-}" ] && t=1
  if [ -n "${3:-}" ] && rm_backslash_target "$3" "$t"; then
    set_verdict deny "recursively deletes \\, a path of backslashes only, which Git Bash on Windows can take for the root of the current drive" \
      "name the specific directory to delete" "$seg"
    return 0
  fi

  while IFS=$'\t' read -r tok sp; do
    [ -n "$tok" ] || continue
    case "$tok" in -*) continue ;; esac
    case "$tok" in
      /|/\*|\~|\~/|\~/\*|.|./|./\*|..|../\*|\*|\$home|\$home/|\$home/\*)
        set_verdict deny \
          "recursively deletes ${tok} — the whole filesystem, home directory, or the entire working tree" \
          "name the specific directory to delete" "$seg"
        return 0 ;;
      .git|.git/|.git/\*|./.git|./.git/|./.git/\*)
        set_verdict deny "recursively deletes ${tok}, the repository itself: its history, unpushed branches, stashes and reflog, which nothing restores" \
          "delete the files you mean inside the working tree; if the repository must go, ask the user to run it" "$seg"
        return 0 ;;
    esac
    # A system directory is one component (/etc); a regex, since the case glob /[a-z]* also matches /opt/app/releases/12.
    if printf '%s' "$tok" | grep -qE '^/[a-z0-9_.-]+/?\*?$'; then
      set_verdict deny "recursively deletes the system directory ${tok}" \
        "work inside the project directory" "$seg"
      return 0
    fi
    # The temp roots' longer spellings must agree with the /tmp deny, or the scratch exemption spells the root.
    case "$tok" in
      /private/tmp|/private/tmp/|/private/tmp/\*|/var/tmp|/var/tmp/|/var/tmp/\*|/private/var/tmp|/private/var/tmp/|/private/var/tmp/\*)
        set_verdict deny "recursively deletes ${tok}, the machine's shared temp directory, which holds other processes' state" \
          "delete the specific scratch directory this task created" "$seg"
        return 0 ;;
    esac
    is_temp_path "$tok" && continue   # inside the OS temp dir: scratch, not a loss
    case "$tok" in
      *'$'*)
        mktemp_target "${sp:-$tok}" "${3:-}" && continue
        set_verdict ask "recursively deletes ${tok}; if that variable is unset the path collapses (rm -rf \$X/ becomes rm -rf /)" \
          "expand the variable first and check it is non-empty, or use \${X:?} so the shell refuses when unset" "$seg"
        continue ;;
    esac
    # Only the Playwright MCP's scratch dir, under the command's cwd, unmoved, and not a symlink: rm -rf link/ empties the link's target.
    case "$tok" in
      .playwright-mcp|.playwright-mcp/|./.playwright-mcp|./.playwright-mcp/)
        [ "$CWD_MOVED" -eq 0 ] && [ ! -L "$(command_cwd)/${sp%/}" ] && continue ;;
    esac
    t="$tok"
    printf '%s' "$t" | grep -qE "$ARTIFACT_RE" && continue
    # A path git can restore is no loss; .. can leave the repo, and an absolute path is asked of git only inside the task's folder.
    case "$tok" in
      *..*) ;;
      /*) if in_task_folder "${sp:-$tok}"; then
            t=$(under_cwd "${sp:-$tok}" | tr '[:upper:]' '[:lower:]')
            [ -n "$t" ] && printf '%s' "$t" | grep -qE "$ARTIFACT_RE" && continue
            git_recoverable "${sp:-$tok}" && continue
            set_verdict ask "recursively deletes ${tok}" \
              "confirm the path is what you mean, and that nothing untracked lives under it" "$seg"
            continue
          fi ;;
      *) git_recoverable "${sp:-$tok}" && continue ;;
    esac
    case "$tok" in
      /*) set_verdict ask "recursively deletes ${tok}, which is outside the project" \
            "use a path relative to the project root" "$seg" ;;
      *)  set_verdict ask "recursively deletes ${tok}" \
            "confirm the path is what you mean, and that nothing untracked lives under it" "$seg" ;;
    esac
  done <<EOF
$targets
EOF
  return 0
}

# Per path, like check_rm: checkout <tree> -- or -- paths, restore paths (not --staged alone), rm -f paths ask only when they hold uncommitted changes.
# Fails closed (asks) after a cd, a git -C/--git-dir/--work-tree, or a $ path; a checkout without -- is read as a branch switch.
# Per path, like check_rm: checkout <tree> -- or -- paths (or `.`, which names no branch), restore paths (not --staged alone) and rm -f paths ask
# only when they hold uncommitted changes, or when the tree or --source adds a path an untracked or ignored file holds.
# Fails closed (asks) after a cd, a git -C/--git-dir/--work-tree, or a $ path; a checkout without -- or `.` is read as a branch switch.
check_git_discard() { # case-preserved padded segment, the same before the git global-option strip
  local w o sub="" seen=0 dd=0 val=0 st=0 wt=0 force=0 src=0 base="" tree="" d f unknown=0 words pre=() paths=() re=' git( [^ ]+)* (-C|--git-dir|--work-tree)[ =]'
  read -ra words <<< "$1"
  for w in "${words[@]}"; do
    if [ "$seen" -eq 0 ]; then [ "$w" = git ] && seen=1; continue; fi
    if [ -z "$sub" ]; then sub=$w; case "$sub" in checkout|restore|rm) continue ;; *) return 0 ;; esac; fi
    if [ "$val" -eq 1 ]; then val=0; [ "$src" -eq 1 ] && { tree=$w; src=0; }; continue; fi
    if [ "$dd" -eq 1 ]; then paths+=("$w"); continue; fi
    case "$sub:$w" in
      *:--) dd=1 ;;
      *:--patch|*:--dry-run|checkout:--orphan|rm:--cached) return 0 ;;
      restore:--staged) st=1 ;;
      restore:--worktree) wt=1 ;;
      restore:--source) val=1; src=1 ;;
      restore:--source=*) tree=${w#--source=} ;;
      rm:--force) force=1 ;;
      *:--*) ;;
      *:-?*)
        o=${w#-}
        case "$sub" in
          checkout) case "$o" in *[bBp]*) return 0 ;; esac ;;
          restore)  case "${o%%s*}" in *p*) return 0 ;; esac
                    case "${o%%s*}" in *S*) st=1 ;; esac
                    case "${o%%s*}" in *W*) wt=1 ;; esac
                    case "$o" in *s) val=1; src=1 ;; *s*) tree=${o#*s} ;; esac ;;
          rm)       case "$o" in *n*) return 0 ;; esac
                    case "$o" in *f*) force=1 ;; esac ;;
        esac ;;
      *) pre+=("$w") ;;
    esac
  done
  case "$sub" in
    checkout)
      if [ "$dd" -eq 0 ]; then
        case " ${pre[*]} " in *' . '*) ;; *) return 0 ;; esac
        if [ "${#pre[@]}" -eq 1 ]; then paths=(.); else tree=${pre[0]}; base=HEAD; paths=("${pre[@]:1}"); fi
      elif [ "${#pre[@]}" -gt 0 ]; then tree=${pre[0]}; base=HEAD; fi ;;
    restore)  [ "$st" -eq 1 ] && { [ "$wt" -eq 1 ] || return 0; base=HEAD; }; paths=("${pre[@]}" "${paths[@]}") ;;
    rm)       [ "$force" -eq 1 ] || return 0; base=HEAD; paths=("${pre[@]}" "${paths[@]}") ;;
  esac
  [ "${#paths[@]}" -gt 0 ] || return 0
  for w in "${paths[@]}" "$tree"; do case "$w" in *'$'*|*'`'*) unknown=1 ;; esac; done
  [[ " $2 " =~ $re ]] && unknown=1
  [ "$CWD_MOVED" -eq 1 ] && unknown=1
  if [ "$unknown" -eq 0 ]; then
    command -v git >/dev/null 2>&1 || return 0
    d=$(command_cwd)
    repo_git "$d" rev-parse --is-inside-work-tree >/dev/null 2>&1 || return 0
    if repo_git "$d" diff --quiet ${base:+"$base"} -- "${paths[@]}" >/dev/null 2>&1; then
      [ -n "$tree" ] || return 0
      f=$(target_overwrites "$d" "$tree") || return 0
      set_verdict ask "overwrites ${f}, which git does not track here, with the copy in ${tree}" \
        "move it aside first, or \`git stash -u\`" "$1"
      return 0
    fi
  fi
  set_verdict ask "discards the uncommitted changes in ${paths[*]}, which git has no copy of" \
    "\`git stash\` keeps them recoverable; \`git diff -- <path>\` shows what would go" "$1"
}

# Beyond this many paths a target adds, the overwrite check stops reading and asks.
MAX_ADDED_PATHS=5000

# Prints the first path <commit> adds over HEAD that an untracked or ignored file already holds: a reset, a forced switch or a checkout from
# that tree overwrites it. Status 1 when none does, or the target is no commit (git refuses it, or it names a path the diff check covered).
target_overwrites() { # cwd, commit-ish
  local d="$1" c="$2" t top f n=0
  [ "$c" = - ] && c='@{-1}'
  t=$(repo_git "$d" rev-parse --verify -q "$c^{commit}" 2>/dev/null) \
    || t=$(repo_git "$d" for-each-ref --format='%(objectname)' "refs/remotes/*/$c" 2>/dev/null | head -n 1)
  [ -n "$t" ] || return 1
  top=$(repo_git "$d" rev-parse --show-toplevel 2>/dev/null) || return 1
  while IFS= read -r -d '' f; do
    n=$((n + 1))
    [ "$n" -le "$MAX_ADDED_PATHS" ] || { printf 'one of the over %s paths %s adds' "$MAX_ADDED_PATHS" "$c"; return 0; }
    if [ -e "$top/$f" ] || [ -L "$top/$f" ]; then printf '%s' "$f"; return 0; fi
  done < <(repo_git "$d" diff -z --name-only --no-renames --diff-filter=A HEAD "$t" 2>/dev/null)
  return 1
}

# reset --hard/--merge, checkout -f and switch -f/--discard-changes lose what git has no commit of: uncommitted changes to tracked files (staged
# ones too), and an untracked or ignored file at a path the target adds. A clean tree loses nothing the reflog cannot return. Fails closed
# (asks) after a cd, a git -C/--git-dir/--work-tree, or a $ target.
check_git_tree_discard() { # case-preserved padded segment, the same before the git global-option strip
  local w o sub="" seen=0 act=0 val=0 dd=0 target="" d f words re=' git( [^ ]+)* (-C|--git-dir|--work-tree)[ =]'
  read -ra words <<< "$1"
  for w in "${words[@]}"; do
    if [ "$seen" -eq 0 ]; then [ "$w" = git ] && seen=1; continue; fi
    if [ -z "$sub" ]; then sub=$w; case "$sub" in reset|checkout|switch) continue ;; *) return 0 ;; esac; fi
    if [ "$val" -eq 1 ]; then val=0; continue; fi
    [ "$dd" -eq 1 ] && continue
    case "$sub:$w" in
      *:--) dd=1 ;;
      reset:--hard|reset:--merge|checkout:--force|switch:--force|switch:--discard-changes) act=1 ;;
      *:--orphan|switch:--create|switch:--force-create) val=1 ;;
      *:--*) ;;
      checkout:-?*|switch:-?*)
        o=${w#-}
        case "$o" in *f*) act=1 ;; esac
        case "$o" in *[bBcC]) val=1 ;; esac ;;
      *:-?*) ;;
      *) [ -n "$target" ] || target=$w ;;
    esac
  done
  [ "$act" -eq 1 ] || return 0
  case "$target" in *'$'*|*'`'*) act=2 ;; esac
  [[ " $2 " =~ $re ]] && act=2
  [ "$CWD_MOVED" -eq 1 ] && act=2
  if [ "$act" -eq 1 ]; then
    command -v git >/dev/null 2>&1 || return 0
    d=$(command_cwd)
    repo_git "$d" rev-parse --is-inside-work-tree >/dev/null 2>&1 || return 0
    if repo_git "$d" diff --quiet HEAD -- >/dev/null 2>&1 && repo_git "$d" diff --cached --quiet -- >/dev/null 2>&1; then
      [ -n "$target" ] || return 0
      f=$(target_overwrites "$d" "$target") || return 0
      set_verdict ask "overwrites ${f}, which git does not track here, with the copy in ${target}" \
        "move it aside first, or \`git stash -u\`" "$1"
      return 0
    fi
  fi
  set_verdict ask "discards every uncommitted change in the working tree, which git has no copy of" \
    "\`git stash\` keeps them recoverable" "$1"
}

# git clean without -x deletes untracked files only (the -x deny is the table's): with none under the cwd it deletes nothing.
check_git_clean() { # case-preserved padded segment, the same before the git global-option strip
  local d f="" re=' git( [^ ]+)* (-C|--git-dir|--work-tree)[ =]'
  [[ $1 =~ \ git\ clean( |$) ]] || return 0
  if [ "$CWD_MOVED" -eq 0 ] && ! [[ " $2 " =~ $re ]]; then
    command -v git >/dev/null 2>&1 || return 0
    d=$(command_cwd)
    repo_git "$d" rev-parse --is-inside-work-tree >/dev/null 2>&1 || return 0
    f=$(repo_git "$d" ls-files --others --exclude-standard --directory --no-empty-directory 2>/dev/null) || f="?"
    [ -n "$f" ] || return 0
    f=${f%%$'\n'*}
  fi
  set_verdict ask "deletes untracked files${f:+ (${f} first)}, which git has no copy of" \
    "\`git clean -n\` lists them; \`git stash -u\` keeps them recoverable" "$1"
}

# worktree remove --force deletes the worktree's uncommitted and untracked files; a clean one loses nothing its branch does not hold.
# A second --force overrides a lock someone set, so it asks; so does a path the guard cannot resolve (after a cd, a -C, a $).
check_git_worktree_remove() { # case-preserved padded segment, the same before the git global-option strip
  local w o words seen=0 n=0 force=0 path="" d p st re=' git( [^ ]+)* (-C|--git-dir|--work-tree)[ =]'
  read -ra words <<< "$1"
  for w in "${words[@]}"; do
    if [ "$seen" -eq 0 ]; then [ "$w" = git ] && seen=1; continue; fi
    n=$((n + 1))
    case "$n:$w" in 1:worktree|2:remove) continue ;; 1:*|2:*) return 0 ;; esac
    case "$w" in
      --force) force=$((force + 1)) ;;
      --*) ;;
      -?*) o=${w#-}; while [ -n "$o" ]; do [ "${o:0:1}" = f ] && force=$((force + 1)); o=${o:1}; done ;;
      *) [ -n "$path" ] || path=$w ;;
    esac
  done
  [ "$force" -ge 1 ] || return 0
  if [ "$force" -ge 2 ]; then
    set_verdict ask "removes the worktree ${path:-?} even if it is locked (a second --force overrides the lock)" \
      "ask whoever locked it, or run \`git worktree unlock\` first" "$1"
    return 0
  fi
  if [ "$CWD_MOVED" -eq 0 ] && ! [[ " $2 " =~ $re ]] && [ -n "$path" ]; then
    case "$path" in
      *'$'*|*'`'*) ;;
      *)
        command -v git >/dev/null 2>&1 || return 0
        d=$(command_cwd)
        case "$path" in /*) p=$path ;; *) p="$d/$path" ;; esac
        if [ ! -d "$p" ]; then
          p=$(repo_git "$d" worktree list --porcelain 2>/dev/null | awk -v n="${path%/}" 'index($0, "worktree ") == 1 { w = substr($0, 10); b = w; sub(/.*\//, "", b); if (b == n) { print w; exit } }')
          [ -n "$p" ] && [ -d "$p" ] || return 0
        fi
        st=$(repo_git "$p" status --porcelain --untracked-files=all 2>/dev/null) || st="?"
        [ -n "$st" ] || return 0 ;;
    esac
  fi
  set_verdict ask "deletes the worktree ${path:-?} with its uncommitted and untracked files, which git has no copy of" \
    "plain \`git worktree remove\` refuses when work would be lost" "$1"
}

# branch -D loses only commits no other ref holds: a tip another branch, a remote-tracking branch or a tag contains stays reachable.
check_git_branch_delete() { # case-preserved padded segment, the same before the git global-option strip
  local w words seen=0 sub="" force=0 d b sha other names=() re=' git( [^ ]+)* (-C|--git-dir|--work-tree)[ =]'
  read -ra words <<< "$1"
  for w in "${words[@]}"; do
    if [ "$seen" -eq 0 ]; then [ "$w" = git ] && seen=1; continue; fi
    if [ -z "$sub" ]; then sub=$w; [ "$sub" = branch ] && continue; return 0; fi
    case "$w" in -D) force=1 ;; -*) ;; *) names+=("$w") ;; esac
  done
  [ "$force" -eq 1 ] && [ "${#names[@]}" -gt 0 ] || return 0
  if [ "$CWD_MOVED" -eq 0 ] && ! [[ " $2 " =~ $re ]]; then
    case "${names[*]}" in
      *'$'*|*'`'*) ;;
      *)
        command -v git >/dev/null 2>&1 || return 0
        d=$(command_cwd)
        repo_git "$d" rev-parse --git-dir >/dev/null 2>&1 || return 0
        for b in "${names[@]}"; do
          sha=$(repo_git "$d" rev-parse --verify -q "refs/heads/$b^{commit}" 2>/dev/null) || continue
          other=$(repo_git "$d" for-each-ref --contains "$sha" --format='%(refname)' refs/heads refs/remotes refs/tags 2>/dev/null | grep -vxF "refs/heads/$b" | head -n 1)
          [ -n "$other" ] && continue
          set_verdict ask "force-deletes the branch ${b}, whose commits no other branch, remote-tracking branch or tag holds" \
            "\`git branch -d\` refuses when work would be lost; push or tag it first" "$1"
          return 0
        done
        return 0 ;;
    esac
  fi
  set_verdict ask "force-deletes the branch ${names[*]}, which may hold commits no other ref has" \
    "\`git branch -d\` refuses when work would be lost" "$1"
}

# ERE cannot say "no WHERE", so these are no table rows: an UPDATE … SET or a DELETE FROM asks only without one. A WHERE on a later line of
# the same statement (a heredoc) counts. A scoped statement passes, since nothing in the command tells a local database from production.
check_sql_unscoped() { # padded lowercased segment, the whole body normalised, lowercased and padded, the raw segment when there is one
  local stmt frag what alt re_u=' update [^;]* set .*' re_d=' delete from .*'
  while IFS= read -r stmt; do
    if [[ " $stmt " =~ $re_u ]]; then
      what="runs an UPDATE with no WHERE clause, which rewrites every row in the table"
    elif [[ " $stmt " =~ $re_d ]]; then
      what="runs a DELETE with no WHERE clause, which removes every row in the table"
    else
      continue
    fi
    frag=${BASH_REMATCH[0]}
    case "$frag" in *' where '*) continue ;; esac
    frag=${frag%"${frag##*[! ]}"}
    printf '%s\n' "$2" | tr ';' '\n' | grep -F -e "$frag" | grep -q ' where ' && continue
    alt="add the WHERE clause, run \`SELECT count(*)\` with it first, and run it inside a transaction"
    [ -n "${3:-}" ] && tmpfs_db "$3" && return 0
    set_verdict ask "$what" "$alt" "$1"
    return 0
  done < <(printf '%s\n' "$1" | tr ';' '\n')
}

# "<lowercased>\t<as typed>" per operand of each rm in the words, a string another shell runs included; another CLI's own rm (docker, git, aws s3) names no file.
rm_operands() { # raw segment
  printf '%s' "$1" | LC_ALL=C awk -v lone_brace=1 -v bare_subst=1 "$SHELL_WORDS_AWK"'
    function judge(   j, k, opts, w) {
      word()
      for (j = 1; j <= nw && (wv[j] != "rm" || wv[j - 1] ~ /^(git|docker|podman|compose|container|volume|image|s3|gsutil|storage|npm|pnpm|yarn)$/); j++) ;
      opts = 1
      for (k = j + 1; k <= nw; k++) {
        w = wv[k]; gsub(/[\t\n]/, " ", w)
        if (opts && w == "--") opts = 0
        else if (!opts || w !~ /^-/) print tolower(w) "\t" w
      }
      queue(); queue_strings("")
      nw = 0; redir = 0
    }
    END { nq = 1; q[1] = buf; for (qi = 1; qi <= nq; qi++) scan(q[qi], 0) }'
}

# A database, terraform state or private key: ignored by habit, so a plain rm of it is often the loss of the only copy.
ONLY_COPY_RE='(\.(sqlite3?|db|tfstate|tfstate\.backup|key|pem|p12|pfx)|(^|/)id_(rsa|ed25519|ecdsa))$'

# Any rm, recursive or not, of a file git cannot give back: a secrets env file is denied, ONLY_COPY_RE's names ask; every other name is check_rm's, which passes a plain rm.
check_rm_only_copy() { # raw segment, the same normalised, lowercased and padded, line|whole for judge_lines, the normalised segment as typed
  local w words cased i at=0 c lc p full rel env
  case "$2" in *' rm '*) ;; *) return 0 ;; esac
  # An env file named without a directory is denied in every state, and in a mention: the spelling is the rule, but for a file this
  # session made (session_made), looked up by the name as typed.
  if [ "${3:-}" != whole ]; then
    read -ra words <<< "$2"
    read -ra cased <<< "${4:-$2}"
    for ((i = 0; i < ${#words[@]}; i++)); do
      w=${words[$i]}
      if [ "$at" -eq 0 ]; then [ "$w" = rm ] && at=1; continue; fi
      case "$w" in */*) continue ;; esac
      c=${cased[$i]:-$w}
      is_env_secret "$w" && ! session_made "$c" && { deny_env_rm "$c" "$2"; return 0; }
    done
    [ "${3:-}" != line ] || return 0
  fi
  while IFS=$'\t' read -r lc p; do
    if is_env_secret "$lc"; then env=1; elif [[ $lc =~ $ONLY_COPY_RE ]]; then env=0; else continue; fi
    case "$lc" in */*) ;; *) [ "$env" -eq 1 ] && { session_made "$p" && continue; deny_env_rm "$p" "$2"; return 0; } ;; esac
    # A file under this command's own mktemp directory is scratch, whatever a failed mktemp would leave in the variable.
    [[ $p =~ ^(\$\{?[A-Za-z_][A-Za-z0-9_]*\}?)/ ]] && mktemp_target "${BASH_REMATCH[1]}" "$1" && continue
    full=$p
    case "$p" in
      '~/'*) full=$HOME/${p#\~/} ;;
      /*|*'$'*|*'`'*) ;;
      *) [ "$CWD_MOVED" -eq 1 ] || full=$(command_cwd_abs)/$p ;;
    esac
    # Only the link goes.
    case "$full" in /*) [ -L "$full" ] && continue ;; esac
    is_temp_path "$(printf '%s' "$full" | tr '[:upper:]' '[:lower:]')" && continue
    # rm -rf of a build directory passes, so one file in it does.
    rel=$lc; case "$p" in /*) w=$(under_cwd "$p") && rel=$(printf '%s' "$w" | tr '[:upper:]' '[:lower:]') ;; esac
    case "$rel" in *..*) ;; *) [[ $rel =~ $ARTIFACT_DIR/ ]] && continue ;; esac
    if [ "$env" -eq 1 ]; then
      env_target_at_risk "$full" && ! session_made "$full" && { deny_env_rm "$p" "$2"; return 0; }
      continue
    fi
    # Terraform rebuilds .terraform/ on init. A test database is told by a whole word of its path as the project sees it: latest.sqlite is none.
    case "/$rel" in */.terraform/*) continue ;; esac
    [[ $rel =~ \.(sqlite3?|db)$ && $rel =~ (^|[^a-z0-9])test(ing)?[^a-z0-9] ]] && continue
    case "$full" in *'$'*|*'`'*) ;; *) git_recoverable "$full" && continue ;; esac
    set_verdict ask "deletes ${p}, which git has no copy of" "copy it aside first, or confirm nothing needs it" "$2"
  done < <(rm_operands "$1")
}

# A start path or file operand loses nothing when it is build output, under the OS temp dir, or a path git can restore (relative, or
# absolute inside the task's folder); a .., a $, a glob or anything else may.
path_loses_nothing() { # case-preserved path
  local p="$1" lc rel
  lc=$(printf '%s' "$p" | tr '[:upper:]' '[:lower:]')
  case "$p" in *..*|*'$'*|*'`'*|'~'*) return 1 ;; esac
  is_temp_path "$lc" && return 0
  printf '%s' "$lc" | grep -qE "$ARTIFACT_RE" && return 0
  case "$p" in
    /*) in_task_folder "$p" || return 1
        rel=$(under_cwd "$p" | tr '[:upper:]' '[:lower:]')
        [ -n "$rel" ] && printf '%s' "$rel" | grep -qE "$ARTIFACT_RE" && return 0 ;;
  esac
  git_recoverable "$p"
}

# find … -delete and find … -exec rm -r delete only under their start paths, so they are judged as rm -rf on each start path is.
# A git rm under -exec without -f loses nothing (git refuses uncommitted files); with -f it is judged by the start paths too.
check_find() { # lowercased padded segment, the same case-preserved
  local w words lc_words i n=0 opts=1 del=0 exrm=0 x starts=() p
  case "$1" in *' find '*) ;; *) return 0 ;; esac
  read -ra lc_words <<< "$1"; read -ra words <<< "$2"
  [ "${#lc_words[@]}" -eq "${#words[@]}" ] || words=("${lc_words[@]}")
  for ((i = 0; i < ${#lc_words[@]}; i++)); do [ "${lc_words[$i]}" = find ] && break; done
  for ((i = i + 1; i < ${#lc_words[@]}; i++)); do
    w=${lc_words[$i]}
    if [ "$opts" -eq 1 ]; then
      case "$w" in -h|-l|-p|-o[0-9]*) continue ;; -d) i=$((i + 1)); continue ;; esac
      case "$w" in -*|'!'*|'('*) opts=2 ;; *) starts+=("${words[$i]}"); continue ;; esac
    fi
    case "$w" in
      -delete) del=1 ;;
      -exec|-execdir|-ok|-okdir)
        x=${lc_words[$((i + 1))]:-}; x=${x##*/}
        if [ "$x" = rm ]; then
          for ((n = i + 2; n < ${#lc_words[@]}; n++)); do
            case "${lc_words[$n]}" in ';'|+) break ;; --recursive) exrm=1 ;; --*) ;; -*r*) exrm=1 ;; esac
          done
        elif [ "$x" = git ] && [ "${lc_words[$((i + 2))]:-}" = rm ]; then
          for ((n = i + 3; n < ${#lc_words[@]}; n++)); do
            case "${lc_words[$n]}" in ';'|+) break ;; --force) exrm=1 ;; --*) ;; -*f*) exrm=1 ;; esac
          done
        fi ;;
    esac
  done
  [ "$del" -eq 1 ] || [ "$exrm" -eq 1 ] || return 0
  [ "${#starts[@]}" -gt 0 ] || starts=(.)
  for p in "${starts[@]}"; do
    path_loses_nothing "$p" && continue
    if [ "$del" -eq 1 ]; then
      set_verdict ask "deletes every path the find matches under ${p}, which git cannot restore" \
        "drop -delete and read the list first" "$1"
    else
      set_verdict ask "recursively deletes every path the find matches under ${p}, none of which the command shows" \
        "run it without the rm, read the list, then delete named paths" "$1"
    fi
    return 0
  done
}

# xargs hands rm paths the command does not show, so a recursive rm behind it asks; git rm behind it loses nothing without -f.
check_xargs_rm() { # lowercased padded segment
  local w words i found=0 git=0
  case "$1" in *' xargs '*) ;; *) return 0 ;; esac
  read -ra words <<< "$1"
  for ((i = 0; i < ${#words[@]}; i++)); do
    w=${words[$i]}
    if [ "$found" -eq 0 ]; then
      [ "$w" = xargs ] && found=1
      continue
    fi
    if [ "$found" -eq 1 ]; then
      case "${w##*/}" in rm) found=2 ;; git) [ "${words[$((i + 1))]:-}" = rm ] && { found=2; git=1; i=$((i + 1)); } ;; esac
      continue
    fi
    if [ "$git" -eq 1 ]; then
      case "$w" in --force) ;; --*) continue ;; -*f*) ;; *) continue ;; esac
    else
      case "$w" in --recursive) ;; --*) continue ;; -*[rR]*) ;; *) continue ;; esac
    fi
    set_verdict ask "recursively deletes every path xargs hands it, none of which the command shows" \
      "run it without the rm, read the list, then delete named paths" "$1"
    return 0
  done
}

# shred and truncate -s 0 destroy one file's content: a file git can restore, a temp file or a log loses nothing. A live .env is the deny rm .env
# is, a raw disk the deny dd of=/dev is; any other file (uncommitted, ignored, outside the task's folder) asks.
check_file_wipe() { # lowercased padded segment, the same case-preserved
  local w words lc_words i cmd="" zero=0 val=0 ops=() p
  case "$1" in *' shred '*|*' srm '*|*' truncate '*) ;; *) return 0 ;; esac
  read -ra lc_words <<< "$1"; read -ra words <<< "$2"
  [ "${#lc_words[@]}" -eq "${#words[@]}" ] || words=("${lc_words[@]}")
  for ((i = 0; i < ${#lc_words[@]}; i++)); do
    w=${lc_words[$i]}
    if [ -z "$cmd" ]; then case "${w##*/}" in shred|srm|truncate) cmd=${w##*/} ;; esac; continue; fi
    if [ "$val" -ne 0 ]; then [ "$val" -eq 1 ] && case "$w" in 0*) zero=1 ;; esac; val=0; continue; fi
    case "$cmd:$w" in
      truncate:-s|truncate:--size) val=1 ;;
      truncate:-s0*|truncate:--size=0*) zero=1 ;;
      truncate:-r|truncate:--reference|shred:-n|shred:-s|shred:--iterations|shred:--size|shred:--random-source) val=2 ;;
      *:--) ;;
      *:-*) ;;
      *) ops+=("${words[$i]}") ;;
    esac
  done
  [ -n "$cmd" ] || return 0
  [ "$cmd" = truncate ] && [ "$zero" -ne 1 ] && return 0
  for p in "${ops[@]}"; do
    case "$p" in
      /dev/sd*|/dev/nvme*|/dev/disk*|/dev/hd*|/dev/vd*|/dev/xvd*|/dev/mmcblk*)
        set_verdict deny "overwrites the raw disk ${p}" "nothing about this belongs in an agent session" "$1"
        return 0 ;;
    esac
    if is_env_secret "$p" && env_target_at_risk "$p"; then deny_env_overwrite "$p" "$1"; return 0; fi
    case "$p" in *.log) continue ;; esac
    path_loses_nothing "$p" && continue
    if [ "$cmd" = truncate ]; then
      set_verdict ask "empties ${p}, which git has no copy of" "move it aside instead" "$1"
    else
      set_verdict ask "overwrites ${p} so it cannot be recovered, and git has no copy of it" \
        "move it aside; a plain rm leaves it recoverable from a backup" "$1"
    fi
  done
  return 0
}

# docker rm -f: a named container comes back from its image or compose file. -v takes its anonymous volumes (often a database's data),
# and a target a substitution or variable supplies may be every container on the machine, other projects' included.
check_docker_rm() { # lowercased padded segment
  local w words i found=0 force=0 vol=0 dyn=0
  case "$1" in *' docker '*) ;; *) return 0 ;; esac
  read -ra words <<< "$1"
  for ((i = 0; i < ${#words[@]}; i++)); do
    w=${words[$i]}
    case "$found:$w" in
      0:docker) found=1; continue ;;
      1:container) continue ;;
      1:rm) found=2; continue ;;
      1:*|0:*) found=0; continue ;;
    esac
    case "$w" in
      --force) force=1 ;;
      --volumes) vol=1 ;;
      --*) ;;
      -*) case "$w" in *f*) force=1 ;; esac; case "$w" in *v*) vol=1 ;; esac ;;
      *'$'*|*'`'*) dyn=1 ;;
    esac
  done
  [ "$found" -eq 2 ] && [ "$force" -eq 1 ] || return 0
  if [ "$vol" -eq 1 ]; then
    set_verdict ask "force-removes containers with their anonymous volumes (-v), where a database's data often lives" \
      "drop -v; remove a volume by name after a dump" "$1"
  elif [ "$dyn" -eq 1 ]; then
    set_verdict ask "force-removes every container a substitution or variable names, which may include other projects' containers" \
      "name the containers this task started, or \`docker compose down\` for its compose project" "$1"
  fi
  return 0
}

# docker's stdout and status, 124 when it has not ended in 3 s and was stopped: a daemon that hangs refuses the passes before the deadline.
docker_bounded() { # docker arguments
  local p t r
  docker "$@" 2>/dev/null &
  p=$!
  { trap 'kill "$s" 2>/dev/null; exit 0' TERM; sleep 3 & s=$!; wait "$s"; kill "$p"; } >/dev/null 2>&1 &
  t=$!
  wait "$p" 2>/dev/null; r=$?
  kill "$t" 2>/dev/null; wait "$t" 2>/dev/null
  [ "$r" -gt 128 ] && return 124
  return "$r"
}

# A docker CLI that runs this command here, as the daemon stands before the command runs: the Bash tool (an MCP shell may run elsewhere);
# no -c or --config before a docker verb, no -H, --host, --context or DOCKER_HOST/CONTEXT/CONFIG anywhere; this hook's DOCKER_HOST and the
# current context a unix socket; every step of the whole command one docker_steps_ok knows. A DOCKER_HOST, alias or function only the Bash
# tool's shell profile sets is not seen.
DOCKER_AWAY_RE='[ /;&|(]docker( +-[^ ]+( +[^- ][^ ]*)?)* +(-[a-z]*[hc][^ ]*|--host|--context|--config)([ =]|$)|docker_host|docker_context|docker_config|--host([ =]|$)|--context([ =]|$)'
DOCKER_HFLAG_RE='[ ;&|(]-H'
docker_is_local() {
  [ "${JUDGED_TOOL:-Bash}" = Bash ] || return 1
  [ "${RUN_BY:--}" = away ] && return 1
  [[ " ${full_lc:-} " =~ $DOCKER_AWAY_RE ]] && return 1
  [[ " ${full:-} " =~ $DOCKER_HFLAG_RE ]] && return 1
  case "${DOCKER_HOST:-unix://}" in unix://*) ;; *) return 1 ;; esac
  case "$(docker_bounded context inspect --format '{{.Endpoints.docker.Host}}')" in unix://*) ;; *) return 1 ;; esac
  docker_steps_ok "${WHOLE_RAW:-}"
}

# The steps of a raw command, one line each, every word ended by \036 with its quotes removed (a line break in it a space); 1 when it holds
# what those words cannot show: a control byte, a backtick, a $ but $?, ( ) { } < * ? [, a pipe, a redirect but to /dev/null or an fd, an open quote.
CTRL_BYTE_RE=$'[\001-\010\013-\037\177]'
plain_steps() { # raw command
  printf '%s' "$1" | LC_ALL=C grep -q "$CTRL_BYTE_RE" && return 1
  printf '%s' "$1" | LC_ALL=C awk 'BEGIN { RS = "\001" }
    function word() { if (inw) seg = seg w "\036"; w = ""; inw = 0 }
    function step() { word(); if (seg != "") print seg; seg = "" }
    {
      s = $0; n = length(s)
      for (i = 1; i <= n; i++) {
        c = substr(s, i, 1); nx = substr(s, i + 1, 1)
        if (sq) { if (c == "\047") sq = 0; else w = w (c == "\n" ? " " : c); continue }
        if (dq) {
          if (c == "\"") dq = 0
          else if (c == "`" || c == "$" && nx != "?") exit 1
          else if (c == "\\" && (nx == "$" || nx == "`" || nx == "\"" || nx == "\\" || nx == "\n")) { if (nx != "\n") w = w nx; i++ }
          else w = w (c == "\n" ? " " : c)
          continue
        }
        if (c == "#" && !inw) { while (i < n && substr(s, i + 1, 1) != "\n") i++; continue }
        if (c == "\047") { sq = 1; inw = 1; continue }
        if (c == "\"") { dq = 1; inw = 1; continue }
        if (c == "\\") { if (nx != "\n") { w = w nx; inw = 1 }; i++; continue }
        if (c == "$" && nx == "?") { w = w "$?"; inw = 1; i++; continue }
        if (c == "*" || c == "?" || c == "[") exit 1
        if (c == "`" || c == "$" || c == "(" || c == ")" || c == "{" || c == "}" || c == "<" || c == "|" && nx != "|") exit 1
        if (c == ">" || c == "&" && nx == ">") {
          if (c == "&") i++
          else if (w ~ /^[0-9]+$/) { w = ""; inw = 0 }
          word()
          if (substr(s, i + 1, 1) == ">") i++
          if (substr(s, i + 1, 1) == "&") { i++; if (substr(s, i + 1) !~ /^([0-9]+|-)([ \t\n;&|]|$)/) exit 1; while (substr(s, i + 1, 1) ~ /[0-9-]/) i++; continue }
          while (substr(s, i + 1, 1) ~ /[ \t]/) i++
          if (substr(s, i + 1, 9) != "/dev/null" || substr(s, i + 10, 1) !~ /^[ \t\n;&|]?$/) exit 1
          i += 9; continue
        }
        if (c == " " || c == "\t") { word(); continue }
        if (c == ";" || c == "\n" || c == "|" || c == "&") { step(); if ((c == "|" || c == "&") && nx == c) i++; continue }
        w = w c; inw = 1
      }
      if (sq || dq) exit 1
      step()
    }'
}

# 0 when every step of a raw command is one that cannot move docker, replace a container or carry a statement elsewhere: plain_steps reads
# it; each step is [timeout [options] N] then echo, printf (no -v), true, sleep, test, cd, grep, head, tail, wc, cat, jq, or docker
# exec|ps|logs|inspect, volume create|inspect|ls|rm, container exec|inspect|ls|logs; no later word names docker; a step that names a SQL
# shell is tmpfs_client's shape on a container tmpfs_container accepts, and no other exec runs in that container. Anything else refuses.
SQL_SHELL_RE='(^|[^A-Za-z0-9_.-])(mysql|mariadb|psql|pgcli|mycli|usql|mysqlsh|sqlcmd|mongosh|mongo|redis-cli|clickhouse-client|cockroach)([^A-Za-z0-9_-]|$)'
docker_steps_ok() { # raw command
  local steps line a w i TC_NAME TC_DD TC_ID EX_NAME EX_AT dbs=" " others=" "
  steps=$(plain_steps "$1") && [ -n "$steps" ] || return 1
  while IFS= read -r line; do
    IFS=$'\036' read -ra a <<< "$line"
    if [ "${a[0]:-}" = timeout ]; then
      for ((i = 1; i < ${#a[@]}; i++)); do
        case "${a[$i]}" in -s|-k|--signal|--kill-after) i=$((i + 1)) ;; -*) ;; *) break ;; esac
      done
      [[ ${a[$i]:-} =~ ^[0-9.]+[smhd]?$ ]] || return 1
      a=("${a[@]:$((i + 1))}")
    fi
    for w in "${a[@]:1}"; do [[ $w =~ (^|[^A-Za-z0-9_-])docker([^A-Za-z0-9_-]|$) ]] && return 1; done
    case "${a[0]:-}" in
      echo|true|sleep|test|cd|grep|head|tail|wc|cat|jq) ;;
      printf) case "${a[1]:-}" in -v*) return 1 ;; esac ;;
      docker)
        case "${a[1]:-} ${a[2]:-}" in
          'exec '*|'ps '*|'logs '*|'inspect '*|'volume create'|'volume inspect'|'volume ls'|'volume rm'|'container exec'|'container inspect'|'container ls'|'container logs') ;;
          *) return 1 ;;
        esac ;;
      *) return 1 ;;
    esac
    case "${a[0]:-} ${a[1]:-} ${a[2]:-}" in 'docker exec '*|'docker container exec') exec_name "${a[@]}" || return 1 ;; *) EX_NAME="" ;; esac
    if [[ $line =~ $SQL_SHELL_RE ]]; then
      tmpfs_client "${a[@]}" && TC_ID=$(tmpfs_container "$TC_NAME" "$TC_DD") || return 1
      dbs="$dbs$TC_NAME $TC_ID "
    elif [ -n "$EX_NAME" ]; then
      others="$others$EX_NAME "
    fi
  done <<< "$steps"
  # Any other program run in a database container can change what its client reaches (an option file, a hosts entry). Compared by
  # the id docker resolves too, since an id prefix names the same container; a name docker does not know runs nothing.
  [ "$dbs" != " " ] || return 0
  for w in $others; do
    case "$dbs" in *" $w "*) return 1 ;; esac
    i=$(docker_bounded container inspect -- "$w")
    [ $? -ne 124 ] || return 1
    i=$(printf '%s' "$i" | jq -r '.[0].Id // empty' 2>/dev/null)
    [ -n "$i" ] || continue
    case "$dbs" in *" $i "*) return 1 ;; esac
  done
  return 0
}

# Sets EX_NAME and EX_AT (the index of the command it runs) from docker [container] exec words; 1 on an option not listed here, a name that is
# not plain, or a PG*, MYSQL* or MARIADB* variable handed in but PGPASSWORD, PGUSER or MYSQL_PWD, or HOME or PSQLRC (where the client finds its rc files).
exec_name() { # words
  local a=("$@") i=1 w c v
  [ "${a[0]:-}" = docker ] || return 1
  [ "${a[1]:-}" = container ] && i=2
  [ "${a[$i]:-}" = exec ] || return 1
  for ((i = i + 1; i < ${#a[@]}; i++)); do
    w=${a[$i]}; v=""
    case "$w" in
      --interactive|--tty|--detach|--privileged|--user=*|--workdir=*) ;;
      --env=*) v=${w#*=} ;;
      --env) i=$((i + 1)); v=${a[$i]:-} ;;
      --user|--workdir) i=$((i + 1)) ;;
      -?*) c=${w#-}
           while [ -n "$c" ]; do
             case "$c" in
               [itd]*) c=${c#?} ;;
               [euw]*) if [ -n "${c#?}" ]; then v=${c#?}; else i=$((i + 1)); v=${a[$i]:-}; fi
                       case "$c" in e*) ;; *) v="" ;; esac; c="" ;;
               *) return 1 ;;
             esac
           done ;;
      *) break ;;
    esac
    [[ $v =~ ^(PG|MYSQL|MARIADB) ]] && ! [[ $v =~ ^(PGPASSWORD|PGUSER|MYSQL_PWD)(=|$) ]] && return 1
    [[ $v =~ ^(HOME|PSQLRC)(=|$) ]] && return 1
  done
  EX_NAME=${a[$i]:-}; EX_AT=$i
  [[ $EX_NAME =~ ^[A-Za-z0-9][A-Za-z0-9_.-]*$ ]]
}

# 0 when the words are an exec exec_name reads into mysql|mariadb|psql with only the client options named here, no database name that is
# a URI or conninfo, and no statement holding a client command or SQL that reaches another server or runs a program; sets TC_NAME and
# TC_DD (the data directory, empty to read PGDATA).
TC_AWAY_RE='(^|[^a-z0-9_])(connect|connection|source|system|pager|program|server|federated|spider|install|dblink[a-z_]*|[a-z_]*fdw)([^a-z0-9_]|$)|[\\]|://|host[[:space:]]*='
tmpfs_client() { # words
  local a=("$@") i w c f kind flags vals long0 long1 EX_NAME EX_AT
  exec_name "$@" || return 1
  TC_NAME=$EX_NAME; i=$EX_AT
  case "${a[$((i + 1))]:-}" in
    mysql|mariadb) kind=my; TC_DD=/var/lib/mysql; flags=NBstvrEfqn; vals=uDep
      long0='--batch --silent --skip-column-names --table --raw --vertical --force --quick --unbuffered --verbose --show-warnings --comments --password'
      long1='--user --database --execute --default-character-set' ;;
    psql) kind=pg; TC_DD=""; flags=XqtAaebEnx1w; vals=Udcv
      long0='--no-psqlrc --quiet --tuples-only --no-align --single-transaction --echo-all --echo-queries --echo-errors --expanded --no-password'
      long1='--username --dbname --command --set --variable' ;;
    *) return 1 ;;
  esac
  for ((i = i + 2; i < ${#a[@]}; i++)); do
    w=${a[$i]}
    case "$w" in
      --*=*) tc_value "$kind" "${w%%=*}" "${w#*=}" || return 1 ;;
      --?*) case " $long0 " in *" $w "*) continue ;; esac
            case " $long1 " in *" $w "*) ;; *) return 1 ;; esac
            i=$((i + 1)); [ "$i" -lt "${#a[@]}" ] || return 1
            tc_value "$kind" "$w" "${a[$i]}" || return 1 ;;
      -?*) c=${w#-}
           while [ -n "$c" ]; do
             f=${c%"${c#?}"}; c=${c#?}
             case "$flags" in *"$f"*) continue ;; esac
             case "$vals" in *"$f"*) ;; *) return 1 ;; esac
             if [ -z "$c" ] && [ "$kind$f" != myp ]; then i=$((i + 1)); [ "$i" -lt "${#a[@]}" ] || return 1; c=${a[$i]}; fi
             tc_value "$kind" "-$f" "$c" || return 1
             c=""
           done ;;
      *) [[ $w =~ ^[A-Za-z0-9_][A-Za-z0-9_-]*$ ]] || return 1 ;;
    esac
  done
  return 0
}

tc_value() { # my|pg, option, its value
  local lc
  case "$1:$2" in
    my:-e|my:--execute|pg:-c|pg:--command)
      lc=$(printf '%s' "$3" | tr '[:upper:]' '[:lower:]')
      ! [[ $lc =~ $TC_AWAY_RE ]] ;;
    pg:-d|pg:--dbname) [[ $3 =~ ^[A-Za-z0-9_][A-Za-z0-9_.-]*$ ]] ;;
    pg:-v|pg:--set|pg:--variable) [[ $3 =~ ^[A-Za-z_][A-Za-z0-9_]*=[A-Za-z0-9_.-]*$ ]] ;;
    my:-u|my:--user|my:-p|my:--password|my:-D|my:--database|my:--default-character-set|pg:-U|pg:--username) return 0 ;;
    *) return 1 ;;
  esac
}

# 0, printing its id, when the container keeps that data directory (PGDATA, else /var/lib/postgresql/data, when empty) on tmpfs with no
# volume or bind mount over or in it, and its env names no other server.
DB_HOST_ENV_RE='^(PGHOST|PGHOSTADDR|PGSERVICE|PGSERVICEFILE|MYSQL_HOST)='
tmpfs_container() { # container, data directory
  docker_bounded container inspect -- "$1" | jq -er --arg dd "$2" --arg he "$DB_HOST_ENV_RE" --arg n "$1" '
    .[0] as $x
    | (if $dd != "" then $dd else ([($x.Config.Env // [])[] | select(startswith("PGDATA=")) | ltrimstr("PGDATA=")][0] // "/var/lib/postgresql/data") end) as $d
    | def under($p): ($p | rtrimstr("/")) as $q | $d == $q or ($d | startswith($q + "/"));
      ($x.Config.Env // [] | any(.[]; test($he)) | not)
      and ([($x.HostConfig.Tmpfs // {} | keys[]), (($x.Mounts // [])[] | select(.Type == "tmpfs") | .Destination)] | any(.[]; under(.)))
      and ([($x.Mounts // [])[] | select(.Type != "tmpfs") | .Destination] | all(.[]; (under(.) or startswith($d + "/")) | not))
    | if . then ($x.Id // $n) else empty end' 2>/dev/null
}

# The words of one raw segment into the caller's a; 1 when plain_steps refuses it or finds more than one step. The walk cuts 2>&1 at its &,
# so a redirect left with no target at the end is dropped first; docker_steps_ok reads the whole command, where the redirect is whole.
DANGLING_RE='^(.*[^0-9>])[0-9]*>>? *$'
segment_words() { # raw segment
  local s=$1 steps
  [[ $s =~ $DANGLING_RE ]] && s=${BASH_REMATCH[1]}
  steps=$(plain_steps "$s") || return 1
  case "$steps" in ''|*$'\n'*) return 1 ;; esac
  IFS=$'\036' read -ra a <<< "$steps"
}

# 0 when a raw segment is a statement tmpfs_client reads, run on this machine's docker in a container tmpfs_container keeps disposable.
tmpfs_db() { # raw segment
  local a TC_NAME TC_DD
  segment_words "$1" || return 1
  tmpfs_client "${a[@]}" && docker_is_local && tmpfs_container "$TC_NAME" "$TC_DD" >/dev/null
}

# 0 when a raw segment is docker volume rm [-f] of literal names, none of which exists on this machine's docker as the command is judged:
# whatever it removes, this command made. A volume another process creates before the rm runs is not seen.
absent_volumes() { # raw segment
  local a w i names=() have
  segment_words "$1" || return 1
  [ "${a[0]:-}" = docker ] && [ "${a[1]:-}" = volume ] && [ "${a[2]:-}" = rm ] || return 1
  for ((i = 3; i < ${#a[@]}; i++)); do
    w=${a[$i]}
    case "$w" in
      -f|--force) ;;
      -*) return 1 ;;
      *) [[ $w =~ ^[A-Za-z0-9][A-Za-z0-9_.-]*$ ]] || return 1; names+=("$w") ;;
    esac
  done
  [ "${#names[@]}" -gt 0 ] || return 1
  docker_is_local || return 1
  have=$(docker_bounded volume ls -q) || return 1
  for w in "${names[@]}"; do printf '%s\n' "$have" | grep -qxF -- "$w" && return 1; done
  return 0
}

# chmod -R 777/666 changes no content; inside the task's folder it is the project's own business, outside it the machine's.
check_chmod_world() { # lowercased padded segment, the same case-preserved
  local w words lc_words i found=0 mode=0 p
  case "$1" in *' chmod '*) ;; *) return 0 ;; esac
  [[ $1 =~ \ chmod\ -[a-z]*r[a-z]*\ (777|666)\  ]] || return 0
  read -ra lc_words <<< "$1"; read -ra words <<< "$2"
  [ "${#lc_words[@]}" -eq "${#words[@]}" ] || words=("${lc_words[@]}")
  for ((i = 0; i < ${#lc_words[@]}; i++)); do
    w=${lc_words[$i]}
    [ "$found" -eq 0 ] && { [ "$w" = chmod ] && found=1; continue; }
    case "$w" in -*) continue ;; 777|666) [ "$mode" -eq 0 ] && { mode=1; continue; } ;; esac
    p=${words[$i]}
    case "$p" in *..*|*'$'*|*'`'*|'~'*) ;; /*) in_task_folder "$p" && continue ;; *) [ "$CWD_MOVED" -eq 0 ] && continue ;; esac
    set_verdict ask "recursively makes ${p} world-writable, outside the project" "set the narrowest mode on the specific path" "$1"
    return 0
  done
}

# Prints "<code><TAB><words>" for the first gh call that publishes review text (review, comment, api, graphql), then for the first git call
# that skips hooks or signing (verify, hookspath, gpg, hookenv). Words come from SHELL_WORDS_AWK, so a message naming --no-verify is one word.
# A brace splits only standing alone: split_segments cuts gh's {owner}.
git_gh_bypass() { # raw command, heredoc bodies stripped
  printf '%s' "$1" | LC_ALL=C awk -v lone_brace=1 "$SHELL_WORDS_AWK"'
    function hit(c,   k, s) {
      if (c ~ /^(review|comment|api|graphql)$/ ? pub != "" : byp != "") return
      s = c "\t"; for (k = 1; k <= nw; k++) s = s " " wv[k]
      if (c ~ /^(review|comment|api|graphql)$/) pub = s; else byp = s
    }
    function inset(s, x) { return index(" " s " ", " " x " ") > 0 }
    # -n is --no-verify for commit and am only (push: --dry-run; merge, rebase, pull: --no-stat; cherry-pick, revert: --no-commit).
    function git(j, envs,   k, x, n, i, ch, sc, nc, cfg, nv, ng, sv, lv, pos, p, wr, rd, key, val) {
      nc = 0
      for (k = j + 1; k <= nw; k++) {
        x = wv[k]
        if (x == "-c" || x == "--config-env") { cfg[++nc] = tolower(wv[++k]); continue }
        if (x ~ /^--config-env=/) { cfg[++nc] = tolower(substr(x, 14)); continue }
        if (x ~ /^(-C|--git-dir|--work-tree|--namespace|--attr-source|--super-prefix|--shallow-file)$/) { k++; continue }
        if (x ~ /^-/) continue
        break
      }
      sc = wv[k]
      H = "commit push merge rebase am cherry-pick pull revert"
      if (sc == "config") {
        pos = 0; wr = 0; rd = 0
        for (k++; k <= nw; k++) {
          x = wv[k]
          if (x ~ /^--(unset|unset-all|replace-all|add)$/) { wr = 1; continue }
          if (x ~ /^(--get|--get-all|--get-regexp|--get-urlmatch|-l|--list|-e|--edit)$/) { rd = 1; continue }
          if (x ~ /^(-f|--file|--blob|--type|--default|--comment|--value)$/) { k++; continue }
          if (x ~ /^-/) continue
          p[++pos] = x
        }
        if (p[1] == "set" || p[1] == "unset") { wr = 1; key = p[2]; val = (p[1] == "set") ? p[3] : "" }
        else if (p[1] == "get" || p[1] == "list") rd = 1
        else { key = p[1]; val = p[2]; if (pos >= 2) wr = 1 }
        key = tolower(key)
        if (wr && !rd && key == "core.hookspath") hit("hookspath")
        if (wr && !rd && key == "commit.gpgsign" && tolower(val) ~ /^(false|no|off|0)?$/) hit("gpg")
        return
      }
      if (!inset(H, sc)) return
      for (i = 1; i <= nc; i++) {
        if (cfg[i] ~ /^core\.hookspath(=|$)/) hit("hookspath")
        if (cfg[i] ~ /^commit\.gpgsign=(false|no|off|0)?$/ && sc != "push") hit("gpg")
      }
      if (("\n" envs "\n") ~ /\n(HUSKY=0|SKIP=[^\n]+|LEFTHOOK=(0|false))\n/) hit("hookenv")
      sv = sc == "commit" ? "mFcCt" : sc == "merge" ? "mFsX" : sc == "push" ? "o" : sc == "rebase" ? "sXx" : sc == "pull" ? "sX" : sc == "am" ? "" : "mX"
      lv = " --message --file --author --date --template --reuse-message --reedit-message --fixup --squash --trailer --cleanup --pathspec-from-file --strategy --strategy-option --into-name --repo --receive-pack --exec --push-option --onto --whitespace --patch-format --resolvemsg --directory --exclude --include --mainline --upload-pack --depth --deepen --shallow-since --shallow-exclude --negotiation-tip --server-option "
      nv = 0; ng = 0
      for (k++; k <= nw; k++) {
        x = wv[k]
        if (x == "--") break
        if (x ~ /^--./) {
          n = x; sub(/=.*/, "", n)
          if (length(n) >= 9 && index("--no-verify", n) == 1) nv = 1
          else if (n == "--verify") nv = 0
          else if (length(n) >= 6 && index("--no-gpg-sign", n) == 1) ng = 1
          else if (n == "--gpg-sign") ng = 0
          else if (x !~ /=/ && index(lv, " " n " ")) k++
          continue
        }
        if (x !~ /^-./) continue
        for (i = 2; i <= length(x); i++) {
          ch = substr(x, i, 1)
          if (ch == "n" && (sc == "commit" || sc == "am")) { nv = 1; continue }
          if (ch == "S") { ng = 0; break }
          if (index(sv, ch)) { if (i == length(x)) k++; break }
          if (sc == "commit" && ch == "u" || (sc == "rebase" || sc == "am") && ch ~ /[Cp]/) break
        }
      }
      if (nv) hit("verify")
      if (ng && sc != "push") hit("gpg")
    }
    # gh api sends GET unless -X names a method or a -f/-F field or --input body is given, which make it POST. -R/--repo may sit anywhere.
    function gh(j,   k, x, a, b, ka, kb, p, m, f, ep, vals) {
      a = ""; b = ""; ka = nw; kb = nw; p = 0
      for (k = j + 1; k <= nw && p < 2; k++) {
        x = wv[k]
        if (x == "-R" || x == "--repo") k++
        else if (x !~ /^(-R.|--repo=)/) { if (++p == 1) { a = x; ka = k } else { b = x; kb = k } }
      }
      if (a == "pr" && b == "review") {
        for (k = kb + 1; k <= nw; k++) if (wv[k] ~ /^(--(comment|approve|request-changes|body|body-file)(=|$)|-[acrbF])/) { hit("review"); return }
        return
      }
      if ((a == "pr" || a == "issue") && b == "comment") {
        for (k = kb + 1; k <= nw; k++) if (wv[k] ~ /^(--web|-w|--help|-h)$/) return
        hit("comment"); return
      }
      if (a != "api") return
      m = ""; f = 0; ep = ""; vals = ""
      for (k = ka + 1; k <= nw; k++) {
        x = wv[k]
        if (x == "-X" || x == "--method") m = wv[++k]
        else if (x ~ /^--method=/) m = substr(x, 10)
        else if (x ~ /^-X./) m = substr(x, 3)
        else if (x ~ /^(-f|-F|--field|--raw-field|--input)$/) { f = 1; vals = vals " " wv[++k] }
        else if (x ~ /^(-[fF].|--(field|raw-field|input)=)/) { f = 1; vals = vals " " x }
        else if (x ~ /^(-H|--header|-q|--jq|-t|--template|--cache|-p|--preview|--hostname)$/) k++
        else if (x == "--") { if (ep == "") ep = wv[k + 1]; break }
        else if (x !~ /^-/ && ep == "") ep = x
      }
      m = tolower(m); if (m == "") m = f ? "post" : "get"
      ep = tolower(ep)
      sub(/^https?:\/\/[^\/]+\//, "", ep); sub(/^api\/v3\//, "", ep); sub(/^\//, "", ep); sub(/[?#].*$/, "", ep); sub(/\/$/, "", ep)
      if (ep == "graphql" || ep == "api/graphql") {
        if (tolower(vals) ~ /(^|[^a-z0-9_])(addpullrequestreview[a-z]*|addcomment|submitpullrequestreview|updateissuecomment|updatepullrequestreview(comment)?)([^a-z0-9_]|$)/) hit("graphql")
        return
      }
      if (m !~ /^(post|patch|put)$/) return
      if (ep ~ /(^|\/)(pulls|issues)\/[^\/]+\/(comments|reviews)(\/[^\/]+(\/(replies|events|dismissals))?)?$/ || ep ~ /(^|\/)(pulls|issues)\/comments\/[^\/]+(\/replies)?$/) hit("api")
    }
    # A keyword heads a command only before anything else; timeout and flock take one operand (a duration, a lock file) before theirs.
    function judge(   j, x, b, wrap, envs, head, pos) {
      word()
      envs = ""; wrap = 0; head = 1; pos = 0
      for (j = 1; j <= nw; j++) {
        x = wv[j]; b = base(x)
        if (head && x ~ /^(if|then|elif|else|do|while|until|!)$/) continue
        head = 0
        if (x ~ /^[A-Za-z_][A-Za-z0-9_]*=/) { envs = envs "\n" x; continue }
        if (b ~ /^(sudo|doas|nohup|time|command|builtin|exec|nice|ionice|env|timeout|xargs|stdbuf|flock)$/) { wrap = 1; pos = b ~ /^(timeout|flock)$/; continue }
        if (wrap && x ~ /^-/) continue
        if (b == "git" || b == "gh") break
        if (wrap && wv[j - 1] ~ /^-/) continue
        if (wrap && pos) { pos = 0; continue }
        break
      }
      b = j <= nw ? base(wv[j]) : ""
      if (b == "git") git(j, envs); else if (b == "gh") gh(j); else queue()
      nw = 0; redir = 0
    }
    END { nq = 1; q[1] = buf; for (qi = 1; qi <= nq && qi <= 16 && pub == ""; qi++) scan(q[qi], 0); if (pub != "") print pub; if (byp != "") print byp }'
}

# A case pattern first, so a command naming none of the shapes costs no fork. Publishing review text is the user's voice on a shared
# repository, so it asks; a hook or signing bypass loses nothing and is a note the user sees (systemMessage), never a prompt.
check_git_gh() { # raw command (heredoc bodies stripped), the normalised command (lowercased, padded)
  local code="" m
  case "$2" in
    *no-ver*|*no-g*|*hookspath*|*gpgsign*|*husky=*|*skip=*|*lefthook=*) ;;
    *' pr '*'review '*|*' pr '*'comment '*|*' issue '*'comment '*|*' api '*) ;;
    *' commit '*|*' am '*) [[ $2 =~ \ \$?-[a-z]*n ]] || return 0 ;;
    *) return 0 ;;
  esac
  local line
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    m=${line#*$'\t'}; code=${line%%$'\t'*}
    case "$code" in
      verify)    note "this command skips the repository's git hooks (--no-verify, or -n on commit or am), so the checks they run did not run" ;;
      hookspath) note "this command points git at another hooks directory (core.hooksPath), so the repository's own hooks do not run" ;;
      gpg)       note "this command turns commit signing off (--no-gpg-sign or commit.gpgsign=false), so the commit is not signed" ;;
      hookenv)   note "this command turns the hook manager off (HUSKY=0, SKIP= or LEFTHOOK=0), so the hooks it runs were skipped" ;;
      review)    set_verdict ask "publishes a pull-request review (gh pr review) under the user's name, where everyone on the repository reads it" \
                   "show the user the review text and let them post it" "$m " ;;
      comment)   set_verdict ask "posts a comment (gh pr comment or gh issue comment) under the user's name, where everyone on the repository reads it" \
                   "show the user the comment text and let them post it" "$m " ;;
      api|graphql) set_verdict ask "posts or edits pull-request review or comment text through the GitHub API, under the user's name" \
                   "show the user the text and let them post it; a GET of the same path only reads" "$m " ;;
    esac
  done <<EOF
$(git_gh_bypass "$1")
EOF
}

# The human's opt-out, so the model may not write it: check_self_protection on Bash, guard_file_write on the write tools.
ALLOW_BASENAME=destructive-guard-allow

# Closed on purpose and not READERS: less, sort, jq, env and echo can each write or run a program.
ALLOW_FILE_READERS=' cat head tail wc grep egrep fgrep stat ls file diff cmp '

# Judges every segment, not only the one naming the file: hash -p /bin/cp cat makes a later cat a cp. Keeps 2>&1 and &> whole.
allow_file_pure_read() { # raw command -> 0 when every segment is a pure read
  local s r d x n bad w seen=0
  case "$1" in *'`'*|*'$'*|*'~'*|*'{'*|*'}'*) return 1 ;; esac
  while IFS= read -r s; do
    # stripped BEFORE dequoting, on a literal space: `>&"1 x/f"` and `>&1<CR>x/f` are `&>` onto a file
    r=$(printf ' %s ' "$s" | LC_ALL=C sed -E -e 's# #  #g' \
      -e 's#( [0-9]+)?(>>?|&>>?|>&) */dev/null # #g' \
      -e 's#( [0-9]+)?>& *([0-9]+|-) # #g')
    case "$r" in ''|*'<'*|*'>'*) return 1 ;; esac
    read -ra w <<< "$r"
    [ "${#w[@]}" -gt 0 ] || continue
    seen=1
    # lead and subcommand are judged as typed: `cat\ x` runs a program named "cat x"
    case "$ALLOW_FILE_READERS" in *" ${w[0]} "*) continue ;; esac
    [ "${w[0]}" = git ] || return 1
    case " ${w[1]:-} " in ' log '|' show '|' diff '|' blame '|' grep '|' ls-files '|' cat-file ') ;; *) return 1 ;; esac
    d=${r//\"/}; d=${d//\'/}; d=${d//\\/}
    read -ra w <<< "$d"
    for x in "${w[@]}"; do
      case "$x" in
        --) ;;
        --*) n=${x#--}; n=${n%%=*}
             # both directions: git grep takes an abbreviation (`--open-f=<cmd>`)
             for bad in output open-files-in-pager ext-diff textconv config-env paginate filters; do
               case "$bad" in "$n"*) return 1 ;; esac
               case "$n" in "$bad"*) return 1 ;; esac
             done ;;
        -*[oOc]*) return 1 ;;
      esac
    done
  done < <(printf '%s' "$1" | awk '
    # one walk over the whole input: BWK awk reads RS = "\0" as paragraph mode, splitting at blank lines
    { buf = (NR == 1 ? $0 : buf "\n" $0) }
    END {
      n = length(buf); sq = 0; dq = 0; pr = ""; seg = ""
      for (i = 1; i <= n; i++) {
        c = substr(buf, i, 1); nx = substr(buf, i + 1, 1)
        if (c == "\\" && !sq) { seg = seg c nx; i++; pr = ""; continue }
        if (c == "'"'"'" && !dq) { sq = !sq; seg = seg c; pr = ""; continue }
        if (c == "\"" && !sq) { dq = !dq; seg = seg c; pr = ""; continue }
        if (sq || dq) { seg = seg c; continue }
        # "#" and a paren each lead their own segment, so it is denied: comment quotes, zsh `f(e:cmd:)`
        if (c == "#" || c == "(" || c == ")") { gsub(/[\t\n]/, " ", seg); print seg; seg = c; pr = c; continue }
        if (c == "&" && (pr == ">" || pr == "<" || nx == ">")) { seg = seg c; pr = c; continue }
        if (c == ";" || c == "\n" || c == "|" || c == "&") {
          gsub(/[\t\n]/, " ", seg); print seg; seg = ""; pr = c; continue
        }
        seg = seg c; pr = c
      }
      gsub(/[\t\n]/, " ", seg); print seg
    }')
  # defensive: no input reaches this with seen=0 (the basename must sit in a non-empty segment); seen=0 means the split itself failed, and unsure is not pure
  [ "$seen" -eq 1 ]
}

# Once per command, before the git global-option strip, which would hide `git -C <file>`.
check_self_protection() { # normalised command (lowercased, padded), raw command
  case "$1" in *"$ALLOW_BASENAME"*) ;; *) return 0 ;; esac
  allow_file_pure_read "$2" && return 0
  set_verdict deny \
    "writes to the guard's own allow-file, which would let the next command through unchecked" \
    "ask the user to add the exemption themselves; the file is theirs by design" "$1"
}

# 0 when the command runs a script as it comes off the network: curl or wget into a shell or interpreter that reads stdin, through a pipe, a <( ) or a
# here-string, or as the text eval, a shell's -c or the command word itself runs. A file, a variable, an argument or a filter is none of these.
# 0 too when text in an argument or piped in holds such a pipe and goes to a program that may run it: python3 -c, crontab, watch. 2 when a
# here-document goes to one, for the caller to search the command as typed.
runs_download() { # raw command (heredoc bodies stripped), 1 when a shell reads the output
  printf '%s' "$1" | LC_ALL=C awk -v lone_brace=1 -v bare_subst=1 -v piped="$2" -v readers="$READERS" -v into_shell="$PIPE_SHELL_RE" "$SHELL_WORDS_AWK$TAKES_AWK"'
    # A program that only prints, searches, records or sends the text it is given.
    function prose(c, t) { return index(readers, " " c " ") && t !~ / --(pre|pager|hostname-bin)[ =]/ || c ~ /^(curl|wget)$/ || c == "git" && t ~ / git ((-C [^ ]+|-P|--no-pager) )*(commit|tag|merge|notes|stash|log|show|grep) / && t !~ / (-[A-Za-z]*O|--open-files-in-pager)/ || c == "gh" && t ~ / gh (pr|issue|release|search) / }
    function pipes_to_shell(t) { return tolower(t) ~ ("(curl|wget) .*" into_shell "([ \t\n)\"\047;&<>`\\\\]|$)") }
    # A file that cron, a new shell or git runs later.
    function runs_later(p) { return p ~ /cron|(^|[\/ "\047])\.(bashrc|bash_profile|profile|zshrc|zprofile|zshenv)([ "\047]|$)|\.git\/hooks\/|\.husky\// }
    # 1 when the text is one command that stores or filters its stdin, with nothing behind it and no option that runs a program.
    function stores(t) { return t ~ /^ *(sudo )?(cat|tee|jq|grep|head|tail|wc|gunzip|tar -?[a-zA-Z]*x[a-zA-Z]*)( |$)/ && t !~ /[;&|`\n()<]|(^| )(tar )?(-?[A-Za-z]*[IF]|--(to-|check|use-|rsh|info|new-)[^ ]*)( |$)/ && !runs_later(t) }
    # 0 when the shell at i, or the one ssh starts, runs a script file of its own, which nothing earlier in the command names, or a text that only stores its stdin.
    function reads_code(i,   k, t) {
      if (base(wv[i]) == "ssh") {
        for (k = i + 1; k <= nw && wv[k] ~ /^-/; k++) if (wv[k] ~ /^-[^-]*[BbcDEeFIiJLlmOopQRSWw]$/) k++
        if (k >= nw || wv[k + 1] ~ /^-/) return 1
        while (++k <= nw) t = t " " wv[k]
      } else {
        for (k = i + 1; k <= nw && wv[k] ~ /^[-+]/ && wv[k] !~ /^-[A-Za-z]*c/; k++) if (wv[k] ~ /^[-+][A-Za-z]*[oO]$|^--(rcfile|init-file)$/) k++
        # A script file that is only a variable or a substitution may be no word at all.
        if (wv[k] !~ /^-/) return (base(wv[k]) in seen) || wv[k] ~ /^([$][A-Za-z0-9_@*]+|[$]\{[^}]*\}|[$]\(.*\)|`.*`)$/
        t = wv[k + 1 + (wv[k + 1] == "--")]
      }
      return !stores(t)
    }
    # The command as the old flat reading saw it, less what is proven harmless: text a printer quotes, a || and a shell that takes no code from its stdin.
    function flatten(i, c, t, run,   k, x) {
      for (k = 1; k <= nw; k++) {
        x = wv[k]
        if (k == i && c ~ /sh$/ && !run && !reads_code(i)) x = "_"
        else if (x ~ /[ \t\n]/ && x !~ /\$\(|`/ && prose(c, t)) { if (sep == "|") gsub(/[|]/, "_", x); else x = "_" }
        flat = flat " " x
      }
      if (nw || last != "|") flat = flat (sep == "|" ? " |" : " ;")
      else if (sep == "|") sub(/[|]$/, ";", flat)
    }
    # A word that starts with $( ) or a backtick is run, or read as code: wanted is its text, settled once every text is scanned.
    function wants(t,   e) { if (t ~ /^(\$\(|`)/) { e = cs_end(t, 1); wanted[t ~ /^`/ ? substr(t, 2, e - 2) : substr(t, 3, e - 3)] = 1 } }
    # 1 when the interpreter at i takes its script from stdin, or has no script operand yet.
    function from_stdin(i,   k, x, b) {
      b = base(wv[i])
      if (b ~ /^(python[0-9.]*|perl|ruby|node|nodejs|php)$/) {
        for (k = i + 1; k <= nw; k++) {
          x = wv[k]; if (x ~ /^-([cer]|-eval)$/) wants(wv[k + 1])
          if (x == "-" || x == "--" && b == "php") return 1
          if (b !~ /^python/ || x !~ /^-[BEIOSbdiqsuvx]+$/) return 0
        }
        return 1
      }
      if (b !~ /^(source|\.|[a-z]*sh)$/ || b == "ssh") return 0
      for (k = i + 1; k <= nw; k++) {
        x = wv[k]
        if (x ~ /^-[A-Za-z]*c/) return 0
        if (x ~ /^-[A-Za-z]*s/) return 1
        if (x ~ /^[-+][A-Za-z]*[oO]$|^--(rcfile|init-file)$/) { k++; continue }
        if (x !~ /^([-+]|$)/) return x ~ /^\/(dev\/(stdin|fd\/0)|proc\/self\/fd\/0)$/
      }
      return 1
    }
    function judge(   i, k, c, t, down, run, kind) {
      kind = redir && sep == "(" ? rdir : ""; word()
      i = lead_at(wv, nw, 1, "|timeout|stdbuf|setsid|if|then|elif|else|do|while|until|!"); c = i ? base(wv[i]) : ""; run = 0
      if (i) {
        wants(wv[i])
        # A remote or container shell: the word behind ssh, or behind exec or run.
        if (c ~ /^(ssh|docker|podman|kubectl)$/)
          for (k = i + 1; k <= nw; k++) { if (c == "ssh" || wv[k] ~ /^(exec|run)$/) c = "ssh"; if (c == "ssh" && (run = from_stdin(k))) break }
        else run = from_stdin(i)
        if (run) { if (fed) hit = 1; wants(here) }
        grp = 0
      }
      for (k = 1; k <= nw; k++) t = t " " wv[k]
      flatten(i, c, t, run)
      for (k = 1; k <= nw; k++) seen[base(wv[k])] = 1
      if (dest != "") seen[base(dest)] = 1
      up = up t; updoc = updoc doc; text = text t; textdoc = textdoc doc
      # What reaches a filter by stdin is data. A file this command wrote may be run by the rest of it, and cron, a new shell or git runs some by itself.
      if (nw && !prose(c, t)) {
        if (pipes_to_shell(t here) || wrote == 2 || c !~ /^(sed|awk|cut|tr)$/ && pipes_to_shell(up)) hit = 1
        if (wrote || c !~ /^(sed|awk|cut|tr)$/ && updoc != "") later = 1
      }
      if (dest != "") {
        k = pipes_to_shell(up here) ? 2 : updoc != "" ? 1 : 0
        if (runs_later(dest)) { if (k == 2) hit = 1; else if (k) later = 1 }
        if (k > wrote) wrote = k
      }
      down = fed || c ~ /^(curl|wget)$/ || c ~ /^(fi|done|esac)$/ && out
      if (nw) out = out || down
      k = nq; queue(); queue_strings(piped ? "|echo|printf" : ""); while (++k <= nq) qfed[k] = fed
      if (sep ~ /^[({]$/) { sp++; ofed[sp] = fed0; oout[sp] = out; orun[sp] = run && kind == "<"; fed0 = fed = kind == ">" ? down : kind == "<" ? 0 : fed; out = 0 }
      else if (sep ~ /^[)}]$/) { if (sp) { if (orun[sp] && out) hit = 1; grp = out; out = out || oout[sp]; fed0 = fed = ofed[sp--] } }
      else if (sep == "|") fed = nw ? down : last == "|" ? fed0 : grp
      else if (nw || last != "|") fed = fed0
      # What a group or a loop printed is text for the pipe behind it; a plain end of a command ends its pipeline.
      if (sep == "|" && (nw ? c ~ /^(fi|done|esac)$/ : last ~ /^[)}]$/)) { up = text; updoc = textdoc }
      else if (sep ~ /^[;&\n]?$/ && (nw || last != "|")) up = updoc = ""
      last = sep; here = doc = dest = ""; nw = 0; redir = 0
    }
    END {
      nq = 1; q[1] = buf
      for (qi = 1; qi <= nq; qi++) { sp = out = grp = 0; last = here = doc = dest = up = updoc = text = textdoc = flat = ""; fed0 = fed = qfed[qi] + 0; scan(q[qi], 0); if (out) net[q[qi]] = 1
        gsub(/[\t\n]/, " ", flat); if (pipes_to_shell(flat)) hit = 1
      }
      # A quote left open may have hidden the rest of the command.
      if (torn) later = 1
      for (k in wanted) if (k in net) hit = 1
      exit hit ? 0 : later ? 2 : 1
    }'
}

# Shapes the segment splitter would cut in half, because the separator is the hazard.
check_whole() { # normalised full command (lowercased, padded)
  case "$1" in
    *':(){ :|:& };:'*|*':() { :|:& };:'*)
      set_verdict deny "is a fork bomb" "nothing about this belongs in an agent session" "$1"
      return 0 ;;
  esac
}

is_env_secret() { # path token -> 0 when its basename is a local secrets file, in any letter case: callers pass either form
  local r=1
  shopt -s nocasematch
  case "${1##*/}" in
    .env) r=0 ;;
    .env.example|.env.sample|.env.dist|.env.template|.env.tpl|.env.defaults|.env.*.example|.env.*.sample) ;;
    .env.*) r=0 ;;
  esac
  shopt -u nocasematch
  return "$r"
}

# By state, not spelling: cp .env.example .env in a clone with no .env is the setup step, not a loss.
env_target_at_risk() { # case-preserved path token -> 0 at risk, 1 safe
  local t="$1" lc dir base st mre
  lc=$(printf '%s' "$t" | tr '[:upper:]' '[:lower:]')
  case "$t" in /*) is_temp_path "$lc" && return 1 ;; esac
  # Under this command's own mktemp directory it is scratch; were mktemp to fail, the path names a file at /, never the project's. Not in
  # a string another shell runs (single-quoted or escaped $, ssh, a container): that shell expands the variable to its own value.
  mre='^\$\{?([A-Za-z_][A-Za-z0-9_]*)\}?/[^/$*?`]+$'
  if [ "${RUN_BY:--}" != away ] && [[ $t =~ $mre ]]; then
    case "${CUR_RAW_SEG:-}" in *"'"*|*'\$'*) ;; *) mktemp_set_before "${BASH_REMATCH[1]}" && return 1 ;; esac
  fi
  case "$t" in *'$'*|*'*'*|*'?'*|*'`'*) return 0 ;; esac   # expansion unknown
  case "$t" in /*) ;; *) [ "$CWD_MOVED" -eq 1 ] && return 0 ;; esac
  [ -e "$t" ] || return 1
  command -v git >/dev/null 2>&1 || return 0
  dir=$(dirname "$t"); base=$(basename "$t")
  repo_git "$dir" ls-files --error-unmatch -- "$base" >/dev/null 2>&1 || return 0
  st=$(repo_git "$dir" status --porcelain -- "$base" 2>/dev/null) || return 0
  [ -n "$st" ]
}

deny_env_rm() { # target seg
  set_verdict deny "deletes ${1}, a local secrets file whose current content git may not hold" "leave it in place, or let the user delete it themselves" "$2"
}

deny_env_overwrite() { # target seg
  local t="$1"
  case "$t" in
    /*) ;;
    *) if [ "$CWD_MOVED" -eq 1 ]; then
         set_verdict deny \
           "writes ${t} by a relative path after a cd; if the cd fails, it overwrites the live project's ${t}, which git has no copy of" \
           "write it by absolute path into a directory you checked exists (test -d DIR) in a separate call" "$2"
         return 0
       fi ;;
  esac
  set_verdict deny \
    "overwrites ${t}, which holds local credentials git has no copy of — every value in it is lost" \
    "leave ${t} alone; if a scratch copy needs one, write it by ABSOLUTE path inside that scratch directory" "$2"
}

# SESSION_MADE: "device:inode:birth<TAB>path" per env file this session (its subagents too) created. PENDING, one per call: the env files a
# Write or a > or >> is about to create, which that call's PostToolUse records once they exist. Both empty without CLAUDE_PLUGIN_DATA or the ids.
SESSION_MADE="" PENDING=""

# Birth in whole seconds (0 or - where the filesystem keeps none): ext4 hands a freed inode number to the next new file, so device:inode repeats.
file_id() { stat -c '%d:%i:%W' -- "$1" 2>/dev/null || stat -f '%d:%i:%B' -- "$1" 2>/dev/null; }

# Absolute, its directory's links resolved, so a Write's spelling and an rm's compare; 1 when the directory is not there.
canon_path() { # path token
  local d
  case "$1" in /*) d=${1%/*} ;; *) [ "$CWD_MOVED" -eq 0 ] || return 1; d=$(command_cwd_abs)/$1; d=${d%/*} ;; esac
  d=$(cd -P -- "${d:-/}" 2>/dev/null && pwd -P) || return 1
  printf '%s/%s\n' "${d%/}" "${1##*/}"
}

note_made() { # path token a Write or a redirect names
  local p
  [ -n "$PENDING" ] || return 0
  case "$1" in *'$'*|*'`'*|*'*'*|*'?'*|*'['*|*..*) return 0 ;; esac
  p=$(canon_path "$1") || return 0
  [ -e "$p" ] || [ -L "$p" ] || { mkdir -p "${PENDING%/*}" && printf '%s\n' "$p" >> "$PENDING"; } 2>/dev/null
  return 0
}

# PostToolUse: each listed file that now exists and was born no earlier than the pending list's last write joins the record (one moved
# onto the name, mv .env.local .env.testing, keeps its older birth); then only records whose path still has that id stay, so a file since
# removed or replaced (sed -i writes a new one) matches nothing.
record_made() {
  local id p b mark keep=""
  [ -n "$SESSION_MADE" ] || return 0
  if [ -n "$PENDING" ] && [ -f "$PENDING" ]; then
    mark=$(stat -c %Y -- "$PENDING" 2>/dev/null || stat -f %m -- "$PENDING" 2>/dev/null)
    while IFS= read -r p; do
      [ -f "$p" ] && ! [ -L "$p" ] && id=$(file_id "$p") || continue
      b=${id##*:}
      [[ $b =~ ^[1-9][0-9]*$ && $mark =~ ^[0-9]+$ ]] && [ "$b" -ge "$mark" ] && printf '%s\t%s\n' "$id" "$p" >> "$SESSION_MADE"
    done < "$PENDING"
    rm -f "$PENDING"
    find "${SESSION_MADE%/*}" -type f -mmin +2880 -exec rm -f {} + 2>/dev/null
  fi
  [ -f "$SESSION_MADE" ] || return 0
  while IFS=$'\t' read -r id p; do
    [ -n "$p" ] && ! [ -L "$p" ] && [ "$(file_id "$p")" = "$id" ] && keep="$keep$id	$p
"
  done < "$SESSION_MADE"
  if [ -z "$keep" ]; then rm -f "$SESSION_MADE"
  else printf '%s' "$keep" | sort -u > "$SESSION_MADE.$$" && mv -f "$SESSION_MADE.$$" "$SESSION_MADE"
  fi
}

# 0 when a regular file at the path is one this session created, by path and device:inode:birth, and git tracks nothing there.
session_made() { # case-preserved path token
  local p id
  [ -n "$SESSION_MADE" ] && [ -f "$SESSION_MADE" ] && [ "${RUN_BY:--}" != away ] || return 1
  case "$1" in *'$'*|*'`'*|*'*'*|*'?'*|*'['*|*..*) return 1 ;; esac
  p=$(canon_path "$1") && [ -f "$p" ] && ! [ -L "$p" ] && id=$(file_id "$p") && [ -n "$id" ] || return 1
  grep -qxF -- "$id	$p" "$SESSION_MADE" || return 1
  ! repo_git "${p%/*}" ls-files --error-unmatch -- "${p##*/}" >/dev/null 2>&1
}

check_env_overwrite() { # case-preserved normalised segment (padded), lead word
  local seg="$1" lead="$2" toks tok kind dest last src f ef
  # Flags are dropped, so a flag's value (-t DIR, -S suffix) reads as an operand: the -t directory form is not resolved.
  toks=$(printf '%s' "$seg" | awk -v L="$lead" '{ s=0; for (i=1;i<=NF;i++) { w=$i; if (!s) { b=w; sub(/^.*\//,"",b); if (b==L) s=1; continue } if (w ~ /^-/) continue; print w } }')

  case "$lead" in
    cp|mv|install|ln|rsync)
      last=$(printf '%s\n' "$toks" | awk 'NF { l=$0 } END { print l }')
      [ -n "$last" ] || return 0
      # `cp /backup/.env ./` and `cp x/.env dir/` land on dir/<source basename>
      if [ "$last" = "." ] || [ "${last%/}" != "$last" ] || { case "$last" in /*) [ -d "$last" ] ;; *) [ "$CWD_MOVED" -eq 0 ] && [ -d "$last" ] ;; esac; }; then
        while IFS= read -r src; do
          [ -n "$src" ] && [ "$src" != "$last" ] || continue
          is_env_secret "$src" || continue
          f="${last%/}/${src##*/}"; [ "$last" = "." ] && f="${src##*/}"
          env_target_at_risk "$f" && { deny_env_overwrite "$f" "$seg"; return 0; }
        done <<EOF
$toks
EOF
        return 0
      fi
      is_env_secret "$last" && env_target_at_risk "$last" && deny_env_overwrite "$last" "$seg"
      ;;
    tee)
      while IFS= read -r tok; do
        [ -n "$tok" ] || continue
        is_env_secret "$tok" && env_target_at_risk "$tok" && { deny_env_overwrite "$tok" "$seg"; return 0; }
      done <<EOF
$toks
EOF
      ;;
  esac

  # A truncating > onto .env.*; norm_cmd spaces every >, so an append arrives as > > (a), which only creates.
  while read -r kind tok; do
    [ -n "$tok" ] && is_env_secret "$tok" || continue
    [ "$kind" = t ] && env_target_at_risk "$tok" && { deny_env_overwrite "$tok" "$seg"; return 0; }
    note_made "$tok"
  done <<EOF
$(printf '%s' "$seg" | awk '{ for (i = 2; i < NF; i++) if ($i == ">" && $(i+1) != ">") print ($(i-1) == ">" ? "a" : "t"), $(i+1) }')
EOF

  # artisan key:generate rewrites APP_KEY in the env file. --show only prints.
  case "$seg" in *artisan*key:generate*) ;; *) return 0 ;; esac
  case "$seg" in *' --show'*) return 0 ;; esac
  ef=.env
  f=$(printf '%s' "$seg" | sed -nE 's/.* --env[= ]([^ ]+).*/\1/p')
  [ -n "$f" ] && ef=".env.$f"
  if [ "$CWD_MOVED" -eq 0 ]; then
    [ -f "$ef" ] || return 0                                     # no file: key:generate fails anyway
    grep -qE '^[[:space:]]*APP_KEY=["'\'']?[^"'\''[:space:]]' "$ef" 2>/dev/null || return 0  # empty key: fresh setup
  fi
  set_verdict deny \
    "replaces APP_KEY in ${ef}, so everything encrypted with the old key (sessions, stored tokens, encrypted columns) becomes unreadable" \
    "\`php artisan key:generate --show\` prints a key without writing it; for a test run, export APP_KEY for that process" "$seg"
}

# Denies only a cd certain to fail: a missing absolute or ~ target no earlier step names, its chain ended by ; before more steps, no set -e.
check_cd_chain() { # raw command
  local raw="$1"
  case "$raw" in *cd*) ;; *) return 0 ;; esac
  # One line per segment, <separator after>\t<text>: split_segments' walk as it was before 0.12.0, keeping the separator.
  local lines
  lines=$(printf '%s' "$raw" | awk '
    { buf = (NR == 1 ? $0 : buf "\n" $0) }
    END {
      n = length(buf); sq = 0; dq = 0; ans = 0; raw = 0; dl = 0; seg = ""
      for (i = 1; i <= n; i++) {
        c = substr(buf, i, 1); nx = substr(buf, i + 1, 1)
        d = dl; dl = (c == "$" && !sq && !dq ? d + 1 : 0)
        if (c == "\\" && !raw && (!sq || ans)) { seg = seg c nx; i++; continue }
        if (c == "'"'"'" && !dq && !raw) {
          if (!sq && d > 1) raw = 1; else { if (!sq) ans = (d == 1); sq = !sq }
          seg = seg c; continue
        }
        if (c == "\"" && !sq && !raw) { dq = !dq; seg = seg c; continue }
        if (!sq && !dq) {
          sep = ""
          if (c == ";" || c == "\n") sep = ";"
          else if (c == "&" && nx == "&") { sep = "&&"; i++ }
          else if (c == "|" && nx == "|") { sep = "||"; i++ }
          else if (c == "|" || c == "&") sep = c
          else if (c == "(" || c == ")" || c == "{" || c == "}") sep = "grp"
          if (sep != "") { gsub(/\t/, " ", seg); print sep "\t" seg; seg = ""; continue }
        }
        seg = seg c
      }
      gsub(/\t/, " ", seg); print "end\t" seg
    }' 2>/dev/null) || return 0

  local sep seg words lead target resolved earlier="" rest_nonempty i=0 total chain_end end_at end_sep
  total=$(printf '%s\n' "$lines" | wc -l | tr -d ' ')
  while IFS=$'\t' read -r sep seg; do
    i=$((i + 1))
    words=$(printf '%s' "$seg" | sed -e "s/[\"']//g" -e 's/^ *//')
    case " $words " in *' set -e'*|*' set -o errexit'*|*' set -'[a-z]*e[a-z]*' '*) return 0 ;; esac
    lead=${words%% *}
    # A failed cd skips its && / | chain, so the separator that ends the chain decides: only ; hands the rest to the live directory.
    chain_end=$(printf '%s\n' "$lines" | tail -n +"$i" | awk -F'\t' '$1 != "&&" && $1 != "|" { print NR - 1 + '"$i"' "\t" $1; exit }')
    end_at=${chain_end%%$'\t'*}; end_sep=${chain_end#*$'\t'}
    if [ "$lead" = "cd" ] && [ "$end_sep" = ";" ] && [ "${end_at:-$total}" -lt "$total" ]; then
      target=$(printf '%s' "$words" | awk '{ print $2 }')
      rest_nonempty=$(printf '%s\n' "$lines" | tail -n +"$((end_at + 1))" | cut -f2- | tr -d ' ;\n')
      case "$target" in
        /*) resolved="$target" ;;
        '~') resolved="$HOME" ;;
        '~/'*) resolved="$HOME/${target#\~/}" ;;
        *) resolved="" ;;
      esac
      case "$resolved" in *'$'*|*'*'*|*'?'*|*'`'*) resolved="" ;; esac
      if [ -n "$resolved" ] && [ -n "$rest_nonempty" ] && [ ! -d "$resolved" ]; then
        case "$earlier" in
          *"$target"*|*"${resolved%/}"*) ;;   # an earlier step names it: may create it
          *) set_verdict deny "$target" \
               "run \`test -d $target\` in a separate call first, then chain the steps with && (or start with set -e)" \
               "$seg" cd
             return 0 ;;
        esac
      fi
    fi
    earlier="$earlier $seg"
  done <<EOF
$lines
EOF
  return 0
}

# A quoted string over several lines that may be code: the text rules judge each line alone, the checks that read words and the SQL rows the whole.
judge_lines() { # raw segment, its line breaks as \037, the command it came from
  local whole=${1//$'\037'/$'\n'} line segn_lc sql=0
  while IFS= read -r line; do
    judge_segment "$line" "$2" line
    [ "$VERDICT" = "deny" ] && return 0
  done <<< "$whole"
  segn_lc=" $(strip_global_options "$(norm_cmd "$whole")" "" | tr '[:upper:]' '[:lower:]') "
  [ "$sql_ctx" -eq 1 ] && [[ $segn_lc =~ $SQL_NAMED_RE ]] && sql=1
  check_rm_only_copy "$whole" "$segn_lc" whole
  match_rule_table "$segn_lc" "$segn_lc" "$sql" "$whole" whole
  [ "$VERDICT" = allow ] && [ "$sql" -eq 1 ] && check_sql_unscoped "$segn_lc" "$body_lc" "$whole"
  return 0
}

# One segment through the per-segment checks; classify's sql_ctx, pipe_to_shell, piped, body and body_lc and the global SEG_I are read in place.
judge_segment() { # raw segment, the command it came from, line when judge_lines passes one line of a quoted string
  local seg="$1" part="${3:-}" segn segn_pre segn_lc lead sub redirects
  [ -n "$seg" ] || return 0
  CUR_RAW_SEG=$seg
  case "$seg" in *$'\037'*) judge_lines "$seg" "$2"; return 0 ;; esac
  segn=$(norm_cmd "$seg")
  [ -n "$segn" ] || return 0
  segn_pre=$segn
  segn=$(strip_global_options "$segn" "")
  lead=$(lead_word "$segn")
  [ "$lead" = git ] && segn=$(strip_global_options "$segn" git)
  segn_lc=" $(printf '%s' "$segn" | tr '[:upper:]' '[:lower:]') "
  segn=" $segn "
  # A for or select header's words are values, not commands (for t in mkfs.vfat mcopy); a $( ) among them is walked on its own.
  case "$lead" in for|select) return 0 ;; esac

  # Neither this machine's .env nor its repository says what a command loses on another one.
  [ "$RUN_BY" = away ] || check_env_overwrite "$segn" "$lead"
  [ "$VERDICT" = "deny" ] && return 0

  # A redirecting segment is a write whatever its lead word claims (echo x > .env), so it skips both exemptions; >> too.
  case "$segn_lc" in *' > '*) redirects=1 ;; *) redirects=0 ;; esac

  if [ "$pipe_to_shell" -eq 0 ] && [ "$redirects" -eq 0 ]; then
    # No self-exemption for this guard's own --check: the shell runs a segment's $( ), backticks and redirects whatever argv says.
    if is_reader "$lead"; then return 0; fi
    if [ "$lead" = "git" ]; then
      sub=$(printf '%s' "$segn_lc" | awk '{ for (i=1;i<=NF;i++) if ($i=="git") { print $(i+1); exit } }')
      git_safe_subcmd "$sub" && return 0
      # An n flag (-n, -fn) or --dry-run, abbreviations too, is a dry run; -e/--exclude takes the rest of its cluster or the next word, words after -- are paths, and the last of --dry-run/--no-dry-run wins.
      if [ "$sub" = "clean" ]; then
        printf '%s' "$segn_lc" | awk '{ for (i = 1; i <= NF && $i != "git"; i++) ;
          d = 0
          for (i += 2; i <= NF; i++) {
            t = $i
            if (t == "--") break
            if (length(t) >= 3 && index("--dry-run", t) == 1) { d = 1; continue }
            if (length(t) >= 6 && index("--no-dry-run", t) == 1) { d = 0; continue }
            if (t ~ /^--e(x(c[a-z]*)?)?$/) { i++; continue }
            if (t !~ /^-[a-z]+$/) continue
            f = t; sub(/e.*/, "", f)
            if (f ~ /n/) d = 1
            if (t ~ /^-[^e]*e$/) i++
          }
          exit !d }' && return 0
      fi
    fi
  fi

  check_rm "$segn_lc" "$segn" "$seg" "$2"
  check_rm_only_copy "$seg" "$segn_lc" "$part" "$segn"
  # A row that reads words judges no printer's arguments, not even where its output is written to a file.
  [ "$pipe_to_shell" -eq 0 ] && is_reader "$lead" && part=line
  match_rule_table "$segn" "$segn_lc" "$sql_ctx" "$seg" "$part"
  check_file_wipe "$segn_lc" "$segn"
  [ "$VERDICT" = allow ] || return 0
  if [ "$lead" = git ] && [ "$RUN_BY" != away ]; then
    check_git_discard "$segn" "$segn_pre"
    [ "$VERDICT" = allow ] && check_git_tree_discard "$segn" "$segn_pre"
    [ "$VERDICT" = allow ] && check_git_clean "$segn" "$segn_pre"
    [ "$VERDICT" = allow ] && check_git_worktree_remove "$segn" "$segn_pre"
    [ "$VERDICT" = allow ] && check_git_branch_delete "$segn" "$segn_pre"
  fi
  [ "$VERDICT" = allow ] && check_find "$segn_lc" "$segn"
  [ "$VERDICT" = allow ] && check_xargs_rm "$segn_lc"
  [ "$VERDICT" = allow ] && check_docker_rm "$segn_lc"
  [ "$VERDICT" = allow ] && check_chmod_world "$segn_lc" "$segn"
  [ "$VERDICT" = allow ] && [ "$sql_ctx" -eq 1 ] && check_sql_unscoped "$segn_lc" "$body_lc" "$seg"
  return 0
}

# A name that runs a string: a shell (its -c), eval, ssh, su, trap.
SHELL_STRING_RE='[ /(;&|]((ba|z|da|k|c|tc|a|rba|mk|ok|ya)?sh|fish|eval|ssh|su|runuser|trap) '

# Each nested command walked as a command of its own, with the ordinal of the segment holding it, as a mktemp credit is read.
judge_nested() { # raw command, heredoc bodies stripped
  local at sub seg RUN_BY
  while IFS=$'\t' read -r at RUN_BY sub; do
    sub=${sub//$'\037'/$'\n'}
    SEG_I=0
    [ -z "$MKTEMP_VARS" ] || SEG_I=$(LC_ALL=C; split_segments "${1:0:at-1}x" | wc -l | tr -d ' ')
    case "$sub" in *'<<'*$'\n'?*) seg=$(cc_strip_heredoc_bodies inert "$sub" "$SQL_RUN_RE"); [ -n "$seg" ] && sub=$seg ;; esac
    while IFS= read -r seg; do
      judge_segment "$seg" "$sub"
      [ "$VERDICT" = "deny" ] && return 0
    done < <(split_segments "$sub")
  done < <(nested_commands "$1")
}

# classify: raw command string -> VERDICT / V_WHAT / V_ALT / V_MATCH
classify() {
  local raw="$1" body body_lc="" full full_lc seg pipe_to_shell=0 sql_ctx=0 piped=0 rc
  WHOLE_RAW=$raw

  full=$(norm_cmd "$raw")
  full_lc=$(printf '%s' "$full" | tr '[:upper:]' '[:lower:]')
  check_whole " $full_lc "
  check_self_protection " $full_lc " "$raw"

  # A subshell's (cd x && …) and env -C/--chdir move the cwd as a bare cd does.
  CWD_MOVED=0
  [[ " $full_lc " =~ $CD_RE ]] && CWD_MOVED=1

  # Output piped into a shell turns the reader exemption off: echo "rm -rf /" | sh is not an echo.
  printf '%s' " $full_lc " | grep -qE " $PIPE_SHELL_RE( |\$)| [|] *xargs " && pipe_to_shell=1
  # A query has no printer that would only quote it.
  [ "${GUARD_SQL_ONLY:-0}" = 1 ] && pipe_to_shell=1

  # The whole-command reads above see heredoc bodies; the segment walk and cd chain below see them stripped (inert, SQL clients as readers): judged line by line, a large body overruns the hook timeout.
  body=$raw
  case "$raw" in *'<<'*) body=$(cc_strip_heredoc_bodies inert "$raw" "$SQL_RUN_RE"); [ -n "$body" ] || body=$raw ;; esac
  [[ " $full_lc " =~ \ $PIPE_SHELL_RE(\ |$) ]] && piped=1
  # SQL rules need a SQL client in the command, or git commit -m "remove the drop table step" reads as executed SQL. Behind a bracket, a backtick or a separator the name counts only where a command runs it: in quotes it is prose.
  if printf '%s' " $full_lc " | grep -qE "$SQL_NAMED_RE"; then
    { [[ " $full_lc " =~ $SQL_CLIENT_RE ]] || [[ $(command_words "$body" "$piped") =~ $SQL_RUN_RE ]]; } && sql_ctx=1
  fi
  # The hook sets this for an MCP SQL tool, whose payload names no client; it can only turn SQL rules on.
  [ "${GUARD_SQL_CTX:-0}" = "1" ] && sql_ctx=1
  [ "$sql_ctx" -eq 1 ] && [[ " $full_lc" =~ $SQL_OPENER$SQL_VERB ]] && body=$(space_sql "$body")
  [ "$sql_ctx" -eq 1 ] && body_lc=" $(norm_cmd "$body" | tr '[:upper:]' '[:lower:]') "

  case "$full_lc" in *curl*|*wget*)
    case "$raw" in *'|'*|*'('*|*'`'*|*'<<<'*)
      runs_download "$body" "$piped"; rc=$?
      [ "$rc" -ne 2 ] || { [[ $full_lc =~ (curl|wget)\ .*$PIPE_SHELL_RE(\ |$) ]] && rc=0; }
      [ "$rc" -eq 0 ] && set_verdict ask "runs a downloaded script straight from the network, so nobody reads what runs" \
        "download it to a file, read it, then run it" " $full_lc " ;;
    esac ;;
  esac

  MKTEMP_VARS=""; SEG_I=0
  case "$body" in *mktemp*) MKTEMP_VARS=$(mktemp_ordinals "$body" "$(mktemp_vars "$body" "$raw")") ;; esac

  while IFS= read -r seg; do
    SEG_I=$((SEG_I + 1))
    judge_segment "$seg" "$body"
    [ "$VERDICT" = "deny" ] && break
  done < <(split_segments "$body")

  # The walk reads a here-document line by line; a statement runs on to its ;.
  if [ "$VERDICT" != "deny" ] && [ "$sql_ctx" -eq 1 ]; then
    case "$body" in *'<<'*$'\n'*)
      while IFS= read -r seg; do
        seg=" $(norm_cmd "$seg" | tr '[:upper:]' '[:lower:]') "
        match_rule_table "$seg" "$seg" 1 "$seg" sql
        [ "$VERDICT" = "deny" ] && break
        check_sql_unscoped "$seg" "$body_lc"
      done < <(sql_heredocs "$body") ;;
    esac
  fi

  # Judged beside the walk, not instead of it: `rm helm -rf ~` names no helm command, and its -rf must stay.
  if [ "$VERDICT" != "deny" ] && [[ " $full_lc" =~ $OPTION_FIRST_RE ]]; then
    while IFS= read -r seg; do
      judge_segment "$seg" "$seg"
      [ "$VERDICT" = "deny" ] && break
    done < <(strip_global_options "$body" cli "$piped")
  fi

  # The walk keeps a double-quoted span or a backtick in its segment, where a reader lead (echo "$(rm -rf /)") would skip what the shell runs.
  if [ "$VERDICT" != "deny" ] && { [ "$piped" -eq 1 ] || [[ $body == *'$('* || $body == *'`'* || " $full_lc" =~ $SHELL_STRING_RE ]]; }; then judge_nested "$body"; fi

  [ "$VERDICT" = allow ] && check_git_gh "$body" " $full_lc "
  [ "$VERDICT" = "deny" ] || check_cd_chain "$body"
  apply_strict "$full_lc"

  # The human opt-out comes last so it can release a deny.
  if [ "$VERDICT" != "allow" ] && allow_listed "$full_lc"; then
    VERDICT=allow
  fi
  return 0
}

# The project's strictness file: "ask <ERE>" or "deny <ERE>" per line, matched like the allow-file. It only raises a verdict; an entry
# that would lower one (an allow line, an ask on a deny) is skipped with a note. Read as data; malformed or over the cap, it is ignored.
STRICT_BASENAME=command-guard-strict
STRICT_MAX_BYTES=16384
STRICT_NOTE=""

apply_strict() { # normalised lowercased command
  local f="${CLAUDE_PROJECT_DIR:-$PWD}/.claude/$STRICT_BASENAME" line n=0 i sz tier word alt re base="$VERDICT" tiers=() res=() nums=()
  local lre='^[[:space:]]*(ask|deny|allow)[[:space:]]+([^[:space:]].*)$'
  STRICT_NOTE=""
  [ -f "$f" ] || return 0
  sz=$(wc -c < "$f" 2>/dev/null) || sz=""; sz=${sz//[[:space:]]/}
  case "$sz" in ''|*[!0-9]*) sz=$((STRICT_MAX_BYTES + 1)) ;; esac
  if [ "$sz" -gt "$STRICT_MAX_BYTES" ]; then
    STRICT_NOTE="command-guard: .claude/$STRICT_BASENAME is ignored: it is unreadable or over $STRICT_MAX_BYTES bytes."
    return 0
  fi
  while IFS= read -r line || [ -n "$line" ]; do
    n=$((n + 1)); line=${line%$'\r'}
    case "$line" in *[![:space:]]*) ;; *) continue ;; esac
    case "${line#"${line%%[![:space:]]*}"}" in '#'*) continue ;; esac
    if ! [[ $line =~ $lre ]]; then
      STRICT_NOTE="command-guard: .claude/$STRICT_BASENAME is ignored: line $n is not \`ask <regex>\` or \`deny <regex>\`."
      return 0
    fi
    tier=${BASH_REMATCH[1]}; re=${BASH_REMATCH[2]}; re=${re%"${re##*[![:space:]]}"}
    [[ "" =~ $re ]] 2>/dev/null
    if [ $? -eq 2 ]; then
      STRICT_NOTE="command-guard: .claude/$STRICT_BASENAME is ignored: the regex on line $n does not compile."
      return 0
    fi
    tiers+=("$tier"); res+=("$re"); nums+=("$n")
  done < "$f"
  for i in "${!tiers[@]}"; do
    [[ $1 =~ ${res[$i]} ]] || continue
    tier=${tiers[$i]}
    if [ "$tier" = allow ] || { [ "$tier" = ask ] && [ "$base" = deny ]; }; then
      [ "$base" = allow ] || [ -n "$STRICT_NOTE" ] || STRICT_NOTE="command-guard: .claude/$STRICT_BASENAME line ${nums[$i]} would loosen this command's built-in $base, so it is ignored; only .claude/$ALLOW_BASENAME releases one."
      continue
    fi
    word="confirm first"; alt="check with the user first"
    [ "$tier" = deny ] && { word="keep from an agent"; alt="hand the command to the user"; }
    set_verdict "$tier" "matches line ${nums[$i]} of .claude/$STRICT_BASENAME (\`${res[$i]}\`), this project's own list of commands to $word" "$alt" " $1 "
  done
  return 0
}

allow_listed() { # normalised lowercased command
  local cmd="$1" f line
  for f in "${CLAUDE_PROJECT_DIR:-$PWD}/.claude/$ALLOW_BASENAME" "$HOME/.claude/$ALLOW_BASENAME"; do
    [ -f "$f" ] || continue
    while IFS= read -r line; do
      case "$line" in ''|'#'*) continue ;; esac
      [[ $cmd =~ $line ]] && return 0
    done < "$f"
  done
  return 1
}

# A deny reason also has to stop the retry loop: without "do not retry" the next turn is the same command requoted.
deny_reason() {
  if [ "$V_KIND" = "cd" ]; then
    printf '%s' "BLOCKED by command-guard — \`cd ${V_WHAT}\` will fail: the directory does not exist (a denied or failed earlier call created nothing), so the steps after its \`;\` would run in the live project. Fix: ${V_ALT}, then re-issue the corrected command."
    return 0
  fi
  printf '%s' "BLOCKED by command-guard — this command ${V_WHAT}. Do not retry it in another form (other quoting, bash -c, a script file). Instead: ${V_ALT}. If the task truly needs it, give the user the exact command to run themselves."
}

# Silent unless devops' plan reader exists at that path: a hint naming a file the reader does not have is worse than none.
plan_audit_hint() {
  case "$V_MATCH" in *"terraform apply"*|*"tofu apply"*) ;; *) return 0 ;; esac
  [ -n "${CLAUDE_PLUGIN_ROOT:-}" ] || return 0
  local p d v
  p="$(dirname "$CLAUDE_PLUGIN_ROOT")/devops/scripts/plan-audit.sh"
  if [ ! -f "$p" ]; then
    # An installed plugin sits at cache/<marketplace>/<plugin>/<version>/: take devops' newest version without .orphaned_at, a release over its pre-release.
    d="$(dirname "$(dirname "$CLAUDE_PLUGIN_ROOT")")/devops"
    v=$(for f in "$d"/*/scripts/plan-audit.sh; do
          f="${f%/scripts/plan-audit.sh}"; n="${f##*/}"
          [ -f "$f/scripts/plan-audit.sh" ] && [ ! -e "$f/.orphaned_at" ] || continue
          r=1; [ "$n" = "${n%%-*}" ] || r=0
          printf '%s.%s\t%s\n' "${n%%-*}" "$r" "$n"
        done | LC_ALL=C sort -t. -k1,1n -k2,2n -k3,3n -k4,4n | tail -n 1 | cut -f2)
    [ -n "$v" ] || return 0
    p="$d/$v/scripts/plan-audit.sh"
  fi
  [ -f "$p" ] || return 0
  printf ' Read the plan before answering: `terraform show -json plan.out | bash %s` exits 2 when the plan deletes or replaces a resource that holds data.' "$p"
}

ask_reason() {
  printf '%s' "command-guard: this command ${V_WHAT}. Confirm that is intended; a safer path: ${V_ALT}.$(plan_audit_hint) CLAUDE_DESTRUCTIVE_GUARD=off turns this guard off."
}

emit() { # decision ("" prints only the pending notes), reason
  local decision="$1" reason="$2" m="$STRICT_NOTE"
  [ -z "$V_NOTE" ] || m="${m:+$m }$V_NOTE"
  if [ -z "$decision" ]; then
    [ -z "$m" ] || jq -cn --arg m "$m" '{systemMessage:$m}' 2>/dev/null
    return 0
  fi
  jq -cn --arg d "$decision" --arg r "$reason" --arg m "$m" \
    '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:$d,permissionDecisionReason:$r}} + (if $m == "" then {} else {systemMessage:$m} end)' 2>/dev/null
}

# end_judgment <-pgid or pid>: TERM it, then KILL what is left after about 1 s; TERM first, so a git the judgment started can drop its index.lock.
end_judgment() {
  local n=0
  # A group kill of 0 or 1 would reach the host or every process: signal only a real pid.
  case ${1#-} in '' | *[!0-9]* | [01]) return 0 ;; esac
  kill -TERM -- "$1" 2>/dev/null
  # A member stopped on the terminal (SIGTTIN) holds the TERM pending until it is continued.
  kill -CONT -- "$1" 2>/dev/null
  while kill -0 -- "$1" 2>/dev/null; do
    [ $((n += 1)) -le 10 ] || { kill -KILL -- "$1" 2>/dev/null; return 0; }
    sleep 0.1 >/dev/null 2>&1
  done
}

# judge_signalled <exit status>: the trap judge_in_time sets; reads its locals, ends its timer and its job's group, exits.
judge_signalled() {
  # A signal between the fork and the line that sets grp: $! is already the job.
  [ -n "$grp" ] || [ "$!" = "$timer" ] || { grp=-$!; kill -0 -- "$grp" 2>/dev/null || grp=$!; }
  [ -z "$timer" ] || kill "$timer" 2>/dev/null
  rm -f "$out"
  end_judgment "$grp"
  exit "$1"
}

# A judgment still running after GUARD_DEADLINE seconds (12; the harness lowers it) is stopped and asks in every mode, inside hooks.json's 15 s onFailure: block. No mktemp or sleep: unwatched.
judge_in_time() { # guard function, its arguments
  local out timer job grp=
  out=$(mktemp "${TMPDIR:-/tmp}/command-guard.XXXXXX" 2>/dev/null) || { "$@"; return 0; }
  sleep "${GUARD_DEADLINE:-12}" >/dev/null 2>&1 &
  timer=$!
  # The job leaves this shell's process group below, so a host signal to the hook must end the job's group too; KILL cannot be caught.
  trap 'judge_signalled 143' TERM; trap 'judge_signalled 129' HUP; trap 'judge_signalled 130' INT
  # set -m, on for this one fork, puts the job in a process group of its own, so the deadline's kill reaches the awk or jq it runs.
  set -m 2>/dev/null
  # Only this shell writes the hook's stdout: the job's verdict goes through the file, so a late one cannot follow the ask.
  { "$@"; kill "$timer" 2>/dev/null; } < /dev/null > "$out" &
  job=$!
  # bash ignores a failed setpgid, so the group is checked before the kill relies on it.
  case $- in *m*) set +m; grp=-$job; kill -0 -- "$grp" 2>/dev/null || grp=$job ;; *) grp=$job ;; esac
  # bash 3.2 writes "<pid> Terminated" to stderr for a job a signal ended: wait's 2>/dev/null drops the timer's, and a disowned job gets none.
  if wait "$timer" 2>/dev/null; then
    timer=
    disown "$job" 2>/dev/null
    end_judgment "$grp"; grp=reaped
    # A judgment that ended in the race with the timer keeps a deny it computed; any other verdict asks.
    if jq -e '.hookSpecificOutput.permissionDecision == "deny"' "$out" >/dev/null 2>&1; then
      cat "$out"
    else
      emit ask "command-guard: this call took over ${GUARD_DEADLINE:-12} s to check, so data loss is not ruled out. Confirm it is safe, or split it into smaller calls. CLAUDE_DESTRUCTIVE_GUARD=off turns this guard off."
    fi
  else
    timer=
    wait "$job"; grp=reaped
    cat "$out"
  fi
  rm -f "$out"
  trap - TERM HUP INT
}

check_cli() { # command -> prints its tier whatever the mode, then any strictness-file note; exits 0 allow, 1 ask, 2 deny
  local rc=0
  classify "$1"
  case "$VERDICT" in
    deny) printf 'DENY  %s\n      %s\n' "$V_MATCH" "$(deny_reason)"; rc=2 ;;
    ask)  printf 'ASK   %s\n      %s\n' "$V_MATCH" "$(ask_reason)"; rc=1 ;;
    *)    printf 'ALLOW %s\n' "$1" ;;
  esac
  [ -z "$STRICT_NOTE" ] || printf 'NOTE  %s\n' "$STRICT_NOTE"
  [ -z "$V_NOTE" ] || printf 'NOTE  %s\n' "$V_NOTE"
  exit "$rc"
}

# Write/Edit and the MCP write tools an IDE session uses; apply_patch names no single path, so its body is searched for the allow-file.
guard_file_write() { # tool, payload, mode
  local tool="$1" input="$2" mode="$3" f patch
  f=$(printf '%s' "$input" | jq -r '.tool_input.file_path // .tool_input.pathInProject // empty' 2>/dev/null)
  if [ -z "$f" ]; then
    patch=$(printf '%s' "$input" | jq -r '.tool_input.input // .tool_input.patch // empty' 2>/dev/null)
    patch=$(printf '%s' "$patch" | LC_ALL=C tr '[:upper:]' '[:lower:]' 2>/dev/null || printf '%s' "$patch")
    case "$patch" in *"$ALLOW_BASENAME"*) f="$ALLOW_BASENAME" ;; esac
  fi
  case "$(printf '%s' "$f" | LC_ALL=C tr '[:upper:]' '[:lower:]' 2>/dev/null || printf '%s' "$f")" in
    *"$ALLOW_BASENAME") emit deny "BLOCKED by command-guard — ${ALLOW_BASENAME} is the user's own list of allowed destructive commands. Ask the user to add the line, and give them the exact regex." ;;
  esac
  # Ask, not deny: a whole-file Write over a live .env may be meant. Edit is targeted, and creating the file loses nothing.
  if [ "$tool" = "Write" ] && is_env_secret "$f"; then
    CWD_MOVED=0
    note_made "$f"
    [ "$mode" != "deny-only" ] && env_target_at_risk "$f" && emit ask "command-guard: this Write replaces all of ${f}, a local secrets file git has no copy of. Confirm, or use Edit to change only the lines you mean. CLAUDE_DESTRUCTIVE_GUARD=off turns this guard off."
  fi
}

# A query on one line, less the string literals that stand for a value; all of them stay where the query may run a string (EXECUTE, a $$ body, an unknown function), and from a backslash or an open quote on.
sql_text() { # SQL
  printf '%s' "$1" | LC_ALL=C awk '
    # code: the query so far without its comments, its end alone; value() is 1 where a string that follows it stands for a value.
    function value() { return code ~ /([=<>~(,|]|(^|[^A-Za-z0-9_])([A-Za-z]?[Ll][Ii][Kk][Ee]|[Ii][Nn]|[Tt][Hh][Ee][Nn]|[Ee][Ll][Ss][Ee]|[Ww][Hh][Ee][Nn]|[Ss][Ee][Ll][Ee][Cc][Tt]|[Aa][Nn][Dd])) ?[nNeE]?$/ }
    # 1 when the bracket that follows code opens a list or a group and no call: behind an operator, another bracket or a keyword.
    function group() { return code ~ /^ ?$|[=<>~(,|;*+-] ?$|(^|[^A-Za-z0-9_."`\]])([Ii][Nn]|[Vv][Aa][Ll][Uu][Ee][Ss]|[Aa][Nn][Dd]|[Oo][Rr]|[Nn][Oo][Tt]|[Ww][Hh][Ee][Rr][Ee]|[Oo][Nn]) ?$/ }
    function add(x) { out = out x; gsub(/[ \t\r\n]+/, " ", x); if (code ~ / $/) sub(/^ /, "", x); code = code x; if (length(code) > 200) code = substr(code, length(code) - 60) }
    { buf = (NR == 1 ? $0 : buf "\n" $0) }
    END {
      n = length(buf)
      keep = tolower(buf) ~ /(^|[^a-z_])(execute|exec|do|prepare|call|perform|dblink[a-z_]*|sp_[a-z_]+|cron|function|procedure|trigger|event)([^a-z_]|$)|[$][a-z_]*[$]/
      for (i = 1; i <= n; i++) {
        c = substr(buf, i, 1); two = substr(buf, i, 2); e = i
        if (!keep && (two == "--" || c == "#" || two == "/*" || c == "\"" || c == "`")) {
          e = index(substr(buf, i + 1 + (two == "/*")), two == "/*" ? "*/" : two == "--" || c == "#" ? "\n" : c)
          e = e ? i + e + 2 * (two == "/*") : n
          if (c == "\"" || c == "`") add(substr(buf, i, e - i + 1)); else out = out substr(buf, i, e - i + 1)
          i = e; continue
        }
        if (!keep && c == "(") { d++; open[d] = (d == 1 || open[d - 1]) && group() }
        else if (!keep && c == ")") { if (d) d-- }
        else if (!keep && c == "\047") {
          for (e = i + 1; e <= n && (substr(buf, e, 1) != "\047" || substr(buf, e + 1, 1) == "\047" && ++e); e++) ;
          x = substr(buf, i, e - i + 1)
          if (e > n || x ~ /\\/) keep = 1
          else if (x !~ /[\n;]/ && (!d || open[d]) && value()) x = "\047\047"
          add(x); i = e; continue
        }
        add(c)
      }
      gsub(/[\r\n\t]/, " ", out); printf "%s", out
    }'
}

guard_command() { # tool, payload, mode
  local tool="$1" input="$2" mode="$3" cmd q
  # lerd's exec takes an argv, so each argument is quoted for the shell reader; only its artisan action runs artisan.
  # Neon wraps its arguments in params.
  cmd=$(printf '%s' "$input" | jq -r '
    if .tool_name == "mcp__lerd__exec" then
      .tool_input | select(.action == "artisan") | "php artisan " + ([.args // empty] | flatten | map(tostring) | @sh)
    else
    [ .tool_input, .tool_input.params | objects | .command, .query, .sql, .script, .cmd ] | map(strings | select(. != "")) | join(" ; ")
    end' 2>/dev/null) || return 0
  [ -n "$cmd" ] || return 0
  JUDGED_TOOL=$tool

  # SQL by declaration, a query or sql field or a tool named for SQL: a bare DROP DATABASE x names no client to sniff.
  export GUARD_SQL_CTX=0 GUARD_SQL_ONLY=0
  case "$tool" in *execute_sql|*execute_sql_query|*run_sql) GUARD_SQL_CTX=1 ;; esac
  case "$(printf '%s' "$input" | jq -r '
    [ .tool_input, .tool_input.params | objects ] | map(to_entries[] | select(.value | type == "string" and . != "") | .key)
    | if any(. == "query" or . == "sql") | not then "" elif any(. == "command" or . == "script" or . == "cmd") then "some" else "only" end' 2>/dev/null)" in
    only) GUARD_SQL_CTX=1; GUARD_SQL_ONLY=1; q=$(sql_text "$cmd"); cmd=${q:-$cmd} ;;
    some) GUARD_SQL_CTX=1 ;;
  esac

  classify "$cmd"
  # deny-only drops the notes with the asks they replaced.
  [ "$mode" = "deny-only" ] && V_NOTE=""
  case "$VERDICT" in
    deny)
      # The mode is read from the hook's own env, which no command string reaches: CLAUDE_DESTRUCTIVE_GUARD=off rm -rf / is denied.
      if [ "$mode" = "ask" ]; then emit ask "$(deny_reason)"; else emit deny "$(deny_reason)"; fi ;;
    ask)
      # deny-only leaves the ask tier to the host: a hook ask overrides the host's auto-mode classifier with a human click.
      if [ "$mode" = "deny-only" ]; then emit "" ""; else emit ask "$(ask_reason)"; fi ;;
    *) emit "" "" ;;
  esac
}

if [ "${1:-}" = "--check" ]; then check_cli "${2:-}"; fi
if [ "${1:-}" = "--version" ]; then printf 'command-guard %s\n' "$GUARD_VERSION"; exit 0; fi

{
  input=$(cat)
  command -v jq >/dev/null 2>&1 || exit 0

  mode=$(printf '%s' "$(cc_option CLAUDE_DESTRUCTIVE_GUARD deny)" | tr '[:upper:]' '[:lower:]')
  case "$mode" in denyonly|deny_only) mode=deny-only ;; esac
  [ "$mode" = "off" ] && exit 0

  IFS=$'\037' read -r event tool tp ctx tuid <<EOF
$(printf '%s' "$input" | jq -r '[.hook_event_name, .tool_name, .transcript_path, .transcript_path // .session_id, .tool_use_id]
  | map(. // "" | tostring) | join("\u001f")' 2>/dev/null)
EOF
  if [ -n "${CLAUDE_PLUGIN_DATA:-}" ] && [ -n "$ctx" ]; then
    key=$(printf '%s' "$ctx" | cksum | cut -d' ' -f1)
    SESSION_MADE="${CLAUDE_PLUGIN_DATA%/}/session-files/$key.made"
    [ -n "$tuid" ] && PENDING="${SESSION_MADE%.made}-$(printf '%s' "$tuid" | cksum | cut -d' ' -f1).pending"
  fi
  case "$event" in PostToolUse|PostToolUseFailure) record_made; exit 0 ;; esac
  GUARD_TRANSCRIPT=$tp

  case "$tool" in
    Write|Edit|MultiEdit|NotebookEdit|*apply_patch|*create_new_file)
      judge_in_time guard_file_write "$tool" "$input" "$mode"
      exit 0 ;;
  esac

  # Named, not wildcarded, so an unrelated MCP tool whose arguments mention "drop table" is not gated.
  case "$tool" in
    Bash) ;;
    *execute_terminal_command|*execute_sql_query|*run_command|*shell_command|*run_in_terminal|*execute_sql|*run_sql|mcp__lerd__exec) ;;
    *) exit 0 ;;
  esac

  judge_in_time guard_command "$tool" "$input" "$mode"
  exit 0
} 2>/dev/null
exit 0
