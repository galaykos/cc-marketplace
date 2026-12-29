#!/usr/bin/env bash
# Harness for hooks/output-scan.sh: the PostToolUse flag that replaced output masking in 0.19.0. Load-bearing pairs: the
# same shape fires and stays silent on one changed fact (a placeholder, an existing directory, base64, the off switch),
# and no context line ever carries the value. Secret shapes are assembled at runtime: the write guard denies them literally.
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
HOOK="$ROOT/hooks/output-scan.sh"
[ -x "$HOOK" ] || { echo "FAIL: hooks/output-scan.sh not executable"; exit 1; }
command -v jq >/dev/null || { echo "FAIL: jq is required"; exit 1; }
unset CC_SECRET_OUTPUT_SCAN CLAUDE_PLUGIN_OPTION_CC_SECRET_OUTPUT_SCAN
# No dot in the path: an assigned value stops at one, and the absolute-path case must match whole.
TMP=$(mktemp -d "${TMPDIR:-/tmp}/outscanXXXXXX"); trap 'rm -rf "$TMP"' EXIT
pass=0; fail=0
ok()  { echo "PASS $1"; pass=$((pass+1)); }
bad() { echo "FAIL $1"; fail=$((fail+1)); }

AWS="AKIA""ABCDEFGHIJKLMNOP"
AWS_DOC="AKIA""IOSFODNN7EXAMPLE"
GH="ghp""_ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghij"
LONGVAL='aVeryLongSecretValue1234567890abcd'
SLASHVAL='Kq7Zt9Wm2Rp4/Lx8Vn3Bc6Qz1Yw5Tu0Xs'
PROJ="$TMP/proj"; mkdir -p "$PROJ/plugins/secret-scanning/hooks"

# payload <event> <tool> <jq expression for tool_response, or for error on a failure>; TI, when set, is the tool_input
payload() {
  local key=tool_response ti=${TI:-}; [ "$1" = PostToolUseFailure ] && key=error; [ -n "$ti" ] || ti='{}'
  jq -cn --arg ev "$1" --arg t "$2" --arg cwd "$PROJ" --argjson v "$3" --argjson ti "$ti" \
    '{session_id:"s1", transcript_path:"/tmp/t.jsonl", cwd:$cwd, hook_event_name:$ev, tool_name:$t, tool_input:$ti} + {("'"$key"'"):$v}'
}
stdout_of() { jq -cn --arg s "$1" '{stdout:$s, stderr:"", interrupted:false}'; }
run() { out=$(payload "$@" | env ${ENVS[@]+"${ENVS[@]}"} "$HOOK" 2>&1); }
ENVS=()

# fires <name> <labels> <event> <tool> <response> [<secret that must not appear>]
fires() {
  run "$3" "$4" "$5"
  local c; c=$(jq -r '.hookSpecificOutput.additionalContext // empty' <<<"$out" 2>/dev/null)
  local ev; ev=$(jq -r '.hookSpecificOutput.hookEventName // empty' <<<"$out" 2>/dev/null)
  if [ "$ev" = "$3" ] && grep -qF -- "holds what looks like $2. It reached you unmasked" <<<"$c" \
     && { [ -z "${6:-}" ] || ! grep -qF -- "$6" <<<"$out"; }; then ok "$1"; else bad "$1 (got: ${out:-<empty>})"; fi
}
silent() { run "$2" "$3" "$4"; [ -z "$out" ] && ok "$1" || bad "$1 (got: $out)"; }

fires  "a Bash stdout key is named by label, never by value" "an AWS access key ID" PostToolUse Bash "$(stdout_of "export KEY=$AWS")" "$AWS"
fires  "two rows name both labels in pattern-file order" "an AWS access key ID, a GitHub token" PostToolUse Bash \
       "$(stdout_of "token $GH
key $AWS")" "$GH"
silent "a default local-dev URL in output stays silent" PostToolUse Bash "$(stdout_of "$(printf 'DATABASE_URL=postgres://postgres:%s@localhost:5432/app' 'postgres')")"
silent "the same default URL at LOCALHOST stays silent (host case ignored)" PostToolUse Bash "$(stdout_of "$(printf 'DATABASE_URL=postgres://postgres:%s@LOCALHOST:5432/app' 'postgres')")"
if printf '\305\277' | LC_ALL=C.UTF-8 grep -qx . 2>/dev/null; then
  ENVS=(LC_ALL=C)
  fires "U+017F in an assigned name fires under a user locale of C (the greps run under a fixed UTF-8 locale)" "an assigned secret literal" PostToolUse Bash \
         "$(stdout_of "$(printf '\305\277ecret=%s' "$LONGVAL")")" "$LONGVAL"
  ENVS=()
else
  echo "NOT exercised: no C.UTF-8 locale here, so the greps keep the caller's locale"
fi
fires  "the same URL at a non-local host still fires" "a credential embedded in a URL" PostToolUse Bash \
       "$(stdout_of "$(printf 'DATABASE_URL=postgres://postgres:%s@db.internal:5432/app' 'postgres')")"
fires  "a non-default secret at localhost still fires" "a credential embedded in a URL" PostToolUse Bash \
       "$(stdout_of "$(printf 'DATABASE_URL=postgres://admin:%s@localhost:5432/app' 'Sup3rS3cretVal')")" "Sup3rS3cretVal"
silent "a clean output stays silent" PostToolUse Bash "$(stdout_of 'total 0')"
silent "a placeholder key stays silent" PostToolUse Bash "$(stdout_of "KEY=$AWS_DOC")"
fires  "a Read result's file content is scanned" "an assigned secret literal" PostToolUse Read \
       "$(jq -cn --arg c "$(printf 'API_%s=%s' KEY "$LONGVAL")" '{type:"text", file:{filePath:"/p/.env", content:$c}}')" "$LONGVAL"
