## Evidence before generation

Every service, image tag, and extension in the generated files traces to a
file in the repo. The doctrine is the one in `inspect-stack`: lock beats
manifest, runtime beats lock — a compose file written from memory is fiction
with YAML syntax. Cite the source for every choice in the proposal
(`php:8.5-fpm — config.platform.php`), and what no file settles is marked
`UNKNOWN` with its question. The user answers those before anything is written (see
"Ask, then write"); never fill one in yourself.

Follow the installed-versions guide of `inspect-stack` first and consume that report
instead of re-scanning — map its
`Installed (source)` column straight into image tags and extension lists.

## Version resolution

- **PHP**: `composer.json` `config.platform.php` wins; otherwise the floor of
  `require.php` (`^8.2` means 8.2, not whatever is newest). The lock's
  `platform` block confirms. That number becomes the image minor tag.
- **PHP extensions**: every `ext-*` in `require` becomes a
  `docker-php-ext-install` line (`pecl install` for redis/xdebug/imagick).
  What the image already has needs no line; `docker run --rm <image> php -m` lists
  it (json, pdo, ctype, mbstring, OPcache and more in the official images).
  Installing json or mbstring again fails the build, and so does opcache from
  PHP 8.5. Missing an `ext-*` here is a release-day failure later.
- **Node**: `engines.node`, then `.nvmrc`/`.node-version`/`.tool-versions`,
  then the `packageManager` field for the tool (enable via corepack; Node images
  from 25 on do not ship it, so `npm install -g corepack` first).
- **Database**: `.env`/`.env.example` `DB_CONNECTION` and DSNs name the
  engine; CI workflow service images or an existing compose name the version;
  `config/database.php` `default` breaks ties. No version anywhere: ask which one
  production runs, recommending the current stable minor when nothing runs yet.

## Service derivation

Generate a service only when evidence demands it:

| Evidence                                     | Services                                       |
|----------------------------------------------|------------------------------------------------|
| `laravel/framework` locked                   | `app` (php-fpm) + `nginx`                      |
| `laravel/octane` locked                      | single `app` running octane — no nginx         |
| Small API, no fpm need                       | `app` on `php:X.Y-cli` via `artisan serve`     |
| `QUEUE_CONNECTION=redis` / horizon locked    | `redis` + `worker` (same image, `queue:work`)  |
| `CACHE_STORE`/`SESSION_DRIVER` = redis       | `redis` (shared with queue)                    |
| `MAIL_MAILER=smtp` at a local host           | `mailpit` (SMTP 1025, UI 8025)                 |
| `FILESYSTEM_DISK=s3` + local endpoint in env | an S3-compatible server, only if code points at it: the image the project already names, else ask which one (`minio/minio` is gone from Docker Hub and unmaintained) |
| `vite` in devDependencies                    | `node` service, or a note to run Vite on host (HMR is simpler there) |

A production S3 bucket in .env is not evidence for a local S3 server. `QUEUE_CONNECTION=sync`
is NOT evidence for a worker. Ask when a row is in doubt, and when two rows fit: php-fpm with
nginx is closer to a usual production setup, `artisan serve` is one container less and slower;
Vite in a container needs no local Node, on the host its HMR is simpler.

## Ask, then write

No compose file, Dockerfile or other project file is written before the user has seen the plan
and said yes to it. Ask:

1. One question per `UNKNOWN` row and per service in doubt: 2-4 options, each with what it
   gains and costs, one marked (Recommended) with why.
2. The finished plan, every row settled: "Generate these files" / "Change the plan first".

No answer or nobody there: print the plan with its open questions, write nothing and stop.
What the user already named in the request needs no question.

## Compose shape

- Healthchecks on stateful services, and dependents gate on them: MySQL
  `mysqladmin ping -h 127.0.0.1` (over the socket it answers during the image's
  init, before the server takes connections), MariaDB
  `healthcheck.sh --connect --innodb_initialized` (its image has no
  `mysqladmin`), Postgres `pg_isready`, Redis `redis-cli ping`, consumed via
  `depends_on: { db: { condition: service_healthy } }`. Bare `depends_on`
  orders startup, not readiness — migrations race the DB without this.
- Named volumes for data: MySQL and MariaDB `dbdata:/var/lib/mysql`, Postgres 18+
  `pgdata:/var/lib/postgresql` (with a volume at `/var/lib/postgresql/data`, the
  right path up to 17, that image refuses to start). Bind mount only the code.
  On macOS bind mounts are slow — note it, and keep `vendor/`/`node_modules`
  in a container-local volume when the project is large.
- `env_file: .env` wires app config; compose `environment:` only for the
  container-specific overrides (`DB_HOST=db`, `REDIS_HOST=redis`).
- Host ports that avoid the common defaults if something already squats on
  them; document that personal port changes go in `compose.override.yml`
  (gitignored), never edits to the committed file.

## Verification protocol

Generated-but-unbooted is not done. Run, in order:

```
docker compose config -q                        # syntax + interpolation
docker compose up -d --wait                     # healthchecks actually pass
docker compose exec app php artisan migrate     # DB reachable, creds right
curl -fsS http://localhost:<port>/              # the app answers
```

On any failure read `docker compose logs <service>`, fix, re-run from the
failed step. Report each command with its actual result — never "should work".

## What NOT to generate

- Services nothing references: no elasticsearch "just in case", no S3 server for
  a production-only bucket, no worker for a sync queue.
- Production concerns: TLS termination, orchestrator manifests, replicas,
  logging drivers. This is a dev environment, not a deployment.
- A replacement for a working setup: if compose/Dockerfile already exist,
  audit them (docker-best-practices guide) and propose diffs — never
  overwrite without showing the diff and getting an explicit yes.

## Anti-patterns

- `latest` or major-only image tags — rebuilds silently change versions.
- Guessing extensions from framework docs instead of the `ext-*` requires.
- Bare `depends_on` without health conditions, then shrugging at flaky boots.
- Copying .env values into committed `environment:` blocks — secrets in YAML.
- Declaring done when `docker compose config -q` passes without booting.
- Re-scanning the repo when an `inspect-stack` report from this session exists.
