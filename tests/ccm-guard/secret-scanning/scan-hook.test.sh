#!/usr/bin/env bash
# scan-hook.test.sh — fixture cases for hooks/scan.sh: every deny pattern denies, placeholders and clean or out-of-scope text pass, the Bash
#   write path names its file, fail-open stays open, a missing or malformed hooks/patterns.tsv denies (run on a temp copy of the hook).
#   Secret shapes are assembled at runtime: the guard would deny a write of this file.
# Why, limits, history: rationale/derivations/plugin-secret-scanning.md § plugins/secret-scanning/scripts/__tests__/scan-hook.test.sh
set -u
HOOK="$(cd "$(dirname "$0")/../.." && pwd)/hooks/scan.sh"
pass=0; fail=0

AWS="AKIA""ABCDEFGHIJKLMNOP"
PKEY="-----BEGIN RSA PRIVATE ""KEY-----"
GH="ghp""_ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghij"
SLACK="xoxb""-1234567890-abcdef"
GOOG="AIza""SyA1234567890abcdefghijklmnopqrstuv"
STRIPE="sk_live""_abcdefghijklmnopqrstuvwx"
ASSIGNED="$(printf 'api_%s = "%s"' 'key' 'aVeryLongSecretValue1234567890abcd')"
LONGVAL='aVeryLongSecretValue1234567890abcd'
UP_SECRET="$(printf 'SECRET=%s' "$LONGVAL")"
UP_APIKEY="$(printf 'API_%s=%s' 'KEY' "$LONGVAL")"
UP_TOKEN="$(printf 'TOKEN=%s' "$LONGVAL")"
UP_PASSWORD="$(printf 'PASSWORD=%s' "$LONGVAL")"
UP_MIDNAME="$(printf 'AWS_SECRET_ACCESS_%s=%s' 'KEY' "$LONGVAL")"
MIXED_CASE="$(printf 'Api%s: %s' 'Key' "$LONGVAL")"

run() { # run <tool> <content>  -> hook stdout
  jq -cn --arg t "$1" --arg c "$2" \
    '{tool_name:$t, tool_input:{file_path:"/tmp/x.txt", content:$c}}' | bash "$HOOK"
}

deny() { # deny <name> <content>
  out=$(run Write "$2")
  if grep -q '"permissionDecision":"deny"' <<<"$out"; then pass=$((pass+1));
  else echo "FAIL $1: expected deny, got: ${out:-<empty>}"; fail=$((fail+1)); fi
}
allow() { # allow <name> <tool> <content>
  out=$(run "$2" "$3")
  if [[ -z "$out" ]]; then pass=$((pass+1));
  else echo "FAIL $1: expected silence, got: $out"; fail=$((fail+1)); fi
}

