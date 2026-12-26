---
name: secret-scanning
description: Use when a secret may be entering the codebase (writing config or .env, wiring an API client, pasting an API key, token or hardcoded credential). Or reviewing a diff for leaked credentials. Or when this plugin's write guard denied a write and the fixture escape is needed.
---

# Secret scanning

## What the guard blocks

The hook denies a write when the incoming text matches a **high-confidence** provider
pattern — chosen so real secrets trip it and placeholders do not. It sees the `Write`/
`Edit` family and `Bash`: a heredoc body or `echo`/`printf` arguments whose
pipeline writes a file (`cat > f <<EOF`, `cat <<EOF | tee f`, `echo "K=…" >> .env.example`),
denied with the same patterns and the same placeholder escape. The source of both is the
plugin's `parts/secret-scanning/hooks/patterns.tsv`; the list below restates its rows by hand (nothing checks the two
agree, so the file wins), and when that file is missing or malformed the guard denies every write it would scan, naming the file:

- **AWS access key ID** — `AKIA`/`ASIA`/`ABIA`/`ACCA` (or `A3T` + one) + 16 uppercase letters or digits.
- **Private key block** — `-----BEGIN … PRIVATE KEY-----`, PGP's `… PRIVATE KEY BLOCK-----` included.
- **Base64-encoded private key** — either block encoded, as a kubeconfig's `client-key-data` holds it. A certificate passes.
- **GitHub token** — `ghp_`/`gho_`/`ghu_`/`ghs_`/`ghr_` + 36+ chars.
- **Slack token** — `xoxb-`/`xoxp-`/`xoxa-`/`xoxr-`/`xoxs-` + body.
- **Google API key** — `AIza` + 35 chars.
- **Stripe live secret** — `sk_live_` + 24+ chars; a restricted `rk_live_` key + 10+.
- **Other provider tokens**, at the lengths gitleaks' default rules give — Anthropic `sk-ant-api03-`/
  `sk-ant-admin01-`, OpenAI `sk-proj-`/`sk-svcacct-`/`sk-admin-` holding `T3BlbkFJ`,
  GitHub fine-grained `github_pat_`, GitLab `glpat-`, Hugging Face `hf_`, SendGrid `SG.`,
  npm `npm_`, PyPI `pypi-AgEI…`, Shopify `shpat_`/`shpca_`/`shppa_`/`shpss_`, DigitalOcean `dop_v1_`/`doo_v1_`/`dor_v1_`,
  age `AGE-SECRET-KEY-1` (and `…-PQ-1`). Not in gitleaks: Groq `gsk_`, OpenRouter `sk-or-v1-`.
  Test-mode Stripe keys and anything shorter pass.
- **Supabase `service_role` key** — a JWT whose payload holds the value `service_role`, under any name or none. The anon key passes.
- **Azure account key** — 86 base64 characters and `==` after a name ending in `account`, `storage` or `access` + `key`
  (`AccountKey=`, `AZURE_STORAGE_KEY=`).
- **Credential in a URL** — a `postgres://`/`postgresql://`, `mysql://`, `mongodb://` (plus
  `+srv`), `redis://`/`rediss://`, `amqp://`/`amqps://` or `http://`/`https://` scheme whose authority carries inline userinfo with a
  password of 6+ characters. A `${VAR}` or `{{ … }}` password is the correct shape and
  passes, as do a whole `<…>` template such as `<password>` or ERB's `<%=ENV['PW']%>` (`<` is not legal there unencoded; a `<` that opens a longer password denies) and a scheme outside that list. So does a well-known local-dev default: the password `password`,
  `postgres`, `secret`, `docker`, `laravel` or `mariadb` at `localhost`, `127.0.0.1`, `0.0.0.0`, `[::1]` or `host.docker.internal`
  (any other host or password denies; `patterns.tsv` holds the list).
- **Slack webhook URL** — a token of 16 or more letters or digits after `hooks.slack.com/services/T…/B…/`.
- **Assigned secret literal** — `api_key`/`secret`/`token`/`passwd`/`password` set
  to a 24+ char base64-ish value. Matched **case-insensitively**, and the key name
  may carry up to twelve `_`- or `-`-separated suffixes of 1-64 characters after the
  keyword: `AWS_SECRET_ACCESS_KEY=…` matches on `SECRET`, even though `SECRET` is not
  the word adjacent to the `=` (the bound keeps the match linear in JavaScript).

It deliberately does **not** flag values below the length floor, which is what
carries most placeholders (`sk_live_xxx`, `your-token-here` — too short to match).
Two things that sentence does not cover, both verified by running the hook:

- **A matched value that announces itself as fake is RELEASED.** The test reads the
  VALUE, never the variable name or a URL's user name: it ends in `EXAMPLE` (so AWS's own documentation key
  `AKIAIOSFODNN7EXAMPLE` passes — it is *not* denied), or it carries `example`,
  `placeholder`, `changeme`, `your-`, `dummy`, `redacted`, `sample`, `fake`, `todo`,
  `xxxx` or `fixture`; a provider token (never a URL password or an assigned value) also passes with the run `0123456789`. A whole value of one repeated character also passes, but only where the match
  carries no literal prefix: measured, `SECRET=` plus 26 zeros passes, while `AKIA` plus
  sixteen zeros **denies** — the prefix breaks the repetition. For a provider shape use
  a word, not a run of zeros. Published keys pass too: the Azurite and Cosmos DB emulators' account key,
  and the demo keys of Supabase's CLI and self-hosting example. Every match in a write is tested, so a placeholder beside
  a real key still denies, and `EXAMPLE_TOKEN=<real value>` still denies. Residual: a
  real secret containing one of those words passes.
