---
name: laravel-best-practices
description: Use when writing or reviewing Laravel code — Eloquent N+1 prevention and eager loading, form request validation, thin controllers with service/action classes, queued jobs, authorization policies, migrations.
---
> Last verified: 2026-08-02 — https://laravel.com/docs/13.x/releases — composer:laravel/framework@13

## Know the version before advising

Version facts come from the manifests, never from assumption:

- `composer.json` `require.laravel/framework` is the advice floor — recommend nothing above it. `composer.lock` says what is ACTUALLY installed (`^11.0` says nothing about whether 11.20's fix is present — the lock does).
- The floor implies a PHP floor: Laravel 10 needs PHP 8.1+, 11 and 12 need 8.2+, 13 needs 8.3+. Cross-check `require.php`; a mixed repo's `package.json` governs the JS side only — never infer framework capabilities from it.

## Per-version leverage (advise at or below the floor)

Recommend the newer idiom only when the floor is at or above the release that
shipped it.

- **11** — slim skeleton: no `Kernel.php`, middleware and scheduling in `bootstrap/app.php`.
- **12** — maintenance major: no new required idioms; treat as 11 plus fixes.
- **13** — attribute-first APIs; the newest idioms land here, so pin before advising.

Full map with upgrade posture: `references/leverage-map.md`; read it before pinning
any version-sensitive claim.
The trap it exists for: when memory is unsure WHICH version shipped a feature, 12
is the wrong guess almost always — an uncertain introduction stays unpinned.

## N+1 prevention — eager load, don't lazy load in loops

Accessing a relationship inside a loop fires one query per iteration. Eager load with `with()`
before the loop, or `loadMissing()` when a collection may already have some relations loaded
(skips ones already present). `Model::preventLazyLoading(!
app()->isProduction())` in `AppServiceProvider::boot()` makes a missed eager load throw in
tests/local dev instead of silently degrading production — staying off in production so an
unexpected access degrades rather than 500s for real users. It covers the whole app and can turn
passing tests red, so where it is missing, offer it instead of adding it in passing.

```php
// Bad: N+1 — one query per post to fetch its author
foreach (Post::all() as $post) { echo $post->author->name; }
// Good: eager loaded — two queries total
foreach (Post::with('author')->get() as $post) { echo $post->author->name; }
```

## Validation belongs in FormRequest classes

Scope: this rule and the thin-controller rule below are for HTTP controllers. Livewire components validate with `#[Validate]`, `rules()`,
`$this->validate()` or Form objects, and Filament resources with field rules (`->required()`, `->rules([...])`) — don't push FormRequests or
controller doctrine into either. For their idioms use the vendors' own guidance: Laravel Boost installs the `livewire-development`
skill and, when selected, Filament's `filament-development` skill (Boost and Filament docs, checked 2026-09-26). Where Boost is missing, offer it:
it adds a dev package and files to the repo, so run `composer require laravel/boost --dev` and `php artisan boost:install` only after the user agrees. Standing: **recorded** — nothing checks which kind of class a rule was applied to.

Controllers should not call `$request->validate()` inline or hand-roll rules. Extract a `FormRequest` per action: it centralizes rules, keeps `authorize()` next to validation, and is testable independent of the controller.

```php
// Bad: validation logic living in the controller
public function store(Request $request) {
    Post::create($request->validate(['title' => 'required|max:255']));
}
// Good: FormRequest owns rules + authorization
public function store(StorePostRequest $request) {
    Post::create($request->validated());
}
class StorePostRequest extends FormRequest {
    public function authorize(): bool { return $this->user()->can('create', Post::class); }
    public function rules(): array { return ['title' => ['required', 'max:255']]; }
}
```

## Thin controllers — push logic into actions/services

A controller method should orchestrate: validate (FormRequest), authorize, delegate, return a response. Multi-step business logic (side effects, external calls, cross-model coordination) belongs in a single-purpose action class, reusable from jobs/commands and testable without an HTTP request.

```php
// Bad: business logic inline in the controller
public function store(StorePostRequest $request) {
    $post = Post::create($request->validated());
    $post->tags()->sync($request->input('tags', []));
    Notification::send($post->author, new PostPublished($post));
    return redirect()->route('posts.show', $post);
}
// Good: controller delegates to an action
public function store(StorePostRequest $request, PublishPost $action) {
    return redirect()->route('posts.show', $action->handle($request->validated()));
}
```

## Authorization — policies and gates, never Blade-only

Register a `Policy` per model and check it in `FormRequest::authorize()` or via `$this->authorize()` / `Gate::authorize()` in the controller. Blade's `@can` only hides UI — it doesn't stop a direct request to the route, so relying on it alone leaves the action unprotected.

```php
// Bad: only guarded in the view; controller has no check, route stays reachable directly
@can('update', $post) <a href="{{ route('posts.edit', $post) }}">Edit</a> @endcan
// Good: guarded where the action executes
class UpdatePostRequest extends FormRequest {
    public function authorize(): bool { return $this->user()->can('update', $this->route('post')); }
}
```

## Mass assignment — guard model input

Every model needs an explicit allowlist. Prefer `$fillable` (allowlist) over `$guarded`
(denylist) — a denylist silently opens every column you forget to add. Passing raw input into
an unguarded model is the OWASP mass-assignment bug: `Model::create($request->all())` lets an
attacker set columns you never intended (`role`, `is_admin`, `user_id`). Feed models validated
data from the FormRequest, backed by a real `$fillable`.

```php
// Bad: raw input into an unguarded model — attacker POSTs "is_admin": true
class User extends Model { protected $guarded = []; }
User::create($request->all());
// Good: validated data + explicit allowlist, dangerous columns not fillable
class User extends Model { protected $fillable = ['name', 'email']; }
User::create($request->validated()); // FormRequest already dropped unknown keys
```

Type attributes with the `casts()` method (Laravel 11+) or the `$casts` property so `is_admin`
is a real `bool`, not a string that compares wrong. Shape API output through an API Resource
(`JsonResource`) rather than returning the model directly — returning `$model` leaks every
attribute (password hashes, internal flags) and couples clients to column names.

## Factories — derive from `$attributes`, not the closure's own draw

A definition that computes one column from a local variable ignores overrides:
`'slug' => Str::slug($name)` gives `create(['name' => 'Agumon'])` a slug for some other
name, and every test that builds a URL from it passes for the wrong reason. Derived
columns take the attributes array — `'slug' => fn (array $a) => Str::slug($a['name'])`.

## Queue slow work — small, idempotent payloads

Dispatch anything slow (email, exports, external API calls) to a queued job instead of blocking
the request. The result then arrives later and production must run a worker; where the app has
none yet, ask the user before queueing. Pass IDs, not hydrated models: `SerializesModels`
re-fetches a fresh copy on execution, so dispatch-time attributes are discarded — don't rely on stale state. The real
bloat/fragility risk is loaded relations (serialized recursively, re-fetched too) and
appended/non-Eloquent properties; keep payloads to ids/scalars. Jobs run more than once — write
`handle()` so it's safe to run twice.

The worked bad→good pair, with why the id and the idempotency key each matter:
`references/queue-payloads.md`.

## Config/env discipline — `config()`, not `env()`, outside config files

Only read `env()` inside `config/*.php` files. Once `php artisan config:cache` runs (every
production deploy should), Laravel loads the cached config array and `env()` calls outside
config files return `null` — the raw `.env` file is no longer consulted. Read values via
`config('services.stripe.key')` everywhere else so cached and uncached environments behave the
same.

```php
// Bad: works locally, returns null once config is cached in production
$key = env('STRIPE_KEY');
// Good: reads the cached config, works in every environment
$key = config('services.stripe.key'); // config/services.php: 'key' => env('STRIPE_KEY')
```

## Migrations — additive-first, honest `down()`, never edit shipped ones

Prefer additive migrations (new column, new table) over destructive ones on tables with data;
drop/rename later once code no longer depends on the old shape and the user has agreed to it. Write a `down()` that actually
reverses `up()` — an empty or wrong `down()` makes rollback silently lose data or fail. Once a
migration ships to any shared environment, don't edit it: add a new migration instead, since
editing history breaks anyone who already ran it.
On 11+, `->change()` drops every modifier you do not restate: making `votes` nullable must repeat its `->unsigned()->default(1)->comment('…')` too, or they are gone (11.x upgrade guide, "Likelihood Of Impact: High"; checked 2026-10-31).

```php
// Bad: down() doesn't reverse up() — rollback leaves the column behind
public function up(): void { Schema::table('users', fn ($t) => $t->string('phone')->nullable()); }
public function down(): void { /* forgot to drop the column */ }
// Good: down() mirrors up()
public function down(): void { Schema::table('users', fn ($t) => $t->dropColumn('phone')); }
```

## Translations — run the parity checker on `lang/`

A key missing from one locale falls back to `fallback_locale` or prints the key itself. A renamed `:placeholder` prints raw. No test fails either way. On a diff touching `lang/` (or `resources/lang/`), run:

```sh
python3 "${CLAUDE_PLUGIN_ROOT}/parts/laravel/scripts/i18n_parity.py" . [--base-locale en] [--json]
```

- Exit 0 parity; 1 a missing, extra or placeholder finding, or a PHP file it could not read; 2 usage, or no layout has the base locale; 3 no locale files.
- It parses PHP and never runs it. A file beyond literal `return [...]` arrays is reported `unparsed` with its line, never guessed: read that file yourself.
- `:name`, `:Name` and `:NAME` are one placeholder. A plural's `|` segments compare by the placeholders they hold, not by count. A `lang/<locale>.json` key is its own base-language string. `lang/vendor/` is skipped.
- Standing: **gate** where run (exit 1); that it ran is **recorded**. It cannot see an untranslated copy or an empty string.
