#!/usr/bin/env bash
# Fixtures for plugins/database/hooks/guard.sh — the PreToolUse destructive-data
# guard. Run by CI via the plugins/*/scripts/__tests__/*.test.sh glob.
#
# The hook returns a note (systemMessage + additionalContext; since 0.13.0, an ask
# before) and never a decision, so a down-migration is never stalled; these fixtures
# assert WHICH writes earn the note and, just as importantly, which do not. A guard
# that flags every write is trained away in a day.
set -u
cd "$(dirname "$0")/../../../.." || exit 1
HOOK=plugins/database/hooks/guard.sh
rc=0
unset CLAUDE_PROJECT_DIR
# The runner's copy of the plugins is in the temp dir, where the hook skips a relative target as scratch: its TMPDIR is a folder beside that copy.
export TMPDIR="$(mktemp -d)"; trap 'rm -rf "$TMPDIR"' EXIT

command -v jq >/dev/null 2>&1 || { echo "SKIP: jq not found"; exit 0; }

payload() { jq -nc --arg f "$1" --arg c "$2" '{tool_name:"Edit",tool_input:{file_path:$f,new_string:$c}}'; }
bpayload() { jq -nc --arg c "$1" '{tool_name:"Bash",cwd:"/tmp",tool_input:{command:$c}}'; }
mpayload() { jq -nc --arg f "$1" --arg a "$2" --arg b "$3" '{tool_name:"MultiEdit",tool_input:{file_path:$f,edits:[{old_string:"a",new_string:$a},{old_string:"b",new_string:$b}]}}'; }

# want=note | allow (decision = a permissionDecision, which the hook never emits)
check() {
  local label="$1" want="$2" file="$3" content="$4" out got
  out=$(payload "$file" "$content" | bash "$HOOK" 2>/dev/null)
  if printf '%s' "$out" | grep -q '"permissionDecision"'; then got=decision; elif printf '%s' "$out" | grep -q '"systemMessage"'; then got=note; else got=allow; fi
  if [ "$got" = "$want" ]; then
    echo "PASS: $label ($got)"
  else
    echo "FAIL: $label — want $want, got $got"; rc=1
  fi
}

check_bash() {
  local label="$1" want="$2" cmd="$3" out got
  out=$(bpayload "$cmd" | bash "$HOOK" 2>/dev/null)
  if printf '%s' "$out" | grep -q '"permissionDecision"'; then got=decision; elif printf '%s' "$out" | grep -q '"systemMessage"'; then got=note; else got=allow; fi
  if [ "$got" = "$want" ]; then
    echo "PASS: $label ($got)"
  else
    echo "FAIL: $label — want $want, got $got"; rc=1
  fi
}

check_multi() {
  local label="$1" want="$2" out got
  out=$(mpayload "$3" "$4" "$5" | bash "$HOOK" 2>/dev/null)
  if printf '%s' "$out" | grep -q '"permissionDecision"'; then got=decision; elif printf '%s' "$out" | grep -q '"systemMessage"'; then got=note; else got=allow; fi
  if [ "$got" = "$want" ]; then
    echo "PASS: $label ($got)"
  else
    echo "FAIL: $label — want $want, got $got"; rc=1
  fi
}

