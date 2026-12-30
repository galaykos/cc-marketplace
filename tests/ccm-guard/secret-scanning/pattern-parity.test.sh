#!/usr/bin/env bash
# pattern-parity.test.sh — fixtures through hooks/scan.sh, output-scan.sh and redact-core.ts (node 22.18+ or 23.6+, to import .ts unflagged): all three agree
#   on deny or allow and the first label, redacted text passes scan.sh, a bad patterns.tsv fails both at one line, redact is time-bound, a grep/JavaScript
#   difference is a named divergence; secrets are built at runtime. Misses: inputs outside the fixtures, a locale other than C.UTF-8 (tr_TR grep -i folds i apart from I).
# Why, limits, history: rationale/derivations/plugin-secret-scanning.md § plugins/secret-scanning/scripts/__tests__/pattern-parity.test.sh
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
HOOK="$ROOT/hooks/scan.sh"; OUT_HOOK="$ROOT/hooks/output-scan.sh"; CORE="$ROOT/hooks/redact-core.ts"; PAT="$ROOT/hooks/patterns.tsv"
# A hook inherits the host's locale, usually UTF-8, which is where grep -i folds U+017F and U+0131 into s and i.
export LC_ALL=C.UTF-8
unset CC_SECRET_SCAN CLAUDE_PLUGIN_OPTION_CC_SECRET_SCAN CC_SECRET_OUTPUT_SCAN CLAUDE_PLUGIN_OPTION_CC_SECRET_OUTPUT_SCAN
# scan.sh refuses any write of the [REDACTED: marker while prompt masking is on; parity compares the patterns, not that refusal
# (scan-hook.test.sh holds it), and the redacted text is written back below.
export CC_SECRET_PROMPT=off
command -v node >/dev/null && command -v jq >/dev/null || { echo "FAIL: node and jq are required"; exit 1; }
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
mismatch=0; offcase=0; slow=0; diverged=0
BOUND_MS=500
# A 1 MB line may take at most SCALE_MAX times the 310 kB one; below SCALE_FLOOR_MS a ratio is timer noise.
SCALE_MAX=4; SCALE_FLOOR_MS=25

AWS="AKIA""ABCDEFGHIJKLMNOP"
AWS2="AKIA""QRSTUVWXYZ234567"
AWS_DOC="AKIA""IOSFODNN7EXAMPLE"
PKEY="-----BEGIN RSA PRIVATE ""KEY-----"
PKEY8="-----BEGIN PRIVATE ""KEY-----"
KEY_BODY='MIIBOgIBAAJBAKj34GkxFhD90vcNLYLInFEX6Ppy1tPf9Cnzj4p4WGeKLs1Pt8Qu'
GH="ghp""_ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghij"
SLACK="xoxb""-1234567890-abcdef"
GOOG="AIza""SyA1234567890abcdefghijklmnopqrstuv"
STRIPE="sk_live""_abcdefghijklmnopqrstuvwx"
LONGVAL='aVeryLongSecretValue1234567890abcd'
WEBHOOK="https://hooks.slack"".com/services/T01ABCD2EF/B09XYZ12345/"
LONG_S=$(printf '\xc5\xbf'); DOTLESS_I=$(printf '\xc4\xb1'); KELVIN=$(printf '\xe2\x84\xaa'); EMOJI=$(printf '\xf0\x9f\x98\x80')
CR=$'\r'
ASSIGNED='[REDACTED:an assigned secret literal]'
NAME12="A_B_C_D_E_F_G_H_I_J_K_$(printf 'N%.0s' {1..64})"

names=(); wants=(); texts=(); extras=()
# fx deny|allow|diverge <name> <text> [<extra>] — deny: the exact redacted text; diverge: scan:<label> or core:<label>, the
#   one side that flags. <NUL> in a text becomes U+0000 in the payload.
fx() { wants+=("$1"); names+=("$2"); texts+=("$3"); extras+=("${4-}"); }

