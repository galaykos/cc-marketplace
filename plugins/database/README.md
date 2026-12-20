# database

Relational databases in one plugin. The **sql-best-practices** skill works on any
engine. The **mariadb-best-practices** skill covers the MariaDB dialect. It loads only
for MariaDB, after the engine is detected. Reviews run through `/code-review:review`.
A `database-engineer` agent applies schema, migration, indexing and pooling work through
the project's migration tooling. A PreToolUse guard notes to you and the model when a
write adds a destructive statement; the write goes ahead.

## Install

```bash
/plugin marketplace add galaykos/cc-marketplace
/plugin install database@cc-plugins-marketplace
```

## Review

```bash
/code-review:review database/migrations/2026_08_21_add_status.php
/code-review:review db/migrations/2026_add_orders_index.sql
/code-review:review                 # reviews the current diff
```

`/code-review:review` (the code-review plugin) detects the engine and version (never
from a `.sql` file alone), reviews statements, schemas and migrations against
`sql-best-practices`, and adds `mariadb-best-practices` when the engine is MariaDB —
severity-sorted one-line findings with fixes, routed to `database-engineer` on apply.
The plugin's own review entry was retired on 2026-09-14.

## Skills

| Skill | Reach for it when |
|---|---|
| `sql-best-practices` | Any statement on any engine — sargable predicates, join correctness, composite index logic, NULL three-valued traps, transaction and isolation discipline, constraints as truth, keyset pagination, expand → migrate → contract migrations with a rollback path, parameterized queries, pool sizing |
| `mariadb-best-practices` | MariaDB 10.6+ specifically — the not-MySQL divergences, `RETURNING`, sequences, system-versioned tables, the native UUID type, uca1400 collations, JSON-as-LONGTEXT, Galera multi-master awareness (`references/galera.md`) |

Other engines (MySQL, PostgreSQL) have no dialect skill here: their version-idiom
maps measured zero against a blind control (`rationale/measured-zero-shapes.md`), so
they get the engine-agnostic pass with dialect concerns named as such. MariaDB survives
because its rules diverge from what the model assumes is MySQL.

## Destructive-SQL guard

A PreToolUse hook on Write/Edit, and on a Bash heredoc or echo written to a file,
inspects new file content and adds a note, without stopping the write, when it
introduces data loss or a lock hazard:

| Tier | Shapes | Standing |
|---|---|---|
| data loss | `DROP TABLE/DATABASE/SCHEMA`, `TRUNCATE` (uppercase, or `truncate table` in any case on a line with no class list), an unqualified `DELETE`/`UPDATE` with no `WHERE` — these SQL keywords, and the lock-hazard ones below, count only in a `.sql` file, a migration (`migrations/`, `db/migrate/`, `alembic/`), a raw-query call (`query(`, `execute(`, `exec(`, `raw(`, `statement(`, `unprepared(`, `addSql(`, `executeStatement(`, `executescript(`, `execute_sql(`, `*_query(`, `unsafe(`, `createNativeQuery(`, `.run("…"`, `` sql` ``, `$executeRaw`, `DB::delete(` …) or a line naming a SQL client (`psql` and its peers, `pgcli`, `duckdb`, `wrangler d1 execute`), read from the line's start when a client or a call chained on a call result opens it, so Tailwind's `truncate` and UI text such as "Drop table rows here" stay silent; Laravel's `Schema::drop*(`; the same statement as spelled by Prisma, Drizzle, TypeORM, Doctrine, Knex, Alembic, Rails, GORM and Django (`dropTable`, `drop_table :users`, `dropSchema`, `drop_all`, `DeleteModel`, `RemoveField`, `DeleteField`, …), matched case-insensitively; and the NoSQL twins — `deleteMany`/`updateMany`/`remove` with an empty filter, a bare `deleteMany()` (either `deleteMany` form in a test or seed file — `__tests__/`, `.test.`, `.spec.`, `seeds/`, `seeders/`, `seed` in the file name — passes: teardown, not data loss), `.drop()`/`.dropCollection()`/`.dropDatabase()` | **note** — a `systemMessage` plus `additionalContext`, never a decision (an `ask` before 0.13.0); fixtures in `scripts/__tests__/guard.test.sh` |
| lock hazard | `CREATE INDEX` without `CONCURRENTLY`, except where config names SQLite (no `CONCURRENTLY`) or MySQL/MariaDB (InnoDB builds a secondary index online by default). The engine comes from the nearest directory, between the target's and the project root, holding wrangler's `d1_databases`, a Prisma `provider`, a `drizzle.config.*` `dialect`, a compose `image:` (postgres, mysql, mariadb …) or `DB_CONNECTION` in `.env`/`.env.example` (mysql, mariadb, pgsql; not `sqlite`, Laravel 11+'s local default). PostgreSQL gets the `CONCURRENTLY` advice; no engine, or two in that directory, gets both engines' forms. Galera's TOI stall on an online build is not asked (`mariadb-best-practices`); a table-rewriting `ALTER` (column TYPE change, `SET NOT NULL`), a DynamoDB `Scan` on a path that is not a script/migration/seed/test | **note** — same tier, different message |
| everything else in `sql-best-practices` | expand→migrate→contract ordering, index choice, pool sizing, rollback notes | **agent-graded** — a reviewer applies them; no script does |

It notes, never asks or denies: writing a file runs no SQL, down-migrations legitimately drop,
and command-guard judges the statement when it runs. It fails open on any error.
`CC_DB_GUARD=off` disables it for the session, and the note says so. A migration's rollback method — `function down(` in a PHP file under `migrations/`
(Laravel, Doctrine), `def down` under `db/migrate/` (Rails), `def downgrade(` (Alembic), each
from its opener line to the next method — may drop what the migration creates
(`Schema::create`, `createTable(`, `create_table`, `CREATE TABLE`, read for an Edit from the
file on disk with the call's own replacements applied), so a new create-table migration whose
`down()` drops the table draws no note. A create in a comment, under `IF NOT EXISTS` or
`if_not_exists`, or of a name tested by `hasTable`, `table_exists?` or `has_table` creates
nothing. A `down()` that drops any other table, every table, a database or a schema is noted, and
so does a drop in `up()` or in a helper. Only the drop rules skip `down()`; every other rule
reads it, so a `TRUNCATE` or a `CREATE INDEX` there is noted (standing: **gate**,
`guard.test.sh`). A Knex, TypeORM or Sequelize rollback is still noted, and so is an
Edit or MultiEdit edit whose new text sits inside `down()` without the opener. Outside a SQL
file or a migration these pass unread: raw SQL built in a variable and passed to the call
later; a call or client off the list (`jdbcTemplate.update(`, C#'s `CommandText`,
`pg_query_params(`, `mycli`, `litecli`, `usql`); a `.run(` whose statement is not a string
on the same line; SQL on the line above a chained opener (`em.createQuery("…")` then
`.executeUpdate()` on the next line).
Scratch is not the project: a target under neither `CLAUDE_PROJECT_DIR` nor the payload
cwd's git toplevel, or under `$TMPDIR` (default `/tmp`) while the root holding it is not
there, is not judged, the rule security's `write-scan` uses (standing: **gate**,
`guard.test.sh`, the `scope:` cases). A payload with no cwd and no `CLAUDE_PROJECT_DIR`
keeps only the temp-dir rule.
Two things it deliberately does not reach: a **rename** of a column or table
(that rule is `sql-best-practices` § Migrations, agent-graded), and documentation —
`.md`, `.mdx`, `.markdown`, `.txt`, `.rst` and anything under `.cc-artifacts/taskmaster/` (an older
project's `taskmaster-docs/` too)
exit early, because a card that quotes a migration executes nothing. Until 0.13.0 the
guard asked, and with no interactive prompt to answer (`claude -p`, a headless agent, a
`dontAsk` session) an `ask` is **auto-denied**: one quoted migration failed the turn. A statement run at a shell with no file written (`psql <<EOF`, `mysql -e`), or
fed to a SQL client whose output is logged (`psql <<EOF > run.log`), stays
`command-guard`'s territory, which is the `yields_to` edge in `lane.tsv`. On
Bash, only a heredoc body or echo/printf text whose pipeline writes a file is read;
interpreter writes (python `open()`, php `file_put_contents`), `cp`/`mv`/`install`
of a file already holding the statement, `{ …; } > f` groups, a path held in a
variable and here-strings pass unread — the full list is in `hooks/guard.sh`'s header.

## Agent

`database-engineer` (worker, can edit) — detects the engine and version, reads the
existing schema and migration history, implements through the project's migration
tooling, and verifies against a local database when one is available. Destructive
operations need a confirmed backup or recovery path, or it stops and asks.

## Pairs well with

- **laravel** — the Eloquent side of the same queries
- **devops** — `/devops:init` spins up the local database services these reviews run against
- **resilience** — `/resilience:review --concern performance` measures a slow query before this plugin reshapes it