# --- relational hazards (pre-existing behaviour, locked here for the first time)
check "DROP TABLE"                    note   db/migrate.sql   'DROP TABLE users;'
check "TRUNCATE"                      note   db/migrate.sql   'TRUNCATE TABLE sessions;'
# 0.11.4: Tailwind's `truncate` class asked as SQL. Uppercase TRUNCATE, or any-case
# `truncate table`, still asks; lowercase `truncate users` without TABLE is the residual.
check "TRUNCATE without TABLE"        note   db/migrate.sql   'TRUNCATE users;'
check "lowercase truncate table"      note   db/migrate.sql   'truncate table users'
check "Tailwind truncate class"       allow src/Card.tsx     '<p className="truncate text-xs">{title}</p>'
check "Tailwind truncate table-cell"  allow src/Cell.tsx     '<td className="truncate table-cell">{v}</td>'
# `truncate table` in any case skips a line carrying a class list; the uppercase branch does not.
check "className truncate table"      allow src/Grid.tsx     '<div className="truncate table w-full">{v}</div>'
check "Vue :class truncate table"     allow src/Grid.vue     "<div :class=\"['truncate table w-full']\">"
check "cn() truncate table"           allow src/Grid.tsx     'const c = cn("truncate table w-full", active && "font-bold")'
# 0.11.10: SQL keywords count only in a .sql file, a migration, a raw-query call or a SQL-client line, so this residual is gone.
check "class string outside a helper" allow src/Grid.tsx     'const c = "truncate table w-full"'
check "lowercase truncate table, .sql" note  db/cleanup.sql   'truncate table users;'
# 0.11.10 (retro 2026-11-05 #19): the three starter-kit TSX files asked "TRUNCATE" on 0.11.3; their class lists are silent since
# 0.11.4, and the nearest shapes that still asked were UI text and identifiers in non-SQL files. Each must stay silent:
check "retro: starter-kit truncate class"    allow resources/js/components/app-logo.tsx '<span className="mb-0.5 truncate leading-tight font-semibold">Laravel Starter Kit</span>'
check "tsx: enum member TRUNCATE ="          allow src/overflow.ts   'export enum Overflow { TRUNCATE = "truncate", WRAP = "wrap" }'
check "tsx: UI string TRUNCATE the log"      allow src/LogPanel.tsx  '<Button onClick={clear}>TRUNCATE the log view</Button>'
check "tsx: prose drop table rows"           allow src/Board.tsx     '<p className="text-sm">Drop table rows here to reorder</p>'
check "tsx: prose Delete from favorites"     allow src/Fav.tsx       '<MenuItem>Delete from favorites</MenuItem>'
check "tsx: prose Update ... set"            allow src/Profile.tsx   '<p>Update your account and set a new password</p>'
check "tsx: prose Create index page"         allow src/Nav.tsx       '<Link title="Create index page" href="/new" />'
check "ts: a comment naming drop table"      allow src/jobs.ts       '// TODO: drop table legacy_jobs after the backfill lands'
check "ts: RegExp exec() is no SQL call"     allow src/parse.ts      'const m = /TRUNCATE (\w+)/.exec(line)'
# ...while raw SQL in application code still asks, through each raw-call shape and a SQL client:
check "ts: pool.query TRUNCATE"              note   src/reset.ts      'await pool.query("TRUNCATE TABLE sessions")'
check "ts: sql template across lines"        note   src/db/reset.ts   $'await db.execute(sql`\n  DELETE FROM sessions\n`)'
check "ts: prisma \$executeRaw"              note   src/reset.ts      'await prisma.$executeRaw`TRUNCATE TABLE "Session"`'
check "py: cursor.execute triple-quoted"     note   app/reset.py      $'cursor.execute(\n    """\n    DROP TABLE sessions\n    """\n)'
check "go: db.Exec"                          note   internal/reset.go 'db.Exec("DROP TABLE sessions")'
check "php: DB::statement outside migrations" note  app/Console/Commands/Reset.php "DB::statement('TRUNCATE TABLE sessions');"
check "php: DB::unprepared heredoc"          note   app/Console/Commands/Reset.php $'DB::unprepared(<<<SQL\n    DROP TABLE sessions;\nSQL);'
check "php: DB::delete with no WHERE"        note   app/Services/Purge.php "DB::delete('delete from sessions');"
check "sh: psql -c"                          note   scripts/reset.sh  'psql "$DATABASE_URL" -c "TRUNCATE TABLE sessions"'
check "sh: psql heredoc"                     note   scripts/reset.sh  $'psql "$DATABASE_URL" <<\'SQL\'\nDROP TABLE sessions;\nSQL'
check "ts: CREATE INDEX in a raw call"       note   src/db/idx.ts     'await knex.raw("CREATE INDEX idx_a ON t (a)")'
check "ts: the call closes, prose after it"  allow src/Page.tsx      $'const r = await pool.query("SELECT 1")\nreturn <p>Drop table rows here</p>'
check "ts: a quote in a comment after it"    allow src/Page.tsx      $'const m = /x/.exec(line) // don\'t\nreturn <p>Drop table rows here</p>'
# Residual, pinned so a fix flips it on purpose: SQL built in a variable and passed to the call later.
check "ts: SQL in a variable, residual"      allow src/reset.ts      $'const q = "TRUNCATE TABLE sessions"\nawait pool.query(q)'
# Driver APIs the first call list missed, each asking on 0.11.9; and SQL earlier on the line than a call chained on a call result.
check "php: DBAL executeStatement"           note   src/Command/Reset.php "\$this->connection->executeStatement('TRUNCATE TABLE sessions');"
check "py: sqlite3 executescript"            note   app/reset.py      'conn.executescript("DROP TABLE users")'
check "js: node-sqlite3 db.run"              note   src/reset.js      'db.run("DELETE FROM sessions")'
check "php: mysqli_query"                    note   app/reset.php     'mysqli_query($c, "TRUNCATE users");'
check "php: pg_query"                        note   app/reset.php     'pg_query($c, "DROP TABLE users");'
check "py: peewee execute_sql"               note   app/reset.py      'db.execute_sql("DROP TABLE users")'
check "rs: diesel sql_query, chained below"  note   src/reset.rs      $'diesel::sql_query("DROP TABLE users")\n    .execute(conn)?;'
check "ts: postgres.js sql.unsafe"           note   src/reset.ts      'await sql.unsafe("DROP TABLE users")'
check "java: createNativeQuery"              note   src/main/java/Reset.java 'em.createNativeQuery("DELETE FROM t").executeUpdate();'
check "java: SQL before a chained executeUpdate()" note src/main/java/Reset.java 'em.createQuery("DELETE FROM Session s").executeUpdate();'
check "sh: wrangler d1 execute --command"    note   scripts/reset.sh  'npx wrangler d1 execute db --command "DROP TABLE users"'
check "sh: pgcli heredoc"                    note   scripts/reset.sh  $'pgcli "$DATABASE_URL" <<\'SQL\'\nDROP TABLE sessions;\nSQL'
check "sh: duckdb -c"                        note   scripts/reset.sh  'duckdb app.db -c "DROP TABLE users"'
check "sh: SQL piped into psql"              note   scripts/reset.sh  'echo "DROP TABLE users;" | psql "$DATABASE_URL"'
check "DELETE with no WHERE"          note   db/migrate.sql   'DELETE FROM orders;'
check "DELETE with WHERE"             allow db/migrate.sql   'DELETE FROM orders WHERE id = 1;'
# 0.8.3: Laravel's schema builder spells DROP TABLE without the keywords.
check "Schema::dropIfExists (Laravel)" note   database/migrations/2026_01_01_000000_x.php "Schema::dropIfExists('users');"
check "Schema::drop (Laravel)"         note   database/migrations/2026_01_01_000000_x.php "Schema::drop('users');"
check "Schema::table add index"        allow database/migrations/2026_01_01_000000_x.php "Schema::table('users', fn (\$t) => \$t->index('email'));"
check "Schema::dropColumns is not a table drop" allow database/migrations/2026_01_01_000000_x.php "Schema::table('users', fn (\$t) => \$t->dropColumn('legacy'));"
# 0.11.4: every new create-table migration asked, because its down() drops the table. The
# rollback method is cut from its opener to the next method; up() and helpers are still judged.
MIG=database/migrations/2026_01_01_000000_create_widgets_table.php
up_create=$'    public function up(): void\n    {\n        Schema::create(\'widgets\', function (Blueprint $table) {\n            $table->id();\n        });\n    }\n'
check "create migration, dropIfExists in down()" allow "$MIG" \
  $'<?php\nreturn new class extends Migration\n{\n'"$up_create"$'\n    public function down(): void\n    {\n        Schema::dropIfExists(\'widgets\');\n    }\n};'
check "drop in up() still asks"                  note   "$MIG" \
  $'<?php\nreturn new class extends Migration\n{\n    public function up(): void\n    {\n        Schema::dropIfExists(\'old_widgets\');\n    }\n\n    public function down(): void\n    {\n        Schema::create(\'old_widgets\', fn ($t) => $t->id());\n    }\n};'
check "drop in a helper after down() still asks" note   "$MIG" \
  $'<?php\nreturn new class extends Migration\n{\n'"$up_create"$'\n    public function down(): void\n    {\n        Schema::dropIfExists(\'widgets\');\n    }\n\n    private function purge(): void\n    {\n        Schema::drop(\'widget_cache\');\n    }\n};'
check "down() opener outside migrations/ is not cut" note src/Elevator.php \
  $'public function down(): void\n{\n    Schema::dropIfExists(\'floors\');\n}'
check "rails def down drop_table"               allow db/migrate/003_create_widgets.rb \
  $'class CreateWidgets < ActiveRecord::Migration[7.1]\n  def up\n    create_table :widgets\n  end\n\n  def down\n    drop_table :widgets\n  end\nend'
check "alembic downgrade drop_table"            allow alembic/versions/0004_widgets.py \
  $'def upgrade():\n    op.create_table("widgets", sa.Column("id", sa.Integer))\n\n\ndef downgrade():\n    op.drop_table("widgets")'