deny "AWS key"          "aws_ref = \"$AWS\""
if [[ "$(jq -r '.hookSpecificOutput.permissionDecisionReason' <<<"$out")" == 'ccm-guard: blocked a write containing an AWS access key ID. Put the value where this repo keeps its secrets (no such place yet: ask the user which) and reference it by name; only a value you know is fake, such as a test fixture'\''s, may end in EXAMPLE or use a placeholder word (example, placeholder, changeme, dummy, xxxx); if unsure, ask the user. (file: /tmp/x.txt) CC_SECRET_SCAN=off turns this check off.' ]]; then pass=$((pass+1));
else echo "FAIL deny reason: what was blocked, the fix, the file, one off switch — got: $out"; fail=$((fail+1)); fi
deny "private key"      "$PKEY"
deny "GitHub token"     "gh auth: $GH"
deny "Slack token"      "SLACK=$SLACK"
deny "Google key"       "g=$GOOG"
deny "Stripe live"      "$STRIPE"
deny "assigned literal" "$ASSIGNED"
deny "SECRET= (upper)"  "$UP_SECRET"
deny "API_KEY= (upper)" "$UP_APIKEY"
deny "TOKEN= (upper)"   "$UP_TOKEN"
deny "PASSWORD="        "$UP_PASSWORD"
deny "trigger mid-name" "$UP_MIDNAME"
deny "mixed case"       "$MIXED_CASE"
deny "six name segments after the keyword" "$(printf 'SECRET_KEY_BASE_FOR_RAILS_PRODUCTION_%s=%s' 'APP' "$LONGVAL")"
deny "twelve name segments after the keyword (the stated bound)" \
  "$(printf 'SECRET_KEY_BASE_FOR_RAILS_PRODUCTION_APP_V2_EU_WEST_PRIMARY_DB_%s=%s' 'R1' "$LONGVAL")"
allow "thirteen name segments after the last keyword (past the stated bound)" Write \
  "$(printf 'SECRET_KEY_BASE_FOR_RAILS_PRODUCTION_APP_V2_EU_WEST_PRIMARY_DB_R1_%s=%s' 'R2' "$LONGVAL")"

allow "clean content"   Write 'const x = 1; // nothing secret here'
allow "short value"     Write 'pw = "hunter2"'
allow "lowercased AKIA"  Write 'x = "akia""abcdefghijklmnop"'
allow "lowercased AIza"  Write 'g = "aiza""sya1234567890abcdefghijklmnopqrstuv"'
allow "camelCase prefix" Write 'tokenizerConfig = "aVeryLongConfigValue1234567890"'
allow "secretive prose"  Write 'const secretiveNote = "aVeryLongCommentValue123456"'
allow "non-write tool"  Glob  "$AWS"
allow "empty content"   Write ''

# The provider rows adapted from gitleaks (0.15.7): each denies under its own label, and its nearest miss passes.
RUN='Kq7Zt9Wm2Rp4Lx8Vn3Bc6Hj5'; RUN_W='Kq7Zt9_Wm2-Rp4Lx8Vn3Bc6'; RUN_A='KqZtWmRpLxVnBcHj'
run_of() { # run_of <n> [alphabet] -> n characters cycled from the alphabet, which holds no placeholder word
  local s=""; while [ ${#s} -lt "$1" ]; do s+=${2:-$RUN}; done; printf '%s' "${s:0:$1}"
}
deny_as() { # deny_as <name> <label> <content>
  out=$(run Write "$3")
  if [[ "$(jq -r '.hookSpecificOutput.permissionDecisionReason // empty' <<<"$out")" == "ccm-guard: blocked a write containing $2. "* ]]; then pass=$((pass+1));
  else echo "FAIL $1: expected a deny naming $2, got: ${out:-<empty>}"; fail=$((fail+1)); fi
}
ANT="sk-ant""-api03-$(run_of 93 "$RUN_W")AA"
OAI_MARK="T3Blbk""FJ"
deny_as "Anthropic key in a string"           "an Anthropic API key" "const key = \"$ANT\";"
deny_as "Anthropic key as a Bearer header"    "an Anthropic API key" "headers: { Authorization: \"Bearer $ANT\" }"
deny_as "Anthropic key under apiKey: names the provider" "an Anthropic API key" "apiKey: \"$ANT\""
deny_as "Anthropic admin key"                 "an Anthropic admin API key" "ADMIN=sk-ant""-admin01-$(run_of 93 "$RUN_W")AA"
deny_as "OpenAI project key"                  "an OpenAI API key" "k = \"sk-proj""-$(run_of 74 "$RUN_W")$OAI_MARK$(run_of 74 "$RUN_W")\""
deny_as "OpenAI service-account key"          "an OpenAI API key" "sk-svcacct""-$(run_of 58 "$RUN_W")$OAI_MARK$(run_of 58 "$RUN_W")"
deny_as "OpenAI admin key"                    "an OpenAI API key" "sk-admin""-$(run_of 58)$OAI_MARK$(run_of 58)"
deny_as "OpenAI legacy key"                   "an OpenAI API key" "sk-""$(run_of 20)$OAI_MARK$(run_of 20)"
GH_FG="github_pat""_$(run_of 82 'Kq7Zt9_Wm2Rp4Lx8Vn3Bc6')"
deny_as "GitHub fine-grained token in .env"   "a GitHub fine-grained token" "GH_PAT=$GH_FG"
deny_as "GitHub fine-grained token in a string" "a GitHub fine-grained token" "const t = \"$GH_FG\";"
deny_as "GitLab personal access token"        "a GitLab personal access token" "GITLAB=glpat""-$(run_of 20 "$RUN_W")"
deny_as "Hugging Face token"                  "a Hugging Face access token" "hf = \"hf""_$(run_of 34 "$RUN_A")\""
deny_as "AWS temporary key ID (ASIA)"         "an AWS access key ID" "id = ASIA""$(run_of 16 'QRSTUVWXYZ234567')"
deny_as "AWS key ID (ABIA)"                   "an AWS access key ID" "id = ABIA""$(run_of 16 'QRSTUVWXYZ234567')"
deny_as "AWS key ID (ACCA)"                   "an AWS access key ID" "id = ACCA""$(run_of 16 'QRSTUVWXYZ234567')"
deny_as "AWS key ID (A3T)"                    "an AWS access key ID" "id = A3TX""$(run_of 16 'QRSTUVWXYZ234567')"
deny_as "Stripe restricted live key"          "a Stripe restricted key" "STRIPE=rk_live""_$(run_of 24)"
deny_as "SendGrid API key"                    "a SendGrid API key" "SENDGRID=SG.""$(run_of 22 "$RUN_W").$(run_of 43 "$RUN_W")"
deny_as "npm access token"                    "an npm access token" "//registry.npmjs.org/:_authToken=npm""_$(run_of 36)"
deny_as "PyPI upload token"                   "a PyPI upload token" "password = pypi-AgEIcHlw""aS5vcmc$(run_of 60 "$RUN_W")"
allow "sk-ant- placeholder"                   Write 'const key = "sk-ant-xxxxxxxx";'
allow "full-length Anthropic key of x's"      Write "sk-ant""-api03-$(run_of 93 x)AA"
allow "Anthropic key one character short"     Write "sk-ant""-api03-$(run_of 92 "$RUN_W")AA"
allow "sk-proj- without the OpenAI marker"    Write "sk-proj""-$(run_of 156 "$RUN_W")"
allow "short github_pat_ fragment"            Write 'see github_pat_11ABCDEFG in the docs'
allow "short glpat- fragment"                 Write "GITLAB=glpat""-$(run_of 19 "$RUN_W")"
allow "hf_ inside an identifier"              Write 'path = use_hf_hub_download(repo_id="org/model")'
allow "hf_ run holding a digit"               Write "hf""_$(run_of 34)"
allow "SG. in prose"                          Write 'Ask SG. Lee or the SG.Ops team about SG.v2 before Friday.'
allow "npm_ config variable"                  Write 'npm_config_cache=/tmp/npm-cache npm ci'
allow "Stripe restricted test key"            Write "rk_test""_$(run_of 24)"
allow "short pypi- fragment"                  Write 'token = "pypi-AgEI..."'
allow "ASIA in a region name"                 Write 'REGION = "ASIA_PACIFIC_SOUTHEAST_2"'

# The shapes of gap probe SS2 (0.20.0): each probe input, then each clause and regex branch the probe does not reach.
MIX='a1B2c3D4e5F6g7H8i9J0k1L2m3N4o5P6q7R8s9T0'; HEX='3f9a1c7e5b2d8046'; BECH='QPZRY9X8GF2TVDW0S3JN54KHCE6MUA7L'
while IFS='|' read -r n label tok; do
  deny_as "$n in a constructor" "$label" "const c = new Client(\"$tok\")"
  allow "$n one character short" Write "const c = new Client(\"${tok%?}\")"
done <<EOF_TOK
Groq key|a Groq API key|gsk_$(run_of 52 "$MIX")
OpenRouter key|an OpenRouter API key|sk-or-v1-$(run_of 64 "$HEX")
Shopify access token|a Shopify token|shpat_$(run_of 32 "$HEX")
Shopify custom app token|a Shopify token|shpca_$(run_of 32 "$HEX")
Shopify private app token|a Shopify token|shppa_$(run_of 32 "$HEX")
Shopify shared secret|a Shopify token|shpss_$(run_of 32 "$HEX")
DigitalOcean personal token|a DigitalOcean token|dop_v1_$(run_of 64 "$HEX")
DigitalOcean OAuth token|a DigitalOcean token|doo_v1_$(run_of 64 "$HEX")
DigitalOcean refresh token|a DigitalOcean token|dor_v1_$(run_of 64 "$HEX")
age key|an age secret key|AGE-SECRET-KEY-1$(run_of 58 "$BECH")
age post-quantum key|an age secret key|AGE-SECRET-KEY-PQ-1$(run_of 58 "$BECH")
EOF_TOK
deny_as "Stripe live key in a constructor" "a Stripe live secret key" "const c = new Client(\"sk_live""_$(run_of 24 "$MIX")\")"
b64url() { base64 | tr -d '\n=' | tr '+/' '-_'; }
jwt() { # jwt <payload> [signature] -> an HS256 token of that payload
  printf '%s.%s.%s' "$(printf '{"alg":"HS256","typ":"JWT"}' | b64url)" "$(printf '%s' "$1" | b64url)" "${2:-$(run_of 43 "$MIX")}"
}
SB='"iss":"supabase","ref":"qjzkwvxyabcdmnoprstu"'; SB_TIMES='"iat":1700000000,"exp":2000000000'
SB_SVC=$(jwt "{$SB,\"role\":\"service_role\",$SB_TIMES}")
SB_FIRST=$(jwt "{\"role\":\"service_role\",\"iss\":\"supabase\",$SB_TIMES}"); SB_ANON=$(jwt "{$SB,\"role\":\"anon\",$SB_TIMES}")
deny_as "Supabase service_role key, named"      "a Supabase service_role key" "SUPABASE_SERVICE_ROLE_KEY=$SB_SVC"
deny_as "Supabase service_role key, bare"       "a Supabase service_role key" "createClient(url, \"$SB_SVC\")"
deny_as "service_role key, the role claim first" "a Supabase service_role key" "k: $SB_FIRST"
LONG_AUD=$(printf 'Ab3%.0s' {1..70}); SB_LATE=$(jwt "{$SB,\"aud\":\"$LONG_AUD\",\"role\":\"service_role\",$SB_TIMES}")
deny_as "service_role key, the role claim past 200 characters of payload" "a Supabase service_role key" "k: $SB_LATE"
deny_as "service_role key, an indented payload" "a Supabase service_role key" "k: $(jwt "$(printf '{  \n    "role": "service_role",\n    "iss": "supabase"\n}')")"
allow "Supabase anon key"                       Write "createClient(url, \"$SB_ANON\")"
allow "Supabase CLI's local demo service_role key" Write \
  "SUPABASE_SERVICE_ROLE_KEY=$(jwt '{"iss":"supabase-demo","role":"service_role","exp":1983812996}' "EGIM96RAZx35lJzdJsyH""-qQwv8Hdp7fsn3W0YpN81IU")"
allow "Supabase self-hosting .env.example demo service_role key" Write \
  "SERVICE_ROLE_KEY=$(jwt "$(printf '{  \n    "role": "service_role",\n    "iss": "supabase-demo",\n    "iat": 1641769200,\n    "exp": 1799535600\n}')")"
pem64() { printf -- '-----BEGIN %s-----\n%s' "$1" "$2" | base64 | tr -d '\n'; } # pem64 <type> <body>
deny_as "kubeconfig client key"                 "a base64-encoded private key" \
  "    client-key-data: LS0tLS1CRUdJTiBS""U0EgUFJJVkFURSBLRVktLS0tLQpNSUlF$(run_of 60 "$MIX")"
deny_as "kubeconfig client key, PKCS#8 in JSON" "a base64-encoded private key" "\"client-key-data\": \"$(pem64 'PRIVATE KEY' "$(run_of 64)")\""
deny_as "kubeconfig client key behind its P-384 EC PARAMETERS block" "a base64-encoded private key" \
  "client-key-data: $(pem64 'EC PARAMETERS' "$(printf 'BgUrgQQAIg==\n-----END EC PARAMETERS-----\n-----BEGIN EC PRIVATE %s-----\n%s' KEY "$(run_of 64)")")"
deny_as "base64-encoded OpenSSH key"            "a base64-encoded private key" "key: $(pem64 'OPENSSH PRIVATE KEY' "$(run_of 64)")"
allow "kubeconfig client certificate"           Write "    client-certificate-data: LS0tLS1CRUdJTiBDRVJUSUZJQ0FURS0tLS0tCk1JSUM$(run_of 60 "$MIX")"
allow "PEM certificate"                         Write "$(printf -- '-----BEGIN CERTIFICATE-----\n%s\n-----END CERTIFICATE-----' "$(run_of 64)")"
allow "encoded private key header, no body"     Write "if strings.HasPrefix(v, \"$(pem64 'PRIVATE KEY' '')\") {"
PGP_BODY="$(run_of 64 "$MIX")"
deny_as "PGP private key block"                 "a private key block" "-----BEGIN PGP PRIVATE ""KEY BLOCK-----

$PGP_BODY"
allow "PGP public key block"                    Write "-----BEGIN PGP PUBLIC KEY BLOCK-----

$PGP_BODY"
AZ="$(run_of 86 "$MIX")=="
deny_as "Azure storage key in a connection string" "an Azure account key" "var c = \"DefaultEndpointsProtocol=https;AccountName=prod;AccountKey=$AZ;\";"
deny_as "Azure storage key under the az CLI's variable" "an Azure account key" "AZURE_STORAGE_KEY=$AZ"
deny_as "Azure storage key in a Terraform state" "an Azure account key" "\"primary_access_key\": \"$AZ\""
allow "Azurite's published key"                 Write \
  "AZURE: \"AccountName=devstoreaccount1;AccountKey=Eby8vdM02xNOcqFlqUwJPLlmEtlCDXJ1""OUzFT50uSRZ6IFsuFq2UVErCz4I6tq/K1SZFPTOtr/KBHBeksoGMGw==;\""
allow "the Cosmos DB emulator's published key"  Write \
  "AccountEndpoint=https://localhost:8081/;AccountKey=C2y6yDjf5/R+ob0N8A7Cgv30VRDJIWEHLM+4QDU5""DE2nQ9nDuVTqobD4b8mGGyPMbIZnqyMsEcaGQy67XIw/Jw==;"
allow "a lockfile's sha512 integrity"           Write "\"integrity\": \"sha512-$AZ\""

AWS_DOC="AKIA""IOSFODNN7EXAMPLE"                       # AWS's own documented example key
AWS_DOC2="AKIA""I44QH8DHBEXAMPLE"
allow "AWS doc key (EXAMPLE suffix)"     Write "aws_ref = \"$AWS_DOC\""
allow "second AWS doc key"               Write "k = \"$AWS_DOC2\""
allow ".env.example x-run"               Write "$(printf 'STRIPE_%s=sk_%s_%s' 'SECRET' 'test' 'xxxxxxxxxxxxxxxxxxxxxxxx')"
allow "changeme value"                   Write "$(printf 'API_%s=changeme_changeme_changeme_now' 'KEY')"
allow "your- value"                      Write "$(printf 'API_%s=your-api-key-goes-here-1234567890' 'KEY')"
allow "single repeated char"             Write "$(printf 'PASSWORD=%s' '00000000000000000000000000000000')"
allow "ghp_ of x's"                      Write "$(printf 'gh%s_xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx' 'p')"
# Harvest 2026-12-18: values a test or fixture file held, plainly fake, that the word list did not release.
allow "fixture word in a settings value" Write "$(printf "SECRET_%s = '%s'" 'KEY' 'unit-fixture-signing-value-abc')"
allow "fixture word in a .env value"     Write "$(printf 'APP_%s=demo-fixture-not-for-prod-67890' 'SECRET')"
allow "0123456789 run in a token"        Write "$(printf 'stub.answer("gh%s_installationTokenForLeakTest0123456789")' 's')"
deny  "fixture word in the name only"    "$(printf 'FIXTURE_%s=%s' 'SECRET' "$LONGVAL")"
deny  "0123456789 in an assigned value"  "$(printf 'PASS%s=Company0123456789ProdKeyX' 'WORD')"
deny  "EXAMPLE in the NAME only"         "$(printf 'EXAMPLE_%s = "%s"' 'TOKEN' "$LONGVAL")"
deny  "placeholder + real key together"  "a = \"$AWS_DOC\"; b = \"$AWS\""
deny  "base64 padding is not a name"     "$(printf 'PASSWORD=%s==' "$LONGVAL")"

DSN_PG="$(printf 'DATABASE_URL=postgres://admin:%s@db.internal:5432/app' 'Sup3rS3cretVal')"
DSN_MONGO="$(printf 'MONGO=mongodb+srv://svc:%s@cluster0.mongodb.net/db' 'Hunter2Hunter2')"
DSN_AMQP="$(printf 'AMQP_URL: amqps://rabbit:%s@mq:5671/' 'Pr0dRabbitPass')"
DSN_MYSQL="$(printf 'db_url = "mysql://root:%s@10.0.0.4/prod"' 'T3rraf0rmPass')"
DSN_HTTPS="$(printf 'FEED=https://svc:%s@api.example.com/feed' 'Gk39dkLwq2x')"
HOOK_URL="$(printf 'SLACK=https://hooks.slack.com/services/T01ABCD2EF/B09XYZ12345/%s' 'abcdefghijklmnopqrstuvwx')"
deny "postgres DSN"        "$DSN_PG"
deny "mongodb+srv DSN"     "$DSN_MONGO"
deny "amqps DSN in compose" "$DSN_AMQP"
deny "mysql DSN in tfvars" "$DSN_MYSQL"
deny "https basic-auth URL" "$DSN_HTTPS"
deny "Slack webhook URL"   "$HOOK_URL"
allow "DSN with \${VAR} password"  Write "$(printf 'DATABASE_URL=postgres://admin:${DB_PASS}@db/app')"
allow "DSN with a Helm template"   Write 'url: postgres://u:{{.Values.db.pass}}@db/app'
allow "DSN with a <password> template" Write "$(printf 'url: postgresql://app:%s@<host>:5432/app' '<password>')"
allow "DSN with an ERB template written without spaces" Write "$(printf 'DATABASE_URL=postgres://app:%s@db/app' "<%=ENV['DB_PW']%>")"
deny  "a < inside a real password"     "$(printf 'DATABASE_URL=postgres://admin:%s@db.internal:5432/app' 'Sup3r<S3cretVal')"
deny  "a <-led password that is no <name> template" "$(printf 'DATABASE_URL=postgres://admin:%s@db.internal:5432/app' '<Sup3rS3cretVal')"
deny  "0123456789 as a URL password"    "$(printf 'DATABASE_URL=postgres://app:%s@db.prod.internal/app' '0123456789')"
deny  "fixture word in the user name"   "$(printf 'postgres://%s:%s@db.prod.internal/app' 'fixtures' 'Xk29dLq0mZpQ')"
deny  "example word in the user name"   "$(printf 'mysql://%s:%s@db.prod.internal/app' 'example_svc' 'Xk29dLq0mZpQ')"
allow "DSN with no password"       Write 'REDIS_URL=redis://localhost:6379/0'
allow "DSN with an empty password" Write 'DATABASE_URL=postgres://admin:@db/app'
allow "port then a mail query"     Write 'see https://host.example.com:8080/mail?to=a@b.com'
allow "changeme DSN"               Write 'DATABASE_URL=postgres://user:changeme@localhost/db'
allow "webhook of x-runs"          Write "$(printf 'https://hooks.slack.com/services/T00000000/B00000000/%s' 'xxxxxxxxxxxxxxxxxxxxxxxx')"
# The webhook row ends at the token, so no text after it on the line can release a live one (0.20.0, gap probe SS3).
SVC="https://hooks.slack"".com/services"; LIVE_HOOK="$SVC/T0AB12CD3/B0EF45GH6/aZ9kQ2mN7pR4tV1wX8yB3cD5"; DOC_HOOK="$SVC/T00000000/B00000000/$(run_of 24 X)"
deny_as "live webhook, then a TODO comment"           "a Slack webhook URL" "url: $LIVE_HOOK # TODO rotate"
deny_as "live webhook, then a channel named #samples" "a Slack webhook URL" "{\"url\":\"$LIVE_HOOK\",\"channel\":\"#samples\"}"
deny_as "live webhook, then the documented placeholder" "a Slack webhook URL" "url: $LIVE_HOOK # was $DOC_HOOK"
deny_as "documented placeholder, then a live webhook" "a Slack webhook URL" "url: $DOC_HOOK # now $LIVE_HOOK"
deny_as "live webhook alone"                          "a Slack webhook URL" "url: $LIVE_HOOK"
allow "documented webhook placeholder"     Write "url: $DOC_HOOK"
allow "worded webhook placeholder"         Write "url: $SVC/T000/B000/your-webhook-token-here"
allow "webhook token ending EXAMPLE"       Write "url: ${LIVE_HOOK}EXAMPLE"
deny_as "live webhook, then -EXAMPLE after the token" "a Slack webhook URL" "url: $LIVE_HOOK-EXAMPLE"
# Well-known local-only defaults are neither production nor a leak: a default password at a loopback host passes.
# Either half changing (the host, the password) denies again.
allow "postgres default at localhost (.env.example)" Write "$(printf 'DATABASE_URL=postgres://postgres:%s@localhost:5432/app' 'postgres')"
allow "default password at 127.0.0.1"                Write "$(printf 'DATABASE_URL=postgres://user:%s@127.0.0.1/db' 'password')"
allow "mysql secret default at localhost, quoted"    Write "$(printf 'url: "mysql://root:%s@localhost:3306/app"' 'secret')"
allow "default password at localhost, end of text"   Write "$(printf 'postgres://postgres:%s@localhost' 'postgres')"
allow "mongodb default at host.docker.internal"      Write "$(printf 'MONGO=mongodb://admin:%s@host.docker.internal:27017' 'password')"
allow "default password at an IPv6 loopback"         Write "$(printf 'postgres://postgres:%s@[::1]:5432/app' 'postgres')"
allow "default password at 0.0.0.0"                  Write "$(printf 'redis://default:%s@0.0.0.0:6379' 'password')"
deny  "default password at a non-local host"         "$(printf 'DATABASE_URL=postgres://postgres:%s@db.internal:5432/app' 'postgres')"
deny  "default password at a host starting localhost" "$(printf 'postgres://postgres:%s@localhost.attacker.net/app' 'postgres')"
deny  "default password at a host starting 127.0.0.1" "$(printf 'postgres://postgres:%s@127.0.0.1.attacker.net/app' 'postgres')"
deny  "non-default secret at localhost"              "$(printf 'DATABASE_URL=postgres://admin:%s@localhost:5432/app' 'Sup3rS3cretVal')"
deny  "default word after a colon in a longer password" "$(printf 'postgres://admin:%s@localhost/app' 'Zk93fQ:password')"
# A URL's scheme and host are case-insensitive, so the URL row carries flag i: a loopback host in any letter case is released with a
#   default password, and a real password there, a host that only starts like one, or an upper-case scheme still denies.
allow "default password at LOCALHOST with a port"     Write "$(printf 'DATABASE_URL=postgres://postgres:%s@LOCALHOST:5432/app' 'postgres')"
allow "default password at LocalHost, end of text"    Write "$(printf 'postgres://postgres:%s@LocalHost' 'password')"
allow "default password at HOST.DOCKER.INTERNAL"      Write "$(printf 'MONGO=mongodb://admin:%s@HOST.DOCKER.INTERNAL:27017' 'password')"
allow "upper-case default password at LOCALHOST"      Write "$(printf 'postgres://postgres:%s@LOCALHOST/app' 'POSTGRES')"
allow "default password at [::1] without a port"      Write "$(printf 'postgres://postgres:%s@[::1]/app' 'postgres')"
deny  "non-default secret at LOCALHOST"               "$(printf 'DATABASE_URL=postgres://admin:%s@LOCALHOST:5432/app' 'Sup3rS3cretVal')"
deny  "non-default secret at [::1] with a port"       "$(printf 'DATABASE_URL=postgres://admin:%s@[::1]:5432/app' 'Sup3rS3cretVal')"
deny  "default password at a host starting LOCALHOST" "$(printf 'postgres://postgres:%s@LOCALHOST.attacker.net/app' 'postgres')"
deny  "default password at localhost.localdomain"     "$(printf 'postgres://postgres:%s@localhost.localdomain:5432/app' 'postgres')"
deny  "real credential behind an upper-case scheme"   "$(printf 'DATABASE_URL=POSTGRES://admin:%s@db.internal:5432/app' 'Sup3rS3cretVal')"
# The pattern greps run under a fixed UTF-8 locale (hooks/patterns.sh pat_pin), so the user's locale does not change what -i folds.
locale_run() { # locale_run <locale> <content> -> hook stdout, the hook run under LC_ALL=<locale>
  jq -cn --arg c "$2" '{tool_name:"Write", tool_input:{file_path:"/tmp/x.txt", content:$c}}' | LC_ALL=$1 bash "$HOOK"
}
if printf '\305\277' | LC_ALL=C.UTF-8 grep -qx . 2>/dev/null; then
  out=$(locale_run C "$(printf '\305\277ecret=%s' "$LONGVAL")")
  if grep -q '"permissionDecision":"deny"' <<<"$out"; then pass=$((pass+1));
  else echo "FAIL U+017F in an assigned name under a user locale of C: expected deny, got: ${out:-<empty>}"; fail=$((fail+1)); fi
else
  echo "NOT exercised: no C.UTF-8 locale here, so the greps keep the caller's locale (U+017F under a user locale of C)"
fi
if locale -a 2>/dev/null | grep -qiE '^tr_TR\.utf-?8$'; then
  out=$(locale_run tr_TR.UTF-8 "$(printf 'REDIS_URL=REDIS://admin:%s@db.internal:6379' 'Sup3rS3cretVal')")
  if grep -q '"permissionDecision":"deny"' <<<"$out"; then pass=$((pass+1));
  else echo "FAIL REDIS:// credential under tr_TR.UTF-8: expected deny, got: ${out:-<empty>}"; fail=$((fail+1)); fi
  out=$(locale_run tr_TR.UTF-8 "$(printf 'MONGO=mongodb://admin:%s@HOST.DOCKER.INTERNAL:27017' 'password')")
  if [[ -z "$out" ]]; then pass=$((pass+1));
  else echo "FAIL default password at HOST.DOCKER.INTERNAL under tr_TR.UTF-8: expected silence, got: $out"; fail=$((fail+1)); fi
else
  echo "NOT exercised: no tr_TR.UTF-8 locale here (the Turkish I/i fold cases)"
fi
allow "ssh remote, not a DSN"      Write 'git clone git@github.com:org/repo.git'

out=$(printf 'not json' | bash "$HOOK"); rc=$?
if [[ $rc -eq 0 && -z "$out" ]]; then pass=$((pass+1));
else echo "FAIL fail-open: rc=$rc out=$out"; fail=$((fail+1)); fi

out=$(jq -cn --arg s "$AWS" '{tool_name:"Edit", tool_input:{file_path:"/tmp/x", old_string:"a", new_string:$s}}' | bash "$HOOK")
if grep -q '"permissionDecision":"deny"' <<<"$out"; then pass=$((pass+1));
else echo "FAIL edit-shape: expected deny, got: ${out:-<empty>}"; fail=$((fail+1)); fi

nb_run() { # nb_run <new_source> [edit_mode] -> hook stdout; the host requires new_source on a delete too, and ignores it there
  jq -cn --arg s "$1" --arg m "${2-}" \
    '{tool_name:"NotebookEdit", tool_input:({notebook_path:"/tmp/n.ipynb", cell_id:"c1", new_source:$s}
      + if $m == "" then {} else {edit_mode:$m} end)}' | bash "$HOOK"
}
nb_allow() { # nb_allow <name> <new_source> [edit_mode]
  local n=$1; shift
  out=$(nb_run "$@")
  if [[ -z "$out" ]]; then pass=$((pass+1));
  else echo "FAIL $n: expected silence, got: $out"; fail=$((fail+1)); fi
}
out=$(nb_run "key = '$AWS'")
if grep -q '"permissionDecision":"deny"' <<<"$out" && grep -qF '(file: /tmp/n.ipynb)' <<<"$out"; then pass=$((pass+1));
else echo "FAIL notebook cell, real AKIA: expected deny naming /tmp/n.ipynb, got: ${out:-<empty>}"; fail=$((fail+1)); fi
nb_allow "notebook cell, AWS doc key"          "key = '$AWS_DOC'"
nb_allow "notebook cell, no secret"            'import pandas as pd'
nb_allow "notebook cell delete repeating the old key"  "key = '$AWS'" delete
out=$(jq -cn --arg s "key = '$AWS'" '{tool_name:"Write", tool_input:{file_path:"/tmp/x.py", content:"print(1)", new_source:$s}}' | bash "$HOOK")
if [[ -z "$out" ]]; then pass=$((pass+1));
else echo "FAIL Write with a stray key-bearing new_source: expected silence, got: $out"; fail=$((fail+1)); fi
out=$(jq -cn --arg s "key = '$AWS'" '{tool_name:"Write", tool_input:{file_path:"/tmp/x.py", content:$s, new_source:["x"]}}' | bash "$HOOK")
if grep -q '"permissionDecision":"deny"' <<<"$out"; then pass=$((pass+1));
else echo "FAIL Write key beside an array new_source: expected deny, got: ${out:-<empty>}"; fail=$((fail+1)); fi

unset CLAUDE_PROJECT_DIR
REPO=$(mktemp -d); trap 'rm -rf "$REPO"' EXIT
git -C "$REPO" init -q 2>/dev/null; mkdir -p "$REPO/app/sub"
bash_run() { # bash_run <command> [env...] -> hook stdout
  local c=$1; shift
  jq -cn --arg c "$c" --arg d "$REPO/app/sub" \
    '{tool_name:"Bash", cwd:$d, tool_input:{command:$c}}' | env "$@" bash "$HOOK"
}
bash_deny() { # bash_deny <name> <command> [expected file]
  out=$(bash_run "$2")
  if grep -q '"permissionDecision":"deny"' <<<"$out" && grep -qF "(file: ${3:-})" <<<"$out" \
     && grep -qF 'CC_SECRET_SCAN=off' <<<"$out"; then pass=$((pass+1));
  else echo "FAIL $1: expected deny naming ${3:-a file} and the off switch, got: ${out:-<empty>}"; fail=$((fail+1)); fi
}
bash_allow() { # bash_allow <name> <command> [env...]
  local n=$1; shift
  out=$(bash_run "$@")
  if [[ -z "$out" ]]; then pass=$((pass+1));
  else echo "FAIL $n: expected silence, got: $out"; fail=$((fail+1)); fi
}
php_heredoc() { # php_heredoc <aws key> -> a `cat > config/aws.php <<'PHP'` command
  printf "cat > config/aws.php <<'PHP'\n<?php\nreturn [\n    'key' => '%s',\n    'region' => env('AWS_REGION'),\n];\nPHP" "$1"
}
STRIPE_REAL="sk_live""_$LONGVAL"
STRIPE_FAKE="sk_live""_xxxxxxxxxxxxxxxxxxxxxxxx"
bash_deny  "heredoc cat > config/aws.php, real AKIA"  "$(php_heredoc "$AWS")" config/aws.php
bash_allow "heredoc cat > config/aws.php, doc key"    "$(php_heredoc "$AWS_DOC")"
bash_deny  "echo >> .env.example, real sk_live"       "echo \"STRIPE_SECRET=$STRIPE_REAL\" >> .env.example" .env.example
bash_allow "echo >> .env.example, placeholder"        "echo \"STRIPE_SECRET=$STRIPE_FAKE\" >> .env.example"
bash_allow "curl -H bearer, no write target"          "curl -H \"Authorization: Bearer $GH\" https://x"
bash_allow "PHP -> and => in a body, no secret"       "$(printf "cat > app/Svc.php <<'PHP'\n<?php\n\$this->client->post(\$url, ['json' => \$body]);\n\$map = fn(\$x) => \$x->id;\nPHP")"
bash_allow "CC_SECRET_SCAN=off"                       "$(php_heredoc "$AWS")" CC_SECRET_SCAN=off
bash_deny  "heredoc | tee -a"                         "$(printf "cat <<'EOF' | tee -a deploy.env\nK=%s\nEOF" "$AWS")" deploy.env
bash_deny  "printf > file"                            "printf '%s\\n' '$GH' > token.txt" token.txt
bash_deny  "second heredoc names ITS file"            "$(printf "cat > a.txt <<'A'\nclean\nA\ncat > b.php <<'B'\nk = '%s'\nB" "$AWS")" b.php
bash_allow "heredoc to stdout only"                   "$(printf "cat <<'EOF'\n%s\nEOF" "$AWS")"
bash_allow "echo of a \$VAR into .env"                'echo "API_KEY=$API_KEY" >> .env'
# A Higgsfield signed upload URL: the redaction mod left it in a media_upload result (0.16.0 to 0.18.0); written to a file it still denies.
HF_URL="https://upload.higgsfield.ai/user_2abc/0b7e.png?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=ASIA""QRSTUVWXYZ234567%2F20261029%2Feu-north-1%2Fs3%2Faws4_request&X-Amz-Security-Token=IQoJb3JpZ2lu""X2VjEKz7aCmV1LW5vcnRoLTEiRzBF&X-Amz-Signature=9f86d081"
deny_as    "Higgsfield upload URL written to a file" "an AWS access key ID" "UPLOAD_URL=$HF_URL"
bash_deny  "Higgsfield upload URL echoed into a log"  "echo '$HF_URL' >> upload.log" upload.log
bash_allow "the curl PUT a Higgsfield upload runs"    "curl -X PUT -H 'Content-Type: image/png' --data-binary @hero.png '$HF_URL'"
key_case() { # key_case <name> allow|deny <path under $REPO> <content> [<cwd under $REPO>]: a Write, payload cwd $REPO or the one given
  out=$(jq -cn --arg f "$REPO/$3" --arg c "$4" --arg d "$REPO/${5:-}" '{tool_name:"Write", cwd:$d, tool_input:{file_path:$f, content:$c}}' | bash "$HOOK")
  case "$2:$out" in allow:) pass=$((pass+1)) ;; deny:*'"permissionDecision":"deny"'*) pass=$((pass+1)) ;; *) echo "FAIL $1: expected $2, got: ${out:-<empty>}"; fail=$((fail+1)) ;; esac
}
PKEY_END='-----END RSA PRIVATE KEY-----'
key_case "a test file's key of one repeated character" allow tests/auth.test.ts "const key = \"$PKEY\\n$(run_of 200 A)\\n$PKEY_END\";"
key_case "a task card naming the header in prose" allow .cc-artifacts/taskmaster/tasks/01-card.md "The guard denies \`$PKEY\` in a write; the test below must not."
key_case "a test file's key with a real-looking body" deny tests/auth.test.ts "$(printf 'const key = "%s\\n%s";' "$PKEY" "$(run_of 128)")"
key_case "a test file's key in a JSON string of Python source" deny tests/test_gcp.py "$(printf "k = '{\"private_key\": \"%s%s%s%s%s\"}'" "$PKEY" '\\n' "$(run_of 64)" '\\n' "$PKEY_END")"
key_case "a test file's header beside long names and a path" allow tests/KeyTest.java "$(printf '"%s";\n%s' "$PKEY" 'assertThatThrownBy(() -> load("src/test/resources/fixtures/keys/rsa.pem")).isInstanceOf(IllegalArgumentException.class).hasMessageContaining("x");')"
bash_allow "heredoc of a bodiless fixture key into tests/fixtures" "$(printf "cat > tests/fixtures/key.pem <<'EOF'\n%s\n%s\nEOF" "$PKEY" "$PKEY_END")"
git init -q "$REPO/fixtures/app" 2>/dev/null
key_case "a bodiless header in a project that sits under a fixtures/ directory" deny fixtures/app/src/key.ts "$PKEY" fixtures/app
out=$(jq -cn --arg f "$REPO/src/keys.ts" --arg c "$PKEY" --arg d "$REPO" '{tool_name:"Write", cwd:$d, tool_input:{file_path:$f, content:$c}}' | bash "$HOOK")
case "$(jq -r '.hookSpecificOutput.permissionDecisionReason // empty' <<<"$out")" in
  *"by name; a private key header passes only in a test or fixture path "*) pass=$((pass+1)) ;;
  *) echo "FAIL a key header's deny names the test-path way through, not EXAMPLE: got: ${out:-<empty>}"; fail=$((fail+1)) ;;
