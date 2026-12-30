## Severity is exploitability times impact

Rank findings by who can trigger them and what they get — an unauthenticated
attacker reading other users' data outranks an admin-only theoretical injection:

- **Critical** — unauthenticated or any-user exploitation yielding data theft,
  account takeover, or code execution (IDOR on mutations, SQLi, unrestricted upload).
- **High** — authenticated exploitation crossing a tenant/user boundary; stored XSS.
- **Medium** — needs preconditions (MITM, an existing XSS) or leaks recon material.
- **Low** — hardening gaps: missing headers, verbose errors, dependency lag with no
  known exploit path. Report them, but never above a reachable exploit.

Severity requires proving reachability: name the route, the guard that is missing,
and the input that flows through. "Could be dangerous" is not a finding. Severity only
orders the list; which findings get fixed, accepted or left is the user's choice.

## Injection

- Eloquent and query-builder bindings are safe by default; the red flags are
  `whereRaw`, `DB::raw`, `orderByRaw`, `havingRaw` with interpolated input.
  `whereRaw("name = '$name'")` is SQLi; `whereRaw('name = ?', [$name])` is fine.
- `ORDER BY` and column names cannot be bound — allowlist them
  (`in_array($col, ['name','created_at'], true)`), never pass through.
- Command injection: user input reaching `exec`, `shell_exec`, backticks, or
  `Process::run` with a string command. Use `Process` array syntax or
  `escapeshellarg` — or a library instead of shelling out at all.
- Same family: `eval`, dynamic `include`/`require` paths, and `unserialize` on
  user input (object injection) — use JSON for untrusted data.

## XSS

- Blade `{{ }}` escapes; `{!! !!}` does not — every `{!! !!}` is a finding unless
  the content is provably not user-influenced or sanitized (HTMLPurifier) at render time.
- Vue: text interpolation escapes; `v-html` is the `{!! !!}` of Vue — flag it
  unless the value passes through DOMPurify first. Sanitizing on input is not
  enough; data changes shape between write and render.
- JSON in script tags: `<script>var d = {!! $json !!}</script>` breaks on
  `</script>` inside a string — use `@json($data)` / `Js::from($data)`.
- href/src built from user data: `javascript:` URLs survive HTML escaping —
  allowlist schemes.
- CSP is defense in depth, not a fix — it caps blast radius after an escaping bug ships.

## Mass assignment

- `$request->all()` into `create()`/`update()` is the classic: any extra field the
  attacker posts (`is_admin`, `role_id`, `user_id`) lands on the model.
- `$request->validated()` only helps when the rules list exactly the writable
  fields — a permissive catch-all rule rebuilds the hole.
- `$fillable` is the model-side seatbelt: explicit and short. `$guarded = []`
  disables it and is a finding on any model reachable from user input.
- Prefer explicit allowlists: FormRequest rules that ARE the field list, or
  `$request->only([...])`/`safe()->only([...])` at the call site.

## File uploads

- Validate by content, not name: extension and client `Content-Type` are attacker-
  controlled. Laravel `File::types()` / `mimes:` sniff actual bytes — use them,
  plus a `max:` size rule on every upload field. Which types and what size to allow is
  the user's answer; ask when the spec does not say.
- Store outside the webroot (`storage/app`) or in object storage — an uploaded
  `shell.php` under `public/` is remote code execution on most PHP hosts.
- Randomize stored names (`hashName()`); user filenames enable `../` traversal and
  overwrites. Keep the original name as metadata only.
- Re-encode images (resize through GD/Intervention) — strips polyglot payloads and EXIF.
- Serve user files with `Content-Disposition: attachment` or from a cookie-less
  domain; never let the browser execute what users uploaded.

## CSRF

- Laravel's `web` group covers forms by default — findings live in the escape
  hatches: routes in the CSRF `except` list, and session-authenticated endpoints
  moved to `routes/api.php` to "fix" token errors.
- Stateless `api` routes skip CSRF by design — safe only if actually bearer-token
  authenticated (Sanctum tokens), not riding the session cookie.
- Webhooks cannot carry CSRF tokens — verify provider signatures
  (`Stripe-Signature`, `X-Hub-Signature-256`) with `hash_equals`; reject unsigned payloads.

## Secrets

- `.env` never committed — check git history, not just the working tree; a
  rotated-out secret in history is still leaked. `.env.example` carries keys, never values.
- Any public-bundle env prefix — `VITE_`, `NEXT_PUBLIC_`, `NUXT_PUBLIC_`,
  `EXPO_PUBLIC_`, `PUBLIC_`, `REACT_APP_`, `GATSBY_`, `VUE_APP_` — compiles the value
  into the client bundle; server tokens and API secrets must never carry one. Grep the
  built assets when unsure.
- Code reads `config()`, never `env()` outside config files — `config:cache` turns
  stray `env()` calls into nulls, which teams "fix" by disabling the cache.
- Rotation must be possible: secrets in one place, out of logs, with an `APP_KEY`
  plan for anything encrypted under it.

## Sessions and transport

- Cookies: `secure`, `httpOnly`, `SameSite=lax` minimum (`strict` makes people who arrive
  from another site look logged out, so ask before using it);
  `SESSION_SECURE_COOKIE=true` in production, HTTPS everywhere, HSTS as depth.
- Password change invalidates other sessions and remember-tokens
  (`Auth::logoutOtherDevices`); a stolen session must not survive the reset.
- Rate limit login, password reset, and expensive endpoints (`RateLimiter::for`) —
  credential stuffing is the default assumption, not an edge case. People feel the limit:
  ask the user for the number and what a blocked person sees when the spec gives neither.
- `hash_equals` for any token comparison outside the framework's own.

## Dependencies and runtime

- `composer audit` and `npm audit` in CI, failing the build — an advisory nobody
  sees is an advisory nobody fixes.
- `semgrep scan --metrics off --disable-version-check --config <the project's rules, else p/default> --json <files>` when semgrep is
  on PATH.
- Lockfiles committed and deployed from (`composer install`, `npm ci`); unpinned
  deploys are supply-chain roulette.
- EOL runtimes are vulnerabilities, not tech debt: PHP or Node past security
  support gets no patch for the next CVE. Verify against endoflife.date, then flag.

## Errors and logs

- `APP_DEBUG=false` in production — debug pages leak env vars, credentials, and
  paths; same for exposed Ignition/Whoops and reachable `phpinfo()`.
- No secrets or PII in logs: redact passwords, tokens, card data before logging;
  `#[SensitiveParameter]` keeps them out of stack traces.
- Generic messages to users, detail to logs — "invalid credentials", not "no user
  with that email" (enumeration).

## Anti-patterns

- Findings without a path and line — a checklist recital is not a review.
- Ranking theoretical issues above reachable ones — severity is exploitability,
  not category prestige.
- "Sanitize on input, trust forever" — escape at output, per context.
- Treating frontend enforcement (disabled buttons, `v-if`, client validation) as
  any part of the security story.
- Blocking known-bad IPs instead of allowlisting destinations — DNS rebinding, redirects
  and alternate encodings all walk around a blocklist.
- Prescribing WAF/CSP/headers as the fix for an injection or authz bug — those
  are depth layers, not repairs.