check "alembic drop_table in upgrade still asks" note  alembic/versions/0005_widgets.py \
  $'def upgrade():\n    op.drop_table("old_widgets")\n\n\ndef downgrade():\n    pass'
# The PHP opener must lead its line, and each MultiEdit edit is cut on its own: a comment,
# a string or an earlier edit naming down() must not hide a drop in up().
check "comment naming down() in up() cuts nothing" note "$MIG" \
  $'    public function up(): void\n    {\n        // reverse lives in function down() below\n        Schema::dropIfExists(\'legacy\');\n    }'
check "string naming down() in up() cuts nothing"  note "$MIG" \
  $'    public function up(): void\n    {\n        $this->info(\'see function down() for the reverse\');\n        Schema::dropIfExists(\'legacy\');\n    }'
check_multi "multiedit: down() in edit 1 does not cut edit 2's drop" note "$MIG" \
  $'    public function down(): void\n    {\n        Schema::create(\'users\', fn ($t) => $t->id());\n    }' \
  $'        Schema::drop(\'users\');'
# 0.11.10: the cut exempts only a drop of a table the migration creates (Schema::create, createTable(, create_table, CREATE TABLE);
# a down() that drops any other table, or every table, asks. Both directions per framework the cut covers.
alter_up=$'    public function up(): void\n    {\n        Schema::table(\'users\', function (Blueprint $table) {\n            $table->boolean(\'flag\');\n        });\n    }\n'
check "ccm-code: down() drops a table up() did not create" note "$MIG" \
  $'<?php\nreturn new class extends Migration\n{\n'"$alter_up"$'\n    public function down(): void\n    {\n        Schema::dropIfExists(\'users\');\n    }\n};'
check "ccm-code: down() drops a created and an uncreated table" note "$MIG" \
  $'<?php\nreturn new class extends Migration\n{\n'"$up_create"$'\n    public function down(): void\n    {\n        Schema::dropIfExists(\'widgets\');\n        Schema::drop(\'users\');\n    }\n};'
check "ccm-code: down() dropAllTables" note "$MIG" \
  $'<?php\nreturn new class extends Migration\n{\n'"$up_create"$'\n    public function down(): void\n    {\n        Schema::dropAllTables();\n    }\n};'
check "ccm-code: names in a variable, created and dropped alike" allow "$MIG" \
  $'<?php\nreturn new class extends Migration\n{\n    public function up(): void\n    {\n        $tableNames = config(\'permission.table_names\');\n        Schema::create($tableNames[\'roles\'], fn ($t) => $t->id());\n        Schema::create($tableNames["permissions"], fn ($t) => $t->id());\n    }\n\n    public function down(): void\n    {\n        $tableNames = config(\'permission.table_names\');\n        Schema::drop($tableNames[\'permissions\']);\n        Schema::drop($tableNames[\'roles\']);\n    }\n};'
check "ccm-code: raw DROP TABLE of two created tables" allow "$MIG" \
  $'<?php\nreturn new class extends Migration\n{\n    public function up(): void\n    {\n        DB::statement(\'CREATE TABLE a (id int)\');\n        DB::statement(\'CREATE TABLE "b" (id int)\');\n    }\n\n    public function down(): void\n    {\n        DB::statement(\'DROP TABLE IF EXISTS a, "b"\');\n    }\n};'
# A create that may never run creates nothing: IF NOT EXISTS, a name tested by hasTable/table_exists?/has_table, a comment.
check "ccm-code: raw DROP TABLE of a created and an IF NOT EXISTS table" note "$MIG" \
  $'<?php\nreturn new class extends Migration\n{\n    public function up(): void\n    {\n        DB::statement(\'CREATE TABLE a (id int)\');\n        DB::statement(\'CREATE TABLE IF NOT EXISTS "b" (id int)\');\n    }\n\n    public function down(): void\n    {\n        DB::statement(\'DROP TABLE IF EXISTS a, "b"\');\n    }\n};'
check "ccm-code: Schema::create under hasTable, dropped in down()" note "$MIG" \
  $'<?php\nreturn new class extends Migration\n{\n    public function up(): void\n    {\n        if (! Schema::hasTable(\'users\')) {\n            Schema::create(\'users\', fn ($t) => $t->id());\n        }\n    }\n\n    public function down(): void\n    {\n        Schema::dropIfExists(\'users\');\n    }\n};'
check "ccm-code: a create named in a comment, dropped in down()" note "$MIG" \
  $'<?php\nreturn new class extends Migration\n{\n    public function up(): void\n    {\n        // was Schema::create(\'users\') in 2014\n        Schema::table(\'users\', fn ($t) => $t->boolean(\'flag\'));\n    }\n\n    public function down(): void\n    {\n        Schema::dropIfExists(\'users\');\n    }\n};'
check "ccm-code: a create with a comment after it on its line" allow "$MIG" \
  $'<?php\nreturn new class extends Migration\n{\n    public function up(): void\n    {\n        Schema::create(\'widgets\', fn ($t) => $t->id()); // widgets\n    }\n\n    public function down(): void\n    {\n        Schema::dropIfExists(\'widgets\');\n    }\n};'
check "rails: create_table if_not_exists, dropped in down" note db/migrate/007_x.rb \
  $'class X < ActiveRecord::Migration[7.1]\n  def up\n    create_table :users, if_not_exists: true do |t|\n      t.string :name\n    end\n  end\n\n  def down\n    drop_table :users\n  end\nend'
check "rails: create_table unless table_exists?, dropped in down" note db/migrate/008_x.rb \
  $'class X < ActiveRecord::Migration[7.1]\n  def up\n    create_table :users unless table_exists?(:users)\n  end\n\n  def down\n    drop_table :users\n  end\nend'
check "alembic: create_table under has_table, dropped in downgrade" note alembic/versions/0009_x.py \
  $'def upgrade():\n    if not sa.inspect(op.get_bind()).has_table("user"):\n        op.create_table("user", sa.Column("id", sa.Integer))\n\n\ndef downgrade():\n    op.drop_table("user")'
# Code sharing a line with the rollback opener was cut unread, so a one-line down() dropped any table in silence.
check "ccm-code: one-line down() drops a table up() did not create" note database/migrations/2026_01_01_000001_add_flag_to_users.php \
  $'<?php\nreturn new class extends Migration\n{\n'"$alter_up"$'\n    public function down(): void { Schema::dropIfExists(\'users\'); }\n};'
check "ccm-code: one-line down() drops the table up() creates" allow "$MIG" \
  $'<?php\nreturn new class extends Migration\n{\n'"$up_create"$'\n    public function down(): void { Schema::dropIfExists(\'widgets\'); }\n};'
