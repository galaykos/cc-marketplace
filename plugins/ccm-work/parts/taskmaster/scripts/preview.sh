#!/usr/bin/env bash
# preview.sh [--docroot DIR] [--port N] [--lan] | --stop [--docroot DIR] — starts visual-decisions' serve.py in the background unless this docroot's recorded server is alive: one reporting this serve.py's SERVER_VERSION is reused (same URL, nothing started), one reporting less, no number, or nothing in 2 s is stopped and started again from this serve.py on its own port with its own --lan, a newer one is left running with a warning; state in DIR/.preview.pid, .preview.url, .preview.log, private under serve.py's dot rule. --stop kills the recorded pid only when it is serve.py on DIR. One start or stop per DIR at a time (DIR/.preview.lock). With --lan it also relays serve.py's loopback URL, the one Restore accepts.
# Exit: 0 started, restarted, already running, stopped or nothing to stop; 2 bad argument; 3 python3 or serve.py missing; 4 serve.py did not start (port busy?), the lock stayed held 15 s, or an older server was still running 3 s after its stop signal (state kept); 5 --lan asked while a loopback-only server runs for DIR (--stop first); 6 the recorded pid is alive and neither ps nor /proc names it (nothing signalled, no state removed).
# Misses: a restart closes open event streams and starts the idle and LAN limits again, read from the caller's environment; a current server slower than 2 s is restarted as older; a server started without this launcher holds the port and gets exit 4, not reuse; two starts that find a stale lock (owner killed -9) at the same moment can both take it, and so can a start that read the owner of a live lock just as that owner ended and the next start took it, no kill needed; nothing proves a browser rendered a page.
# Why, limits, history: rationale/derivations/plugin-taskmaster.md § plugins/taskmaster/scripts/preview.sh
set -u

docroot=".cc-artifacts/taskmaster/mockups"; port="${PREVIEW_PORT:-8123}"; lan=0; stop=0
while [ $# -gt 0 ]; do
  case "$1" in
    --docroot) [ $# -ge 2 ] || { echo "preview.sh: --docroot needs a directory" >&2; exit 2; }; docroot=$2; shift ;;
    --port) case "${2:-}" in '' | *[!0-9]*) echo "preview.sh: --port needs a number" >&2; exit 2 ;; esac; port=$2; shift ;;
    --lan) lan=1 ;;
    --stop) stop=1 ;;
    -h | --help) sed -n '2,4p' "$0"; exit 0 ;;
    *) echo "preview.sh: unknown argument $1" >&2; exit 2 ;;
  esac
  shift
done

serve="$(cd "$(dirname "$0")/../../.." && pwd)/skills/visual-decisions/assets/serve.py"
pidfile="$docroot/.preview.pid"; urlfile="$docroot/.preview.url"; logfile="$docroot/.preview.log"

# ours <pid>: 0 = serve.py on this docroot (sets $running_args), 1 = dead or another process, 6 = alive and unnamed.
ours() {
  case "$1" in '' | *[!0-9]*) return 1 ;; esac
  kill -0 "$1" 2>/dev/null || return 1
  running_args="$(ps -ww -p "$1" -o args= 2>/dev/null)" || running_args=""
  [ -n "$running_args" ] || running_args="$(tr '\0' ' ' < "/proc/$1/cmdline" 2>/dev/null)" || running_args=""
  [ -n "$running_args" ] || { kill -0 "$1" 2>/dev/null && return 6; return 1; }
  case "$running_args" in *serve.py" --docroot $abs --port "*) return 0 ;; esac
  return 1
}
# end_server <pid>: TERM, then up to 3 s for it to exit.
end_server() { kill "$1" 2>/dev/null; for _ in $(seq 1 30); do kill -0 "$1" 2>/dev/null || break; sleep 0.1; done; }
# server_age <port>: "<older|same|newer> <its number> <this serve.py's>" for the server on 127.0.0.1:<port>, the only address the list route answers. Nothing in 2 s is older (0); an answer without an integer counts as 1.
server_age() {
  python3 -c 'import http.client, json, runpy, sys
mine = runpy.run_path(sys.argv[1])["SERVER_VERSION"]
try:
    conn = http.client.HTTPConnection("127.0.0.1", int(sys.argv[2]), timeout=2)
    conn.request("GET", "/_feedback?page=")
    theirs = json.load(conn.getresponse()).get("server")
    theirs = theirs if type(theirs) is int else 1
except Exception:
    theirs = 0
print("older" if theirs < mine else "newer" if theirs > mine else "same", theirs, mine)' "$serve" "$1"
}
unnamed() { echo "preview.sh: pid $1 in $pidfile is alive and neither ps nor /proc says what it is; signalled nothing, kept the state files — check it, then delete $pidfile" >&2; exit 6; }

