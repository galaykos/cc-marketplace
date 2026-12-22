# The rule set, and where it ends

Read expands no variables: `${CLAUDE_PLUGIN_ROOT}` on this page means this plugin's folder, the one that holds
the `skills/` directory this file is in. Write its absolute path into a command before running it.

Rules live in one place — the `rules()` table and the `check_*` functions inside
`hooks/destructive-guard.sh`. This file explains what is in there and, more
importantly, what is not.

## How a command is read

1. **Normalise.** Whitespace collapses, quotes and backslashes are stripped,
   `>` is spaced out. `php artisan "migrate:fresh"` and `php  artisan
   mig'rate:fresh'` become the same string as the plain form. This is why the
   obvious evasions do not work.
2. **Split.** The raw command is cut on `;`, `&&`, `||`, `|`, newlines and
   brackets — quote-aware, so `grep -E "a|rm -rf /"` does not become a fake `rm`
   segment. Each segment is judged on its own. Since 0.12.0 a line continued with `\` is joined
   first; a `${X}`, a `$(…)` and a brace list stay in the word they stand in (`rm ${APP}/.env`,
   `rm apps/{api,web}/.env`, read as the paths the list expands to, a `{1..3}` as a `*`), and what a
   `$(…)` runs is judged as a command of its own, and so is a string a shell runs: the `-c` of a shell,
   the text of `eval`, `ssh`, `su -c` and `trap`, and one piped into a shell, each cut like the raw command. A
   quoted text over several lines has each line judged by the older rows, since `python3 -c`, `S="…"` or
   `git submodule foreach '…'` may hold code. Exempt is only a value that is recorded or searched: the
   message of `git commit`, `tag`, `merge`, `notes` and `stash push` (`-m`, `--message`), the title, body and
   notes `gh pr`, `issue` and `release` write (not `-t` of `view` and `list`, a template they print), and the pattern of `grep`, `egrep`, `fgrep`, `rg`, `ag`, `git grep`
   and `git log --grep`. A SQL statement runs on to its `;`, over the lines of a quoted string, a heredoc or a query.
   A heredoc body is dropped first
   unless the line opening it names a shell (`rbash` and `mksh` too), `ssh`, `su`,
   `sudo -i`/`-s`, `runuser`, `chroot`, `xargs`, `eval`, `exec`, `source`, `.` or a
   SQL client (`bash <<EOF`, `cat <<EOF | sh`, `psql <<SQL`): there the body runs,
   anywhere else it is data. It is kept too when its reader can sit off that line —
   the line continues with `\` or ends in `|`, `(`, `{` or `do`, the heredoc is
   inside an unquoted `$( )` or `( )`, or the command is `$`-named or quoted. The
   whole command is read when a later line pipes into a shell or SQL client, other
   words allowed before it (`{ cat <<EOF … EOF; } | sudo -u deploy bash`) but not a
   `grep` or `rg` lead, whose pattern is text (`| grep -c bash`), or into a
   `$`-named command (`| $SHELL`), and when a body captured in `x=$( )` is followed
   by `eval`, a shell's `-c` or a `$`-named command (`eval "$x"`). A `<<` the guard
   cannot place (quoted, after a `#`, in arithmetic, inside `${ }` or `$[ ]`) keeps
   every line after it, and so does a body with no terminator.
3. **Exempt readers.** A segment whose leading word only reads (`grep`, `cat`,
   `rg`, `ls`, `git log`, …) is skipped, so searching for `migrate:fresh` is not
   running it. The exemption is dropped for the whole command when output is
   piped into a shell or `xargs` — there the reader's output is the program.
   It never covers a `$( )` or backtick substitution inside the segment, quoted
   or bare, at any depth (and an `eval` or shell `-c` text holding one): each is
   judged as a command of its own, so `echo "$(rm -rf /)"` denies. Single-quoted
   text, an escaped `\$(` and `$(( ))` arithmetic are not substitutions.
   A wrapper (`sudo`, `doas`, `env`, `nice`, `ionice`, `time`, `exec`) with its
   options, and `VAR=` assignments, are skipped to find the leading word. Only the
   listed value-taking options have their value skipped too (`sudo -u bob`,
   `nice -n 10`; the list is in `lead_word`, the rest are under **Limits**); when
   skipping a value leaves no word, the value itself is read as the command. git's
   global options (`-C <dir>`, `-c k=v`, `--git-dir`, `--work-tree`, `-p`/`-P`,
   `--exec-path=…`, `--config-env`, … every documented option that still runs the
   subcommand, and `--shallow-file`) are stripped first where git leads the segment,
   so `git -C /x push --force` is judged as `git push --force`; inside another
   command's text only `-C`, `-c`, `--git-dir`, `--work-tree`, `--namespace`,
   `--no-pager`, `--no-optional-locks`, `--literal-pathspecs` and `--bare` are.
   `kubectl`, `helm`, `aws`, `terraform`, `tofu`, `docker`, `podman`, `sail`, `pulumi`, `cdk`,
   `dotnet ef`, `npm`, `pnpm`, `yarn`, `cargo` (`+nightly` too), `twine`, `gem`, `poetry` and
   `artisan` are read with an option before the verb too (0.12.0): such a command is judged a second time without
   it, so `kubectl -n prod delete pvc x`, `aws s3 --profile prod rm … --recursive` and `terraform
   -chdir=infra destroy` get the verdict of their option-last forms. That holds behind any
   wrapper (`timeout 60 kubectl …`, `docker compose exec app php artisan …`) and in a string a
   shell's `-c`, `eval`, `ssh`, `su -c` or `trap` runs, or an `echo` pipes into a shell. A quoted
   mention (`gh pr create --title "fix kubectl -n prod delete pvc"`) is one word and stays
   silent, and so does a `--help` or `--version` before the verb.
   `git clean` with `-n`/`--dry-run` is a reader and skipped, unless that `-n` is
   the pattern `-e`/`--exclude` (or any abbreviation, `--e` too) takes, a path after
   `--`, or cancelled by a later `--no-dry-run`. The `-x` deny reads only a
   short-flag cluster holding `x` or `X` as a flag, so `--exclude=foo` and an `-e`
   pattern are not `-x`.
4. **Match.** First hit wins, `deny` before `ask`. A rule containing an uppercase
   letter matches case-sensitively. The rows added in 0.12.0 read the command's own words, so a quoted
   mention of one (`npm test -- -t "denies cdk destroy"`) passes; the older rows read the text. Then the `check_*` functions judge what a regex
   cannot: git's state for the paths and refs a command would lose, a missing `WHERE`,
   the start paths of a `find`.
5. **Release.** A regex in the allow-file downgrades any verdict to allow.

## Tiers

**deny** — irreversible loss whose blast radius is not visible in the command.
Nothing in the command line distinguishes a scratch database from production,
so the guard does not try; the user runs it or it does not run.

Families: framework schema resets (Laravel, Rails, Django, Prisma, Sequelize,
TypeORM, Knex, Alembic, Doctrine, Flyway, Liquibase, Supabase, WP-CLI, and since 0.12.0 EF Core's
`dotnet ef database drop` and Ecto's `mix ecto.drop|reset`, in a `mix do` too) ·
executed `DROP TABLE/DATABASE/SCHEMA`, `ALTER TABLE … DROP COLUMN`, `TRUNCATE`, `dropdb`,
`FLUSHALL`, `dropDatabase()`, a collection's `.drop()`, `deleteMany({})` (a SQL one passes in a container whose data
directory is tmpfs, below) · `rm -rf` on
`/`, `~`, `$HOME`, `.`, `.git` (history, stashes and reflog nothing restores), a
target whose shell value is only backslashes (`\` ending the command, `'\'`, `\\`,
`"\\"`, read off `rm`'s own words and off a shell's `-c` script or `eval`'s arguments, so a
backslash elsewhere in the command is no target; `$'\\'`, a variable holding `\` and a
command `ssh` or `su -c` runs are missed. Git Bash on Windows takes a backslash path for
a Windows one, so `\` is the current drive's root — read from its path rules, not
measured here — and the host's own dangerous-`rm` check flags it from CLI 2.1.281; on Linux and macOS it names a
file called `\`, so the deny costs nothing there), a
top-level system directory, or a temp ROOT (`/tmp`, `/private/tmp`, `/var/tmp`,
and their `/*` spellings — those hold every other process's scratch state, not
just this session's) · `rm` of a secrets env file (`.env`, `.env.*`, any letter case; one this session created passes, see Limits): named without a directory in
every state, and since 0.12.0 at any path when it exists, is no symlink, lies in no build directory and git has no clean copy; `cp`/`mv`/`install`/`ln`/`rsync`/`tee`
or a truncating `>` onto an existing `.env`/`.env.*` git has no clean copy of
(`.env.example` and its kin excluded), or onto a relative one after a `cd`;
`artisan key:generate` over a set `APP_KEY` · `cd` into an absolute path that
does not exist, not created earlier in the command, whose chain ends in `;` · `git clean -fdx`, `push --force`,
`push --mirror` (or a prefix, `--mirr`), `filter-branch`, `reflog expire`, `gc --prune=now`,
`update-ref -d` · `docker compose down -v`, `docker volume rm/prune` (an `rm` of volumes not there yet passes, below),
`system prune -a|--volumes`, and since 0.12.0 `sail down -v`, `podman compose down -v`,
`podman volume rm|remove|prune` · `kubectl delete namespace|pvc|statefulset` ·
`terraform destroy`, `pulumi destroy`, and since 0.12.0 `tofu destroy`, `cdk destroy` · `aws s3 rb|rm --recursive|sync --delete`,
`gsutil rm -r`, `gcloud storage rm -r`, any `aws … delete-*|terminate-*`,
`gcloud|az|doctl|pscale|wrangler|flyctl|heroku … delete|destroy`, `heroku pg:reset`,
`gh repo|release|secret delete` and `gh api -X|--method DELETE repos/<o>/<r>` (the whole repository),
`firebase firestore:delete --all-collections` ·
`npm unpublish` · `mkfs`, `dd of=/dev/…`, redirects onto a raw device · fork bomb.

**ask** — production-facing, or a loss git cannot undo, so the user is the right decider.
Shared or production state: `push --force-with-lease` · `push --delete` (a prefix, `--de`, or `-d`) and its empty-source refspec
(`push origin :branch`; 0.11.0, a deny before; since 0.13.0 a pass when the user's own latest message asks to
delete, remove or drop each branch it deletes, in one clause (a sentence cut again at commas and "but") naming the exact
branch and the remote by its name, or by the word remote when the repository has only that remote or it is the branch's
upstream; `remote/branch` names a remote-tracking ref, not the remote. No, not, never, n't, nor, cannot, a condition
(if, unless, should), keep, leave, locally, wait, cancel, hold off, nevermind or stop anywhere in the message, the branch
names aside, keeps the ask, and a question counts only with can, could, would or will you, or please. A slash command the
user typed counts by its arguments. A tool result, a notification, a relayed `<hc from=…>` prompt (a slash command's tags
inside one too), a compaction summary, a message opening with other markup and a subagent's prompt are not the user's;
IDE context sent with a message is dropped first) · `artisan migrate --force` ·
`kubectl delete <pod>`, `helm uninstall`, `terraform apply -auto-approve`, `docker system prune` ·
`npm publish`, and since 0.12.0 `pnpm publish`, `yarn publish` (`yarn workspace <name> publish` too),
`cargo publish`, `twine upload`, `gem push` and `poetry publish` · `gh api -X|--method DELETE` on a sub-resource ·
a script run as it comes off the network, `curl … | sh` and its other spellings (below) · a `DELETE FROM` or an `UPDATE … SET`
with no `WHERE` in the same statement (a `WHERE` on a later heredoc line counts), in a SQL client ·
review or comment text published under the user's name: `gh pr review` with a verdict or body,
`gh pr comment`, `gh issue comment`, a `gh api` POST/PATCH/PUT to a pull request's `reviews` or
`comments`, an issue's `comments` or a reply path, and a GraphQL `addPullRequestReview…`,
`addComment`, `submitPullRequestReview`, `updateIssueComment` or `updatePullRequestReview[Comment]`
mutation, `-R`/`--repo` skipped (`gh pr merge` is git-workflow's merge-checks ask, not this one).
Local loss with no copy: `git stash clear/drop` (no reflog) · `crontab -r` · a `Write` that replaces
an existing `.env` git has no copy of (an `Edit` stays silent) · a recursive `rm` fed by `xargs` or a
`{}` placeholder · `docker rm -f` with `-v`/`--volumes` or a target a substitution or variable
supplies · `chmod -R 777|666` on a path outside the task's folder · since 0.12.0 a plain `rm` of
`*.sqlite`, `*.sqlite3`, `*.db`, `*.tfstate`, `*.tfstate.backup`, `*.key`, `*.pem`, `*.p12`, `*.pfx`,
`id_rsa`, `id_ed25519` or `id_ecdsa` that is untracked, ignored or modified. Silent: one git can
restore or that is not there, a symlink (only the link goes), one in a build directory `rm -rf` passes
on (`dist/`, `node_modules/`, `vendor/`), `.terraform/`, and a database with `test` or `testing` as a whole word
of its path (`my-test.db`, `storage/testing/app.db`, not `latest.sqlite` or `tests/app.db`). A
glob, a `$` or a relative path after a `cd` asks, and for an env file denies.

**A downloaded script** (since 0.12.0 read off the words the shell runs, not by a regex over the text)
asks when `curl` or `wget` feeds a shell that reads stdin (`| sh`, `| sudo -E bash -`, `| /bin/bash`,
`| bash -s -- args`, behind `tee` or `sed`, a group, `docker exec`, `ssh`) or a bare `python3`,
`perl`, `ruby`, `node` or PHP, with or without `-`; when a shell, `source` or an interpreter is
given it as `<(curl …)` or a here-string; and when `$(curl …)` is itself the code: `bash -c
"$(curl …)"`, `eval "$(curl …)"`, `python3 -c "$(curl …)"`. Silent: a download into a file, a
variable, an argument (`bash -c "echo $(curl …)"`) or a filter (`jq`, `python3 -m json.tool`,
`python3 parse.py`, `bash parse.sh`), and a mention in quotes, a comment or a document. Text that
holds `curl … | sh` asks too when it goes to a program that may run it: an argument (`python3 -c
"os.system('…')"`, `watch '…'`), stdin or a here-document (`crontab -`, `at`, `docker build -`),
or a file that the rest of the command may run, or that cron, a new shell (`.bashrc`, `.profile`,
`.zshrc` and their kin) or git (`.git/hooks/`, `.husky/`) runs later. It stays silent where the program only
prints, searches, records or sends it: the reader list, `git commit`, `gh`, `curl -d`. Where a `curl`
or `wget` and a later pipe into a shell both stand in the command, the ask goes only for a form that is
proven harmless, so `S=$(curl …); echo "$S" | bash`, `curl -o i.sh … && cat i.sh | bash`, `xargs curl |
sh` and `curl … | bash -c "$(cat)"` ask. Harmless: `||`; a shell with a script file of its own, one the
command has not named before; a `-c` or `ssh` text that is one command storing or filtering stdin (`cat >
f`, `tee`, `jq`, `tar x`, `grep`, `head`, `tail`, `wc`, `gunzip`) with nothing behind it, not into a cron file or
a startup file named above; a comment; and the mentions above. A text in a variable, a second command or an option
after the ssh host asks. Missed: a file downloaded and run without a pipe (`curl -o i.sh … && sh i.sh`: the
advice is to read it between the two), `bash -c "$S"`, `curl … | $SHELL`, `curl … | xargs bash -c`,
a startup file not named above (`curl … | bash -c 'cat > ~/.bash_login'`, `/etc/profile.d/`, `config.fish`), an option by which a printer, a
pager or git runs a program (`less '+!curl … | sh' f`, `man -P`, `sort --compress-program`, `git commit --trailer`), and
another downloader or interpreter.

**Judged by state** (0.11.0): silent when git holds a copy of everything the command would lose; each
asks without looking after a `cd`, a `git -C`/`--git-dir`/`--work-tree` or a `$` in its target.
The git commands here, and `mv`, `cp`, `install`, `ln`, `rsync` or `tee` onto `.env`, are not judged in a one-line string another
machine runs (`ssh host '…'`, `docker exec app sh -c '…'`, `podman` and `kubectl` too), since this machine's state says
nothing there. An `rm`, a `truncate` and a `> .env` that ends the string still are, and over several lines each line
is read as in any quoted text.
`reset --hard`/`--merge`, `checkout -f` and `switch -f`/`--discard-changes` ask when `git diff HEAD`
or `git diff --cached` shows changes, or the target adds a path an untracked or ignored file holds ·
`git clean -fd` when `ls-files --others --exclude-standard` lists a file · `branch -D` when no other
branch, remote-tracking branch or tag holds the tip · `worktree remove --force` when the worktree holds
uncommitted or untracked files, or on a second `--force` (it overrides a lock) · a per-path
`checkout -- <path>`, `checkout .`, `checkout <tree> -- <path>`, `restore <path>` (not `--staged`
alone) or `rm -f <path>` when `git diff` shows uncommitted changes there, or the tree (`restore
--source` too) adds a path an untracked file holds · `rm -rf` on a relative path or an absolute one
inside the task's folder (the git work tree of the command's directory) when git cannot restore it,
and on any other absolute path, a `~/` path that exists or one built from a variable · `find … -delete` and `find
-exec`/`-execdir`/`-ok` with a recursive `rm` or a `git rm -f`, per start path as `rm -rf` is ·
`shred`/`srm` and `truncate -s 0` per file, a `.log` or temp file passing (a live `.env` and a raw
disk are denied).

**noted, not asked** (0.11.0; an ask before) — a git command that skips hooks or signing runs, and the
user sees a `systemMessage` (`NOTE` under `--check`): `--no-verify` on `commit`, `push`, `merge`,
`rebase`, `am`, `cherry-pick` or `pull`, `-n` on `commit` or `am` only (git's own meaning of `-n`
elsewhere is `--dry-run`, `--no-stat` or `--no-commit`), `-c core.hooksPath=…` or `git config`
setting or unsetting it, `--no-gpg-sign`, `commit.gpgsign=false`, and `HUSKY=0`, `SKIP=…` or
`LEFTHOOK=0` before one of them. A command that also publishes asks and carries the note. Both
lists are read word by word with the shell's quote removal (`$'…'` included), so a commit message
naming `--no-verify` passes, and through a shell's `-c` script, `eval`, a `$( )` or backtick
substitution, an `if`/`then`/`do`/`while`/`!` head and the `timeout`, `xargs`, `stdbuf` and `flock`
wrappers beside the usual ones.

**allow, deliberately** — `rm -rf` on build output (`node_modules`, `vendor`,
`dist`, `build`, `out`, `target`, `coverage`, `.next`, `.nuxt`, `.turbo`,
`.cache`, `__pycache__`, `.venv`, `tmp`, Laravel's `storage/framework/*` and
`bootstrap/cache`). Prompting on those trains the user to click through prompts,
which costs more than it saves. Since 0.11.0 also `git rm -r` without `-f` (git never
touches an untracked file and refuses an uncommitted one; `--cached` only untracks),
`history -c` (the shell's own history), `gh cache delete` (an Actions cache the next run rebuilds;
a deny before), `docker rm -f` of a named container (its image or
compose file brings it back), a `DELETE … WHERE`, and `chmod -R 777` inside the task's folder.
Also a **preview**, on the deny tier too (0.12.0): a command carrying its own CLI's exact flag
skips that CLI's rows. `npm publish`/`unpublish` with `--dry-run` (or `true` as its value),
`kubectl delete` with `--dry-run=client` or `=server`, `helm uninstall` with `--dry-run`, `aws s3`
with `--dryrun`, `aws ec2` with `--dry-run`, `git push` with `--dry-run` or `-n`, `dotnet ef
database drop`, `pnpm publish`, `cargo publish`, `poetry publish` and `yarn npm publish` with
`--dry-run`. An upload to Test PyPI passes too: `twine upload` or `poetry publish` with `-r` or
`--repository testpypi`, and for twine a `--repository-url` on `test.pypi.org` or the same in
`TWINE_REPOSITORY` or `TWINE_REPOSITORY_URL` before `twine`. A help call passes the same way
for `tofu destroy`, `cdk destroy`, `podman volume rm|prune`, `dotnet ef database drop` and the
publishers beside npm. Yarn 1's `yarn publish` and `cdk destroy` have no dry run and ignore the
option, so with one the first still asks and the second is still denied. The last value
wins (`--dry-run=false`, `--dry-run false`, `=none`, `--no-dry-run` are real), each command of
a chain is judged alone, inside a `bash -c "…"` too, unless the same CLI then runs for real on what a
pipe, a `$(…)` or a variable hands it (`kubectl delete ns x --dry-run=client -o name | xargs kubectl
delete` is denied), and another CLI's flag, a flag behind `--`
or one that is an option's value (`--tag dry-run`) is no preview. Any other spelling asks or
denies as before: `git push -fn`, `kubectl … --dry-run` alone, a tool not named here
(`docker compose --dry-run`, `pulumi destroy --preview-only`).
Also `.playwright-mcp`, the Playwright MCP's scratch
dir, spelled `.playwright-mcp` or `./.playwright-mcp` with or without a trailing `/`:
it asks again when the command `cd`s first (in a subshell too, or through `env -C`),
or when it is a symlink as typed, since `rm -rf link/` empties the link's target.

Also `rm -rf` on a path **inside** the OS temp directory — under `/tmp`,
`/private/tmp`, `/var/tmp`, macOS's `/var/folders/<ab>/<hash>/T/`, or a resolved
`$TMPDIR`/`$TMP`. The system clears that directory on boot and every `mktemp -d`
on the machine lands there, so a scratch dir under it is regenerable by the same
argument `node_modules` is. **Inside** is the whole rule: the roots themselves
stay on the deny tier above, a `..` anywhere in the path drops it back to `ask`
because the prefix then stops proving containment, and `/tmp/*` is read as the
root rather than as a path in it.

Also `rm -rf` of a variable **this command** set from `mktemp` (`$tmp`, `${tmp}`):
the assignment must be a top-level command of its own (not in `( )`, `$( )`, `{ }`,
a function, `if`/`for`/`case`, a pipeline, an and-or list ending in `&` or a heredoc
body, not after `&&`/`||`, not `local`, which fails outside a function, and not a
`declare`/`typeset`/`readonly`/`export` flagged `-n`, `-i`, `-a` or `-A`), its value `$( )` or backticks
holding only `mktemp` (`|| mktemp` fallbacks and `2>/dev/null` allowed, `-u` not),
and the `rm` must come after it. A path under it (`"$tmp"/*`, `"$tmp/sub"`, no `..`)
also needs a failed `mktemp` to stop the shell, because it leaves the variable empty
and `"$tmp"/*` becomes `/*`. Exactly two guards count: `${tmp:?}` in the target, or
a top-level `|| exit` (`|| exit N`, `|| { …; exit N; }`, `exit` a command word of the
group and not text in a string) on the variable's only plain assignment; a second
assignment's `|| exit` would run an EXIT trap with the variable empty. `set -e`,
`|| return` and `export`/`declare` (which return 0 whatever `mktemp` did) do not
count. Any other write to the variable in the command (`tmp=…`, `tmp[0]=…`, `read`,
`mapfile`, `unset`, `for`, `printf -v`/`-vtmp`, `${tmp:=…}`, quoted or glued names too), any
`eval`, `source` or `.`, or a `HOME`/`TMPDIR` assignment asks. So does text another
shell expands, which never sees this shell's variable: a single-quoted argument
(`bash -c '…'`, `ssh host '…'`) or an escaped `\$tmp`, except in `trap`, whose string runs here
(`trap "rm -rf '$tmp'" EXIT` passes), and the body
of a quoted heredoc fed to a shell (`bash <<'EOF'`).
Residual: a path through a symlink the command itself planted inside the directory.

Also what this machine's docker shows loses nothing, read from the daemon only after a deny row or the
unscoped-SQL ask matched (two docker calls, about 25 ms): an executed `DROP`, `TRUNCATE` or unscoped
`DELETE`/`UPDATE` run as `docker exec [-i -t -d -u -w -e] <container> mysql|mariadb|psql …` with only options
listed as local (mysql and mariadb: `-u`, `-p`, `-D`, `-e`, `-N`, `-B`, `-s`, `-t`, `-v`, `-r`, `-E`, `-f`, `-q`,
`-n` and their long forms, `--default-character-set`; psql: `-U`, `-d` with a plain name, `-c`, `-v name=value`,
`-X`, `-q`, `-t`, `-A`, `-a`, `-e`, `-b`, `-E`, `-n`, `-x`, `-1`, `-w` and their long forms) and a plain name
for the database; no `PG*`, `MYSQL*` or `MARIADB*` variable but `PGPASSWORD`, `PGUSER`, `MYSQL_PWD` handed to the exec, no `PGHOST`, `PGHOSTADDR`,
`PGSERVICE`, `PGSERVICEFILE` or `MYSQL_HOST` in the container's env, and no statement holding a backslash,
`://`, `host=` (spaces around `=` too) or the word `connect`, `connection`, `source`, `system`, `pager`, `program`, `server`,
`federated`, `spider`, `install`, `dblink…` or `…fdw`; when that container keeps
the client's data directory (`/var/lib/mysql`; `PGDATA`, else `/var/lib/postgresql/data`) on tmpfs
(`docker run --tmpfs /var/lib/mysql`) with no volume or bind mount over or inside it; and `docker volume rm
[-f]` of literal names none of which exists as the command is judged, since whatever it removes the same
command made. Both read the daemon as it stands before the command runs, so neither holds when the
command may reach another daemon, runs elsewhere or can change what it reaches first: a `-c` or
`--config` before a docker verb; a `-H`, `--host`, `--context`, `DOCKER_HOST`, `DOCKER_CONTEXT` or
`DOCKER_CONFIG` anywhere in the command; a tool other than Bash (an MCP shell may run elsewhere); a docker read that
has not answered in 3 s; a client named by its path (`/usr/bin/mysql`, read as SQL since 0.13.0); any step of the whole command outside a list (`docker exec`,
`ps`, `logs`, `inspect`, `volume create|inspect|ls|rm`, `container exec|inspect|ls|logs`, `echo`, `printf`
without `-v`, `true`, `sleep`, `test`, `cd`, `grep`, `head`, `tail`, `wc`, `cat`, `jq`, each optionally behind
`timeout`), a later word naming `docker`, a pipe, a backtick, a `$` but `$?`, `( ) { } < * ? [`, a control byte,
a redirect to anything but `/dev/null` or a descriptor, a `VAR=` word, a SQL client step on a container that
is not tmpfs as above, or another program run in that container; a hook-env `DOCKER_HOST` or current context that is not a unix socket; anything but variable assignments
before `docker` (`sudo`); or a string `ssh` or a container runs. `docker compose
down -v` is not looked up: a compose file under `/tmp` can carry a live project's `name:`, and `-p` is
often a variable, so its volumes stay denied.

SQL text rules only fire when something in the command speaks SQL (a client
binary, an ORM CLI, `tinker`; since 0.13.0 also by a `/`, `./`, `../` or `~/` path among the command's own words,
where a quoted "see /docs/mysql" is one word and names none). Otherwise `git commit -m "remove the drop table
step"` reads as executed SQL. There a statement is read with no space before it too
(0.12.0): after a `;` (`BEGIN;DROP …`), glued to a flag that carries SQL (`-c"…"`, `-e"…"`,
`-Q"…"`, `--command=`, `--execute=`, `--eval=`, `--query=`, `--sql=`), or after the bracket of
a call that runs it (`statement(`, `unprepared(`, `execute(`, `query(`, `raw(` and the like). A
`--message="drop table x"` or `--name="…"` stays silent, and so does a `;drop table x` inside a
quoted message, name, title, body or description; with a space before it (`--message "drop
table x"`) it denies, as it always did. Another flag or call that carries SQL is a miss.
A `delete` behind `wrangler d1 execute` is its statement and not wrangler's verb, so a `DELETE …
WHERE` there passes and one with no `WHERE` asks; `wrangler delete` and `wrangler d1 delete`
are still denied.

## Limits — read these as the guard's own statement of what it is not

It is **not a sandbox**. It reads one command string at a time and matches
shapes. It cannot see:

- what a **script or Makefile target does** — `./deploy.sh`, `make reset`,
  `npm run db:reset` are opaque; the destructive command inside them never
  reaches the guard;
- a command **assembled across calls** (`C=migrate:fresh` in one, `php artisan
  $C` in the next) — each call is judged alone, so a Dockerfile or an `install.sh` written with
  `curl … | sh` in it passes, and so does the `docker build` or `bash install.sh` of a later call;
- **application code** that deletes: an ORM `delete_all`, a seeder that
  truncates, a queued job;
- work on a **remote host** through an interactive SSH session, or anything run
  inside a REPL the agent has already opened;
- a **heredoc body fed to anything but a shell or SQL client** — `python3 - <<EOF`,
  `node -`, `at`, a shell function or alias — written to a script a later line runs
  (`cat > x.sh <<EOF … EOF; bash x.sh`), or read into a variable by `read`: not
  read, but for the `curl … | sh` text above. Reading every body line by line took 22.6 s on a 21 KB command, past the
  hook's 15 s timeout. A huge body fed to a shell, `ssh` or a SQL client, or kept
  because its `<<` could not be placed or a later line may run it, is still read:
  past 12 s the guard stops and asks, on every CLI version. A run the host times out
  anyway, or cannot start, passes unjudged below Claude Code 2.1.295 and is blocked
  from 2.1.295 by `onFailure: "block"` in `hooks.json` — measured 2026-10-15 on 2.1.291
  and 2.1.300 with a fake local Messages API (the README's Failure mode);
- a **shape nobody has written a rule for** — a new framework's reset command,
  a CLI released next month; and these near misses of rules that exist: a
  `git checkout <path>` with no `--` (read as a branch switch), `git branch --delete --force`
  (only `-D` is read), `rm -rf sub/.git`
  (only a `.git` in the command's own directory denies; a nested one gets the ordinary
  recursive-delete judgement), `ALTER TABLE t DROP c` without `COLUMN`, and `.drop()` or
  `dropDatabase()` inside a `mongosh <<EOF` body (the splitter cuts the line at the `(`);
- a **substitution the scan cannot place** — inside a double-quoted `$(( ))`, after a
  `case` pattern's `)` inside `$( )` (it closes the substitution early), in an escaped
  nested backtick, or in an unquoted heredoc body fed to a non-shell (`cat <<EOF`,
  whose `$( )` this shell expands): not read;
- a **hook bypass or a publish set up elsewhere** — `export HUSKY=0` in an earlier call, a git
  alias, `GIT_CONFIG_*` variables, `flock -c '…'`, a GraphQL query read from a file (`-F query=@q.graphql`) or an
  `--input` body, and a script or `curl` posting to the API are not read;
- an **MCP tool whose name is not listed** — `hooks.json` and the script name the ones judged:
  `…execute_terminal_command`, `…run_command`, `…shell_command`, `…run_in_terminal`,
  `…execute_sql_query`, `…execute_sql`, `…run_sql` and `mcp__lerd__exec`, the last only for
  `action: artisan`, judged as `php artisan <args>` in the session's directory (its `path` is not read).
  Arguments wrapped in `params`, as Neon's are, are read. In a query a string literal that stands for a
  value is data (`WHERE action = 'truncate users'`), except where the query may run a string (`EXECUTE`, a
  `$$` body, a function's argument, a blank or a comment before its bracket too) and inside a sub-query (`WITH … AS
  (SELECT …)`, `EXISTS (…)`), where it is denied for nothing. A `;` in a literal or a
  comment still ends a statement, so an `UPDATE` whose `WHERE` stands on a line behind one asks. A wildcard would start this hook, whose failure
  blocks the call, on tools that run nothing. So `run_sql_transaction`, `database_query` and lerd's
  `console` and `composer` actions pass, and `apply_migration` passes on purpose: dropping an old
  table is its job;
- **which database a connection points at** — `DROP TABLE` through an MCP SQL
  tool is gated the same whether the session is on localhost or production;
- **a CLI named by its path** — `/usr/bin/git push --force`, `./node_modules/.bin/cdk destroy`: most rows
  want a blank before the name. Nor is SQL that reaches a client through `echo "DROP TABLE users" |
  psql` or `psql -c $'…'` read, nor an operand over 128 KB;
- **an edit hidden from git** by `git update-index --skip-worktree` or `--assume-unchanged`: the state
  checks read what `git status` and `git diff` report;
- **which machine runs a string**, where the spelling hides it. Judged by this folder though it runs elsewhere, so it asks or
  denies for nothing: a container named by an unquoted `$(…)`, `${X}` or `{}` (`docker exec $(docker ps -q) sh -c 'git
  reset --hard'`; `"$(docker ps -q)"` and `$C` pass) and a text piped into `ssh`. Taken for another machine's though it runs here, so a
  `git reset --hard` in it passes: a string behind a word that ends in `/ssh` (`SSH_AUTH_SOCK=/run/ssh bash -c '…'`, `find
  /etc/ssh -exec sh -c '…'`), behind a package or directory called `docker` and an `exec` or `run` (`pnpm --filter docker exec bash -c
  '…'`), and in `ssh -o ProxyCommand='…'`;
- **SQL in a string the guard does not see run**, when the client stands right behind a bracket or a `;`: `bash <<< '(psql -c "DROP
  TABLE users")'`, `S='cd x;psql …'; bash -c "$S"`, `python3 -c "os.system('(psql …)')"`. With a blank before `psql` it is denied;
- **a trap whose string starts a shell by a variable** — `trap "\$SHELL -c 'rm -rf \$T/*'" EXIT` after `T=$(mktemp -d) || exit 1`
  passes, though that shell never sees `$T`;
- **`gh pr --repo o/r create`**, the option between noun and verb: a body over several lines is judged line by line;
- **a container that mounts this folder** — `docker compose exec app sh -c 'git reset --hard'` or `… 'mv .env.new
  .env'` changes the files here when the service mounts them, and passes as any other machine's does;
- **a message behind an escaped apostrophe** — `git commit -m 'a⏎it'\''s⏎rm -rf ~'` is denied for nothing: only the text
  up to the `'\''` is known to be the message;
- **what a preview wrote to a file** — `kubectl delete ns x --dry-run=client -o name > f; xargs kubectl
  delete < f` asks for the second command and passes the first; a command that is only a default value
  (`${X:-docker compose down -v}`), and a download behind a zsh glob qualifier on its line (`ls *(#qN); curl
  … | sh`, read as a comment);
- in **config-guard**, a copy whose source stands in backticks (`` cp `ls new.json` .claude/settings.json ``) and
  what the README lists under it;
- **a program another repository names in a rarer place** — the guard's own git calls switch off a clean
  filter in `.git/config`, not one in `config.worktree`, under a name holding `=`, or in a submodule;
- a git subcommand behind a **`-C`/`-c` value holding a space** — once the quotes
  are stripped the value's end cannot be told from the subcommand — or behind
  `-P`, `--exec-path=…` or any other option outside the short list when git does
  not lead the segment (`bash -c "git -P push --force"` passes): a miss;
- **an option before the verb of a ruled CLI step 3 does not name** — `rails`, `rake`,
  `manage.py`, `prisma`, `sequelize`, `typeorm`, `knex`, `alembic`, `supabase`, `flyway`,
  `liquibase`, `wp`, `gcloud` before `storage … rm`, `heroku` before `pg:reset`, `gh`, `vagrant`,
  `vercel`, `railway`, `netlify` and `crontab`: `alembic -c x.ini downgrade base` and `flyway
  -url=… clean` pass. **Standing: gate** — `destructive-guard.test.sh` fails when this list and
  the guard disagree. For the CLIs it does read, a miss: an unlisted option with a spaced value
  (`npm --cidr x publish`; its value is read as the verb, the lists are in `TAKES_AWK`), a
  ruled tool under another name (`npx aws-cdk destroy`, `npm run cdk -- destroy`, `dotnet-ef`, `pn publish`), an
  option of the verb's own between `kubectl delete` and the resource (`kubectl delete --force
  pvc x` asks, not denies), a command in a here-string (`bash <<< "…"`) or a quoted argument of
  another runner (`watch '…'`, `flock -c '…'`, `git submodule foreach '…'` or `git rebase --exec '…'` on one
  line). Refused or asked for nothing: `git rm --cached .env`, which keeps
  the file, and `rm -rf build-{1..3}`, since a range is read as a `*`;
- **wrapper options outside the list**. An unlisted value-taking option (sudo
  `-R`/`-c`/`-a`, `--chroot`, `--login-class`; ionice `-P`/`-u`; FreeBSD env
  `-L`) or a spaced long form not listed (`ionice --class 3`) has its value read
  as the command: a refusal when the real command is a reader (`sudo -R /x grep
  "rm -rf /" f`), a miss when the value names one (`sudo -R cat rm -rf /`). A
  wrapper named by path other than env (`/usr/bin/sudo`) is read as the command
  itself and never exempted: a refusal. `env -S'…'` or `--split-string=…` with
  the string glued on is not read as a command: a miss.

Three limits are deliberate rather than accidental. `$TMPDIR` is read from the
**hook's own environment**, so `rm -rf $TMPDIR/build` is silent when that
variable is set there and asks when it is not — unset, that command is
`rm -rf /build`, which is no temp path at all. `${TMPDIR}/build` is read the same way since 0.12.0;
the splitter cut it at the brace before, and still cuts at `{ cmd; }`, `${ cmd; }` and `{}`. The state-judged asks above read git, so their
verdict depends on **working-tree state, not just the string** — the same command is
silent in a clean repo and asks in a dirty one, and it always asks when the command
moves directory. The state is read before the command runs: a `git fetch` or `commit`
earlier in the same command that moves a reset target or cleans the tree is not seen,
and a target that adds a directory where an untracked file of that name sits is a miss. And under `CLAUDE_DESTRUCTIVE_GUARD=deny-only` the ask tier does not
run at all; the hard stops are then the entire guard.

The `.env` and `cd` checks carry the same two limits. A **relative** `cd` target
is never judged — the hook cannot be sure which directory the Bash tool's shell
is in, and a false deny there would cost a turn on every legitimate `cd sub; make`.
And "created earlier in the command" is read loosely: any earlier segment that
names the path counts, so `echo /tmp/x; cd /tmp/x; …` passes. `||` after the
chain counts as handling the failure. `cp -t DIR` and a `key:generate --env=X`
whose `.env.X` lives elsewhere are not resolved. The `rm` of a file git cannot give back misses
a glob that only covers the name (`rm config/*`, `rm .env*`), `find … -exec rm`, names `xargs`
hands over, `unlink`, and `/bin/rm`.

The docker reads trust the daemon this hook reaches: a `DOCKER_HOST` only the Bash tool's shell profile
exports is not seen, nor a volume another process creates between the judgment and the `rm`, nor a host
set in the container's client option file (`my.cnf`, `pg_service.conf`); SQL over several lines in
quotes, in a heredoc, behind `sh -c` in the container or through a published port still denies. A
FEDERATED or foreign table already in the tmpfs database, a `~/.psqlrc` or `my.cnf` in the container that
connects elsewhere, and a program in another container that runs a file the statement wrote are not
seen, nor client config inside the container (an option file an earlier call wrote). `-e HOME=` or `PSQLRC=` handed to
the exec refuses the pass. The step list reads this command's text: a shell function or alias named `docker`, or named as a listed
client or reader, is not seen. A secrets file this session created with `Write` or a `>`/`>>` redirect may be removed
while its device:inode:birth is the one the `PostToolUse` hook recorded under `CLAUDE_PLUGIN_DATA` and git tracks nothing
there. The hook records only a file born no earlier than the second the call's `PreToolUse` listed it, so a live file
moved onto the name (`mv .env.local .env.testing`) keeps its older birth and stays denied; birth time alone could not
show who made a file, since `sed -i` or an editor's safe-write gives a live `.env` a new one, and a new inode drops the
pass. One made by `cp`, `tee` or a script, behind a `cd`, with no data directory, or on a filesystem that keeps no
birth time stays denied by name. A live file born in that same second and moved onto the name, an in-place edit of a
session-made file (an editor that keeps the inode), and a record the agent itself writes into the data directory are not
told apart. The remote branch delete pass reads the transcript's last 8 MiB, so a request older than that asks again.

A silent pass therefore means "no known destructive shape matched", never "this
command is safe". The guard raises the cost of an accident; it does not make
one impossible.

**On the allow-file.** `.claude/destructive-guard-allow` is the user's opt-out,
and the guard blocks the agent from writing it — through `Write`/`Edit`, and
through any Bash command that names it unless every segment of that command is a
pure read: `cat`, `head`, `tail`, `wc`, `grep`/`egrep`/`fgrep`, `stat`, `ls`,
`file`, `diff`, `cmp`, or `git log`/`show`/`diff`/`blame`/`grep`/`ls-files`/
`cat-file` with the subcommand first and no `--output`, `-o`/`-O`, pager,
`--ext-diff`, `--textconv`, `--filters` or `-c` option. The reader's name must
be typed bare — a quote or backslash in it denies. A redirect may only target
`/dev/null` or a descriptor (`2>/dev/null`, `>/dev/null 2>&1`), with nothing
quoted or escaped beside the target. A backtick, `$`, `~` or `{}` anywhere in
the command denies it, and so do an unquoted `#` or parenthesis, a leading env
assignment (`LC_ALL=C grep …`), and a chained or piped step that is not itself a
pure read (`|| echo none`, `| xargs cp`). The list is closed on purpose, so
inspecting the file with `awk`, `sed -n`, `find`, `jq` or `less` is blocked —
each can write or run a program; use `cat` or `grep`.
**Standing: gate** — the hook denies; pinned by the harness section
`== allow-file: pure readers`.
That closes the obvious loop, not every loop: a command that builds the path from
a variable or a glob, a script that writes the file, or any program git config
names (a diff driver, textconv, clean filter, pager, `core.fsmonitor`,
`gpg.program` via `--show-signature`), set before the command runs, would not be
recognised. Nor, on the write path, would an MCP write tool other than
`*apply_patch` and `*create_new_file`, `NotebookEdit`'s `notebook_path`, or a
non-ASCII spelling the filesystem folds to the name: the Write/Edit match is
case-insensitive for ASCII letters only. The real protection is that a denied
command is visible to the user, not that the bypass is impossible.

**On layering.** This guard is one control, not the control. Backups, a
non-production database URL in the development environment, and least-privilege
database credentials each fail differently, which is the point of having more
than one.

## Tuning it

```bash
# see the verdict without running anything
bash "${CLAUDE_PLUGIN_ROOT}/hooks/destructive-guard.sh" --check 'php artisan migrate:fresh'
```

Project opt-out — one extended regex per line, matched unanchored against the whole normalised, lowercased
command, trailing comment included, `#` comments allowed:

```
# .claude/destructive-guard-allow
^php artisan migrate:fresh --env=testing$
^docker compose down -v$
```

A line here is a standing decision that the command is safe **in this project,
forever**. Write it narrowly. `~/.claude/destructive-guard-allow` does the same
for every project, which is almost never what anyone wants.

Project strictness — `ask <regex>` or `deny <regex>` per line, matched the same way, raising a
command's verdict and never lowering it:

```
# .claude/command-guard-strict
ask ^npm install
deny git push( |$)
```

This file and the allow-file are bash `[[ =~ ]]` regexes, POSIX ERE: write `[[:space:]]` and `[0-9]`; `\d` is a
literal `d` and `\s` works only with glibc. A line that would lower a verdict (`allow …`, or `ask`
on a denied command) is skipped with a note. A malformed line, a regex that does not compile or a
file over 16,384 bytes makes the guard ignore the whole file, with a note; the built-in verdicts
stand. The allow-file is read after it, so an allow-file line still releases a command this file
raised. A line matches the command as typed, so `deny kubectl delete` does not read past an option
(`kubectl -n prod delete`). config-guard asks before an existing one is changed, replaced or removed. **Standing: gate** — `destructive-guard.test.sh`, `== project strictness
file`; `config-guard.test.sh`.

`/command-guard:check --settings` runs `scripts/settings-lint.sh`, which reads the project and
user settings files and prints one line per risky permission (a bare `Bash` allow, an allow rule
covering a command this guard asks on, `bypassPermissions`, `disableAllHooks`, a guard's off
switch); it never edits them. **Standing: gate** for what it flags (`settings-lint.test.sh`);
**recorded** for running it.

Environment (set in the user's shell, before starting the session — a command
string cannot reach it): `CLAUDE_DESTRUCTIVE_GUARD=ask` turns every deny into a
prompt, `=deny-only` keeps every hard stop and drops the ask tier, `=off` disables
the guard entirely. The plugin's other hook — `config-guard.sh`, an `ask` on a write
to an existing settings / `hooks.json` / plugin hook-script / strictness file or its removal from Bash, and a note (no
prompt) on one to a plugin-manifest / lint, test, CI or git-hook config file or an analyzer
baseline (`phpstan-baseline.neon`, `psalm-baseline.xml`, `eslint-suppressions.json`), and on a
command that regenerates one — is silenced by `CC_CONFIG_GUARD=off` and by either of the two values above
that mean "no ask tier" (`off`, `deny-only`).