check "rails: def down; drop_table; end on one line" note db/migrate/006_add_flag.rb \
  $'class AddFlag < ActiveRecord::Migration[7.1]\n  def up\n    add_column :users, :flag, :boolean\n  end\n\n  def down; drop_table :users; end\nend'
check "alembic: def downgrade(): op.drop_table on one line" note alembic/versions/0008_x.py \
  $'def upgrade():\n    op.add_column("user", sa.Column("flag", sa.Boolean()))\n\n\ndef downgrade(): op.drop_table("user")'
# Only the drop rules skip the rollback method: the other data-loss and lock rules read it.
check "ccm-code: TRUNCATE in down() asks" note "$MIG" \
  $'<?php\nreturn new class extends Migration\n{\n'"$up_create"$'\n    public function down(): void\n    {\n        Schema::dropIfExists(\'widgets\');\n        DB::statement(\'TRUNCATE TABLE users\');\n    }\n};'
check "ccm-code: CREATE INDEX in down() asks" note "$MIG" \
  $'<?php\nreturn new class extends Migration\n{\n    public function up(): void\n    {\n        Schema::table(\'users\', fn ($t) => $t->dropIndex(\'users_email\'));\n    }\n\n    public function down(): void\n    {\n        DB::statement(\'CREATE INDEX users_email ON users (email)\');\n    }\n};'
check "ccm-code: raw DROP TABLE of a created and an uncreated table" note "$MIG" \
  $'<?php\nreturn new class extends Migration\n{\n    public function up(): void\n    {\n        DB::statement(\'CREATE TABLE a (id int)\');\n    }\n\n    public function down(): void\n    {\n        DB::statement(\'DROP TABLE a, users\');\n    }\n};'
check "doctrine: addSql CREATE TABLE, DROP TABLE in down()" allow migrations/Version20261108000000.php \
  $'final class Version20261108000000 extends AbstractMigration\n{\n    public function up(Schema $schema): void\n    {\n        $this->addSql(\'CREATE TABLE widget (id INT AUTO_INCREMENT NOT NULL, PRIMARY KEY(id))\');\n    }\n\n    public function down(Schema $schema): void\n    {\n        $this->addSql(\'DROP TABLE widget\');\n    }\n}'
check "rails: down drops a table up did not create" note db/migrate/004_x.rb \
  $'class X < ActiveRecord::Migration[7.1]\n  def up\n    create_table :widgets\n  end\n\n  def down\n    drop_table :users\n  end\nend'
check "rails: create_table with options, drop_table(:x)" allow db/migrate/005_x.rb \
  $'class X < ActiveRecord::Migration[7.1]\n  def up\n    create_table :widgets, id: :uuid do |t|\n      t.string :name\n    end\n  end\n\n  def down\n    drop_table(:widgets)\n  end\nend'
check "alembic: downgrade drops a table upgrade did not create" note alembic/versions/0006_x.py \
  $'def upgrade():\n    op.add_column("user", sa.Column("flag", sa.Boolean()))\n\n\ndef downgrade():\n    op.drop_table("user")'
check "alembic: autogenerate create_table across lines" allow alembic/versions/0007_x.py \
  $'def upgrade() -> None:\n    op.create_table(\n        "widget",\n        sa.Column("id", sa.Integer(), nullable=False),\n    )\n\n\ndef downgrade() -> None:\n    op.drop_index(op.f("ix_widget_id"), table_name="widget")\n    op.drop_table("widget")'
# 0.10.0: the DSL row was case-sensitive, required a `(`, and knew no Django
# operation — so Rails, GORM and Django wrote a table drop in silence. Both
# directions: a config key that merely SPELLS one of the names is not a migration.
check "rails drop_table :symbol"      note   db/migrate/001_x.rb 'drop_table :users'
check "django DeleteModel"            note   app/migrations/0002_x.py 'migrations.DeleteModel(name="Order")'
check "django RemoveField"            note   app/migrations/0003_x.py 'migrations.RemoveField(model_name="order", name="legacy")'
check "gorm DropTable"                note   db/migrate.go       'db.Migrator().DropTable(&User{})'
check "TS interface dropAll flag"     allow src/types.ts        'export interface Opts { dropAll: boolean }'
check "config key dropTable"          allow config/knex.yml     '  dropTable: false'
check "rails add_column"              allow db/migrate/002_x.rb 'add_column :users, :email, :string'
check "CREATE INDEX, no CONCURRENTLY" note   db/migrate.sql   'CREATE INDEX idx_a ON t (a);'
check "CREATE INDEX CONCURRENTLY"     allow db/migrate.sql   'CREATE INDEX CONCURRENTLY idx_a ON t (a);'

# --- NoSQL analogues. The relational branches are structurally blind to these:
#     an empty-filter deleteMany IS a DELETE with no WHERE, in another dialect.
check "deleteMany empty filter"       note   src/repo.ts      'await col.deleteMany({})'
check "updateMany empty filter"       note   src/repo.ts      'await col.updateMany({}, { $set: { x: 1 } })'
check "deleteMany WITH a filter"      allow src/repo.ts      'await col.deleteMany({ tenantId })'
# Prisma's delete-everything call takes NO argument, so the empty-object requirement
# missed the commonest shape. Scoped to deleteMany: `el.remove()` is a DOM call.
check "bare deleteMany()"             note   src/repo.ts      'await prisma.user.deleteMany()'
check "DOM element.remove()"          allow src/ui.ts        'el.remove()'
# 0.12.2: a deleteMany wipe in a test or seed file is teardown, not data loss; asking there
# auto-denies a headless run's test setup. Migration, script and backfill paths still ask.
# The call names come from variables so this file's own Edit payload is not a wipe.
dm=deleteMany; um=updateMany
check "bare deleteMany in __tests__"  allow src/__tests__/user.ts "await prisma.user.${dm}()"
check "empty-filter deleteMany in a .test. file" allow src/user.test.ts "await col.${dm}({})"
check "bare deleteMany in a .spec. file" allow src/user.spec.ts "await prisma.user.${dm}()"
check "bare deleteMany in prisma/seed.ts" allow prisma/seed.ts "await prisma.user.${dm}()"
check "empty-filter deleteMany under seeds/" allow db/seeds/01_users.js "await knex.${dm}({})"
check "bare deleteMany in a script still asks" note scripts/reset.ts "await prisma.user.${dm}()"
check "empty-filter deleteMany in a migration still asks" note migrations/20260101-wipe.js "await users.${dm}({})"
check "seed in a parent dir name is no seed file" note /home/u/seedbank/src/repo.ts "await prisma.user.${dm}()"
check "updateMany empty filter in a test still asks" note src/user.test.ts "await col.${um}({}, { \$set: { x: 1 } })"
check "collection drop()"             note   src/repo.ts      'await col.drop()'
check "dropDatabase()"                note   src/repo.ts      'await db.dropDatabase()'
check "ordinary find()"               allow src/repo.ts      'await col.find({ id })'

