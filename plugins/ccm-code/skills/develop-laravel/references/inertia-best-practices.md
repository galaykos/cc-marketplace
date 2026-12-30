## Know the version before advising

Inertia is two packages that must agree — check both before recommending anything:

- `composer.lock` → `inertiajs/inertia-laravel` major governs server APIs: `Inertia::defer`,
  `Inertia::merge`, `Inertia::optional` need v2+ (v3 keeps them); `Inertia::lazy` is v1/v2 only.
- `package.json`/lockfile → the adapter (`@inertiajs/vue3`, `@inertiajs/react`, or
  `@inertiajs/svelte`) governs client APIs — `<Deferred>`, `<WhenVisible>`, `usePoll`, link
  prefetching, merge props need v2+ — and pins which idiom advice must use: the core API
  (useForm, Link, router, usePage) is the same across adapters, the framework glue is not.
- Never suggest APIs above the installed major; flag older workarounds (manual polling,
  hand-rolled prefetch, axios interceptor plumbing) only when an installed major replaces them.

## Props are the page's contract

Controllers return exactly what the page renders. Every prop is serialized into the page source
(v3: a `<script type="application/json">` element; v1/v2: the `data-page` attribute by default; v3 upgrade guide, checked 2026-10-31) — anyone can View Source it.

```php
// Bad: whole model — hidden-ish accessors, appended attributes, and relations leak into HTML
return Inertia::render('Users/Show', ['user' => $user]);

// Good: the page's contract, nothing else
return Inertia::render('Users/Show', [
    'user' => ['id' => $user->id, 'name' => $user->name, 'avatar' => $user->avatar_url],
]);
```

- Shape with API Resources or explicit arrays; `$request->all()` as a prop injects arbitrary
  client input into page state — never.
- Select only needed columns — shaping after `Model::all()` already paid the query cost.

## Partial reloads: don't refetch what didn't change

`router.reload({ only: ['results'] })` re-runs only the listed props — but a prop can only be
skipped if it is wrapped in a closure; a bare value is computed before Inertia can exclude it.

```php
return Inertia::render('Dashboard', [
    'filters' => $filters,                          // cheap, always sent
    'stats'   => fn () => $this->expensiveStats(),  // closure: skipped unless requested
]);
```

- v1/v2: `Inertia::lazy(fn () => ...)` — omitted from first load, fetched explicitly via `only`.
  v2 added `Inertia::optional` with the same semantics and v3 REMOVED `lazy`; `defer` below is
  a separate, additional API, not the rename. Conflating the two is the common error here.
- v2: `Inertia::defer(fn () => ...)` — page renders instantly, the prop arrives in an automatic
  follow-up request; render loading state with `<Deferred data="stats">`. Pass a group name to
  batch several deferred props into one request.
- Filter/sort/paginate visits need `preserveState: true` (keep form inputs) and
  `preserveScroll: true` (no jump to top) — the defaults preserve neither.

## Forms: useForm is the default

`useForm` owns the whole lifecycle — data, errors, processing, recentlySuccessful. Server-side
validation failures flow back into `form.errors` automatically: there is no error plumbing to
write, no catch block, no error prop to define.

```js
const form = useForm({ name: '', avatar: null });
form.post('/users', { preserveScroll: true }); // errors + processing handled for you
```

- Validate in a FormRequest; client-side checks are UX sugar, not the gate.
- `form.transform((data) => ({ ...data, tags: data.tags.split(',') }))` shapes at submit time.
- Files: a `File` in form data switches the request to `FormData` automatically; use
  `forceFormData: true` when nesting hides it. Uploads cannot ride PUT — use `form.post` with
  `_method: 'put'` spoofing.
- Disable submit on `form.processing`; show success via `form.recentlySuccessful`.
- Upload UI binds `form.progress?.percentage` (v3 clears it in `onFinish`, not on response). Large files go straight to storage on a presigned URL
  (`Storage::temporaryUploadUrl()`, s3/local drivers), so `post_max_size` and a PHP worker never see the bytes; the form submits only the stored key, validated server-side as user input. Standing: **recorded**.

## Shared data: small, lazy, universal

`HandleInertiaRequests::share()` ships with EVERY response — each byte there is a tax on every
page. Share only what the layout truly needs: auth identity, flash, permission flags.

```php
public function share(Request $request): array
{
    return [
        ...parent::share($request),
        'auth'  => ['user' => $request->user()?->only('id', 'name', 'avatar_url')],
        'flash' => fn () => ['message' => $request->session()->get('message')],
    ];
}
```

Closures defer evaluation and let partial reloads skip them. Flash must be a closure — evaluated
eagerly it is consumed on the wrong request and the redirect that needed it renders nothing.