fx deny    "AWS access key ID"                    "aws_ref = \"$AWS\""
fx deny    "private key block"                    "$PKEY"
fx deny    "GitHub token"                         "gh auth: $GH"
fx deny    "Slack token"                          "SLACK=$SLACK"
fx deny    "Google API key"                       "g=$GOOG"
fx deny    "Stripe live secret key"               "$STRIPE"
fx deny    "credential in a postgres URL"         "$(printf 'DATABASE_URL=postgres://admin:%s@db.internal:5432/app' 'Sup3rS3cretVal')"
fx deny    "Slack webhook URL"                    "SLACK=${WEBHOOK}abcdefghijklmnopqrstuvwx"
fx deny    "assigned literal"                     "$(printf 'api_%s = "%s"' 'key' "$LONGVAL")" \
           "api_key = \"$ASSIGNED\""
fx deny    "assigned literal, mixed case (flag i)" "$(printf 'Api_%s: %s' 'Key' "$LONGVAL")"
fx deny    "assigned literal, placeholder word in the name only" "$(printf 'SECRET_DUMMY_%s=%s' 'KEY' "$LONGVAL")"
fx deny    "assigned literal with base64 padding" "$(printf 'PASSWORD=%s==' "$LONGVAL")"
fx deny    "twelve name segments after the keyword, the last of 64 characters (the stated bound)" \
           "$(printf 'SECRET_%s=%s' "$NAME12" "$LONGVAL")"
fx deny    "assigned value masked through its !tail, name kept" "$(printf 'DB_PASS%s=%s!tail rest' 'WORD' "$LONGVAL")" \
           "DB_PASSWORD=$ASSIGNED rest"
fx deny    "quoted assigned value masked through its closing quote" "$(printf 'PASS%s="%s more words" rest' 'WORD' "$LONGVAL")" \
           "PASSWORD=\"$ASSIGNED\" rest"
fx deny    "quoted assigned value with no closing quote masked to the line end" "$(printf 'PASS%s="%s more words\nnext' 'WORD' "$LONGVAL")" \
           "PASSWORD=\"$ASSIGNED
next"
fx deny    "AWS key inside an assigned value (overlapping matches merge)" "password=${AWS}1234567890xyz" \
           "password=[REDACTED:an AWS access key ID, an assigned secret literal]"
fx deny    "two real keys on one line"            "a = \"$AWS\"; b = \"$AWS2\""
fx deny    "placeholder key, then a real one"     "a = \"$AWS_DOC\"; b = \"$AWS\""
fx deny    "multi-line text, key on line three"   "$(printf 'line one\nline two\nkey = %s\nline four' "$AWS")"
fx deny    "two kinds, the later row first in the text" "$(printf 'gh auth: %s\nkey = %s' "$GH" "$AWS")"
fx deny    "CRLF lines, assigned literal on the second" "line one${CR}
API_KEY=$LONGVAL${CR}
line three" "line one${CR}
API_KEY=$ASSIGNED${CR}
line three"
fx deny    "private key with its body, masked through END" "$PKEY
$KEY_BODY
-----END RSA PRIVATE KEY-----
after" "[REDACTED:a private key block]
after"
fx deny    "private key with no END, masked to the end of the text" "before
$PKEY
$KEY_BODY
$KEY_BODY" "before
[REDACTED:a private key block]"
fx deny    "space-flattened key on one line, masked through its END" "KEY=$PKEY $KEY_BODY $KEY_BODY -----END RSA PRIVATE KEY----- # prod" \
           "KEY=[REDACTED:a private key block] # prod"
fx deny    "private key body, then prose: the block closes at the prose" "$PKEY
$KEY_BODY
$KEY_BODY

This key is for staging only." "[REDACTED:a private key block]

This key is for staging only."
fx deny    "encrypted key headers and body with no END, then prose" "$PKEY
Proc-Type: 4,ENCRYPTED
DEK-Info: AES-128-CBC,0A1B2C3D4E5F60718293A4B5C6D7E8F9

$KEY_BODY
rotate it tomorrow" "[REDACTED:a private key block]
rotate it tomorrow"
fx deny    "CRLF key body with no END, then prose" "$PKEY${CR}
$KEY_BODY${CR}
see the runbook${CR}
" "[REDACTED:a private key block]${CR}
see the runbook${CR}
"
fx deny    "BEGIN literal in a code line, then code: only the marker masked" "if (pem.startsWith('$PKEY')) {
  return parse(pem)
}" "if (pem.startsWith('[REDACTED:a private key block]')) {
  return parse(pem)
}"
fx deny    "one-line JSON private_key with no END: the closing quote ends the block" \
           "{\"private_key\": \"$PKEY8\\n$KEY_BODY\\n$KEY_BODY\", \"client_email\": \"svc@x.iam\"}" \
           "{\"private_key\": \"[REDACTED:a private key block]\", \"client_email\": \"svc@x.iam\"}"