# Scan is a REQUEST-PATH hazard, not a hazard per se — a backfill script scanning
# the table is the correct tool. The path discriminates; assert both directions,
# or the rule reads as "never Scan", which is wrong and gets ignored.
check "ScanCommand on a request path" note   src/routes/l.ts  'const r = await ddb.send(new ScanCommand({ TableName: t }))'
check "ScanCommand in scripts/"       allow scripts/back.ts  'const r = await ddb.send(new ScanCommand({ TableName: t }))'
check "ScanCommand in a test"         allow src/a.test.ts    'const r = await ddb.send(new ScanCommand({ TableName: t }))'

# --- doc surfaces execute nothing
check "markdown quoting a drop"       allow docs/runbook.md  'await col.deleteMany({})'
check "markdown quoting SQL"          allow docs/runbook.md  'DROP TABLE users;'
check "SQL in a taskmaster spec dir"  allow /p/.cc-artifacts/taskmaster/specs/seed.sql 'DROP TABLE users;'
check "SQL in an older taskmaster-docs" allow /p/taskmaster-docs/specs/seed.sql 'DROP TABLE users;'

# --- 0.10.2: Bash writes. A statement written to a file asks like a Write; one fed to
#     a command that writes no file is not a write and stays silent here.
check_bash "bash: heredoc DROP TABLE into a .sql file asks" note \
  "$(printf '%s\n' "cat > db/migrate.sql <<'SQL'" 'DROP TABLE users;' 'SQL')"
check_bash "bash: echo appending an unqualified DELETE asks" note \
  "echo 'DELETE FROM orders;' >> db/seed.sql"
check_bash "bash: non-write command is silent" allow \
  'git status && ls db'
check_bash "bash: heredoc into psql writes no file and is silent" allow \
  "$(printf '%s\n' "psql \"\$DATABASE_URL\" <<'SQL'" 'DROP TABLE users;' 'SQL')"
# The case above exits before any chunk is read; this one passes the cheap exit.
check_bash "bash: psql heredoc beside a file write is still not scanned" allow \
  "$(printf '%s\n' "psql \"\$DATABASE_URL\" <<'SQL'" 'DROP TABLE users;' 'SQL' 'echo done > status.log')"
check_bash "bash: heredoc into a markdown file is a doc surface" allow \
  "$(printf '%s\n' "cat > notes.md <<'EOF'" 'DROP TABLE users;' 'EOF')"
check_bash "logged psql: SQL fed to psql whose output is logged is not scanned" allow \
  "$(printf '%s\n' "psql \"\$DATABASE_URL\" <<'SQL' > migrate.log" 'DROP TABLE users;' 'SQL')"
check_bash "walk: a markdown chunk does not exempt a later .sql chunk" note \
  "$(printf '%s\n' "cat > notes.md <<'EOF'" 'plain notes' 'EOF' "cat > db/x.sql <<'SQL'" 'DROP TABLE users;' 'SQL')"
check_bash "bash: create migration written by heredoc, drop only in down()" allow \
  "$(printf '%s\n' "cat > database/migrations/2026_01_01_000000_create_widgets_table.php <<'PHP'" '<?php' 'return new class extends Migration {' "    public function up(): void { Schema::create('widgets', fn (\$t) => \$t->id()); }" '    public function down(): void' '    {' "        Schema::dropIfExists('widgets');" '    }' '};' 'PHP')"
check_bash "relative doc: a relative taskmaster-docs target is a doc surface" allow \
  "$(printf '%s\n' "cat > taskmaster-docs/specs/seed.sql <<'SQL'" 'DROP TABLE users;' 'SQL')"
check_bash "relative doc: a relative .cc-artifacts/taskmaster target is a doc surface" allow \
  "$(printf '%s\n' "cat > .cc-artifacts/taskmaster/specs/seed.sql <<'SQL'" 'DROP TABLE users;' 'SQL')"
check_bash "relative doc: another plugin's .cc-artifacts dir is no doc surface" note \
  "$(printf '%s\n' "cat > .cc-artifacts/scratch/seed.sql <<'SQL'" 'DROP TABLE users;' 'SQL')"