- **"Already in the file" holds for `Edit`/`MultiEdit` only.** Those pass just
  `new_string`, so untouched lines are never seen. A `Write` passes the WHOLE file
  as `content`, so re-emitting a file that already contains a secret **is** denied.

## When the guard fires

You get a denial with the secret type and the file. The fix is never "force it
through":

1. **Move the value out.** Reference it where this repo already keeps its secrets
   (`process.env.X`, `config('services.x.key')`, a mounted secret) — never the literal. A repo
   with no such place yet: which one to use is the user's choice, so ask with the options and
   what each costs to run.
2. **If you know it is a fixture or example** (the user said so, the file shows it, or it is
   a published test key; when unsure, ask, and treat it as real until they answer), make the value
   announce itself and the guard releases it: end it in `EXAMPLE`, use a placeholder word (`example`,
   `placeholder`, `changeme`, `dummy`, `xxxx`), or use a value too short to match
   (`sk_live_placeholder`). The deny message names this escape. A private key header in a test or
   fixture file, or a `.cc-artifacts/` Markdown doc, passes when no real body follows it: none, under
   64 base64 characters, or one character repeated (`AAAA…`). **Do not split the
   literal** across concatenated strings so the written text never carries the full
   pattern — that smuggles a real value past the pattern instead of writing a fake
   one, and it is the move this guard exists to catch. `CC_SECRET_SCAN=off`
   disables the guard for a session. Turning it off is the user's to do — for a fixture that
   genuinely cannot announce itself, never to land a real value (see the anti-patterns below).
3. **If a real secret already leaked** (committed before the guard, or found in a
   review), tell the user where it is and that rotating it comes first — removal from history
   is secondary and does not un-expose a key that was pushed. Rewriting history, an unpushed
   commit included, is the user's choice: ask, naming the commits that would change.

## On-demand scanning

The hook guards *new* writes. To sweep what is **already** in the tree — a path, a
staged diff, a whole repo before first commit — run `/ccm-guard:scan`. Use it
in a security review, before an initial push, or when adopting the plugin on an
existing codebase the hook never saw being written.

## Reviewing a diff for secrets

When auditing a change (not writing one), scan beyond the provider patterns — the hook
is tuned for precision, a human review can afford suspicion:

- **`.env`, `.env.*`, config, and CI files** — the highest-yield targets; a filled-in
  `.env` committed instead of `.env.example` is the classic leak.
- **Connection strings on schemes the hook does not list** — an `ldap://`, `ftp://` or
  vendor SDK URL with inline userinfo; the listed schemes already deny at write time.
- **Base64 blobs** — a long opaque string assigned to a credential-shaped name.
- **Private keys and certs** — `.pem`, `.key`, `id_rsa`, keystore files added to the
  tree at all.
- **Hardcoded fallbacks** — `token || "sk_live_…"`, a "temporary" real key left as a
  default.

> Worked remediation: a diff adds `STRIPE_KEY = "sk_live_51H…"` in `config/services.php`.
> Fix — replace with `env('STRIPE_SECRET')`, add `STRIPE_SECRET=` (empty) to
> `.env.example`, put the real value in the untracked `.env`, and **rotate** the
> exposed key in the Stripe dashboard because it was on a developer's disk in cleartext.

## Defer rule

- Broader application-security review (authz, input validation, OWASP) →
  `/ccm-code:security-audit`; this plugin is scoped to credential leakage only.
- Infra-level secret *handling* (injection, secret stores, least privilege in
  manifests) → `/ccm-code:devops-review`. This plugin stops the leak; devops designs the
  storage.

## Limits (state them, do not oversell)

- **Regex, not entropy** — a novel token format the patterns do not cover slips
  through. The guard is a high-value backstop, not a proof of absence.
- **Denied before the write: only the writes it can read** — the Write/Edit tools, and
  Bash heredoc bodies and echo/printf arguments that land in a file. It does not read an
  interpreter write (`python open()`), a `cp`/`mv`, `sed -i` replacement text, a
  downloaded file, or a key in a command that writes no file (`curl -H`). Two later layers
  narrow that. After a Bash python, node, php, ruby, perl, deno, bun, `cp`, `mv`, `install`
  or `patch` run, the same hook **warns** on a secret in what each file git reports changed
  added; the write has landed, so it cannot deny. And `parts/secret-scanning/hooks/commit-scan.sh` **denies** a
  `git commit` or `git push` whose added lines match (gate). Neither sees a gitignored file,
  a repo with no git, or a shape `patterns.tsv` lacks, so a full scanner (gitleaks,
  trufflehog) in CI still complements them.
- **High-confidence by design** — tuned to avoid false denials, so it under-flags
  rather than over-blocks. Pair with a full scanner in CI for coverage.

## Anti-patterns

- **Disabling the guard to "just commit it"** — the one time you override is the one
  time it mattered.
- **Dressing a real value in a placeholder word** so the exemption releases it —
  `API_KEY=<real value>_sample`. The exemption exists for fixtures; spent on a live
  credential it is the one bypass this guard cannot see, and it is deliberate, not
  an accident the hook can forgive.
- **Rerouting a denied write** through a route the guard does not read — `python3 -c
  "open(…).write(…)"`, a `cp` from a scratch file, a `sed -i` — is the same smuggle as
  splitting the literal. A deny means move the value out or make it announce itself.
- **Treating a pass as proof of no secrets** — it is a backstop, not a guarantee.