## Laravel starter kits (`laravel new`, Laravel 12+)

The React, Vue and Svelte kits are Inertia apps (Inertia 3 today; Laravel 12-era kits shipped Inertia 2 — the lockfile decides) whose shape Breeze-trained memory gets wrong. Standing: **recorded** — no script inspects the app's layout.

- Pages: lowercase `resources/js/pages/`, rendered as `Inertia::render('dashboard')`. UI: shadcn/ui (React), shadcn-vue or shadcn-svelte — owned code the shadcn CLI copies into `resources/js/components/ui/`, not a dependency.
- URLs: Wayfinder's generated imports (`@/routes/...`, `@/actions/App/Http/Controllers/...`), not Ziggy's `route()`. Disabling a Fortify feature means deleting its route imports too, or the build fails.
- Auth: Fortify — routes follow `config/fortify.php` features, custom logic lives in `app/Actions/Fortify/`; there are no auth controllers to edit. Teams are a kit option (`/{current_team}/...` URLs), not Jetstream.
- Breeze and Jetstream "will no longer receive additional updates" (Laravel 12 release notes): keep existing installs working; never scaffold either into a new app.

## Navigation and redirects

- `<Link>` for every internal navigation. A raw `<a>` to an Inertia route triggers a full page
  load — client state gone, bundle re-parsed. That is a bug, not a style nit.
- External or OAuth redirects: `Inertia::location($url)` — returning a normal redirect to an
  external URL from an XHR visit dies silently on CORS.
- Redirects after PUT/PATCH/DELETE must be 303 so the browser follows with GET, not the original
  verb — `inertia-laravel` middleware converts these, so keep it current and don't bypass it.
- After mutations: `redirect()->back()->with('message', ...)` — never return JSON from an
  Inertia controller; flash-through-shared-props is the response channel.

## Code splitting and SSR

- v1/v2: `resolvePageComponent(name, import.meta.glob('./Pages/**/*.vue'))` (`*.tsx`/`*.jsx` on
  React, `*.svelte` on Svelte; `./pages/` in starter kits — match the directory's real case)
  yields one chunk per page; `{ eager: true }` bundles every page into the entry — first-load
  bloat on anything sizable. On v3 the Vite plugin owns this.
- **SSR is opt-in and fails silently.** `ssr.enabled = true` pointing at no reachable SSR server
  does NOT error — Inertia falls back to client rendering, so the browser looks perfect while
  View Source is an empty `#app`. Enabling it takes ALL of: an SSR entry file, an `--ssr` build
  target (v1/v2 `ssr.js`; v3 the Vite plugin's SSR option), that bundle deployed, and the SSR
  process running. Miss one and you shipped CSR while believing the opposite.
- v3 adds two first-party checks — use them beside the curl proof below, not instead of it: `ssr.throw_on_error` in
  `config/inertia.php` (dev/CI) turns the silent fallback into an exception; `php artisan inertia:check-ssr` after deploy
  confirms the SSR server answers. The v3 SSR server needs Node 22+.
- Verify, never assume: `curl -s <url> | grep -ci "<a word from the headline>"` must be non-zero.
  That one command separates a page search engines and AI crawlers can read from one they see
  blank — and no browser check, screenshot or passing test suite can tell you which you built.
- SSR pays off on SEO- and share-facing pages (marketing, listings, profiles); a login-walled
  dashboard can skip it. Turning it on adds a Node process to run in production, so put that
  trade to the user before you enable it. Everywhere keep `window`/`document` out of
  setup/render — gate browser APIs behind `onMounted` (Vue) or `useEffect` (React), which
  never run during the server render.

## Anti-patterns

- Fetching page data with axios/fetch next to Inertia props — two data channels, two auth paths,
  no partial-reload story. Props are the data layer; async endpoints are for true widgets only.
- Mirroring `auth.user` or permissions into a Pinia/Zustand/Redux store — shared props already
  are the store, refreshed per navigation; the copy goes stale at the first server-side change.
- Asserting a page is server-rendered because SSR is configured, without ever reading the
  response body — configured and rendering are different states, and only one is checkable.
- Expensive props computed unconditionally instead of behind closures/defer, making every
  partial reload pay full price.

## Major-version deltas

v1 → v2: `optional` beside `lazy`, deferred props, `usePoll`, prefetch, merge props. v2 → v3
(3.7 current at the stamp; 2.3.x still ships under npm's `legacy` tag): the boundary table above,
axios removed, ESM-only, entry/SSR wiring in `@inertiajs/vite`.

Pin advice to the lockfiles and check https://inertiajs.com before asserting any
version-sensitive fact — the stamp above records what the author checked, not what
your project has installed.
