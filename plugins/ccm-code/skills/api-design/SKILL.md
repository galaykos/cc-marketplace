---
name: api-design
description: Use when designing or reviewing your own REST API — resource naming, status codes, RFC 9457 problem+json, pagination, filtering, versioning, breaking changes, Idempotency-Key, Laravel apiResource/FormRequest.
when_to_use: Also a GraphQL or gRPC schema (.graphql, .proto). README, CHANGELOG or examples gone stale: /ccm-code:drift.
---

- A GraphQL or gRPC surface (schema, resolver, `.graphql` or `.proto` file): read
  `references/graphql-grpc.md` and use it in place of the REST rules below.
- A change that left a README, CHANGELOG, docstring, config doc or example untrue, or a
  `/ccm-code:drift` run: read `references/docs-upkeep.md`, the drift catalog.

**The project's own convention wins; where it has none, the rules below are what to recommend,
and the user picks.** Ask, with 2-4 options and what each gains and costs, before settling who may
call an endpoint, a first versioning or pagination scheme, which fields go out, or anything that
breaks an existing client. No answer: leave that part open and list the question.

## Resources are nouns

- Plural, kebab-case nouns: `/purchase-orders`, `/order-items`. The HTTP method is
  the verb; a verb in the path (`/getOrders`, `/orders/create`) duplicates it.
- Nest one level max: `/orders/{id}/items` reads as ownership. Deeper nesting
  forces callers to carry three IDs to address one row — promote to a top-level
  resource and filter instead: `/order-items?filter[order]=...`.
- Non-CRUD actions become sub-resources first (`POST /orders/{id}/refunds`
  creates a refund you can later GET); a verb only as last resort when nothing is
  created: `POST /orders/{id}/cancel`. Never GET for anything that mutates —
  crawlers and prefetchers will call it.
- Identifiers live in the path; everything else is a query param. A path segment
  is an address, not a filter.

## Status codes: the small honest set

Use 200/201/202/204, 301/303/304, 400/401/403/404/409/410/422/429, 500/503 —
and stop. Every other code is a trivia question for your consumers.

- 201 with a `Location` header for creation; 202 when work is queued and a
  status endpoint exists; 204 for deletes and bodyless updates.
- 401 = we do not know who you are (missing/expired credentials); 403 = we know
  exactly who you are and the answer is no. Backwards, these break every
  client's token-refresh logic.
- 404 for absent resources — and for resources the caller must not know exist.
  A 403 on `/users/{id}` confirms the ID is real; return 404 when existence
  itself is the secret.
- 409 = state conflict (duplicate, stale version, "already cancelled");
  422 = the request is semantically invalid regardless of state. Validation
  failures are 422; reserve 400 for malformed syntax (unparseable JSON).
- Never 200 with an error body. Monitoring, caches, retry middleware, and every
  HTTP client branch on the status code; lying to them disables all of it.

## Errors: RFC 9457, one shape

- `Content-Type: application/problem+json` with `type`, `title`, `status`,
  `detail`, `instance`, plus extension members for machine-readable specifics.
  One error shape for the entire API — a client should parse errors once.
- Validation failures carry an `errors` map of field → messages as an extension
  member, still inside the problem document, not a second bespoke format.
- Include a request/correlation ID (in `instance` or an extension) that also
  appears in your logs; "it failed at 3pm" becomes a one-line grep.
- `detail` is for humans debugging; `type` is for code branching. Clients
  matching on English prose is a contract you did not mean to sign.

## Pagination

- Cursor/keyset for anything unbounded or feed-like: opaque `cursor` param in,
  `next_cursor` out. Offset re-reads every skipped row and duplicates/drops
  items when rows insert mid-scroll — the `sql-best-practices` keyset section is the
  storage half of this rule. Where people browse by page number, ask the user first: keyset
  has next and previous only.
- `page`/`per_page` only for small bounded admin-style sets. Cap `per_page`
  server-side; an uncapped limit is self-service denial of service.
- Return `total` only when it is cheap; a `COUNT(*)` over millions of rows to
  decorate page 1 pays for a number nobody scrolls to. Omit it, don't fake it.
- Pick one home for pagination metadata — `Link` header or a `meta` block —
  and use it everywhere. Two conventions means every client implements both.

## Filtering and sorting

- Explicit whitelisted params: `?filter[status]=shipped&sort=-created_at`.
  Every filterable field and sortable column is an allowlist entry backed by an
  index — sort params reach ORDER BY, which cannot be parameter-bound.
- Reject unknown params with 400 and name the offender. Silently ignoring
  `?fliter[status]=` returns the unfiltered set and the caller ships the bug.
- `-` prefix for descending, comma for multiple: `?sort=-created_at,id`.

## Versioning

- URL major version (`/v1/`) is the one to recommend: visible in logs,
  testable with curl, routable at the proxy. Header versioning is purer, and
  nobody can see which version a request used.