# --- 0.11.4: scratch is not the project, and SQLite gets no CONCURRENTLY ask. Fixture projects sit
#     in $WS (no git: the root is the payload cwd) and the hook's TMPDIR is $WS/tmp, so the
#     out-of-root rule and the temp-dir rule can each be shown alone.
WS=$(mktemp -d); trap 'rm -rf "$WS" "$TMPDIR"' EXIT
mkdir -p "$WS/tmp/probe" "$WS/proj/db" "$WS/elsewhere" "$WS/tmp/inproj/db"
check_at() { # label want file content cwd [tool]
  local out got
  out=$(jq -nc --arg t "${6:-Write}" --arg f "$3" --arg c "$4" --arg d "$5" \
          '{tool_name:$t,cwd:$d,tool_input:({file_path:$f,content:$c} + (if $t == "Bash" then {command:$c} else {} end))}' \
        | TMPDIR="$WS/tmp" bash "$HOOK" 2>/dev/null)
  if printf '%s' "$out" | grep -q '"permissionDecision"'; then got=decision; elif printf '%s' "$out" | grep -q '"systemMessage"'; then got=note; else got=allow; fi
  if [ "$got" = "$2" ]; then echo "PASS: $1 ($got)"; else echo "FAIL: $1 — want $2, got $got"; rc=1; fi
}
check_at "scope: a target under TMPDIR, project elsewhere"   allow "$WS/tmp/probe/x.php"    "DB::statement('DROP TABLE users');" "$WS/proj"
check_at "scope: a TMPDIR target, no payload cwd"            allow "$WS/tmp/probe/x.php"    "DB::statement('DROP TABLE users');" ""
check_at "scope: a TMPDIR dir not created yet"               allow "$WS/tmp/new/dir/x.sql"  'CREATE INDEX idx_a ON t (a);' "$WS/proj"
check_at "scope: a target outside the project root"         allow "$WS/elsewhere/Fake.php" "DB::delete('DELETE FROM orders');" "$WS/proj"
check_at "scope: a target in the project still asks"         note   "$WS/proj/db/x.sql"      'DROP TABLE users;' "$WS/proj"
check_at "scope: a new dir in the project still asks"        note   "$WS/proj/db/new/x.sql"  'DROP TABLE users;' "$WS/proj"
check_at "scope: no payload cwd, outside TMPDIR still asks"  note   "$WS/proj/db/x.sql"      'DROP TABLE users;' ""
check_at "scope: a project living in TMPDIR is still judged" note   "$WS/tmp/inproj/db/x.sql" 'DROP TABLE users;' "$WS/tmp/inproj"
check_at "scope: bash heredoc into a TMPDIR probe"           allow "" "$(printf '%s\n' "cat > $WS/tmp/probe/m.sql <<'EOF'" 'DROP TABLE users;' 'EOF')" "$WS/proj" Bash
check_at "scope: bash heredoc into the project still asks"   note   "" "$(printf '%s\n' "cat > db/m.sql <<'EOF'" 'DROP TABLE users;' 'EOF')" "$WS/proj" Bash
# 0.11.10: the skipped .php cases above carry a raw call, so they are judged as SQL; in the project the same text asks.
check_at "scope: the TMPDIR probe's text in the project asks" note "$WS/proj/app/x.php"    "DB::statement('DROP TABLE users');" "$WS/proj"
check_at "scope: the outside fake's text in the project asks" note "$WS/proj/app/Fake.php" "DB::delete('DELETE FROM orders');" "$WS/proj"
check_at "scope: bash heredoc of tsx prose into the project"  allow "" "$(printf '%s\n' "cat > src/Board.tsx <<'EOF'" '<p>Drop table rows here</p>' 'EOF')" "$WS/proj" Bash
check_at "scope: bash heredoc of a psql script into the project" note "" "$(printf '%s\n' "cat > scripts/reset.sh <<'EOF'" 'psql -c "TRUNCATE TABLE sessions"' 'EOF')" "$WS/proj" Bash
# An Edit's new text is a fragment of a file that exists: what up() creates is read from that file. The fixture sits in the
# project ($WS/proj, the hook's TMPDIR is $WS/tmp), so a hit is not skipped as scratch.
mkdir -p "$WS/proj/database/migrations"
EMIG="$WS/proj/database/migrations/2026_01_01_000000_create_widgets_table.php"
printf '%s\n' '<?php' 'return new class extends Migration' '{' "$up_create" '    public function down(): void' '    {' '    }' '};' > "$EMIG"
AMIG="$WS/proj/database/migrations/2026_01_01_000001_add_flag_to_users.php"
printf '%s\n' '<?php' 'return new class extends Migration' '{' "$alter_up" '    public function down(): void' '    {' '    }' '};' > "$AMIG"
check_edit_at() { # label want tool file new-text [second new-text [old-text [second old-text]]]
  local out got p
  if [ "$3" = MultiEdit ]; then
    p=$(jq -nc --arg f "$4" --arg a "$5" --arg b "$6" --arg oa "${7:-x}" --arg ob "${8:-y}" --arg d "$WS/proj" '{tool_name:"MultiEdit",cwd:$d,tool_input:{file_path:$f,edits:[{old_string:$oa,new_string:$a},{old_string:$ob,new_string:$b}]}}')
  else
    p=$(jq -nc --arg f "$4" --arg a "$5" --arg oa "${7:-x}" --arg d "$WS/proj" '{tool_name:"Edit",cwd:$d,tool_input:{file_path:$f,old_string:$oa,new_string:$a}}')
  fi
  out=$(printf '%s' "$p" | TMPDIR="$WS/tmp" bash "$HOOK" 2>/dev/null)
  if printf '%s' "$out" | grep -q '"permissionDecision"'; then got=decision; elif printf '%s' "$out" | grep -q '"systemMessage"'; then got=note; else got=allow; fi
  if [ "$got" = "$2" ]; then echo "PASS: $1 ($got)"; else echo "FAIL: $1 — want $2, got $got"; rc=1; fi
}
down_widgets=$'    public function down(): void\n    {\n        Schema::dropIfExists(\'widgets\');\n    }'
check_edit_at "edit: down() of a create migration on disk"          allow Edit      "$EMIG" "$down_widgets"
check_edit_at "edit: the same down() on an alter migration on disk" note   Edit      "$AMIG" "$down_widgets"
check_edit_at "multiedit: a drop in an edit's own down() is still cut" allow MultiEdit "$EMIG" "$down_widgets" $'            $table->string(\'name\');'
check_edit_at "multiedit: the same edits on an alter migration ask"    note   MultiEdit "$AMIG" "$down_widgets" $'            $table->string(\'name\');'
# The file on disk is read with the call's own replacements applied: a create the same MultiEdit removes creates nothing.
UMIG="$WS/proj/database/migrations/2026_01_01_000002_create_users_table.php"
printf '%s\n' '<?php' 'return new class extends Migration' '{' "${up_create//widgets/users}" '    public function down(): void' '    {' '    }' '};' > "$UMIG"
empty_down=$'    public function down(): void\n    {\n    }'
check_edit_at "multiedit: create turned into table, down() drops it" note MultiEdit "$UMIG" \
  "Schema::table('users'" "${down_widgets//widgets/users}" "Schema::create('users'" "$empty_down"
check_edit_at "multiedit: create kept, down() drops it"              allow MultiEdit "$UMIG" \
  $'$table->id();\n            $table->string(\'name\');' "${down_widgets//widgets/users}" "\$table->id();" "$empty_down"
