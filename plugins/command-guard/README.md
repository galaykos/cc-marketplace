# command-guard

Stops an agent from running a command that destroys data before it runs it.

The failure it was written for: mid-task, a migration looked stuck, so the agent
ran `php artisan migrate:fresh`. That drops every table and re-runs the
migrations. Nothing asked, because it is an ordinary command that happens to be
terminal, and the data was gone before anyone read the transcript.

Claude Code's permission system asks about *tools*, not about *meaning* — once
`Bash` is allowed, `php artisan migrate` and `php artisan migrate:fresh` are the
same tool call. This plugin adds the missing distinction: a `PreToolUse` hook
that classifies the command string itself.

## What it does

| Verdict | When | Effect |
|---|---|---|
| `deny` | irreversible loss whose blast radius is not visible in the command — `migrate:fresh`, `db:wipe`, `DROP DATABASE`, `rm -rf /`, `rm` of a live `.env` at any path or a `cp`/`mv`/`tee` over one, `artisan key:generate` over a set `APP_KEY`, `cd /missing/dir; …` (the rest would run in the live tree), `git clean -fdx`, `git push --force`, `git push --mirror`, `gh repo delete` and its API spelling `gh api -X DELETE repos/<o>/<r>`, `rm -rf .git`, `ALTER TABLE … DROP COLUMN`, `db.coll.drop()`, `docker compose down -v` (`sail` and `podman` too), `kubectl delete pvc`, `terraform destroy`, `tofu destroy`, `cdk destroy`, `dotnet ef database drop`, `mix ecto.reset`, `aws s3 rb`, `gsutil rm -r`, `gcloud … delete`, `firestore:delete --all-collections` | the call is blocked; the model is told not to rephrase it, and to hand the command to the user |
| `ask` | production-facing, or a loss git cannot undo — `gh pr review --approve` / `gh pr comment` and the API posts of review text (see [below](#hook-bypass-a-note-and-published-review-text-an-ask)), `git push --force-with-lease`, `git push --delete` / `-d` / `git push origin :branch` (unless your latest message asks to delete that branch on that remote by name and takes nothing back), `git stash drop`/`clear`, `php artisan migrate --force`, `kubectl delete pod`, `helm uninstall`, `terraform apply -auto-approve`, `docker system prune`, `npm publish` (`pnpm`, `yarn`, `cargo`, `gem` and `poetry` too, and `twine upload`, but not to Test PyPI), `gh api -X DELETE` on a sub-resource, `crontab -r`, `curl … \| sh` and its other spellings (`bash -c "$(curl …)"`, `bash <(curl …)`, `curl … \| python3 -`), a `DELETE` or `UPDATE` with no `WHERE`, `xargs rm -rf`, `docker rm -f` with `-v` or a substituted list, `chmod -R 777` outside the project, a `Write` that replaces an existing `.env`; and *only when git has no copy of what would go* (see below): `git reset --hard`/`--merge`, `git checkout -f`, `git checkout .`, `git switch -f`, `git restore <path>`, `git rm -f <path>`, `git clean -fd`, `git branch -D`, `git worktree remove --force`, `rm -rf <path>`, `rm` of a database file, Terraform state or private key, `find … -delete`, `find … -exec rm -rf`, `shred`, `truncate -s 0` | the user gets a permission prompt naming what is lost — with no interactive prompt (`claude -p`, a headless agent, `dontAsk`) the request is **auto-denied**, see [Running headless / in CI](#running-headless--in-ci) |
| `allow` | everything else, including `rm -rf node_modules`, `rm -rf .playwright-mcp` (the Playwright MCP's scratch dir, unless it is a symlink or the command `cd`s first, in a subshell or through `env -C` too), `rm -rf /tmp/scratch-dir`, `git rm -r --cached`, `git reset --hard` on a clean tree, `git branch -D` of a merged or pushed branch, `docker rm -f web`, `history -c`, a `DELETE … WHERE`, `git commit -m "drop the table step"`, `grep -r migrate:fresh .`; a hook or signing bypass (`git commit --no-verify`) runs with a note | silent, or a `systemMessage` note the user sees; normal permissions apply |

`rm -rf` **inside the OS temp directory** is silent — under `/tmp`,
`/private/tmp`, `/var/tmp`, macOS's `/var/folders/…/T/`, or a `$TMPDIR` the hook
can resolve from its own environment. The system clears that directory on boot,
so a scratch dir under it is regenerable in the same sense `node_modules` is.
The roots themselves stay on the deny tier: `rm -rf /tmp` empties every other
process's scratch state, not just this session's. A `..` in the path falls back to `ask`.

A variable the same command set from `mktemp` is silent too: `tmp=$(mktemp -d); …;
rm -rf "$tmp"`, where the assignment is a top-level command of its own (not in a
subshell, a function, an `if`, a pipeline, a backgrounded list or a heredoc body, not
after `&&`, and not `local` or `declare -n`/`-i`/`-a`/`-A`). A path under it (`"$tmp"/*`, `"$tmp/sub"`) also needs proof that a failed
`mktemp` cannot leave the variable empty, since `"$tmp"/*` would then be `/*`. Two
proofs count: `${tmp:?}` in the target, or `|| exit` (`|| { …; exit 1; }`) on the
variable's only assignment. `set -e` and `|| return` do not. It asks again when the
command assigns the variable anything else, runs `eval` or `source`, deletes it
before the assignment, walks out of it with `..`, names `HOME` or `TMPDIR`, or hands
the `rm` to another shell that never sees the variable (`bash -c '…'`, `ssh host
'…'`, `bash <<'EOF'`; `trap '…'` runs here).

`rm -rf` on a relative path, or an absolute one inside the task's folder (the git work tree of
the command's working directory), is decided by **recoverability, not spelling**: if the
path is absent, or tracked by git with nothing untracked, modified or ignored
under it, deleting it is not a loss and there is no prompt. Ignored content
counts as a loss — git has no copy of a `.gitignore`d `.env`. The check is
dropped whenever the command contains `cd`/`pushd`, since the hook's working
directory is then not the one the `rm` resolves against.

A **per-file discard** is judged the same way. `git checkout -- <file>`, `git checkout .`,
`git checkout <tree> -- <file>`, `git restore <file>` (not `--staged` alone) and
`git rm -f <file>` ask only when `git diff` shows the file holds changes git has no
commit of, or when `<tree>` (or `restore --source`) adds a path an untracked or ignored file
already holds; on an unmodified file they are silent. They ask without looking after a
`cd`, a `git -C`/`--git-dir`/`--work-tree`, or a `$` in the path. A `git checkout <file>`
with no `--` and no `.` is read as a branch switch and passes. `git rm -r` without `-f` passes:
git never touches an untracked file and refuses an uncommitted one, and `--cached` only untracks.

Since 0.11.0 the **whole-tree commands** are judged by state as well. `git reset --hard` or
`--merge`, `git checkout -f` and `git switch -f`/`--discard-changes` ask only when
`git diff HEAD` or `git diff --cached` shows uncommitted work, or when the target adds a path an
untracked or ignored file holds, which the switch would overwrite. `git clean -fd` asks only when
`git ls-files --others --exclude-standard` lists something. `git branch -D` asks only when no
other branch, remote-tracking branch or tag holds the branch's tip. `git worktree remove --force`
asks only when that worktree holds uncommitted or untracked files, or on a second `--force`,
which overrides a lock. `find … -delete` and `find … -exec rm -r` are judged per start path as
`rm -rf` is, and `shred` and `truncate -s 0` per file, where a log or temp file passes. Each asks
without looking after a `cd`, a `git -C`/`--git-dir`/`--work-tree`, or a `$` in its target. Not
read: a `git fetch` earlier in the same command that moves the reset target.

A **live `.env`** is judged by state too. `cp .env.example .env` in a clone with no
`.env` is the setup step and passes; the same command over an existing `.env`
that git has no clean copy of is denied, as are `mv`/`install`/`ln`/`rsync`/`tee`
onto it, a truncating `>` onto `.env.*`, and `artisan key:generate` when the file
already holds an `APP_KEY` (`--show` passes — it writes nothing). Since 0.12.0 `rm` of one is
denied at any path (`rm apps/api/.env`, `rm ${APP}/.env`), unless git holds a clean copy or it is not
there; a bare `rm .env` is denied whatever the state, but for one this session created (below), and `rm .env.example`
passes. After a `cd` the guard cannot tell which `.env` a relative path lands on, so it denies. Since 0.13.0 an env file
this session created with `Write` or a `>`/`>>` redirect may be removed: a `PostToolUse` hook records its device, inode
and birth time in the plugin's data directory, and the `rm` passes while the file keeps all three and git tracks nothing
there (`sed -i` or an editor's safe-write gives it a new inode). Only a file born after the call began is recorded, so a
live `.env.local` moved onto the name (`mv .env.local .env.testing`) stays denied, and on a filesystem that keeps no birth
time nothing is recorded.

Two docker cases lose nothing, read from this machine's daemon only after a deny row or the no-`WHERE`
ask matched (about 25 ms): SQL through `docker exec <container> mysql|mariadb|psql` when that container
keeps its data directory on tmpfs (`docker run --tmpfs /var/lib/mysql`) with no volume over it and the
client uses only options the guard lists as local (any other option, a URI or conninfo database, a host
variable or a statement with `connect`, `\c`, `dblink` or the like refuses it), and `docker volume rm` of names
none of which exists yet (`docker volume create x && … docker volume rm x`). Both deny again when the
command may reach another daemon (`-H`, `--context`, `DOCKER_HOST` anywhere in it, a non-unix current
context), runs elsewhere (`ssh`, `sudo`, a shell inside the container), or has any step outside a short
list of docker reads, `docker exec` and plain readers: a script, `make`, `docker context`, `export`, a pipe, a
substitution, a variable or a redirect into a file. Both hold for the Bash tool only (an MCP shell may run on another
machine), and a docker call that has not answered in 3 s refuses them. `docker compose down -v` stays denied: a
compose file under `/tmp` can carry a live project's `name:`, and `-p` is often a variable.

Since 0.12.0 a plain `rm` of a **file nobody can rebuild** asks when git cannot give it back:
`*.sqlite`, `*.sqlite3`, `*.db`, `*.tfstate`, `*.tfstate.backup`, `*.key`, `*.pem`, `*.p12`,
`*.pfx`, `id_rsa`, `id_ed25519` or `id_ecdsa`. Any other name passes, as do the temp directory,
a build directory (`dist/.env`, as `rm -rf dist` does), a symlink, `.terraform/` and a database with `test` or `testing` as a whole word of its path.

A **`cd` that must fail** is denied too: an absolute target that does not exist,
not created earlier in the command, whose chain ends in `;` — the Bash tool keeps
its working directory, so every step after the `;` would run in the live tree.
That deny invites the corrected retry (`test -d` first, then `&&`). This check and the
`.env` overwrite one exist because of one 2026-09-24 incident: a hand-built worktree was never
created, `cd /tmp/… && …; cp .env.example .env && php artisan key:generate` ran in the
real repo, and the credentials and the key were gone.

It reads through the usual disguises — quotes (`artisan "migrate:fresh"`),
wrappers (`bash -c`, `eval`, `docker compose exec`), extra whitespace, `&&`
chains, heredocs fed to a shell or SQL client — and skips read-only commands, so searching for a string is
never confused with running it. Any other heredoc body (`cat > f <<EOF`, `python3 - <<EOF`)
is data and is not read, unless the guard cannot rule out a shell reading it (rules.md lists
when) or it holds a `curl … | sh` that something may run: judging every body line by line pushed a
21 KB command past the hook's 15 s timeout. A judgment still running after 12 s now asks instead, on
every CLI version; from Claude Code 2.1.295 a guard that cannot start, or one the host times out,
blocks the call (see [Failure mode](#failure-mode)).

Since 0.12.0 a command is read whole: over a continued line (`git push origin main \` and `--force`
on the next), with a `${X}`, a `$(…)` or a brace list in a word, and a SQL statement over several
lines to its `;`. A string a shell runs (`bash -c`, `eval`, `ssh`, `su -c`, `trap`) is cut at each `;`, `&&`,
`|` and line break, like the command around it. A commit message, a PR title or body and a search
pattern that run over several lines may name `rm -rf` on any of them; any other quoted text has each line
judged. This folder's git state and `.env` say nothing about another machine, so in a one-line string that `ssh`,
or an `exec` or `run` of `docker`, `podman` or `kubectl`, hands on, `git reset --hard` and `mv .env.new .env`
pass (rules.md § Limits has the spellings where they still ask); `rm -rf ~`, `git push --force` and the other rows
that go by spelling hold there.

It also covers MCP tools that shell out or run
SQL, which are the same hole under a different tool name: those named `…execute_terminal_command`,
`…run_command`, `…shell_command` or `…run_in_terminal`, `…execute_sql_query`, `…execute_sql` or
`…run_sql`, and lerd's `exec` when it runs artisan. The list is by name, so a documentation search
called `query` or a migration tool is never judged.

It reads through `env` and
every documented git global option before the subcommand, and does not take
`git clean … -e -n` for a dry run (`-n` is the exclude pattern there). Since 0.12.0 it reads
through an option before the verb of `kubectl`, `helm`, `aws`, `terraform`, `tofu`, `docker`,
`podman`, `sail`, `pulumi`, `cdk`, `dotnet ef`, `npm` and the publishers beside it, and `artisan`
too: `kubectl -n prod delete pvc x` is denied as `kubectl delete pvc x -n prod` is, behind a wrapper
or inside `bash -c "…"` as well, while a quoted mention of it (a PR title, a commit message) stays
silent. It misses a git subcommand behind a `-C`/`-c` value holding a space, and the verb of another
ruled CLI behind a leading option (`alembic -c x.ini downgrade base`); those CLIs and the wrapper and
git-option limits are listed in rules.md.

A **preview** by the CLI's own flag passes, on the deny tier too: `npm publish --dry-run`,
`kubectl delete … --dry-run=client`, `helm uninstall … --dry-run`, `aws s3 rm … --dryrun`,
`git push --force --dry-run`. `--dry-run=false`, a real command chained behind the preview and one that is
handed its output (`kubectl delete ns x --dry-run=client -o name | xargs kubectl delete`) do not.

Full rule list, the reading algorithm, and the guard's stated limits:
[`skills/destructive-commands/references/rules.md`](skills/destructive-commands/references/rules.md).

## Hook bypass (a note) and published review text (an ask)

Two signals that are not about lost data, and both go silent under
`CLAUDE_DESTRUCTIVE_GUARD=deny-only`. Published review text speaks for the user on a shared
repository, so it asks; **under `claude -p`, a headless agent or `dontAsk`, that ask is a deny**
(see [Running headless](#running-headless--in-ci)). A hook or signing bypass loses nothing git
cannot restore, so since 0.11.0 the command runs and the user sees a `systemMessage` note
(`--check` prints it as a `NOTE` line); before that it asked. A command doing both asks and
carries the note.

- **A git command that skips the repository's hooks or signing** (a note). `--no-verify` on `git commit`,
  `push`, `merge`, `rebase`, `am`, `cherry-pick` or `pull`; `-n` on `git commit` or `git am`,
  the two subcommands whose own docs make `-n` mean `--no-verify` (on `push` it is `--dry-run`, on
  `merge`, `rebase` and `pull` `--no-stat`, on `cherry-pick` and `revert` `--no-commit`, so those
  pass); `-c core.hooksPath=…` or `--config-env=core.hooksPath=…` before one of those
  subcommands or `revert`, and `git config` setting or unsetting `core.hooksPath`; `--no-gpg-sign`,
  `-c commit.gpgsign=false`, or `git config commit.gpgsign false`; `HUSKY=0`, `SKIP=…`
  (pre-commit) or `LEFTHOOK=0` in front of one of them. Words are read as the shell reads them,
  so a commit message that mentions `--no-verify` passes, as do `grep -- --no-verify` and
  `git log --no-verify`; a later `--verify` (or `-S`, for signing) cancels the bypass, as in git.
  It reads through an `if`/`then`/`do`/`while`/`!` head, the `sudo`, `env`, `nice`, `timeout`,
  `xargs`, `stdbuf` and `flock` wrappers, `$'…'` quoting, and a `$( )` or backtick substitution,
  quoted or not. Missed: a bypass set by an earlier `export HUSKY=0`, a git alias, `GIT_CONFIG_*`
  variables, `flock -c '…'`, or a script that commits.
- **Review or comment text published under your name** (an ask). `gh pr review` with `--approve`,
  `--comment`, `--request-changes`, `--body` or `--body-file` (or `-a -c -r -b -F`);
  `gh pr comment` and `gh issue comment` (not `--web`); `gh api` with POST, PATCH or PUT to a
  pull request's `reviews` or `comments`, an issue's `comments`, a review comment's `replies`, a
  review's `events`, or an existing `pulls/comments/N` or `issues/comments/N` (`gh api` sends
  GET unless `-X` names a method or a `-f`/`-F`/`--input` body makes it POST); and a GraphQL
  `addPullRequestReview…`, `addComment`, `submitPullRequestReview`, `updateIssueComment`,
  `updatePullRequestReview` or `updatePullRequestReviewComment` mutation, to `graphql`, `/graphql`
  or a full URL. A `-R`/`--repo` anywhere is skipped. Silent:
  `gh pr view`, a GET of those paths, `gh pr create`, and `gh pr merge`, which git-workflow's
  merge-checks hook already asks about. Missed: a mutation read from a file (`-F query=@q.graphql`),
  `--input` naming a GraphQL body, and a script or `curl` posting to the API.

Standing: **gate** for both, the ask with a human in it: `destructive-guard.test.sh` holds every
spelling above to a note or an ask, the silent neighbours to no note, and the payload path
(sections `== hook and signing bypass` and `== publishing review text`).

## The second hook: an ask before the agent edits its own guardrails, a note on the rest

`hooks/config-guard.sh` is a separate `PreToolUse` hook on file writes; on a Bash
command it reads only the files the command writes, moves or removes. It never denies. When a
`Write`/`Edit` (or an MCP `create_new_file`) targets an **existing** file, it returns
**`ask`** only for the agent's own permission and guard surface: `.claude/settings.json` and
its variants, any `hooks.json`, whatever `.claude/hooks/` holds, a hook script under the `hooks/`
dir that holds a `hooks.json` (a React app's `src/hooks/` is ordinary source), and this plugin's
[strictness file](#making-one-project-stricter). A Bash command that takes one of those away
(`rm`, `unlink`, `mv`, `git rm`, `git mv`), empties it (`truncate`, a redirect) or puts another
file over it (`cp`, `mv`) asks as well. For the rest of the list it adds a
**note** the user sees (a `systemMessage`) and lets the write run: `plugin.json` /
`marketplace.json`, the lint, type-check and test configs a build fails on (`.eslintrc*`, `eslint.config.*`,
`biome.json[c]`, `pint.json`, `.rubocop.yml`, `ruff.toml`, `.flake8`, `setup.cfg`, `pytest.ini`,
`pyproject.toml`, `phpstan.neon[.dist]`, `phpstan.dist.neon`, `psalm.xml[.dist]`, `.php-cs-fixer*.php`,
`.golangci.y[a]ml`, `clippy.toml`, `tsconfig.json`, `tsconfig.*.json`, `mypy.ini`, `.stylelintrc*`,
`phpunit.xml[.dist]`, `jest.config.*`, `vitest.config.*`, `playwright.config.*`, `.mocharc*`, `karma.conf.*`,
`.coveragerc`, `.nycrc*`, `codecov.yml`), CI config (`.github/workflows/*.y[a]ml`,
`.gitlab-ci.yml`, `Jenkinsfile`), git hooks (`.git/hooks/*`, `.husky/*`, `.pre-commit-config.yaml`,
`lefthook.yml`), the dependency checkers' configs (`deptrac.yaml`, `deptrac.php`, `depfile.yaml`,
`.dependency-cruiser.*`, `.importlinter`, `archunit.properties`), analyzer baselines
(`phpstan-baseline.neon[.dist]`, `phpstan-baseline.php`, `psalm-baseline.xml`,
`eslint-suppressions.json`, `deptrac.baseline.y[a]ml`, `depfile.baseline.y[a]ml`,
`.dependency-cruiser-known-violations.json`, an ArchUnit freeze store: `archunit_store/`, or any
directory holding its `stored.rules` index), and under a name the project picked, a YAML holding
deptrac's `skip_violations` or the JSON a `package.json` script passes to dependency-cruiser's
`--ignore-known` or `--baseline`. A symlink to a listed file counts as the file, a settings or hooks
file included (a `sed -i` through the link draws it too, though sed replaces the link). A Bash
command is judged by its first guard-surface target, else a baseline-writing flag below, else its
first listed target.

An `Edit` of `pyproject.toml` or `setup.cfg` draws the note only when it touches a lint, type-check,
coverage or test section (`[tool.ruff…]`, `[tool.mypy]`, `[[tool.mypy.overrides]]`,
`[tool.pytest…]`, `[flake8]`, `[tool:pytest]`, `[mypy-…]`, `[coverage:…]`, and pylint, pyright,
black, isort, bandit, tox, import-linter's `[tool.importlinter…]` and `[importlinter…]` and the
pydoc/pycodestyle sections), adds or renames such a header, or
cannot be placed: an `old_string` missing from the file, found twice, or above every header. A
version or dependency edit in `[project]` passes silently. A `Write` or a Bash write to either
file always draws it, since neither says which section it changes.

It notes a Bash command that writes baseline entries too: `--generate-baseline` (and
phpstan's `-b` after a `phpstan` word), psalm's `--set-baseline`, eslint's `--suppress-all`
and `--suppress-rule`, deptrac's `--formatter=baseline`, dependency-cruiser's `--baseline`,
`depcruise-baseline` and `--output-type baseline`, and ArchUnit's `-Darchunit.freeze.refreeze=true`
or `allowStoreCreation=true`, read outside quotes, comments and heredoc bodies no shell reads.
Shrink-only runs pass: psalm's `--update-baseline`, eslint's `--prune-suppressions` and
dependency-cruiser's `--baseline-mode shrink-only` (or `format`) add no entries. A new finding belongs in a fix or a one-line suppression with its reason, not
in a regenerated baseline that turns the run green.

Why: given a gate it cannot satisfy, the cheapest path out is to edit the gate — turn
off the rule, add an ignore, delete the hook — and in a diff summary that reads
"updated config". Why the split (0.11.0): an edit to settings, hooks or the strictness file
changes what the agent may do or which guards run, which is overstepping the user decides on
before it happens. A lint, test or CI config edit is often exactly the task and git restores
it, so a prompt there stalled unattended runs; the note keeps a check that went green by being
edited in view instead.

What it does not do, stated because an ask or a note reads stronger than it is: it reads the
**path, not the diff** (for a `pyproject.toml` or `setup.cfg` Edit, the path and the section), so
adding a rule and deleting one look identical to it and the prompt says so. A file that does not exist yet is allowed through — creating a config
is not relaxing one. An MCP `apply_patch` names no single path and passes silently.
A Bash write onto one of these files (a redirect, `tee`, `sed -i`)
is read too, not a python or php write, an `install`, `ln`, `rsync` or `dd`, a `git checkout` or
`git restore`, or a path held in a variable. A removal, a move or a copy is read for the guard surface only: `rm tsconfig.json` draws
nothing. Missed: one that names the whole directory (`rm -r .claude`) or a glob, a relative path
after a `cd` in the same command, a copy whose source stands in backticks, and an `rm` behind `bash -c`
or `xargs`. And it self-exempts
inside a marketplace repository — one with `.claude-plugin/marketplace.json` at the git
root — which edits these files as its product.

`CC_CONFIG_GUARD=off` disables it, and so does either `CLAUDE_DESTRUCTIVE_GUARD` value
that means "no ask tier" (`off`, `deny-only`).

## Install

```bash
/plugin marketplace add galaykos/cc-marketplace
/plugin install command-guard@cc-plugins-marketplace
```

Nothing to configure. The hook is active from the next session; it costs ~0
always-on context, and prints only when it fires.

## Opting out of a specific command

`.claude/destructive-guard-allow` in the project — one extended regex per line,
matched unanchored against the whole normalised, lowercased command, every chained
part and a trailing comment included: a line releases any command that contains it, so
`artisan migrate:fresh --env=testing` would also release
`rm -rf /; php artisan migrate:fresh --env=testing`. Anchor a line (`^…$`) to release
only that command, and write lines in lowercase — one with an uppercase letter never
matches:

```
# a scratch database this project resets constantly
^php artisan migrate:fresh --env=testing$
```

**The agent is blocked from writing this file directly.** Writes to it are denied through
`Write`/`Edit`, and a Bash command that names it is denied unless every part of
it, piped or chained, is a pure read: `cat`, `head`, `tail`, `wc`,
`grep`/`egrep`/`fgrep`, `stat`, `ls`, `file`, `diff`, `cmp`, or `git log`/`show`/
`diff`/`blame`/`grep`/`ls-files`/`cat-file` with the subcommand first and no
`--output`, `-o`/`-O`, pager, `--ext-diff`, `--textconv`, `--filters` or `-c`
option. The reader's name must be typed bare, a redirect may only target
`/dev/null` or a descriptor with nothing quoted or escaped beside the target
(`>"/dev/null"` is denied), and a backtick, `$`, `~`, `{}`, an unquoted `#` or
parenthesis, or a leading env assignment (`LC_ALL=C grep …`) denies the command.
So `grep x <file> 2>/dev/null` passes, while `awk`, `sed -n`, `find`, `jq` and
`less` on the file are blocked: each can write or run a program, so use `cat`
or `grep`. An opt-out an agent can grant itself is not an opt-out. Add lines
yourself, and narrowly. What it does NOT catch: a path built from a variable or a
glob, a script that writes the file, or any program git config names (a diff
driver, textconv, clean filter, pager, `core.fsmonitor`, `gpg.program` via
`--show-signature`), set before the command runs; and on the write path, an MCP
write tool other than `*apply_patch` and `*create_new_file`, `NotebookEdit`'s
`notebook_path`, and a non-ASCII spelling the filesystem folds to the name (the
match is case-insensitive for ASCII letters only). The protection is that a
denied command is visible to you, not that a bypass is impossible.

Whole-guard switches, set in your shell before starting the session (a command
string cannot reach the hook's environment, so
`CLAUDE_DESTRUCTIVE_GUARD=off php artisan migrate:fresh` does not work):

| Value | Effect |
|---|---|
| unset (default) | deny + ask tiers as above |
| `CLAUDE_DESTRUCTIVE_GUARD=deny-only` | the hard stops only; the ask tier goes silent |
| `CLAUDE_DESTRUCTIVE_GUARD=ask` | every deny becomes a prompt instead of a block |
| `CLAUDE_DESTRUCTIVE_GUARD=off` | guard disabled |
| `CC_CONFIG_GUARD=off` | the config-file-write ask and note only; leaves the command guard on |

`CLAUDE_DESTRUCTIVE_GUARD=deny-only` and `=off` silence **config-guard** too, since
both mean "no ask tier". Until 0.6.3 they did not: config-guard read only its own
variable, so the setting recommended for a global install (by the core-suite README,
retired with the suites on 2026-09-26) left an
ask running on every `tsconfig.json`, `pyproject.toml` or `hooks.json` write.

### Running headless / in CI

**An `ask` with nobody to answer it is a DENY, not a pause.** In `claude -p`, in a
headless agent, in a subagent, and in any session started with `dontAsk`, there is no
interactive prompt: the host resolves the permission request by refusing it. The
command does not run and the turn continues with a refusal, so every row of the `ask`
tier above — `git reset --hard` over uncommitted work, `rm -rf` of untracked files, a `DELETE`
with no `WHERE`, `kubectl delete pod`, `terraform apply -auto-approve`, `curl … | sh`,
`gh pr review --approve`, an `ask` line in `.claude/command-guard-strict` — behaves as a hard
block there, and so does config-guard's ask on an existing `.claude/settings.json` or
`hooks.json`. The notes (a hook bypass, a lint or CI config edit) never block.

That makes `deny-only` the **automation profile**, not merely the quiet one: it keeps
every irreversible-loss block and hands the scoped-and-commonly-intended tier back to
the run, instead of turning it into a silent refusal nobody is present to override.

```json
{ "env": { "CLAUDE_DESTRUCTIVE_GUARD": "deny-only" } }
```

Put that in the `settings.json` the automated run loads (project `.claude/settings.json`,
or your CI image's user settings) — not in your interactive one, where the ask tier is
doing its job.

**`defer` is not the pause either, and this guard never returns it.** A `PreToolUse` hook
may answer `defer`: a `claude -p` turn then ends with `stop_reason: "tool_deferred"`, and
the calling process collects an answer and resumes the session. Claude Code honours it only
under `-p` and only when the turn holds a single tool call. In an interactive session it
is ignored, and beside a second call "the tool proceeds through the normal permission flow"
(code.claude.com/docs/en/hooks, "Defer a tool call for later", read 2026-12-14). Where
`Bash` is allowed, we read that as the command running; not tested. A harness that wants
pause-and-resume returns `defer` from its own hook: precedence is `deny` > `defer` >
`ask` > `allow`, so it outranks this guard's `ask` and never its `deny`.

**Standing: `recorded`.** Nothing here is enforced or even detected. The hook payload's
`permission_mode` field does name `dontAsk` (code.claude.com/docs/en/hooks, common input
fields), but this guard does not read it, and no field says whether a `claude -p` run or a
subagent can show a prompt. So the guard behaves the same headless, does not warn that an ask
is about to be auto-denied, and no script checks that an automated run set the variable. The
only mechanism is you setting it.

### When another guard also fires

One command can meet **two** hooks. All `PreToolUse` hooks that match the call run, and
the host takes the strictest verdict: **`deny` beats `ask` beats `allow`.** A `deny`
from any hook ends the call, whatever this one returned.

So fixing a command for one guard can land it on a second. The worked case:
`git reset --hard HEAD~3` over uncommitted work is this plugin's `ask` tier; rewrite it as
`git reset --hard HEAD~3 && git commit -m "…"` with an AI attribution trailer in the
message and `git-workflow`'s `no-ai-trailer` hook **denies** the whole call — one
payload, two verdicts, and the deny is the one you get. The reason text you are shown
is the denying hook's, which is why a deny reason that says nothing about `rm -rf` is
not this guard changing its mind.

Practical reading: a blocked command is blocked for *every* reason that matched, not
just the one named. Fix the named reason, re-run, and read the next reason if there is
one. Standing: **recorded** — precedence is the host's behaviour, not something this
plugin implements or tests.

### Why you might want `deny-only`

The two tiers cost you very different things. The deny tier is free: it never
prompts, it returns instantly, and it is where the framework knowledge lives
(`migrate:fresh`, `doctrine:fixtures:load`, `flyway clean` — shapes a general
safety check has no particular reason to know). The ask tier is the one that
interrupts, and it is mostly `rm -rf` and `git reset --hard`, which the host's own
checks partly cover. Claude Code's dangerous-`rm` check asks, in auto and
`--dangerously-skip-permissions` mode, before a recursive `rm` of `/`, `~` or another
spelling of the home folder or a drive, or of positional parameters; since CLI 2.1.281
also of a target that is only command-substitution output (`rm -rf "$(pwd)"`, asked
even past a Bash allow rule), of a variable followed by a top-level directory name or
derived from the working directory (`$VAR/etc`), and of a backslash-only target
(`rm -rf \`). Unanswered for 2 minutes, it denies with a rewrite hint. That is the
host's changelog, not measured here. It does not judge a scoped `rm -rf ./dir`,
`git reset --hard`, `find … -delete` or `kubectl delete pod`: in auto mode the host's
classifier does, in default mode its ordinary permission prompt. This guard denies a
backslash-only target outright since 0.9.0 (`rules.md` says why).

It matters more than "one is noisier". Where the host decides permissions with a
classifier of its own, a `PreToolUse` **`ask` overrides that classifier** — so
the ask tier does not add a check, it *replaces a silent judgement with a human
click*. `deny-only` hands that tier back.

Set it wherever your host passes environment to hooks — in Claude Code, the
`env` block of `settings.json`:

```json
{ "env": { "CLAUDE_DESTRUCTIVE_GUARD": "deny-only" } }
```

**The trade is real and it is yours to make.** Outside a host that classifies
commands, nothing replaces the ask tier: `git reset --hard`, `find … -delete`
and `kubectl delete pod` stop being announced. Prefer the allow-file below if
only a few specific commands are noisy — it is narrower than switching a tier
off.

## Making one project stricter

`.claude/command-guard-strict` in the project raises a verdict for the commands it lists and can
never lower one. One entry per line, `ask <regex>` or `deny <regex>`, the regex matched like the
allow-file's (unanchored, against the normalised, lowercased command; write it in lowercase).
The dialect is bash's `[[ =~ ]]`, POSIX ERE: use `[[:space:]]` and `[0-9]`, since `\d` matches a
literal `d` and `\s` works only with glibc. `#` lines and blank lines are skipped.

```
# .claude/command-guard-strict
ask ^npm install
deny git push( |$)
```

- An `ask` line turns a silent command into a prompt; a `deny` line blocks a silent or asked
  one. Under `deny-only` an `ask` line goes silent with the rest of the ask tier, and under
  `CLAUDE_DESTRUCTIVE_GUARD=ask` a `deny` line prompts.
- A line that would loosen (an `allow` line on an asked or denied command, an `ask` line on a
  denied one) is skipped, and the call carries one note naming the line. Only the allow-file
  releases a built-in verdict, and it has the last word over this file too.
- The file is read as data, never sourced. Over 16,384 bytes, unreadable, a line that is not
  `ask`/`deny`/`allow` plus a regex, or a regex that does not compile: the whole file is
  ignored, the built-in verdicts stand, and each command carries one note saying why. The note
  is a `systemMessage` for you, not text for the model; `--check` prints it as a `NOTE` line.
- config-guard asks before a `Write`, `Edit` or Bash redirect, `tee` or `sed -i` changes an
  existing one, and before a Bash command removes or replaces it: removal only
  loosens, and a strict deny's reason names the file. Creating one is silent, since a new file can
  only add strictness. Removing its whole `.claude` directory, or by glob, is not read here.

Standing: **gate** for the raise, the skipped loosening line, the malformed and oversized file
and the protection: `destructive-guard.test.sh` (`== project strictness file`) and
`config-guard.test.sh`.

## Checking a command without running it

```
/command-guard:check "php artisan migrate:fresh"
```

or directly, which is also how the test harness drives it:

```bash
bash hooks/destructive-guard.sh --check 'git reset --hard'   # exit 1 = ask (a dirty tree), 0 = allow (a clean one)
```

**That direct form does not work from inside an agent session for most deny-tier
targets.** The invocation carries the target as an argument and arrives through
the Bash tool, so the guard reads it and denies it where an older row names it (the rows of 0.12.0
read no quoted mention) — there is no self-exemption,
because both attempts at one were bypassable (see `commands/check.md` for the
tier-by-tier table and the reasoning). From your own terminal it works for every
tier; the harness drives it as a plain script, which is why the tests are
unaffected.

### Checking your permission settings

```
/command-guard:check --settings
```

runs `scripts/settings-lint.sh`, which reads `.claude/settings.json`,
`.claude/settings.local.json` and your user `settings.json` (under `CLAUDE_CONFIG_DIR` when
set) as data, never writes them, and prints `<file>: <key path>: <risk>` for each of:

- a bare `Bash` or `Bash(*)` allow rule;
- an allow rule that matches a command this guard asks on (`Bash(git *)` covers
  `git reset --hard`), tested against a fixed list of those commands with the host's `*` and
  `:*` rule syntax;
- `permissions.defaultMode: bypassPermissions` (from a project file it has had no effect since
  CLI 2.1.257, and the line says so);
- `disableAllHooks: true`;
- `CLAUDE_AI_TRAILER=allow` in an `env` block, where it lets every command through
  git-workflow's trailer check instead of the one it was typed for;
- `permissions.additionalDirectories` holding `/`, `~` or your home folder;
- a guard's off switch (`CC_CONFIG_GUARD`, `CC_SECRET_SCAN`, `CC_DB_GUARD`,
  `CLAUDE_DESTRUCTIVE_GUARD=off`, and the other guard switches the script lists) set to `off` in
  `env`, or set off as a `/config` option in your user file's `pluginConfigs`;
  `CLAUDE_DESTRUCTIVE_GUARD=deny-only` only in the user file, since a project's automated run is
  where this README recommends it.

Exit `0` nothing found, `1` findings, `2` a file is not a JSON object (the others are still read),
`3` no `jq`, `64` a bad argument. Not read: managed settings, `--settings` files, rules spelled
another way than the sample commands, and any guard switch the script does not list. Standing:
**gate** for what it flags and its exit codes (`settings-lint.test.sh`, which also holds every
sample command to this guard's ask tier and every switch name to the marketplace README's
off-switch table); **recorded** for running it, since nothing runs it for you.

## What has teeth

Standing markers per the marketplace convention (see
`.claude/skills/authoring-skills/SKILL.md` in the marketplace repository).

| Control | Standing | What actually happens |
|---|---|---|
| deny tier on `Bash` | **gate** — blocks the tool call | the hook returns `permissionDecision: deny`; the command does not run |
| ask tier on `Bash` | **gate**, with a human in it | a permission prompt; the user decides |
| published review text | **gate**, with a human in it | the same prompt; tested in `destructive-guard.test.sh`; a deny under `-p` |
| hook or signing bypass | **gate** for the note | a `systemMessage` the user sees; the command runs; tested in `destructive-guard.test.sh` |
| `.claude/command-guard-strict` | **gate** | raises a listed command to ask or deny; a loosening line is skipped with a note; tested |
| `/command-guard:check --settings` | **gate** for its rules, **recorded** for its use | prints one line per risky setting when you run it; nothing runs it for you |
| agent writes to the allow-file | **gate** | denied on `Write`/`Edit`; a Bash command naming it passes only when every segment is a pure read (`cat`, `grep`, `git log`, …) |
| agent writes to, removes or replaces a settings or hooks file, a plugin hook script or the strictness file | **gate**, with a human in it — `config-guard.sh` | a permission prompt on an existing file; it reads the path, so whether the change *weakens* anything is **agent-graded** |
| agent writes to a lint, test or CI config, git hook, manifest or analyzer baseline, or runs a baseline regenerate | **gate** for the note — `config-guard.sh` | a `systemMessage` the user sees; the write runs; whether it weakens a check is the user's read |
| the classification rules themselves | **gate**, tested | the assertions in `scripts/__tests__/destructive-guard.test.sh`, run in CI for every plugin harness — recount: `bash plugins/command-guard/scripts/__tests__/destructive-guard.test.sh \| tail -1` |
| recoverability of `rm -rf`, a plain `rm` of a database, state or key file, the git discards, `find -delete`, `shred` | **gate**, tested | asserted against throwaway git repo fixtures (clean, dirty, untracked, ignored), not a mock; fails closed to `ask` on any git error |
| "do not rephrase a denied command" | **recorded** | it is instruction text in the deny reason and in the skill; nothing detects a rephrase attempt |
| coverage of destructive shapes | **unenforceable** | the rule table matches known shapes; a command inside a script, a Makefile target, an npm script, or application code is invisible to it |

The last row is the one to keep in view: a silent pass means "no known shape
matched", not "safe". This is one control among several — backups, a
development database URL that does not point at production, and least-privilege
credentials fail in different ways, which is why more than one is needed.

## Failure mode

Fail-open, deliberately. Missing `jq`, unparseable input, an internal error: the
hook stays silent, exits 0, and the command proceeds under normal permissions. A
guard that breaks sessions gets uninstalled, and an uninstalled guard denies
nothing. The tests assert this directly.

One failure is the host's, not the script's: a guard that cannot start or runs past its
15 s timeout. Since 0.9.0 both `destructive-guard.sh` entries in `hooks/hooks.json` set
`onFailure: "block"`, so from Claude Code 2.1.295 the host blocks the call; below it the
command runs unjudged. Two things keep the block off ordinary work. The entries start the
script as `bash "${CLAUDE_PLUGIN_ROOT}/hooks/destructive-guard.sh"`, through the `bash` on
PATH rather than its `#!/bin/bash` line, so a host with no `/bin/bash` (NixOS) still runs it.
And the script stops a judgment still running after 12 s and asks, on every CLI version and
in every mode, `deny-only` included, since it has not ruled out a deny: a huge command gets a
prompt, not a block or a pass. Measured 2026-10-15 against a fake local Messages API, no
model call, one run each: a 109 KB `bash <<'EOF'` body under 0.8.5's guard was blocked at
15 s on 2.1.300 and ran unjudged on 2.1.291, and asks at 12 s on both under this one; in a
sandbox with no `/bin/bash` and `bash` on PATH, running the script by its path blocked a
plain `ls` on 2.1.300, and the `bash` form runs it and still denies
`php artisan migrate:fresh`. What still blocks every Bash, MCP shell, `Write` and `Edit`
call from 2.1.295: no `bash` on PATH at all, or the plugin's directory gone from under a
running session. `CLAUDE_DESTRUCTIVE_GUARD=off` cannot help there, because the script that
reads it never ran; `/plugin disable command-guard` does. An older CLI ignores the key: on
2.1.291, `claude plugin validate --strict` passes, the plugin installs, and
`claude plugin details` lists its PreToolUse hook, where an invalid hook entry keeps the
plugin from loading at all. Standing: **gate** for the key, the `bash` form and the
12 s ask (`destructive-guard.test.sh`); **recorded** (measured 2026-10-15, one run each) that
2.1.300 blocks a run that fails or times out and that 2.1.291 runs the command (the runs above).