# take_lock: one check-and-start (or stop) per docroot at a time. A lock whose owner is dead, or that names no owner for 2 s, is stale.
# The lock is a file bash creates under noclobber (O_EXCL), not a mkdir: uutils mkdir (Ubuntu 26.04) let two racing callers both succeed.
take_lock() {
  lockfile="$docroot/.preview.lock"; local unowned=0 owner
  for _ in $(seq 1 150); do
    if ( set -C; echo $$ > "$lockfile" ) 2>/dev/null; then
      trap 'rm -f "$lockfile"' EXIT; trap 'exit 130' INT TERM HUP; return 0
    fi
    owner="$(cat "$lockfile" 2>/dev/null || cat "$lockfile/owner" 2>/dev/null)"
    if [ -z "$owner" ]; then unowned=$((unowned + 1)); else unowned=0; fi
    if { [ -n "$owner" ] && ! kill -0 "$owner" 2>/dev/null; } || [ "$unowned" -ge 20 ]; then rm -rf "$lockfile"; continue; fi
    sleep 0.1
  done
  echo "preview.sh: another start for $docroot has held $lockfile for 15 s; delete it if no preview.sh is running" >&2
  exit 4
}

if [ "$stop" = 1 ]; then
  if [ ! -d "$docroot" ]; then echo "preview: nothing running"; exit 0; fi
  abs="$(cd "$docroot" && pwd -P)"
  take_lock
  pid="$(cat "$pidfile" 2>/dev/null)"
  rc=0; ours "$pid" || rc=$?
  [ "$rc" = 6 ] && unnamed "$pid"
  if [ "$rc" = 0 ]; then
    end_server "$pid"
    rm -f "$pidfile" "$urlfile"
    echo "preview: stopped"
  else
    [ -n "$pid" ] && echo "preview: pid $pid is not serve.py on $abs; left it running, removed the stale state"
    rm -f "$pidfile" "$urlfile"
    echo "preview: nothing running"
  fi
  exit 0
fi

command -v python3 >/dev/null 2>&1 || { echo "preview.sh: python3 not found; use the fallback rungs" >&2; exit 3; }
[ -f "$serve" ] || { echo "preview.sh: serve.py not found at $serve" >&2; exit 3; }
mkdir -p "$docroot" || exit 4
abs="$(cd "$docroot" && pwd -P)"
umask 077
take_lock

pid="$(cat "$pidfile" 2>/dev/null)"
rc=0; ours "$pid" || rc=$?
[ "$rc" = 6 ] && unnamed "$pid"
if [ "$rc" = 0 ]; then
  url="$(cat "$urlfile" 2>/dev/null)"
  case "$running_args" in *" --lan"*) running_lan=1 ;; *) running_lan=0 ;; esac
  if [ "$lan" = 1 ] && [ "$running_lan" = 0 ]; then
    echo "preview.sh: a loopback-only server already runs for $abs at $url; run preview.sh --stop, then --lan" >&2
    exit 5
  fi
  running_port="${running_args##* --port }"; running_port="${running_port%% *}"
  read -r age theirs mine <<<"$(server_age "$running_port")"
  if [ "$age" != older ]; then
    echo "preview: already running — $url"
    [ "$age" = newer ] && echo "preview: that server is version $theirs, newer than this plugin's serve.py ($mine); left it running — controls on pages this copy writes may be refused"
    if [ "$running_lan" = 1 ]; then
      grep '^On this machine: ' "$logfile" 2>/dev/null | head -n 1 | sed 's/^/preview: /'
      echo "preview: LAN mode is still on — any device on this network with the key can open it until the time limit or --stop"
    fi
    exit 0
  fi
  end_server "$pid"
  if kill -0 "$pid" 2>/dev/null; then
    echo "preview.sh: the server for $abs (pid $pid) is older than this plugin's serve.py or gave no answer in 2 s, and still runs 3 s after its stop signal; kept its state files — check it, then run preview.sh again" >&2
    exit 4
  fi
  echo "preview: the running server was older than this plugin's serve.py (version $theirs against $mine; 0 = no answer in 2 s); starting this one on port $running_port with the same options"
  port=$running_port; lan=$running_lan
fi
rm -f "$pidfile" "$urlfile"

lan_flag=""; [ "$lan" = 1 ] && lan_flag="--lan"
# Truncate here: the redirect below runs in the child, after the readiness loop may already read a previous run's line.
: > "$logfile"
nohup python3 "$serve" --docroot "$abs" --port "$port" $lan_flag >"$logfile" 2>&1 </dev/null &
pid=$!
echo "$pid" > "$pidfile"
url=""
for _ in $(seq 1 50); do
  url="$(sed -n 's/^Serving .* at \(http[^ ]*\).*/\1/p' "$logfile" | head -n 1)"
  [ -n "$url" ] && break
  kill -0 "$pid" 2>/dev/null || break
  sleep 0.1
done
if [ -z "$url" ] || ! kill -0 "$pid" 2>/dev/null; then
  # bash 3.2 writes "<pid> Terminated" to stderr for a job a signal ended unless TERM is trapped (take_lock traps it); a disowned job gets none.
  disown "$pid" 2>/dev/null; kill "$pid" 2>/dev/null
  [ "$(cat "$pidfile" 2>/dev/null)" = "$pid" ] && rm -f "$pidfile"
  echo "preview.sh: serve.py did not start on port $port:" >&2
  tail -n 3 "$logfile" >&2
  exit 4
fi
printf '%s\n' "$url" > "$urlfile"
echo "preview: $url"
grep -E '^(On this machine:|LAN|Idle) ' "$logfile" | sed 's/^/preview: /'
exit 0