fires  "an MCP text block holding JSON is read past its escaped quotes" "an assigned secret literal" PostToolUse mcp__x__get \
       "$(jq -cn --arg t "$(printf '{"api_%s": "%s"}' key "$LONGVAL")" '[{type:"text", text:$t}]')"
silent "base64 media bytes are left out" PostToolUse Read \
       "$(jq -cn --arg b "${AWS}AAAA" '{type:"image", file:{base64:$b, type:"image/png"}}')"
PIC=$(printf 'iVBORw0KGgo%.0s' $(seq 30))
silent "a picture in a script's result is left out" PostToolUse Poll \
       "$(jq -cn --arg b "$PIC/$AWS/AAAA" '{content:"done", media:[[{type:"image", source:{type:"base64", media_type:"image/png", data:$b}}]]}')"
silent "an MCP picture is left out" PostToolUse mcp__x__shot \
       "$(jq -cn --arg b "$PIC/$AWS/AAAA" '[{type:"image", data:$b, mimeType:"image/png"}]')"
fires  "a key in the data of an image record is no picture" "a GitHub token" PostToolUse mcp__x__get "$(jq -cn --arg g "$GH" '{type:"image", data:{token:$g}}')" "$GH"
fires  "nor is a short key string there" "a GitHub token" PostToolUse mcp__x__get "$(jq -cn --arg g "$GH" '[{type:"image", data:$g}]')" "$GH"
fires  "a failed call's error is scanned, under its own event" "a GitHub token" PostToolUseFailure Bash "$(jq -cn --arg e "fatal: auth $GH" '$e')" "$GH"

# The 2026-11-16 false positive: an echoed `secret-…: <path>` line read as an assigned secret.
PATHLINE="$(printf 'secret-%s: plugins/secret-scanning/hooks/patterns' scanning)"
silent "an echoed secret-name: <path> line whose directory exists stays silent" PostToolUse Bash "$(stdout_of "$PATHLINE")"
fires  "the same shape with a value whose directory does not exist still fires" "an assigned secret literal" PostToolUse Bash \
       "$(stdout_of "$(printf 'secret_%s: %s' key "$SLASHVAL")")" "$SLASHVAL"
fires  "a path-shaped value under a directory that is not there fires" "an assigned secret literal" PostToolUse Bash \
       "$(stdout_of "$(printf 'secret-%s: plugins/missing-dir/hooks/patterns' scanning)")"
silent "an absolute path value whose directory exists stays silent" PostToolUse Bash \
       "$(stdout_of "$(printf 'secret_%s=%s/plugins/secret-scanning/hooks/patterns' file "$PROJ")")"

PKEY="-----BEGIN RSA PRIVATE ""KEY-----"; FXKEY="$PROJ/tests/fixtures/key.pem"; TI=$(jq -cn --arg f "$FXKEY" '{file_path:$f}')
read_of() { jq -cn --arg c "$1" --arg f "$FXKEY" '{type:"text", file:{filePath:$f, content:$c}}'; }
silent "a bodiless key header Read from tests/fixtures stays silent" PostToolUse Read "$(read_of "$PKEY")"
fires  "the same file with a real-looking key body still fires" "a private key block" PostToolUse Read \
       "$(read_of "$(printf '%s\n%s\n%s' "$PKEY" MIIBOgIBAAJBAKj34GkxFhD90vcNLYLInFEX6Ppy1tPf9Cnzj4p4WGeKLs1Pt8Qu Wm2Rp4Lx8Vn3Bc6Qz1Yw5Tu0XsKq7Zt9AbCdEfGhIjKlMnOpQrStUvWxYz0123456)")"
TI=

ENVS=(CC_SECRET_OUTPUT_SCAN=off)
silent "CC_SECRET_OUTPUT_SCAN=off silences it" PostToolUse Bash "$(stdout_of "$AWS")"
ENVS=(CLAUDE_PLUGIN_OPTION_CC_SECRET_OUTPUT_SCAN=false)
silent "the /config option off silences it" PostToolUse Bash "$(stdout_of "$AWS")"
ENVS=(CLAUDE_PLUGIN_OPTION_CC_SECRET_OUTPUT_SCAN=false CC_SECRET_OUTPUT_SCAN=on)
fires  "the variable wins over the option" "an AWS access key ID" PostToolUse Bash "$(stdout_of "$AWS")"
ENVS=()

# Fail-open: a copy of the hooks with a malformed pattern file says nothing and exits 0.
mkdir -p "$TMP/broken/hooks"; cp "$ROOT/hooks/output-scan.sh" "$ROOT/hooks/patterns.sh" "$TMP/broken/hooks/"
printf 'secret\tonly three\tfields\n' > "$TMP/broken/hooks/patterns.tsv"
out=$(payload PostToolUse Bash "$(stdout_of "$AWS")" | "$TMP/broken/hooks/output-scan.sh" 2>&1); rc=$?
[ "$rc" = 0 ] && [ -z "$out" ] && ok "a malformed patterns.tsv fails open, silent" || bad "malformed patterns.tsv (rc=$rc out=$out)"
out=$(printf 'not json' | "$HOOK" 2>&1); rc=$?
[ "$rc" = 0 ] && [ -z "$out" ] && ok "a payload that is not JSON exits 0, silent" || bad "non-JSON payload (rc=$rc out=$out)"

echo "output-scan: $pass passed, $fail failed"
[ "$fail" = 0 ]
