# Changelog

All notable changes to the `database` plugin. Entries start at 0.8.3; earlier
releases were not recorded here and are not reconstructed.

## 0.13.5 — 2026-12-22

- guard: comments, README and lane row no longer hand a statement run at the shell to command-guard, which was removed. Permission rules and auto mode cover it. No rule changed. <!-- removed-ok -->

## 0.13.4 — 2026-12-22

- **Agents follow the session's effort level.** `effort: xhigh` is gone from this plugin's agents: on Opus 5.6 a reviewer found the same planted bugs at `medium` and `xhigh`, in about half the time and at a lower cost. Set the level with `/effort`. Standing: recorded; measured on one reviewer role only.
- **A worker rejects a finding that is wrong.** It checks each finding against the code, fixes the ones that hold and returns the others with the line that shows why; before, it was told the review's judgment stands. Standing: recorded.
- The engineer's checklist orders composite indexes as the SQL skill does: equality columns first, then the range or sort column. Standing: recorded.
- Current Opus and Fable sessions may compress the skills' procedure steps; before, only a Fable session could. Standing: recorded.

## 0.13.3 — 2026-12-19

- **Skill descriptions name the skills they route to.** `sql-best-practices` sent MariaDB rules to "mariadb" and slow queries to "performance", and `mariadb-best-practices` sent generic SQL to "sql", names no skill carries. They now say `mariadb-best-practices`, `resilience:performance-tuning` (a skill of the resilience plugin, so it carries the plugin's name) and `sql-best-practices`. Standing: recorded.
- **`references/pgvector.md` no longer points an installer at a skill they do not have.** "Run the digest-refresh project skill" named a skill of this repository only; it now says to confirm a version-pinned claim against the pgvector README. Standing: recorded.
- **The guard's header and comments say "noted" where they said "asks".** The hook has only noted since 0.13.0; two Misses entries and four comments still said a drop or a missing WHERE asked. No behaviour change. Standing: recorded.
- **sql-best-practices yields MariaDB-specific rules to mariadb-best-practices** in its lane row, as its description already does. Standing: gate for the row's form (`pc_lanes_resolve`); nothing reads it at runtime.

## 0.13.2 — 2026-12-18

- **A rewrite of a file is not noted again for drops already noted.** The destructive-SQL note fired on every whole-file Write of a file whose content held a `DROP TABLE` or a `Schema::drop` call, saying "this change adds" it each time (four times in one session on 2026-12-18, rewriting a guard's own rule table). A Write now goes unnoted when its destructive-looking lines are exactly the ones noted for that file in this context (a session, or a subagent's own transcript) in the last two hours. One more drop, a TRUNCATE beside it, another file and another session are noted; every Edit is noted, since its text is new. The two-hour limit bounds a marker that outlives a compaction; a write rejected after its note still spends it (the header says so). A symlinked state directory is never written through. Two earlier designs were dropped in review: judging only the lines a Write changed missed lines inside an existing SQL string, deletions that switch a drop on and moved lines; one note per file and finding hid a new drop added by an Edit. Standing: gate — `scripts/__tests__/guard.test.sh`, ten cases, the second of which master's hook fails.

## 0.13.1 — 2026-12-10

- **`false`, `0` and `no` in the environment switch it off too.** `CC_DB_GUARD` was read for `off` alone, so `=false` left the hook on without a word, though the same value in /config turned it off. Any case counts (`FALSE`, `OFF`), spaces around the word do not, and the variable still beats /config. Standing: gate — `scripts/smoke/option-resolver-tests.sh`.
- **A session in a symlinked directory judges the right project.** With the working directory a link into a package (`repo/link` → `repo/packages/app`), the project root was taken one or more directories above the repository, so files beside the repository counted as the project's and an engine named there was read. It is now the repository's own root. Outside a link nothing changes, a symlinked `/tmp` (macOS) included. A link from outside the repository takes the repository's real path, so a hook that judges only files inside the root says nothing of one named through that link. Standing: gate — `route.test.sh` in skill-router.

## 0.13.0 — 2026-12-02

- **The destructive-SQL guard notes instead of asking.** `hooks/guard.sh` now shows the user a `systemMessage` and gives the model the same text as `additionalContext`; the write goes ahead. Writing a migration or a `.sql` file runs no SQL, and command-guard still judges the statement when a client runs it. The ask stalled unattended runs and was auto-denied under `-p`. What is noted, and what stays silent, is unchanged. Standing: gate — `guard.test.sh` now asserts a note and no permission decision on all 181 cases.

## 0.12.3 — 2026-11-23

- **database-engineer reaches the rubric skills without a dispatcher.** When no dispatch injects a skill's Read path, the worker now Reads this plugin's skills at `${CLAUDE_PLUGIN_ROOT}/skills/<name>/SKILL.md` and another plugin's from its `installPath` in `claude plugin list --json`, falling back to the plugin cache. Only skills matching the detected stack are read, and one it cannot find or is denied is named in its return as not applied. Before, a direct dispatch with no skill-router evidence ran without its rubric and said nothing. A literal `CLAUDE_PLUGIN_ROOT` inside a skill it Reads is read as that skill's plugin root, so scripts a skill names resolve. Standing: recorded; `pc_agent_skill_reach` checks the body names each skill, not that the agent reads it.
- **database-engineer returns a backup question instead of asking.** "If no backup path is confirmed, stop and ask" became "stop and return the question to the caller": a subagent cannot ask the user. Standing: recorded.

## 0.12.2 — 2026-11-21

- **The destructive-SQL guard no longer asks about a `deleteMany` wipe in a test or seed file.** A bare `deleteMany()` or `deleteMany({})` in `__tests__/`, a `.test.` or `.spec.` file, a `seeds/` or `seeders/` directory, or a file with `seed` in its name is teardown. With no prompt to answer, the ask was auto-denied, so a headless run writing test setup failed its turn. Migration, script and backfill paths run on real data and still ask, and so do `updateMany({})` and `remove({})` everywhere. Misses: a wipe in a seed file that runs in production. Standing: gate (`guard.test.sh`, 9 new cases).
- **`references/galera.md` corrects two quorum claims.** A two-node cluster loses quorum when a node crashes or is cut off, but a node that leaves gracefully is subtracted from the count, so the survivor stays primary. A non-primary node rejects every query except SET and SHOW, reads included, unless `wsrep_dirty_reads=ON`. Checked against Galera's documentation on mariadb.com.

## 0.12.1 — 2026-11-16

- **`database-engineer` checks before writing new code and before handing back.** Before adding a helper, class, component, factory or status list it greps the repo for one and extends what exists; it extracts a shape on its second use; after fixing a pattern it greps sibling files for the same pattern; it keeps a card's `<invariant>`, `<reuse>` and `<interface>` lines and reports how each invariant holds. Before hand-back it runs the project's own linters and analyzers on every touched file, tests included, in addition to the tests, and reports an analyzer whose config skips one of them. Why: reviews of two real runs traced most post-build fix rounds to cross-card contract gaps and code rewritten beside an existing helper, and one run never ran its configured analyzer.
- Standing: agent-graded (agent text; no harness reads a worker's return).

## 0.12.0 — 2026-11-14

### Changed
- **`.cc-artifacts/taskmaster/` is a doc surface.** taskmaster now writes its specs and cards there instead of `taskmaster-docs/`, so `hooks/guard.sh` exits early on a Write or Bash write under it, as it does under `taskmaster-docs/`, which stays a doc surface for older projects. Another plugin's folder under `.cc-artifacts/` is still judged. Standing: gate (`guard.test.sh`: a Write and a relative Bash heredoc under the new folder allowed, and a `.cc-artifacts/scratch/` neighbour still asking).

## 0.11.10 — 2026-11-08

### Changed
- **SQL keywords ask only where SQL runs.** The retro's three React/TSX writes (Laravel
  starter-kit `app-logo.tsx`, `team-switcher.tsx`, `user-dropdown-menu.tsx`, retro
  2026-11-05 #19) asked "TRUNCATE" on 0.11.3 and were already silent on 0.11.9, but UI text
  and identifiers in `.ts`/`.tsx` still asked: an enum member `TRUNCATE = "…"`, button text
  "TRUNCATE the log view", "Drop table rows here", "Delete from favorites", "Update your
  account and set a new password", "Create index page", a `// TODO: drop table …` comment.
  `DROP TABLE/DATABASE/SCHEMA`, `TRUNCATE`, an unqualified `DELETE`/`UPDATE`, `CREATE INDEX`
  and the rewriting `ALTER` now count in a `.sql`/`.pgsql`/`.psql`/`.ddl` file or under
  `migrations/`, `migration/`, `db/migrate/` or `alembic/`; elsewhere only inside a raw-query
  call (`query(`, `execute(`, `exec(`, `raw(`, `statement(`, `unprepared(`, `addSql(`,
  `executeStatement(`, `executescript(`, `execute_sql(`, `*_query(` such as `mysqli_query(`,
  `pg_query(` and diesel's `sql_query(`, `unsafe(`, `createNativeQuery(`, `.run("…"`,
  `` sql` ``, `$executeRaw`, `DB::delete(` and driver variants) or a line naming a SQL client
  (`psql` and its peers, `pgcli`, `duckdb`, `wrangler d1 execute`), from the opener until its
  parentheses and quotes close, a heredoc it opens included. A client line, or a call chained on a call result (`…).executeUpdate()`),
  is read from the line's start. Migration-DSL drops and the NoSQL shapes are read everywhere,
  as before. Trade: what asked on 0.11.9 and is silent now, outside a SQL file or a
  migration: SQL built in a variable and passed to the call later
  (`const q = "TRUNCATE TABLE x"; pool.query(q)`, pinned in the harness); a call or client off
  the list (`jdbcTemplate.update(`, C#'s `CommandText`, `pg_query_params(`, `mycli`, `litecli`,
  `usql`); a `.run(` whose statement is not a string on the same line; SQL on the line above
  a chained opener (`em.createQuery("…")` then `.executeUpdate()` on the next line).

### Fixed
- **A `down()` that drops a table its migration did not create asks again.** 0.11.4 cut every
  rollback method from judging, so `Schema::table('users', …)` in `up()` with
  `Schema::dropIfExists('users')` in `down()` passed in silence; reproduced for Laravel, Rails
  and Alembic. The cut now exempts only a drop of a table the migration creates
  (`Schema::create`, `createTable(`, `create_table`, `CREATE TABLE`; for an Edit, also read
  from the target file on disk with the call's own replacements applied). A create in a
  comment, under `IF NOT EXISTS` or `if_not_exists`, or of a name tested by `hasTable`,
  `table_exists?` or `has_table` creates nothing. A drop of any other table, every table, a
  database or a schema in `down()` asks, and so does one on the `down()` opener's own line
  (`def down; drop_table :users; end`). Only the drop rules skip `down()`; every other rule
  reads it, so a `TRUNCATE` or a `CREATE INDEX` there asks. A new create-table migration's
  `down()` stays silent.
- Standing: gate — `guard.test.sh` 98 → 168 checks. 33 fail against 0.11.9: 13 that must be
  silent (12 near-misses, one a Bash heredoc, and the pinned variable trade), 17 rollback
  cases that must ask (six drops of a table, or every table, the migration did not create;
  six of a table created only conditionally or in a comment; three one-line rollbacks; a
  `TRUNCATE` and a `CREATE INDEX` in `down()`), and three Edit/MultiEdit cases read against
  the file on disk.
  The raw-SQL cases (`pool.query`, a multi-line `` sql` `` template, `$executeRaw`,
  `cursor.execute("""…""")`, `db.Exec`, `DB::statement`, `DB::unprepared(<<<SQL`,
  `DB::delete`, `psql -c`, a psql heredoc, and one per driver API and client added above) ask
  on both. Four scope cases now carry a raw call, so they still test the scope rule and not
  the file type. Every check also passes under busybox awk; gawk was not available to test.
  Median per Write, two passes of 21 interleaved runs at load average 5–6:
  13.6 / 14.8 → 14.2 / 16.0 ms on `app-logo.tsx`, 14.5 / 15.1 → 15.5 / 16.6 ms on a create
  migration.

## 0.11.9 — 2026-11-08

### Added
- **The `sql-best-practices` migration rules run squawk when it is already installed.** For changed
  Postgres `.sql` migrations, the skill gives the command `squawk --reporter gcc --pg-version
  <detected>`. squawk runs offline and reads the project's `.squawk.toml`. Each output line becomes a
  finding. A Rails app with `strong_migrations` is pointed at its own `bin/rails db:migrate`, where
  those checks run, and the review never runs a migration itself. The `/code-review:review` fan-in
  and the `database-engineer` worker both read this section. When squawk is not installed, the review
  says it was not run and goes on. It never installs squawk. Standing: recorded — nothing checks the
  run happened.

## 0.11.8 — 2026-10-31

### Fixed
- **A `CREATE INDEX` on MySQL or MariaDB no longer asks for `CONCURRENTLY`.** Every `CREATE INDEX`
  outside a SQLite project asked, labelled "(PostgreSQL; other engines lock regardless)", and advised
  `CREATE INDEX CONCURRENTLY`, which is a syntax error on MySQL and MariaDB, where InnoDB builds a
  secondary index online by default. The guard now reads the engine from the nearest directory, between
  the target's and the project root, holding wrangler's `d1_databases`, a Prisma `provider`, a
  `drizzle.config.*` `dialect`, a compose `image:` line, or `DB_CONNECTION` in `.env`/`.env.example`
  (mysql, mariadb, pgsql; `sqlite` there is still no evidence). SQLite, MySQL and MariaDB: silent.
  PostgreSQL: the same ask and advice as before, labelled "(PostgreSQL)". No engine, or two in that
  directory: the ask names both forms, `CONCURRENTLY` for PostgreSQL and `ALGORITHM=INPLACE LOCK=NONE`
  for MySQL/MariaDB, with Galera's TOI stall. Residual: a Galera cluster's TOI stall on an online build
  is not asked. Harness cases "engine: …" and the two CREATE INDEX "lock reason" cases in
  `guard.test.sh` pin it; nine of them fail against 0.11.7.

## 0.11.7 — 2026-10-28

### Changed
- **Comments cut to what a reader needs; behaviour unchanged.** `hooks/guard.sh` (shared-block comments): each keeps a header saying what it does and misses, and one line per trap the code cannot show; the history moved to the marketplace repository's rationale/derivations/, which an install does not contain.

## 0.11.6 — 2026-10-28

### Changed
- **Hook comments cut to what a reader needs; behaviour unchanged.** `hooks/guard.sh`: each keeps a header saying what it catches and misses, and one line per trap the code cannot show; the history moved to the marketplace repository's rationale/derivations/plugin-database.md, which an install does not contain. Every hook parses to the same code as before (comments ignored).

## 0.11.5 — 2026-10-26

### Changed
- **The destructive-SQL ask is shorter; which writes ask is unchanged.** It names what the
  change adds, what to confirm (a backup or tested rollback, only the rows you mean, or the
  non-blocking form for a locking change), the file, and `CC_DB_GUARD=off`. Gate:
  `guard.test.sh` pins both texts.

## 0.11.4 — 2026-10-14

### Fixed
- **Tailwind's `truncate` class no longer asks as SQL.** The TRUNCATE rule matched
  `truncate <word>` in any case, so a component line such as `className="truncate text-xs"`
  drew the destructive-SQL ask, repeatedly, in background workers and auto mode with nobody
  to answer it. The rule now fires on an uppercase `TRUNCATE <x>`, or on `truncate table` in
  any case followed by a table name, so the Tailwind pair `truncate table-cell` stays silent
  too. The any-case form also skips a line carrying a class list (`class=`, `className=`,
  `:class=`, `class:`, `clsx(`, `cn(`, `cva(`, `` tw` ``), so `className="truncate table w-full"`
  stays silent; an uppercase `TRUNCATE` still asks on such a line. Residual: a lowercase
  `truncate users` without `TABLE` is no longer asked, and a class string built outside an
  attribute or helper (`const c = "truncate table w-full"`) still asks. Harness cases
  "Tailwind truncate class", "Tailwind truncate table-cell", "className truncate table",
  "Vue :class truncate table", "cn() truncate table", "class string outside a helper",
  "TRUNCATE without TABLE", "lowercase truncate table" and "lowercase truncate table, .sql"
  in `guard.test.sh` pin it; the first fails against 0.11.3.
- **A new create-table migration no longer asks because its `down()` drops the table.** The
  rollback method is the escape this guard's own header grants, yet `Schema::dropIfExists` in
  `down()` drew the destructive-SQL ask on every new migration; sessions stalled 969 s and
  1,454 s on an ask nobody was there to answer. The rollback method is now cut before the text
  is judged, from its opener to the next method: `function down(` in a PHP file under
  `migrations/` (Laravel, Doctrine), `def down` under `db/migrate/` (Rails) and `def downgrade(`
  in `alembic/versions/` or `migrations/versions/` (Alembic), on a Write, an Edit and a Bash
  heredoc alike. A drop in `up()`, or in a helper method declared after `down()`, still asks.
  An opener counts only where it leads its line (PHP's may follow `public`, `protected`,
  `private`, `static` or `final`), so a comment or string in `up()` naming `function down()`
  cuts nothing; and a MultiEdit's edits are cut one by one, so a `down()` added by one edit
  does not hide a drop another edit puts in `up()`.
  Residual: a Knex, TypeORM or Sequelize rollback still asks (their `down` is spelled several
  ways with no line marking where it ends), an Edit or MultiEdit edit whose new text sits
  inside `down()` without the opener still asks, and code sharing a line with the `down()`
  opener is skipped.
  Harness cases "create migration, dropIfExists in down()", "drop in up() still asks", "drop
  in a helper after down() still asks", "down() opener outside migrations/ is not cut", "rails
  def down drop_table", "alembic downgrade drop_table", "alembic drop_table in upgrade still
  asks", "comment naming down() in up() cuts nothing", "string naming down() in up() cuts
  nothing", "multiedit: down() in edit 1 does not cut edit 2's drop", "multiedit: a drop in an
  edit's own down() is still cut" and "bash: create migration written by heredoc, drop only in
  down()" pin it; the five that expect silence fail against the hook before this change.
- **Scratch outside the project no longer asks** (2026-10-15). Scratch probes under `/tmp`
  and a test fake outside the repository drew the ask, because only documentation surfaces
  were exempt. A target under neither `CLAUDE_PROJECT_DIR` nor the payload cwd's root (its git
  toplevel, else `CLAUDE_PROJECT_DIR` when the cwd is under it, else the cwd), or under
  `$TMPDIR` (default `/tmp`) while the root holding it is not there, is now skipped on a Write,
  an Edit and a Bash heredoc alike. `CLAUDE_PROJECT_DIR` counts because the cwd follows the
  shell's `cd`: with the shell in a sibling repo, a `DROP TABLE` migration written into the
  project was skipped on this version's first cut. The rule is the shared
  `templates/blocks/write-scope.md`, which security's `write-scan` carries byte-for-byte. Both
  sides are compared symlink-resolved, and a path not created yet by its nearest existing
  directory. The check runs only for a target that would ask, so a write with no hit costs
  what it did. Residual: a sibling repo or worktree written by absolute path from outside both
  roots is skipped too, and a payload with no cwd and no `CLAUDE_PROJECT_DIR` keeps only the
  temp-dir rule.
- **No CONCURRENTLY ask on SQLite** (2026-10-15). SQLite (Cloudflare D1, Turso) has no
  `CREATE INDEX CONCURRENTLY`, so the lock-hazard ask gave advice that cannot be followed.
  The guard read no project config before. For a `CREATE INDEX` that would ask, it now reads,
  from the target's directory up to the root holding it, wrangler's `d1_databases`, a Prisma
  `provider = "sqlite"` and a `drizzle.config.*` dialect `sqlite` or `turso`; when one names
  SQLite there is no ask. Laravel's `.env` is not read: `DB_CONNECTION=sqlite` is Laravel 11+'s
  default local config, so a PostgreSQL-in-production app lost the ask on this version's first
  cut. A data-loss statement still asks. Residual: with no cwd and no `CLAUDE_PROJECT_DIR`
  nothing is detected; Laravel's `.env`, Rails' `database.yml`, Django settings and a DSN in
  code are not read; a project whose config names SQLite while the migration targets another
  engine is not asked.
  Harness: 23 `guard.test.sh` cases (`scope:` and `sqlite:`); the nine that expect silence fail
  against the hook before this change, and the fourteen that still ask (a target in the
  project, a new dir in it, no cwd outside `$TMPDIR`, a project that lives in `$TMPDIR`, a Bash
  heredoc into the project, `DROP TABLE` on D1, Prisma on PostgreSQL, Laravel on `pgsql` and
  on `sqlite`, a monorepo sibling without the config, a migration into the project and a write
  into the cwd's repo with the shell in a sibling repo) pass on both; of those, the
  sibling-repo migration and Laravel's `sqlite` `.env` were silent on this version's first cut.

## 0.11.3 — 2026-10-04

- **Hook comments cut to contract and limits; behaviour unchanged.** The shared blocks in `hooks/guard.sh` keep each function's contract and limits in a few lines; the derivations and history moved to the marketplace repository's `rationale/`. The hook parses to the same code as before, compared by bash's own parser with comments ignored.
- The `database-engineer` agent's code-shape rule adds required call order to the docblock facts a signature cannot state (units, ownership, what throws). Its effect on what the agent writes is unmeasured.

## 0.11.2 — 2026-10-01

- The shared Bash-write parsers end a command at a lone `&`. Text a command writes after a backgrounded one is now read (`sleep 1 & echo "<text>" > f` was skipped), and a heredoc body is no longer judged as the content of a file a later command on the same line writes (in `cat <<EOF & echo done > log.txt` the body was attributed to `log.txt`). The destructive-SQL guard carries both updated blocks.
- Not read: text in a command that a `&` inside `$(( ))` or `${ }` ends early.

## 0.11.1 — 2026-10-01

- The destructive-SQL guard carries the updated shared Bash-write parser: the shared `cc_bash_write_targets` block now returns every file a `sed -i` / `perl -i` command edits instead of its last word, never a trailing redirect (`sed -i … tsconfig.json 2>/dev/null` used to yield `2>/dev/null`), and recognises GNU `--in-place[=SUF]` and BSD `-I`.
- What the guard judges on Bash is unchanged: heredoc bodies and `echo`/`printf` text. The result of a `sed -i` edit is still not read.

## 0.11.0 — 2026-09-30

- **Off-switches are now `/config` options:** `cc_db_guard`, under `/config` (or `/plugin configure database`), each with today's default. The environment variable (`CC_DB_GUARD`) still overrides its option. An interactive `/plugin install` now shows a Configure dialog for these options; it is optional — Esc keeps the defaults.

## 0.10.2 — 2026-09-29

### Fixed
- **The destructive-SQL guard was blind to files written through Bash.** Its matcher was
  `Write|Edit|MultiEdit`, so `cat > db/migrations/0003.sql <<'SQL'` carrying a `DROP TABLE`
  was never read, while the same text through Write asked. The matcher now includes
  `Bash`: a heredoc body or echo/printf text whose pipeline writes a file is judged by the
  same patterns as a Write (now one `judge_sql` function both paths call), with the same
  doc-surface exemption applied to the written path, and the ask names that file. The
  shared `cc_bash_write_targets` and `cc_bash_write_chunks` blocks are pasted verbatim.
- **Boundary:** SQL fed to a SQL client is not scanned, whether the client writes no file
  (`psql <<EOF`, `mysql -e`) or its output is logged (`psql <<EOF > run.log`) — it stays
  `command-guard`'s, the `yields_to` edge in `lane.tsv`, so one `psql` call never asks <!-- removed-ok -->
  twice. A relative Bash target is joined to the payload `cwd` before the doc-surface and
  script-path tests, so it is classified as a Write of the same file would be.
- **Not caught on Bash**, named in the hook header: interpreter writes (python `open()`,
  php `file_put_contents`), `cp`/`mv`/`install` of a file already holding the statement,
  `sed -i`/`perl -i` substitution text, a relative target after an in-command `cd`, a
  doc surface listed first in a multi-target `tee`, `{ …; } > f` groups, a path held in a
  variable, here-strings, printf format
  substitution, a quoted string or `\` continuation spanning lines, and a second heredoc
  opened on one line.
- Latency, non-write Bash: 17.4 ms median, 18.7 ms max (20 runs).

## 0.10.1 — 2026-09-25

### Changed
- `hooks/hooks.json` quotes `${CLAUDE_PLUGIN_ROOT}` in every hook command. Claude Code 2.1.282's `plugin validate --strict` rejects the unquoted form (an install path with a space splits into several words); the marketplace's CI pin moved to 2.1.282 with it.

## 0.10.0 — 2026-09-22

### Fixed
- **The migration-DSL drop row was blind to Rails, GORM and Django**, while the hook's
  own header claimed "every other migration DSL". Three causes, each silencing a whole
  ecosystem: the match was case-SENSITIVE, so GORM's `Migrator().DropTable(` never fired;
  it required a `(`, so Rails' `drop_table :users` never fired; and it listed no Django
  operation, so `migrations.DeleteModel`/`RemoveField`/`DeleteField` never fired. The row
  is now case-insensitive, accepts the Ruby symbol argument form, and carries the three
  Django names. The symbol form requires a space before the `:` and an identifier after
  it — a bare `[(:]` also matched `dropAll: boolean` in a TS interface and
  `dropTable: false` in a config file, both measured, neither a migration.
- **Prisma's `deleteMany()` takes no argument**, so requiring an empty object `({})` made
  the commonest delete-everything shape the one this never asked about. A bare
  `deleteMany()` now asks; the bare-parens form is scoped to `deleteMany` alone, because
  extending it to `remove` would fire on every DOM `element.remove()`.
- The header's coverage claim is now a literal list with its own residual: a drop spelled
  outside that list — `drop_table 'users'` with a quoted string, a name built at runtime —
  passes silently.
- `README.md` said an unanswerable `ask` "stalls a headless run". It does not: with no
  interactive prompt, `ask` is **auto-denied**. Corrected, with the standing named.

### Changed
- Fixtures for all of the above, both directions, in `scripts/__tests__/guard.test.sh`.

## 0.9.3 — 2026-09-22

### Fixed
- `agents/database-engineer.md` rendered its two-skill `bestpractices-skill` list as one
  skill name ("the `sql-best-practices,mariadb-best-practices` skill"); the rubric line
  now names each listed skill in order. Template fixed in the same change.

### Added
- `sql-best-practices` carries three worked bad/good pairs again — sargable predicates,
  NULL three-valued logic, keyset pagination. The 2026-08-27 cap raise to 200 lines was
  justified by restoring these and never did; body is 185 lines.

## 0.9.2

### Fixed
- **The guard's own documentation described a guard three releases out of date.** Its
  header, the README section and the `lane.tsv` trigger all named only
  `DROP`/`TRUNCATE`/unqualified `DELETE`-`UPDATE`, so nothing told a reader that it
  also asks on a Prisma/Drizzle/TypeORM/Doctrine/Knex/Alembic drop (0.9.0), on a
  lock-taking `CREATE INDEX` or table-rewriting `ALTER`, or on the NoSQL twins
  (`deleteMany({})`, `.dropDatabase()`, an off-script DynamoDB `Scan`) — and the
  `lane.tsv` trigger additionally claimed a **column/table RENAME**, which this guard
  has never matched and which stays agent-graded in `sql-best-practices`.
- **The README never named the off-switch.** `CC_DB_GUARD=off` shipped in 0.9.1 and was
  reachable only from the ask message. It is now in the README, with the
  documentation-surface exemption (`.md`, `.txt`, `taskmaster-docs/`) and the
  `command-guard` boundary that `lane.tsv` already encoded. <!-- removed-ok -->

## 0.9.1

### Fixed
- **The destructive-schema guard now has an off-switch**, `CC_DB_GUARD=off`. It previously had none, which matters most under a hands-off run where an unanswered `ask` stalls.

## 0.9.0

### Added
- **The guard recognises migration DSLs other than Laravel's.** It knew SQL keywords and
  `Schema::drop*`, which meant a Prisma, Drizzle, TypeORM, Doctrine, Knex or Alembic
  repo — every JS/TS and Python project this plugin claims to serve — got no ask on a
  drop, because none of those tools emits the SQL this guard was reading. `dropTable`,
  `dropTableIfExists`, `drop_table`, `dropSchema`, `drop_schema`, `dropAll` and
  `drop_all` now fire the same ask, with the same escape: a `down()` legitimately drops.
## 0.8.3

### Fixed
- **The destructive-SQL guard was blind to Laravel's `Schema::drop*`.**
  `Schema::dropIfExists('users')` in a migration's `up()` is `DROP TABLE users`
  spelled without the keywords, and the guard matched keywords only — so the one
  migration shape an agent writes most in a Laravel repo was the one it never asked
  about. `Schema::drop`, `dropIfExists`, `dropAllTables`, `dropAllViews`,
  `dropDatabase` and `dropDatabaseIfExists` now draw the same `ask` as `DROP TABLE`;
  `Schema::table(...)->dropColumn(...)` does not (a column, not a table). Four
  harness cases.