# The payload cwd follows the shell's cd; CLAUDE_PROJECT_DIR does not. With the shell in a sibling repo, a migration written
# into the project was skipped as outside the cwd's root (0.11.4's first cut); either root now holds a judged target.
mkdir -p "$WS/real/db" "$WS/sib/db"; git -C "$WS/real" init -q 2>/dev/null; git -C "$WS/sib" init -q 2>/dev/null
CLAUDE_PROJECT_DIR="$WS/real" check_at "scope: cwd in a sibling repo, a migration into the project asks" note "$WS/real/db/x.sql" 'DROP TABLE users;' "$WS/sib"
CLAUDE_PROJECT_DIR="$WS/real" check_at "scope: cwd in a sibling repo, a write into that repo asks"   note   "$WS/sib/db/x.sql"  'DROP TABLE users;' "$WS/sib"
CLAUDE_PROJECT_DIR="$WS/real" check_at "scope: a target outside both roots is skipped"             allow "$WS/elsewhere/x.sql" 'DROP TABLE users;' "$WS/sib"
mkdir -p "$WS/d1/migrations" "$WS/pr/prisma" "$WS/pg/prisma" "$WS/lv" "$WS/lvpg" "$WS/dz" "$WS/mono/apps/api" "$WS/mono/apps/web"
printf 'name = "app"\n\n[[d1_databases]]\nbinding = "DB"\n' > "$WS/d1/wrangler.toml"
printf 'datasource db {\n  provider = "sqlite"\n}\n' > "$WS/pr/prisma/schema.prisma"
printf 'datasource db {\n  provider = "postgresql"\n}\n' > "$WS/pg/prisma/schema.prisma"
printf 'APP_NAME=x\nDB_CONNECTION=sqlite\n' > "$WS/lv/.env"
printf 'APP_NAME=x\nDB_CONNECTION=pgsql\n' > "$WS/lvpg/.env"
printf 'export default defineConfig({ dialect: "turso" });\n' > "$WS/dz/drizzle.config.ts"
printf '{ "d1_databases": [{ "binding": "DB" }] }\n' > "$WS/mono/apps/api/wrangler.jsonc"
IDX='CREATE INDEX idx_a ON t (a);'
check_at "sqlite: D1 (wrangler d1_databases), CREATE INDEX"  allow "$WS/d1/migrations/0001_init.sql" "$IDX" "$WS/d1"
check_at "sqlite: D1 still asks on DROP TABLE"               note   "$WS/d1/migrations/0002_drop.sql" 'DROP TABLE users;' "$WS/d1"
check_at "sqlite: Prisma provider sqlite"                    allow "$WS/pr/prisma/migrations/1/migration.sql" "$IDX" "$WS/pr"
check_at "sqlite: Prisma provider postgresql still asks"     note   "$WS/pg/prisma/migrations/1/migration.sql" "$IDX" "$WS/pg"
# Laravel 11+ ships DB_CONNECTION=sqlite in its default local .env, so it says nothing about production's engine.
check_at "sqlite: Laravel .env DB_CONNECTION=sqlite alone still asks" note "$WS/lv/database/migrations/x.php" "DB::statement('$IDX');" "$WS/lv"
check_at "sqlite: Laravel .env DB_CONNECTION=pgsql still asks" note "$WS/lvpg/database/migrations/x.php" "DB::statement('$IDX');" "$WS/lvpg"
check_at "sqlite: drizzle.config dialect turso"              allow "$WS/dz/drizzle/0000_x.sql" "$IDX" "$WS/dz"
check_at "sqlite: a package's own wrangler config (monorepo)" allow "$WS/mono/apps/api/migrations/0001.sql" "$IDX" "$WS/mono"
check_at "sqlite: its sibling package still asks"            note   "$WS/mono/apps/web/db/0001.sql" "$IDX" "$WS/mono"
# 0.11.8: MySQL and MariaDB have no CONCURRENTLY, and InnoDB builds a secondary index online by default, yet every
# CREATE INDEX there asked for CONCURRENTLY. The nearest directory naming an engine decides; two engines there is none.
mkdir -p "$WS/maria" "$WS/pgc" "$WS/unk" "$WS/mix" "$WS/lvmaria" "$WS/exmy" "$WS/prmy/prisma" "$WS/dzmy"
printf 'services:\n  db:\n    image: mariadb:11.4\n  cache:\n    image: redis:7\n' > "$WS/maria/compose.yml"
printf 'services:\n  db:\n    image: postgres:17\n' > "$WS/pgc/docker-compose.yml"
printf 'services:\n  a:\n    image: postgres:17\n  b:\n    image: mariadb:11.4\n' > "$WS/mix/compose.yaml"
printf 'DB_CONNECTION=mariadb\n' > "$WS/lvmaria/.env"
printf 'DB_CONNECTION=sqlite\n' > "$WS/exmy/.env"; printf 'DB_CONNECTION=mysql\n' > "$WS/exmy/.env.example"
printf 'datasource db {\n  provider = "mysql"\n}\n' > "$WS/prmy/prisma/schema.prisma"
printf 'export default defineConfig({ dialect: "mysql" });\n' > "$WS/dzmy/drizzle.config.ts"
check_at "engine: MariaDB compose image, CREATE INDEX is online"     allow "$WS/maria/db/0001.sql" "$IDX" "$WS/maria"
check_at "engine: MariaDB compose image, CREATE UNIQUE INDEX"        allow "$WS/maria/db/0002.sql" 'CREATE UNIQUE INDEX u_a ON t (a);' "$WS/maria"
check_at "engine: MariaDB compose image still asks on DROP TABLE"    note   "$WS/maria/db/0003.sql" 'DROP TABLE users;' "$WS/maria"
check_at "engine: MariaDB compose, bash heredoc CREATE INDEX"        allow "" "$(printf '%s\n' "cat > db/m.sql <<'EOF'" "$IDX" 'EOF')" "$WS/maria" Bash
check_at "engine: Postgres compose image, CREATE INDEX still asks"   note   "$WS/pgc/db/0001.sql" "$IDX" "$WS/pgc"
check_at "engine: none detected, CREATE INDEX still asks"            note   "$WS/unk/db/0001.sql" "$IDX" "$WS/unk"
check_at "engine: a compose naming two engines is none, asks"        note   "$WS/mix/db/0001.sql" "$IDX" "$WS/mix"
check_at "engine: Laravel .env DB_CONNECTION=mariadb"                allow "$WS/lvmaria/database/migrations/x.php" "DB::statement('$IDX');" "$WS/lvmaria"
check_at "engine: .env sqlite is no evidence, .env.example mysql is" allow "$WS/exmy/database/migrations/x.php" "DB::statement('$IDX');" "$WS/exmy"
check_at "engine: Prisma provider mysql"                             allow "$WS/prmy/prisma/migrations/1/migration.sql" "$IDX" "$WS/prmy"
check_at "engine: drizzle.config dialect mysql"                      allow "$WS/dzmy/drizzle/0000_x.sql" "$IDX" "$WS/dzmy"

# --- the reason text: what was found, what to confirm, the file, one off switch
reason_is() { # label want-reason file content
  local r
  r=$(payload "$3" "$4" | bash "$HOOK" 2>/dev/null | jq -r '.systemMessage // empty')
  if [ "$r" = "$2" ]; then echo "PASS: $1"; else echo "FAIL: $1 — got: ${r:-<silent>}"; rc=1; fi
}
reason_is "data-loss reason" \
  "ccm-code destructive-SQL guard: this change adds DROP TABLE/DATABASE/SCHEMA. The guard does not stop the write. Unless the user already said yes to exactly this, ask them now, before you build on it and before anything runs it: name the data it destroys, the rows it touches and whether a backup or a tested rollback exists, and give 2-4 options with what each costs, one marked (Recommended). Without a yes, take it back out and leave the question open; a subagent returns it under QUESTIONS. In a hands-off run the user typed in this request, decide and log it. (file: db/migrate.sql) CC_DB_GUARD=off turns this note off." \
  db/migrate.sql 'DROP TABLE users;'