fx deny    "one-line JSON private_key with escaped newlines" \
           "{\"private_key\": \"$PKEY8\\n$KEY_BODY\\n-----END PRIVATE KEY-----\\n\", \"client_email\": \"svc@x.iam\"}" \
           "{\"private_key\": \"[REDACTED:a private key block]\\n\", \"client_email\": \"svc@x.iam\"}"
fx allow   "CR inside a Slack webhook tail (the token ends at it, 8 characters in)" "${WEBHOOK}abcdefgh${CR}ijklmnopqrstuvwx"
fx deny    "U+017F in an assigned name (grep -i folds it into s)" "${LONG_S}ecret=$LONGVAL" "${LONG_S}ecret=$ASSIGNED"
fx deny    "U+0131 in an assigned name (grep -i folds it into i)" "ap${DOTLESS_I}_key=$LONGVAL"
fx deny    "placeholder word spelled with U+017F (the placeholder grep runs under LC_ALL=C)" \
           "$(printf 'postgres://u:%s@db/app' "${LONG_S}ample123456")"
fx allow   "U+212A in an assigned name (grep -i does not fold it into k)" "to${KELVIN}en=$LONGVAL"
fx allow   "AWS doc key (EXAMPLE suffix)"         "aws_ref = \"$AWS_DOC\""
fx allow   "changeme value (word list)"           "$(printf 'API_%s=changeme_changeme_changeme_now' 'KEY')"
fx allow   "your- value"                          "$(printf 'API_%s=your-api-key-goes-here-1234567890' 'KEY')"
fx allow   "single distinct character value"      "$(printf 'PASSWORD = "%s"' '00000000000000000000000000000000')"
fx allow   "ghp_ of x's"                          "$(printf 'gh%s_xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx' 'p')"
fx allow   "changeme password in a URL"           'DATABASE_URL=postgres://user:changeme@localhost/db'
fx allow   "postgres default password at localhost" "$(printf 'DATABASE_URL=postgres://postgres:%s@localhost:5432/app' 'postgres')"
fx allow   "default password at 127.0.0.1, end of text" "$(printf 'postgres://user:%s@127.0.0.1' 'password')"
fx allow   "default password at host.docker.internal" "$(printf 'mongodb://admin:%s@host.docker.internal:27017/db' 'password')"
fx allow   "default password at an IPv6 loopback" "$(printf 'postgres://postgres:%s@[::1]:5432/app' 'postgres')"
fx deny    "default password at a non-local host" "$(printf 'DATABASE_URL=postgres://postgres:%s@db.internal:5432/app' 'postgres')"
fx deny    "default password at a host starting localhost" "$(printf 'postgres://postgres:%s@localhost.attacker.net/app' 'postgres')"
fx deny    "non-default secret at localhost"    "$(printf 'DATABASE_URL=postgres://admin:%s@localhost:5432/app' 'Sup3rS3cretVal')"
fx deny    "default word after a colon in a longer password" "$(printf 'postgres://admin:%s@localhost/app' 'Zk93fQ:password')"
fx allow   "default password at LOCALHOST (the URL row's flag i)" "$(printf 'DATABASE_URL=postgres://postgres:%s@LOCALHOST:5432/app' 'postgres')"
fx allow   "default password at LocalHost, end of text" "$(printf 'postgres://postgres:%s@LocalHost' 'password')"
fx deny    "non-default secret at LOCALHOST"    "$(printf 'DATABASE_URL=postgres://admin:%s@LOCALHOST:5432/app' 'Sup3rS3cretVal')"
fx deny    "default password at a host starting LOCALHOST" "$(printf 'postgres://postgres:%s@LOCALHOST.attacker.net/app' 'postgres')"
fx deny    "real credential behind an upper-case scheme" "$(printf 'POSTGRES://admin:%s@db.internal:5432/app' 'Sup3rS3cretVal')"
fx deny    "U+0131 in a loopback host (grep -i folds it into i, the placeholder read does not)" \
           "$(printf 'mongodb://admin:%s@host.docker.%snternal:27017/db' 'password' "$DOTLESS_I")"
