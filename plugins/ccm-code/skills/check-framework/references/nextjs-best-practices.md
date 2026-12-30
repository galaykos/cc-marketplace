## Server Components by default — place client boundaries deliberately

Server-side fetching in Server Components needs no client cache library; a client
cache (TanStack Query/SWR) belongs only behind a `'use client'` boundary — data that
is interactive, user-specific, or refetching/mutating in the browser.

Everything under `app/` is a Server Component until a module says `'use client'`. The
directive marks a module-graph boundary, not a single file: everything a client module
imports becomes client code too. Push boundaries to the leaves (the button, the form),
and pass server-rendered content *through* client components as `children` instead of
importing it into them. Props crossing the boundary must be serializable — no functions
(except server actions), no class instances. Add `import 'server-only'` to modules that
touch secrets so a client import fails the build instead of leaking.

```tsx
// Bad: page-level 'use client' drags the whole subtree into the bundle
'use client';
export default function Page() { /* fetch moves to useEffect, SEO gone */ }
// Good: interactive leaf only; server content flows through as children
<ClientCarousel>{await ProductCards()}</ClientCarousel>
```

## Request APIs are async — await everything (sync access removed in 16)

`params`, `searchParams`, `cookies()`, `headers()`, and `draftMode()` are Promises.
Next 15 warned on sync access; Next 16 removed it. Reading `searchParams` or calling
`cookies()` also opts the route into dynamic rendering — keep such reads out of
segments you want static.

```tsx
export default async function Page({ params }: { params: Promise<{ id: string }> }) {
  const { id } = await params;
}
```

## Server actions are public HTTP endpoints

`'use server'` exports become POST endpoints callable by anyone with the action ID —
the hidden submit button is not an access control. Authenticate and authorize *inside*
every action, validate `formData`/arguments with a schema, and re-check invariants the
UI already "guaranteed". Use actions for mutations, not reads (they run sequentially).
After a mutation, expire what changed (`updateTag`/`revalidatePath`) or `redirect()`.
`redirect()` works by throwing — a wrapping `try/catch` swallows the navigation, so
call it after the try block or rethrow.

## Route handlers

`route.ts` exports HTTP verbs (`GET`, `POST`, …) and cannot share a segment with
`page.tsx`. GET is uncached by default on 15+ (metadata routes like `sitemap.ts` stay
static). Route handlers are for external consumers — webhooks, mobile clients. A Server
Component fetching your own route handler adds an HTTP hop to your own server; call the
shared data-access function directly instead.

## Live data: server-sent events, never a socket server in a handler

Push updates with server-sent events: a `GET` route handler returning a `ReadableStream`
as `text/event-stream`, read by an `EventSource` opened in a client effect and closed in
its cleanup. Never host a WebSocket server in a route handler — on serverless hosts the
connection closes on timeout or once the response is generated. If server-sent events are not
enough, a managed realtime service (a vendor to pay) or a separate long-lived server (a process
to run) can carry it: show the user both with their cost and add one only after they agree.
Streams get cut, so give each event an `id:` (the browser resends `Last-Event-ID`) and refetch
current state on every reconnect before applying new events — anything sent while disconnected is otherwise lost. Standing: recorded.

## Streaming: loading.tsx and Suspense

`loading.tsx` wraps its segment in an automatic Suspense boundary; explicit
`<Suspense>` lets the static shell flush while slow subtrees stream in. Await data in
the component that needs it, not in a shared layout — a layout-level await blocks every
child. Start independent fetches before awaiting (`Promise.all`, or pass the promise
down and unwrap with React's `use`) to avoid request waterfalls.

## Metadata API

Export `metadata` (static) or `generateMetadata` (dynamic) from pages/layouts — server
side only. A `fetch` shared between `generateMetadata` and the page is deduplicated, so
duplicating the query is free of double cost only if the calls match. Prefer file
conventions — `opengraph-image.tsx`, `icon.tsx`, `sitemap.ts`, `robots.ts` — over
hand-rolled `<head>` tags. On 16, metadata image routes receive async `params`.

## proxy.ts (formerly middleware.ts)

Next 16 renames `middleware.ts` to `proxy.ts` (exported function `proxy`), running on
the Node.js runtime; the old filename is deprecated. Keep it thin — redirects, rewrites,
and *optimistic* auth checks that read the session cookie only, with no database call (it
runs on every route, prefetches included). It is never the only line of defence: a matcher
change or a Server Function moved to another route silently drops its coverage, so verify
auth again in the data access layer, every server action and every route handler.
Standing: recorded — the docs' own rule; no script here reads a `proxy.ts`.