- Additive changes never bump: new endpoints, new optional fields, new enum
  values clients were told to tolerate.
- Breaking = removing/renaming fields, changing a type or format, tightening
  validation on existing input, changing status codes or the error shape,
  making optional required. Any of these behind the same `/v1/` is a silent
  contract violation — bump or don't ship, and ask the user which.
- Two live versions max, with a published sunset date for the old one; the user sets the date.
- A changed OpenAPI spec: when `oasdiff` is on PATH, `oasdiff breaking --format json <base-ref>:<spec> <spec>`
  lists the breaking changes (route details in `/ccm-code:api-review`); not installed → say it was not checked.

## Idempotency

- GET/PUT/DELETE are idempotent by definition — write handlers that honor it:
  DELETE of an already-deleted thing is 204 or 404, never 500.
- POST that creates money-adjacent things (payments, orders) takes an
  `Idempotency-Key` header: the first request executes and caches the response;
  a retry with the same key returns the cached response — same status, same
  body. Store a fingerprint of the body beside the key so a changed retry is detectable.
- The same key with a different payload is a **422**, not a 409 — a problem+json `type`
  of your own, e.g. `.../idempotency-key-reused`. 409 is for a retry that arrives while
  the first request is still in flight (or wait a bounded time for it, or answer 202
  plus a status URL — choices the draft does not name). A missing key where one is
  required is a 400. Source: IETF `draft-ietf-httpapi-idempotency-key-header-08`
  (2026-10-22), an Internet-Draft, not an RFC.
- Claim the key atomically: a unique insert on (caller, endpoint, key) before the work
  runs, never a lookup then an insert — check-then-act lets two concurrent retries both
  charge. The deeper skill is `concurrency-safety`.
- Keys expire (24h is common) and scope per endpoint per caller. Without this,
  every network timeout is a potential double charge.

## Contract hygiene

- Timestamps: ISO 8601 UTC with offset (`2026-07-05T12:00:00Z`). Epoch integers
  make every consumer guess seconds vs milliseconds.
- IDs are strings (ULID/UUID) even when storage uses integers — JavaScript
  corrupts integers above 2^53, and string IDs let storage change later.
- Money: integer minor units plus ISO 4217 currency
  (`{"amount": 1999, "currency": "EUR"}`). A float for money is a rounding bug
  with an invoice attached.
- Booleans are `true`/`false`, never `"Y"`/`1`/`"yes"`; enums are lowercase strings.
- Document what null vs absent means (usual PATCH contract: null = clear the
  field, absent = leave unchanged) — undefined semantics break partial updates.

## Laravel mapping

- `Route::apiResource` for CRUD; custom actions as named routes beside it, not
  a `Route::any` catch-all.
- FormRequest per write endpoint — failed validation already returns 422 with
  an errors map; reshape it to problem+json once in the exception handler's
  `render`, for every exception type.
- API Resources (`JsonResource`) for every response — a raw model in `return`
  leaks new columns into the contract the day a migration runs. `whenLoaded`
  for relations keeps eager loading honest.
- `->cursorPaginate()` for feeds, `->paginate()` for bounded lists; both emit
  `meta`/`links` blocks — keep them, don't hand-roll a second envelope.
- Policies for authorization (`authorize` in the FormRequest or controller) →
  403; named `RateLimiter` limiters per consumer tier → 429 with `Retry-After`.

## Preview the contract before building it

For new endpoints or breaking redesigns, ask the open choices first (see the top), then
render the proposed contract as one self-contained HTML page and get it approved before
any route exists:

- Per endpoint: method + path, a REAL example request and response (actual
  field values, not `<string>`), the error responses with their problem+json
  bodies, and the required auth/permissions.
- Realistic data exposes what schemas hide: a `total` that should be
  `total_cents`, a missing `created_at`, pagination meta nobody specified.
- Write it to `.cc-artifacts/taskmaster/mockups/api.html` and serve it on the live preview pattern
  (port `${PREVIEW_PORT:-8123}`, auto-reload — see
  ccm-work's visual-decisions skill) so iteration lands in the open tab; the
  approved page is the spec input for implementation and the fixture source for tests.

## Anti-patterns

- Verbs in paths (`/createOrder`, `/orders/delete/{id}`) — the method is the verb.
- `{"success": true, "data": ...}` envelopes — the status code already says it;
  the envelope just makes every client unwrap twice.
- 200 for errors, 500 for validation failures, 403 when you mean 401.
- Offset pagination on an infinite feed — duplicates on insert, gaps on delete.
- Silently ignoring unknown query params, then "the filter works locally".
- Breaking changes behind the same version because "only one client uses it".
- Different error shapes from validation, auth failures, and crashes.
- PATCH that requires the full object — that is PUT wearing a costume.
- Timestamps in local time, IDs as JSON numbers, money as floats.