fx allow   "lowercased AKIA (case-sensitive row)" "$(printf 'x = "akia%s"' 'abcdefghijklmnop')"
fx allow   "GitHub token one character short"     "$(printf 'gh%s_%s' 'p' 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghi')"
fx allow   "camelCase name holding a keyword"     'tokenizerConfig = "aVeryLongConfigValue1234567890"'
fx allow   "thirteen name segments after the keyword (past the stated bound)" "$(printf 'SECRET_%s_M=%s' "$NAME12" "$LONGVAL")"
fx allow   "a name segment of 65 characters (past the stated bound)" "$(printf 'SECRET_%s=%s' "$(printf 'N%.0s' {1..65})" "$LONGVAL")"
fx allow   "short assigned value"                 'pw = "hunter2"'
fx allow   "URL with a space in the password"     "$(printf 'postgres://admin:%s@db/app' 'Sup3r S3cretVal')"
fx allow   "URL with a \${VAR} password"          'DATABASE_URL=postgres://admin:${DB_PASS}@db/app'
fx allow   "URL with a <password> template"      "$(printf 'DATABASE_URL=postgresql://app:%s@<host>:5432/app' '<password>')"
fx deny    "a < inside a real URL password"      "$(printf 'postgres://admin:%s@db.internal:5432/app' 'Sup3r<S3cretVal')"
fx deny    "0123456789 as a URL password"        "$(printf 'DATABASE_URL=postgres://app:%s@db.prod.internal/app' '0123456789')"
fx deny    "fixture word in the URL user name"   "$(printf 'postgres://%s:%s@db.prod.internal/app' 'fixtures' 'Xk29dLq0mZpQ')"
fx deny    "0123456789 in an assigned value"     "$(printf 'PASS%s=Company0123456789ProdKeyX' 'WORD')"
fx allow   "fixture word in an assigned value"   "$(printf "SECRET_%s = '%s'" 'KEY' 'unit-fixture-signing-value-abc')"
fx allow   "0123456789 run in a provider token"  "$(printf 'stub.answer("gh%s_installationTokenForLeakTest0123456789")' 's')"
fx allow   "URL credential split across lines"    "$(printf 'https://svc\nfoo:%s@api.example.com' 'Gk39dkLwq2x')"
fx allow   "empty text"                           ''
RUN='Kq7Zt9Wm2Rp4Lx8Vn3Bc6Hj5'; RUN_W='Kq7Zt9_Wm2-Rp4Lx8Vn3Bc6'
run_of() { local s=""; while [ ${#s} -lt "$1" ]; do s+=${2:-$RUN}; done; printf '%s' "${s:0:$1}"; }
masked() { printf '%s:%s]' "${ASSIGNED%%:*}" "$1"; }
ANT="sk-ant""-api03-$(run_of 93 "$RUN_W")AA"; OAI_MARK="T3Blbk""FJ"
fx deny    "Anthropic key as a Bearer header, masked to the key" "Authorization: \"Bearer $ANT\"" \
           "Authorization: \"Bearer $(masked 'an Anthropic API key')\""
fx deny    "Anthropic key under apiKey: (provider and assigned rows merge)" "apiKey: \"$ANT\"" \
           "apiKey: \"$(masked 'an Anthropic API key, an assigned secret literal')\""
fx deny    "Anthropic admin key"                  "sk-ant""-admin01-$(run_of 93 "$RUN_W")AA"
fx deny    "OpenAI project key (74-character halves), masked whole" "k = \"sk-proj""-$(run_of 74 "$RUN_W")$OAI_MARK$(run_of 74 "$RUN_W")\" # prod" \
           "k = \"$(masked 'an OpenAI API key')\" # prod"
fx deny    "OpenAI service-account key (58-character halves)" "sk-svcacct""-$(run_of 58 "$RUN_W")$OAI_MARK$(run_of 58 "$RUN_W")"
fx deny    "OpenAI legacy key"                    "sk-""$(run_of 20)$OAI_MARK$(run_of 20)"
fx deny    "GitHub fine-grained token"            "GH_PAT=github_pat""_$(run_of 82 'Kq7Zt9_Wm2Rp4Lx8Vn3Bc6')"
fx deny    "GitLab personal access token, masked past 20 characters" "glpat""-$(run_of 26 "$RUN_W") rest" \
           "$(masked 'a GitLab personal access token') rest"
fx deny    "Hugging Face access token"            "hf""_$(run_of 34 'KqZtWmRpLxVnBcHj')"
fx deny    "AWS temporary key ID (ASIA)"          "ASIA""$(run_of 16 'QRSTUVWXYZ234567')"
fx deny    "Stripe restricted key"                "rk_live""_$(run_of 24)"
fx deny    "SendGrid API key"                     "SG.""$(run_of 22 "$RUN_W").$(run_of 43 "$RUN_W")"
fx deny    "npm access token"                     "npm""_$(run_of 36)"
fx deny    "PyPI upload token"                    "pypi-AgEIcHlw""aS5vcmc$(run_of 60 "$RUN_W")"
fx allow   "full-length Anthropic key of x's"     "sk-ant""-api03-$(run_of 93 x)AA"
fx allow   "sk-proj- without the OpenAI marker"   "sk-proj""-$(run_of 156 "$RUN_W")"
fx allow   "hf_ inside an identifier"             'use_hf_hub_download(repo_id="org/model")'
fx allow   "SG. in prose"                         'Ask SG. Lee or the SG.Ops team about SG.v2 before Friday.'
fx allow   "short glpat- fragment"                "glpat""-$(run_of 19 "$RUN_W")"
fx allow   "astral characters in a Slack webhook tail (no token character)" "${WEBHOOK}$EMOJI$EMOJI$EMOJI$EMOJI$EMOJI$EMOJI$EMOJI$EMOJI"
fx deny    "Slack webhook, then a TODO comment: masked to the token, the comment kept" "url: ${WEBHOOK}abcdefghijklmnopqrstuvwx # TODO rotate" \
           "url: https://$(masked 'a Slack webhook URL') # TODO rotate"
PGP="-----BEGIN PGP PRIVATE ""KEY BLOCK-----"
fx deny    "PGP private key block, masked through its END line" "$PGP

$KEY_BODY
=aB3d
-----END PGP PRIVATE KEY BLOCK-----
after" "$(masked 'a private key block')
after"
fx deny    "PGP private key block with its headers and no END, then prose" "$PGP
Version: GnuPG v2
Comment: work key

$KEY_BODY
rotate it tomorrow" "$(masked 'a private key block')
rotate it tomorrow"
for header in "Hash: SHA256" "Charset: utf-8" "MessageID: 1a2b"; do
  fx deny  "PGP private key block with no END, its header ${header%%:*}" "$PGP
$header

$KEY_BODY
rotate it tomorrow" "$(masked 'a private key block')
rotate it tomorrow"
done
jwt() { # jwt <payload> -> an HS256 token of that payload
  printf '%s.%s.%s' "$(printf '{"alg":"HS256","typ":"JWT"}' | base64 | tr -d '\n=')" "$(printf '%s' "$1" | base64 | tr -d '\n=' | tr '+/' '-_')" "$(run_of 43 "$RUN_W")"
}
fx deny    "Supabase service_role key, masked whole" "createClient(url, \"$(jwt '{"iss":"supabase","role":"service_role"}')\")" \
           "createClient(url, \"$(masked 'a Supabase service_role key')\")"
fx allow   "Supabase anon key"                    "createClient(url, \"$(jwt '{"iss":"supabase","role":"anon"}')\")"
fx allow   "Supabase demo service_role key"       "createClient(url, \"$(jwt '{"iss":"supabase-demo","role":"service_role"}')\")"
fx deny    "base64-encoded private key, masked to the end of its run" \
           "client-key-data: $(printf -- '-----BEGIN PRIVATE %s-----\n%s\n' KEY "$KEY_BODY" | base64 | tr -d '\n')
    token: x" "client-key-data: $(masked 'a base64-encoded private key')
    token: x"
fx deny    "a one-line base64-encoded private key keeps the settings below it" "TLS_KEY=$(printf -- '-----BEGIN PRIVATE %s-----\n%sABC\n' KEY "$KEY_BODY" | base64 | tr -d '\n')
DEBUG=true
PORT=8080" "TLS_KEY=$(masked 'a base64-encoded private key')
DEBUG=true
PORT=8080"
fx deny    "Azure account key in a connection string, masked to its padding" "AccountName=prod;AccountKey=$(run_of 86)==;EndpointSuffix=x" \
           "AccountName=prod;$(masked 'an Azure account key');EndpointSuffix=x"
fx allow   "the Cosmos DB emulator's published key (an escaped + in a placeholder row)" "AccountKey=C2y6yDjf5/R+ob0N$(run_of 70)=="
fx diverge "NUL inside an AWS key (bash drops NUL before grep reads the text)" "k = AKIA<NUL>ABCDEFGHIJKLMNOP" \
           "scan:an AWS access key ID"

payload() { jq -cn --arg c "$1" '{tool_name:"Write", tool_input:{file_path:"/tmp/parity.txt", content:($c | gsub("<NUL>"; "\u0000"))}}'; }
scan() { # scan <payload> [hook] -> allow, or deny TAB the label the deny names (or why the pattern file is unusable)
  local out r
  out=$(printf '%s' "$1" | bash "${2:-$HOOK}")
  [ -n "$out" ] || { printf 'allow'; return; }
  r=$(jq -r '.hookSpecificOutput.permissionDecisionReason // empty' <<<"$out")
  case $r in
    *"is unusable ("*) r=${r#*is unusable (}; r=${r%%). Reinstall or update the plugin.*} ;;
    *) r=${r#*blocked a write containing }; r=${r%%. Put the value where this repo keeps its secrets*} ;;
  esac
  printf 'deny\t%s' "$r"
}

CORE_REDACT='
import { readFileSync } from "node:fs"
import { pathToFileURL } from "node:url"
const { parsePatterns, redact } = await import(pathToFileURL(process.argv[1]).href)
const pats = parsePatterns(readFileSync(process.argv[2], "utf8"))
for (const line of readFileSync(0, "utf8").split("\n").filter(Boolean)) {
  const { value, labels } = redact(JSON.parse(line).tool_input.content, pats)
  console.log(JSON.stringify({ labels, value }))
}'
payloads=()
for t in "${texts[@]}"; do payloads+=("$(payload "$t")"); done
if ! core_out=$(printf '%s\n' "${payloads[@]}" | node --input-type=module -e "$CORE_REDACT" "$CORE" "$PAT" 2>"$TMP/err"); then
  echo "FAIL: node could not run redact-core.ts: $(cat "$TMP/err")"; exit 1
fi
core=(); while IFS= read -r l; do core+=("$l"); done <<<"$core_out"
[ "${#core[@]}" -eq "${#texts[@]}" ] || { echo "FAIL: redact-core answered ${#core[@]} of ${#texts[@]} fixtures"; exit 1; }

for i in "${!texts[@]}"; do
  n=${names[$i]}; want=${wants[$i]}; extra=${extras[$i]}
  IFS=$'\t' read -r sv slabel <<<"$(scan "${payloads[$i]}")"
  clabel=$(jq -r '.labels[0] // empty' <<<"${core[$i]}")
  cv=allow; [ -n "$clabel" ] && cv=deny
  if [ "$want" = diverge ]; then
    side=${extra%%:*}; label=${extra#*:}
    if { [ "$side" = scan ] && [ "$sv/$slabel/$cv" = "deny/$label/allow" ]; } || { [ "$side" = core ] && [ "$cv/$clabel/$sv" = "deny/$label/allow" ]; }; then
      diverged=$((diverged + 1)); echo "divergence (documented): $n — only $side flags ($label)"
    elif [ "$sv" = "$cv" ]; then
      offcase=$((offcase + 1)); echo "FAIL $n: documented divergence did not reproduce, both sides $sv"
    else
      mismatch=$((mismatch + 1)); echo "FAIL $n: expected only $side to flag ($label), got scan.sh $sv${slabel:+ ($slabel)}, redact-core $cv${clabel:+ ($clabel)}"
    fi
    continue
  fi
  # output-scan.sh lists every label in pattern-file order, so its first is the one scan.sh names.
  olabel=$(jq -cn --arg s "${texts[$i]}" '{hook_event_name:"PostToolUse", tool_name:"Bash", tool_response:{stdout:($s | gsub("<NUL>"; "\u0000"))}}' \
    | bash "$OUT_HOOK" | jq -r '.hookSpecificOutput.additionalContext // empty' | sed -n 's/^.*holds what looks like \(.*\)\. It reached you unmasked.*$/\1/p')
  ov=allow; [ -n "$olabel" ] && ov=deny
  if [ "$ov" != "$sv" ] || { [ "$sv" = deny ] && [ "${olabel%%, *}" != "$slabel" ]; }; then
    mismatch=$((mismatch + 1)); echo "FAIL $n: output-scan.sh $ov${olabel:+ ($olabel)}, scan.sh $sv${slabel:+ ($slabel)}"
  fi
  if [ "$sv" != "$cv" ]; then
    mismatch=$((mismatch + 1)); echo "FAIL $n: scan.sh $sv${slabel:+ ($slabel)}, redact-core $cv${clabel:+ ($clabel)}"
  elif [ "$sv" = deny ] && [ "$slabel" != "$clabel" ]; then
    mismatch=$((mismatch + 1)); echo "FAIL $n: scan.sh names $slabel, redact-core $clabel"
  elif [ "$sv" != "$want" ]; then
    offcase=$((offcase + 1)); echo "FAIL $n: both sides $sv, the fixture expects $want"
  fi
  if [ -n "$extra" ] && ! jq -e --arg want "$extra" '.value == $want' <<<"${core[$i]}" >/dev/null; then
    offcase=$((offcase + 1)); echo "FAIL $n: redacted text $(jq -c .value <<<"${core[$i]}"), expected $(jq -cn --arg w "$extra" '$w')"
  fi
  if [ "$cv" = deny ]; then
    IFS=$'\t' read -r rv rlabel <<<"$(scan "$(jq -c '{tool_name:"Write", tool_input:{file_path:"/tmp/parity.txt", content:.value}}' <<<"${core[$i]}")")"
    [ "$rv" = allow ] || { mismatch=$((mismatch + 1)); echo "FAIL $n: scan.sh denies redact-core's redacted text ($rlabel)"; }
  fi
done

CORE_TIME='
import { readFileSync } from "node:fs"
import { pathToFileURL } from "node:url"
const { parsePatterns, redact } = await import(pathToFileURL(process.argv[1]).href)
const pats = parsePatterns(readFileSync(process.argv[2], "utf8"))
const marker = "-----BEGIN RSA PRIVATE " + "KEY-----"
const best = line => Math.min(...[0, 1, 2].map(() => { const start = performance.now(); redact(line, pats); return performance.now() - start }))
const lines = [
  "token-".repeat(50000),
  marker.repeat(10000),
  marker.repeat(Math.ceil(1e6 / marker.length)),
  `${marker}Proc-Type: x`.repeat(5000) + "\nAAAA".repeat(20000),
  "eyJ".repeat(20000),
]
console.log(lines.map(line => Math.round(best(line))).join(" "))'
timed=$(node --input-type=module -e "$CORE_TIME" "$CORE" "$PAT" 2>&1)
read -r token_ms marker_ms mega_ms header_ms jwt_ms <<<"$timed"
if [[ "$token_ms $marker_ms $mega_ms $header_ms $jwt_ms" =~ ^[0-9]+\ [0-9]+\ [0-9]+\ [0-9]+\ [0-9]+$ ]]; then
  for timing in "a 300 kB token- line|$token_ms" "a 310 kB line of repeated private-key BEGIN markers|$marker_ms" \
                "5000 header-led BEGIN markers on one line, then 20000 body lines|$header_ms" "a 60 kB line of eyJ, a JWT's first characters|$jwt_ms"; do
    if [ "${timing#*|}" -lt "$BOUND_MS" ]; then
      echo "timing: redact on ${timing%|*} took ${timing#*|} ms (bound $BOUND_MS ms)"
    else
      slow=$((slow + 1)); echo "FAIL timing: redact on ${timing%|*} took ${timing#*|} ms, bound $BOUND_MS ms"
    fi
  done
  scale_ms=$(( SCALE_MAX * (marker_ms > SCALE_FLOOR_MS ? marker_ms : SCALE_FLOOR_MS) ))
  if [ "$mega_ms" -le "$scale_ms" ]; then
    echo "timing: the repeated BEGIN markers over 1 MB took $mega_ms ms (bound $scale_ms ms, ${SCALE_MAX}x the 310 kB time)"
  else
    slow=$((slow + 1)); echo "FAIL timing: the repeated BEGIN markers over 1 MB took $mega_ms ms, bound $scale_ms ms (${SCALE_MAX}x the 310 kB time): not linear"
  fi
else
  slow=$((slow + 1)); echo "FAIL timing: node could not time redact: $timed"
fi

T=$'\t'; LAST="line $(( $(wc -l < "$PAT") + 1 ))"
bad=(); expect=()
for row in "secret${T}x${T}-" "secrets${T}x${T}-${T}abc" "secret${T}x${T}I${T}abc" "secret${T}x${T}-${T}" \
           "secret${T}x${T}-${T}abc " "secret${T}x${T}-${T}a[[:digit:]]b" "secret${T}x${T}-${T}[^@[:space:]]+" \
           "secret${T}x${T}-${T}(ab)\\1" "secret${T}x${T}-${T}ab(?=cd)" "secret${T}x${T}-${T}x\\d+" \
           "secret${T}x${T}-${T}sk_[0-9a-z{24,}" "secret${T}x${T}-${T}a*" "placeholder${T}x${T}i${T}example|..."; do
  { cat "$PAT"; printf '%s\n' "$row"; } > "$TMP/bad-${#bad[@]}.tsv"; bad+=("$TMP/bad-${#bad[@]}.tsv"); expect+=("$LAST")
done
sed 's/$/\r/' "$PAT" > "$TMP/bad-crlf.tsv"; bad+=("$TMP/bad-crlf.tsv"); expect+=("line 1")
grep -v "^secret$T" "$PAT" > "$TMP/bad-nosecret.tsv"; bad+=("$TMP/bad-nosecret.tsv"); expect+=("no secret row")

CORE_PARSE='
import { readFileSync } from "node:fs"
import { pathToFileURL } from "node:url"
const { parsePatterns } = await import(pathToFileURL(process.argv[1]).href)
for (const path of process.argv.slice(2)) {
  try { parsePatterns(readFileSync(path, "utf8")); console.log("accepted") } catch (e) { console.log(e.message) }
}'
parsed=(); while IFS= read -r l || [ -n "$l" ]; do parsed+=("$l"); done < <(node --input-type=module -e "$CORE_PARSE" "$CORE" "${bad[@]}" 2>&1)
mkdir "$TMP/hook"; cp "$HOOK" "$ROOT/hooks/patterns.sh" "$TMP/hook/"
CLEAN=$(payload 'const x = 1;')
where() { [[ $1 =~ ^(line\ [0-9]+) ]] && printf '%s' "${BASH_REMATCH[1]}" || printf '%s' "$1"; }
for i in "${!bad[@]}"; do
  cp "${bad[$i]}" "$TMP/hook/patterns.tsv"
  IFS=$'\t' read -r sv sreason <<<"$(scan "$CLEAN" "$TMP/hook/scan.sh")"
  skey=accepted; [ "$sv" = deny ] && skey=$(where "$sreason")
  ckey=$(where "${parsed[$i]:-}")
  if [ "$skey" != "$ckey" ]; then
    mismatch=$((mismatch + 1)); echo "FAIL malformed ${bad[$i]##*/}: scan.sh ${sreason:-accepts it}, parsePatterns ${parsed[$i]:-<no answer>}"
  elif [ "$skey" != "${expect[$i]}" ]; then
    offcase=$((offcase + 1)); echo "FAIL malformed ${bad[$i]##*/}: both sides reject at $skey, the fixture expects ${expect[$i]}"
  fi
done

echo "pattern parity: ${#texts[@]} fixtures, ${#bad[@]} malformed pattern files, $diverged documented divergences;" \
     "$mismatch disagreements, $offcase off expectation, $slow over the time bound"
echo "parity: $((mismatch + offcase + slow)) mismatches"
exit $(( mismatch + offcase + slow > 0 ))
