---
name: develop-laravel
description: "Implement or review Laravel and Inertia applications, especially query counts, authorization, migrations, queues and locale consistency."
---

Read composer.json, composer.lock, the frontend lockfile and the local project instructions. Check
the installed Laravel, Inertia server and client adapter versions separately. Confirm uncertain
release-specific APIs against that version.

Trace a request through policy, validation, write and resource. Test ownership separately from route
access, constrain assignable fields and follow the project's controller, Livewire or Filament
conventions. Count relationship queries at serialization time. Compare a one-item result to a page
of distinct related rows. Eager-load what the resource reads.

Check transactional dispatch, retry idempotency and serialization of queued jobs across deploys. For
Inertia, test shared versus deferred props, partial reloads, error bags and back navigation. On
localization changes, run `python3 "$S/scripts/i18n_parity.py" . --json` to check placeholder and
key parity. Use the configured runtime for targeted tests and verify affected routes.