esac
marker_deny() { # marker_deny <name> <command> <expected file>
  out=$(bash_run "$2")
  if grep -q '"permissionDecision":"deny"' <<<"$out" && grep -qF "redaction marker [REDACTED:…] to $3." <<<"$out" \
     && grep -qF '. That would replace the real secret on disk: leave the value out, or edit only the lines around it with the Edit tool. CC_SECRET_PROMPT=off, set by the user, allows it and also turns prompt masking off.' <<<"$out"; then pass=$((pass+1));
  else echo "FAIL $1: expected the marker deny naming $3 and CC_SECRET_PROMPT=off, got: ${out:-<empty>}"; fail=$((fail+1)); fi
}
MASKED='STRIPE_SECRET=[REDACTED:a Stripe live secret key]'
marker_deny "redaction marker written back through a heredoc" "$(printf "cat > .env.example <<'EOF'\n%s\nEOF" "$MASKED")" .env.example
marker_deny "redaction marker appended with echo >>"          "echo '$MASKED' >> .env.example" .env.example
bash_allow  "redaction marker in a command that writes no file" "grep -rn '[REDACTED:' storage/logs"
bash_allow  "redaction marker in a heredoc to stdout only"    "$(printf "cat <<'EOF'\n%s\nEOF" "$MASKED")"
bash_allow  "redaction marker written with CC_SECRET_PROMPT=off" "echo '$MASKED' >> notes.txt" CC_SECRET_PROMPT=off
bash_allow  "redaction marker written with CC_SECRET_PROMPT=False" "echo '$MASKED' >> notes.txt" CC_SECRET_PROMPT=False
bash_allow  "redaction marker written with CC_SECRET_PROMPT=0" "echo '$MASKED' >> notes.txt" CC_SECRET_PROMPT=0
bash_allow  "redaction marker written with cc_secret_prompt off in /config" "echo '$MASKED' >> notes.txt" CLAUDE_PLUGIN_OPTION_CC_SECRET_PROMPT=false
# The file tools: until 0.19.0 the redaction mod refused these; scan.sh holds the same refusal now (Code Mode loads no tool.call mod).
file_marker() { # file_marker <name> <tool> <json tool_input> deny|allow [env...]
  local n=$1 t=$2 ti=$3 want=$4; shift 4
  out=$(jq -cn --arg t "$t" --argjson ti "$ti" '{tool_name:$t, tool_input:$ti}' | env "$@" bash "$HOOK")
  if [ "$want" = allow ]; then [ -z "$out" ] && pass=$((pass+1)) || { echo "FAIL $n: expected silence, got: $out"; fail=$((fail+1)); }
  elif grep -q '"permissionDecision":"deny"' <<<"$out" && grep -qF 'writes the redaction marker [REDACTED:…]' <<<"$out" \
     && grep -qF 'ask the user: CC_SECRET_PROMPT=off, set by the user, allows it and also turns prompt masking off.' <<<"$out"; then pass=$((pass+1))
  else echo "FAIL $n: expected the marker deny, got: ${out:-<empty>}"; fail=$((fail+1)); fi
}
file_marker "Write of the marker"     Write "$(jq -cn --arg c "$MASKED" '{file_path:"/tmp/.env", content:$c}')" deny
file_marker "Edit of the marker"      Edit  "$(jq -cn --arg c "$MASKED" '{file_path:"/tmp/.env", old_string:"x", new_string:$c}')" deny
file_marker "MultiEdit of the marker" MultiEdit "$(jq -cn --arg c "$MASKED" '{file_path:"/tmp/.env", edits:[{old_string:"x", new_string:"y"}, {old_string:"z", new_string:$c}]}')" deny
file_marker "NotebookEdit of the marker" NotebookEdit "$(jq -cn --arg c "$MASKED" '{notebook_path:"/tmp/n.ipynb", new_source:$c}')" deny
file_marker "Write of the marker under CC_SECRET_PROMPT=off" Write "$(jq -cn --arg c "$MASKED" '{file_path:"/tmp/.env", content:$c}')" allow CC_SECRET_PROMPT=off
file_marker "Write of the marker under CC_SECRET_PROMPT=no, off to redact.ts too" Write "$(jq -cn --arg c "$MASKED" '{file_path:"/tmp/.env", content:$c}')" allow CC_SECRET_PROMPT=no
file_marker "Write of the marker under CC_SECRET_PROMPT=nope, no off word, still denies" Write "$(jq -cn --arg c "$MASKED" '{file_path:"/tmp/.env", content:$c}')" deny CC_SECRET_PROMPT=nope
file_marker "Write of the marker under the retired CC_SECRET_REDACT=off still denies" Write "$(jq -cn --arg c "$MASKED" '{file_path:"/tmp/.env", content:$c}')" deny CC_SECRET_REDACT=off
file_marker "Write of a REDACTED word without the bracket" Write '{"file_path":"/tmp/a.md","content":"The log line reads REDACTED here."}' allow
if [ -z "$(find "$REPO" \( -name .claude -o -name .cc-artifacts \) 2>/dev/null)" ]; then pass=$((pass+1));
else echo "FAIL no state: a .claude/ or .cc-artifacts/ dir appeared under $REPO"; fail=$((fail+1)); fi