reason_is "lock reason" \
  "ccm-code destructive-SQL guard: this change adds a table-rewriting ALTER (column TYPE change or SET NOT NULL), which is slow on a large table and can block other queries. Use the non-blocking form (CREATE INDEX CONCURRENTLY; for a type change add a column and copy; for NOT NULL backfill, then validate). Keeping the blocking form is the user's choice: ask first, with the table's size and any maintenance window. A subagent returns the question under QUESTIONS. In a hands-off run the user typed in this request, decide and log it. (file: db/migrate.sql) CC_DB_GUARD=off turns this note off." \
  db/migrate.sql 'ALTER TABLE users ALTER COLUMN age TYPE bigint;'
# 0.11.8: no engine detected (no payload cwd, so no root to read config under), so both engines' forms are named.
reason_is "lock reason, CREATE INDEX, engine not detected" \
  "ccm-code destructive-SQL guard: this change adds a CREATE INDEX without CONCURRENTLY (engine not detected), which is slow on a large table and can block other queries. On PostgreSQL use CREATE INDEX CONCURRENTLY. On MySQL or MariaDB, InnoDB builds it online by default: append ALGORITHM=INPLACE LOCK=NONE so a locking fallback fails instead, and expect Galera's default TOI to stall writes cluster-wide while it builds. Keeping the blocking form is the user's choice: ask first, with the table's size and any maintenance window. A subagent returns the question under QUESTIONS. In a hands-off run the user typed in this request, decide and log it. (file: db/migrate.sql) CC_DB_GUARD=off turns this note off." \
  db/migrate.sql 'CREATE INDEX idx_a ON t (a);'
r=$(jq -nc --arg f "$WS/pgc/db/0001.sql" --arg c "$IDX" --arg d "$WS/pgc" '{tool_name:"Write",cwd:$d,tool_input:{file_path:$f,content:$c}}' \
      | TMPDIR="$WS/tmp" bash "$HOOK" 2>/dev/null | jq -r '.systemMessage // empty')
want="ccm-code destructive-SQL guard: this change adds a CREATE INDEX without CONCURRENTLY (PostgreSQL), which is slow on a large table and can block other queries. Use the non-blocking form (CREATE INDEX CONCURRENTLY; for a type change add a column and copy; for NOT NULL backfill, then validate). Keeping the blocking form is the user's choice: ask first, with the table's size and any maintenance window. A subagent returns the question under QUESTIONS. In a hands-off run the user typed in this request, decide and log it. (file: $WS/pgc/db/0001.sql) CC_DB_GUARD=off turns this note off."
if [ "$r" = "$want" ]; then echo "PASS: lock reason, CREATE INDEX, PostgreSQL"; else echo "FAIL: lock reason, CREATE INDEX, PostgreSQL — got: ${r:-<silent>}"; rc=1; fi

# --- fail-open contract
if printf 'not json' | bash "$HOOK" >/dev/null 2>&1; then
  echo "PASS: garbage input exits 0 (fail-open)"
else
  echo "FAIL: garbage input did not exit 0"; rc=1
fi


# Harvest 2026-12-18: four notes in one session for rewrites of one file whose rule table already held DROP TABLE.
WD=$(mktemp -d); git init -q "$WD"; mkdir -p "$WD/database/migrations"; F="$WD/database/migrations/2026_cleanup.sql"
opay() { jq -nc --arg tool "$1" --arg f "$2" --arg c "$3" --arg w "$WD" --arg t "$4" '{tool_name:$tool,cwd:$w,transcript_path:$t,tool_input:(if $tool == "Write" then {file_path:$f,content:$c} else {file_path:$f,old_string:"x",new_string:$c} end)}'; }
ocheck() { local out got; out=$(opay "$2" "$3" "$4" "$5" | bash "$HOOK" 2>/dev/null); if printf '%s' "$out" | grep -q '"systemMessage"'; then got=note; else got=allow; fi
  if [ "$got" = "$1" ]; then echo "PASS: $6 ($got)"; else echo "FAIL: $6 — want $1, got $got"; rc=1; fi; }
ocheck note Write "$F" $'DROP TABLE legacy_users;\n' "$WD/s1.jsonl" "the first write of a drop in a file is noted"
ocheck allow Write "$F" $'-- reviewed\nDROP TABLE legacy_users;\n' "$WD/s1.jsonl" "a rewrite with the same destructive lines is not noted again"
ocheck note Write "$F" $'DROP TABLE legacy_users;\nTRUNCATE invoices;\n' "$WD/s1.jsonl" "a rewrite that adds a TRUNCATE beside the noted drop is noted"
ocheck note Write "$F" $'DROP TABLE legacy_users;\nDROP TABLE payments;\n' "$WD/s1.jsonl" "a rewrite that adds a second drop is noted"
ocheck note Write "$F" $'-- reviewed\nDROP TABLE legacy_users;\n' "$WD/s2.jsonl" "another session is noted again"
ocheck note Write "$WD/database/migrations/2026_other.sql" $'DROP TABLE legacy_users;\n' "$WD/s1.jsonl" "the same drop in another file is noted"
ocheck note Edit "$F" $'DROP TABLE users;' "$WD/s1.jsonl" "an Edit adding a drop is noted"
ocheck note Edit "$F" $'DROP TABLE users;' "$WD/s1.jsonl" "an Edit is noted every time"
[ -z "$(git -C "$WD" status --porcelain)" ] && echo "PASS: the marker dir ignores itself" || { echo "FAIL: the marker dir shows in git status"; rc=1; }
L=$(mktemp -d); git init -q "$L"; mkdir -p "$L/elsewhere" "$L/database/migrations"; ln -s "$L/elsewhere" "$L/.cc-artifacts"
out=$(jq -nc --arg f "$L/database/migrations/a.sql" --arg w "$L" '{tool_name:"Write",cwd:$w,transcript_path:"/x/s3.jsonl",tool_input:{file_path:$f,content:"DROP TABLE a;\n"}}' | bash "$HOOK" 2>/dev/null)
if printf '%s' "$out" | grep -q '"systemMessage"' && [ -z "$(ls -A "$L/elsewhere")" ]; then echo "PASS: a symlinked state dir is not written through, and the note still shows"; else echo "FAIL: symlinked state dir"; rc=1; fi
rm -rf "$WD" "$L"

[ "$rc" -eq 0 ] && echo "All database guard fixtures passed."
exit "$rc"