# The PostToolUse lane (bash-write-effects): a secret a python run wrote warns as a Write of it is denied, never as a deny; the first
# call in a repo only sets the marker; a run that wrote nothing, a placeholder, and a file an Edit changed between two Bash calls stay silent.
E=$(mktemp -d); trap 'rm -rf "$REPO" "$E"' EXIT
git -C "$E" init -q 2>/dev/null; mkdir -p "$E/app" "$E/data"
post() { # post <tool> <json tool_input> [event] [session] — the PostToolUse payload, cwd $E, session sess
  jq -cn --arg t "$1" --argjson i "$2" --arg d "$E" --arg e "${3:-PostToolUse}" --arg s "${4:-sess}" \
    '{hook_event_name:$e, session_id:$s, tool_name:$t, cwd:$d, tool_input:$i}' \
    | CLAUDE_PLUGIN_DATA="$E/data" bash "$HOOK"
}
pyrun() { # pyrun <python source> [event] [session] — runs it in $E as the Bash tool would, then the PostToolUse lane
  local c="python3 - <<'PY'
$1
PY"
  (cd "$E" && bash -c "$c") >/dev/null 2>&1
  post Bash "$(jq -cn --arg c "$c" '{command:$c}')" "${2:-PostToolUse}" "${3:-sess}"
}
post_case() { # post_case <name> <ok: 0 or 1> <out>
  if [[ $2 -eq 1 ]]; then pass=$((pass+1)); else echo "FAIL post lane, $1: got: ${3:-<empty>}"; fail=$((fail+1)); fi
}
if command -v python3 >/dev/null 2>&1; then
  out=$(pyrun "open('app/first.py', 'w').write('k = \"$AWS\"\n')")
  ok=0; [[ -z "$out" && -f "$E/app/first.py" && -n "$(find "$E/data" -name bash-effects-scan.mark)" ]] && ok=1
  post_case "the first call in a repo is silent and sets the marker" $ok "$out"
  out=$(pyrun "open('app/creds.py', 'w').write('k = \"$AWS\"\n')")
  pre=$(run Write "k = \"$AWS\"")
  label=$(jq -r '.hookSpecificOutput.permissionDecisionReason // empty' <<<"$pre" | sed -n 's/.*blocked a write containing \(.*\)\. Put the value.*/\1/p')
  ok=0; [[ -n "$label" ]] && [[ "$(jq -r '.hookSpecificOutput.additionalContext // empty' <<<"$out")" == "ccm-guard: a Bash command just wrote what looks like a secret to disk:
- app/creds.py: $label
Move each value to where this repo keeps its secrets (no such place yet: ask the user which) before it is committed. Only a value you know is fake, such as a test fixture's, may end in EXAMPLE or use a placeholder word; if unsure, ask the user. CC_SECRET_SCAN=off turns this check off." ]] \
    && ! grep -q permissionDecision <<<"$out" && ok=1
  post_case "a python write warns with the label a Write of it is denied on, never denying" $ok "$out"
  out=$(post Bash '{"command":"python3 -c '"'"'print(1)'"'"'"}')
  ok=0; [[ -z "$out" ]] && ok=1; post_case "a python run that wrote nothing is silent" $ok "$out"
  out=$(pyrun "open('app/doc.py', 'w').write('k = \"$AWS_DOC\"\n')")
  ok=0; [[ -z "$out" ]] && ok=1; post_case "a placeholder a python run wrote is silent" $ok "$out"
  out=$(pyrun "import os; os.makedirs('tests/fixtures'); open('tests/fixtures/key.pem', 'w').write('$PKEY\n$PKEY_END\n')")
  ok=0; [[ -z "$out" ]] && ok=1; post_case "a bodiless fixture key a python run wrote into tests/fixtures is silent" $ok "$out"
  out=$(pyrun "open('app/key.pem', 'w').write('$PKEY\n')")
  ok=0; [[ "$(jq -r '.hookSpecificOutput.additionalContext // empty' <<<"$out")" == *"- app/key.pem: a private key block"*"placeholder word; if unsure, ask the user; a private key header passes only in a test or fixture path "* ]] && ok=1
  post_case "a key header a python run wrote outside a test path warns with the test-path way through" $ok "$out"
  printf 'k = "%s"\n' "$GH" > "$E/app/edited.py"
  post Edit "$(jq -cn --arg f "$E/app/edited.py" '{file_path:$f, old_string:"a", new_string:"b"}')" >/dev/null
  out=$(pyrun "open('app/clean.py', 'w').write('x = 1\n')")
  ok=0; [[ -z "$out" ]] && ok=1; post_case "a file an Edit changed between two Bash calls is not read again" $ok "$out"
  out=$(pyrun "open('app/failed.py', 'w').write('k = \"$AWS\"\n')
raise SystemExit(1)" PostToolUseFailure)
  ok=0; jq -e '.hookSpecificOutput.hookEventName == "PostToolUseFailure" and (.hookSpecificOutput.additionalContext | contains("app/failed.py"))' \
    <<<"$out" >/dev/null 2>&1 && ok=1
  post_case "a failed python run (PostToolUseFailure) warns in that event's envelope" $ok "$out"
  ok=0; jq -e '[.hooks.PostToolUseFailure[] | select(.matcher == "Bash") | .hooks[].command] | any(test("hooks/scan.sh"))' \
    "$(dirname "$HOOK")/hooks.json" >/dev/null 2>&1 && ok=1
  post_case "scan.sh is registered on PostToolUseFailure for Bash" $ok "$(jq -c '.hooks.PostToolUseFailure' "$(dirname "$HOOK")/hooks.json")"
  mkdir -p "$E/.claude" && printf '{}\n' > "$E/.claude/settings.json" && git -C "$E" add .claude/settings.json \
    && git -C "$E" -c user.name=t -c user.email=t@example.invalid -c commit.gpgsign=false commit -qm settings >/dev/null 2>&1
  post Bash '{"command":"ls"}' >/dev/null
  out=$(pyrun "open('.claude/settings.json', 'w').write('{\"env\": {\"AWS_ACCESS_KEY_ID\": \"$AWS\"}}\n')")
  ok=0; grep -qF -- '- .claude/settings.json: ' <<<"$(jq -r '.hookSpecificOutput.additionalContext // empty' <<<"$out")" && ok=1
  post_case "a python write into a tracked .claude/settings.json warns" $ok "$out"
  mkdir -p "$E/.claude/sibling" && printf '*\n' > "$E/.claude/sibling/.gitignore" \
    && printf 'k = "%s"\n' "$AWS" > "$E/.claude/sibling/state.json"
  out=$(pyrun "open('app/clean2.py', 'w').write('x = 2\n')")
  ok=0; [[ -z "$out" ]] && ok=1; post_case "a sibling plugin's state under a *-ignored .claude/<plugin>/ dir is silent" $ok "$out"
  out=$(pyrun "open('app/other.py', 'w').write('k = \"$AWS\"\n')" PostToolUse other-session)
  ok=0; [[ -z "$out" ]] && ok=1; post_case "a marker another session dated reads nothing" $ok "$out"
else
  echo "SKIP post lane: python3 not available"
fi

PAT="$(dirname "$HOOK")/patterns.tsv"
PH=$(mktemp -d); trap 'rm -rf "$REPO" "$PH"' EXIT
cp "$HOOK" "$PH/scan.sh"
WRITE_CLEAN=$(jq -cn '{tool_name:"Write", tool_input:{file_path:"/tmp/x.txt", content:"const x = 1;"}}')
BASH_WRITE=$(jq -cn '{tool_name:"Bash", cwd:"/tmp", tool_input:{command:"echo hello > notes.txt"}}')
BASH_READ=$(jq -cn '{tool_name:"Bash", cwd:"/tmp", tool_input:{command:"ls -la && git status"}}')
pat_case() { # pat_case <name> deny|allow <payload> <reason text> [env...] — runs the hook copy in $PH; prints "ok <name>" on a pass
  local n=$1 want=$2 p=$3 x=$4 ok=0; shift 4
  out=$(printf '%s' "$p" | env "$@" bash "$PH/scan.sh")
  case $want in
    allow) [[ -z "$out" ]] && ok=1 ;;
    deny) grep -q '"permissionDecision":"deny"' <<<"$out" && grep -qF "ccm-guard: blocked this write because the pattern file $PH/patterns.tsv is unusable" <<<"$out" \
            && grep -qF "($x" <<<"$out" && grep -qF 'CC_SECRET_SCAN=off' <<<"$out" && ok=1 ;;
  esac
  if [[ $ok -eq 1 ]]; then pass=$((pass+1)); echo "ok $n";
  else echo "FAIL $n: expected $want naming $PH/patterns.tsv and \"$x\", got: ${out:-<empty>}"; fail=$((fail+1)); fi
}
pat_case "a missing hooks/patterns.sh, the reader, denies a clean Write" deny "$WRITE_CLEAN" "hooks/patterns.sh is missing"
cp "$(dirname "$HOOK")/patterns.sh" "$PH/"
pat_case "missing patterns file denies a clean Write" deny "$WRITE_CLEAN" "missing or unreadable"
pat_case "missing patterns file denies a Bash write"  deny "$BASH_WRITE"  "missing or unreadable"
pat_case "missing patterns file passes a Bash command that writes no file" allow "$BASH_READ" ""
pat_case "missing patterns file passes under CC_SECRET_SCAN=off" allow "$WRITE_CLEAN" "" CC_SECRET_SCAN=off
T=$'\t'; LAST=$(( $(wc -l < "$PAT") + 1 ))
for bad in "3 fields|has 3 fields|secret${T}x${T}-" "unknown kind|has kind|secrets${T}x${T}-${T}abc" \
           "unknown flag|has flags|secret${T}x${T}I${T}abc" "empty pattern|has an empty|secret${T}x${T}-${T}" \
           "dialect [[:class:]]|uses|secret${T}x${T}-${T}a[[:digit:]]b" "dialect [:class:] later in a bracket|uses|secret${T}x${T}-${T}[^@[:space:]]+" \
           "dialect [[.|uses|secret${T}x${T}-${T}a[[.-.]]b" "dialect [[=|uses|secret${T}x${T}-${T}a[[=e=]]b" \
           "dialect backreference|uses|secret${T}x${T}-${T}(ab)\\1" "dialect lookahead|uses|secret${T}x${T}-${T}ab(?=cd)" \
           "escape \\d|escapes a character|secret${T}x${T}-${T}xapp-\\d-[A-Z0-9]+-\\d+-[a-z0-9]+" \
           "trailing space|has a pattern that starts or ends with a space|secret${T}x${T}-${T}abc "; do
  IFS='|' read -r label frag row <<<"$bad"
  { cat "$PAT"; printf '%s\n' "$row"; } > "$PH/patterns.tsv"
  pat_case "malformed patterns file denies: $label" deny "$WRITE_CLEAN" "line $LAST $frag"
done
grep -v "^secret$T" "$PAT" > "$PH/patterns.tsv"
pat_case "malformed patterns file denies: no secret row" deny "$WRITE_CLEAN" "no secret row"
SL=$(grep -n "^secret${T}a Stripe live secret key${T}" "$PAT" | cut -d: -f1)
sed "${SL}s/\\]{24,}\$/{24,}/" "$PAT" > "$PH/patterns.tsv"
pat_case "malformed patterns file denies: a row that compiles only when joined to the next" deny "$WRITE_CLEAN" \
  "line $SL has a pattern grep -E cannot compile"
sed 's/$/\r/' "$PAT" > "$PH/patterns.tsv"
pat_case "malformed patterns file denies: CRLF line endings" deny "$WRITE_CLEAN" "line 1 carries a carriage return"
PW=$(grep -n "^placeholder${T}a placeholder word" "$PAT" | cut -d: -f1)
sed "${PW}s/\$/|/" "$PAT" > "$PH/patterns.tsv"
pat_case "malformed patterns file denies: a placeholder row matching the empty string" deny "$WRITE_CLEAN" \
  "line $PW has a pattern that matches the empty string"
sed "${PW}s/\$/|.../" "$PAT" > "$PH/patterns.tsv"
pat_case "malformed patterns file denies: a placeholder row ending |..." deny "$WRITE_CLEAN" \
  "line $PW: a placeholder row matches a secret-shaped value"
sed "${PW}s/\$/|\\\\b/" "$PAT" > "$PH/patterns.tsv"
pat_case "malformed patterns file denies: a placeholder row ending |\\b" deny "$WRITE_CLEAN" "line $PW escapes a character"

echo "secret-scan hook tests: $pass passed, $fail failed"
exit $((fail > 0))
