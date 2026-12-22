# Changelog

## 0.13.2 — 2026-12-22

- Reference pages with runnable commands say what `${CLAUDE_PLUGIN_ROOT}` stands for, since a page that is read does not expand it. Standing: recorded.

## 0.13.1 — 2026-12-20

- **`/command-guard:check --settings` no longer calls `CLAUDE_AI_TRAILER` a one-command switch.** It only works from the environment, for every command, and the finding now says just that. Standing: gate — `settings-lint.test.sh` still matches the finding.

## 0.13.0 — 2026-12-19

- **A remote branch delete you asked for runs without a prompt.** `git push origin --delete <branch>`, `git push -d origin <branch>` and `git push origin :<branch>` pass when your own latest message in the session asks to delete, remove or drop that exact branch on that remote, in one clause (a sentence, cut again at commas and "but") that names the remote, or says "remote" when the repository has only that remote or it is the branch's upstream. `origin/<branch>` names a remote-tracking ref, so it names neither. Any no, not, never, n't, if, unless, should, keep, leave, locally, wait, cancel, hold off, nevermind or stop anywhere in the message keeps the prompt ("Delete feature/x locally, not on the remote", "… Actually no, keep it"), unless the word is part of the branch's own name (`fix/no-cache`), and a question counts only when it asks (can, could, would or will you, please). IDE context sent with your message is dropped first, through the filter task-runner's drift check uses (`templates/blocks/human-prompt.md`). A slash command you type counts by its arguments. A tool result, a notification, a prompt another agent relayed (a slash command inside one too), a compaction summary, a message that opens with other markup or a subagent's prompt never counts, and a later message that does not ask brings the prompt back. Standing: gate — `scripts/__tests__/destructive-guard.test.sh`.
- **An env file this session created can be removed.** `rm .env.tool_override`, made earlier in the session with `Write` or a `>`/`>>` redirect, was denied by its name. A new `PostToolUse` (and `PostToolUseFailure`) hook records the file's device, inode and birth time in the plugin's data directory, only when the file was born after the call began, and the `rm` passes while the file keeps all three and git tracks nothing there. A live `.env.local` moved onto the name (`mv .env.local .env.testing && echo X=1 >> .env.testing`) keeps its older birth time and stays denied; `sed -i` or an editor's safe-write gives the file a new inode and takes the pass away; a file the session did not create stays denied, and so does every one when the host sets no `CLAUDE_PLUGIN_DATA` or the filesystem keeps no birth time. Standing: gate — same harness.
- **A SQL client run by its path is read as SQL.** `/usr/bin/mysql -e "truncate apps"`, `./mysql`, `~/bin/psql`, a heredoc fed to one, and `docker exec sbx-db /tmp/mysql -e …` passed unread; they get the verdict of `mysql -e …`. A path inside quoted prose (`--body "see /docs/mysql …"`) is still no client. Standing: gate.
- **The tmpfs and volume passes hold tighter.** They apply to the Bash tool only (an MCP `run_command` may run on another machine's docker); a docker call that has not answered in 3 s is stopped and refuses the pass instead of holding the hook; and a statement holding `host = …` with spaces, as `my.cnf` writes it, refuses the tmpfs pass as `host=` did. Standing: gate.
- **An env file is recognised in any letter case.** `cp x config/.Env.Local` passed and `shred .ENV` asked, where `.env.local` and `.env` are denied; both are denied now. Standing: gate.
- **`git push -d` asks as `--delete` does.** `git push -d origin <branch>` (or `-d` in a short-flag group, `-qd`) deleted the remote branch with no prompt, since the rule read only `--delete`. It asks now, and passes when your latest message asks for that delete, as above. Standing: gate — `scripts/__tests__/destructive-guard.test.sh`.
- **`docker exec -e HOME=…` or `-e PSQLRC=…` refuses the tmpfs pass.** Either can point the client at rc files that connect it to another server; `MYSQL_HOME` and `MYSQL_TEST_LOGIN_FILE` were already refused as `MYSQL*` variables. Standing: gate — same harness.
- A remote branch delete spelled with git's own prefix of `--delete` (`--de` to `--delet`) now asks as `--delete` does, and a prefix of `--mirror` (`--m` to `--mirro`), which git runs as `--mirror`, is denied as `--mirror` is. Standing: gate — `scripts/__tests__/destructive-guard.test.sh`.

## 0.12.2 — 2026-12-18

- **SQL run through `docker exec <container> mysql|mariadb|psql` passes when this machine's docker shows the container's data directory on tmpfs** with no volume over it, and every client option is one the guard lists as naming no other server (`-u`, `-p`, `-D`, `-e`, `-N`, `-B` and their long forms for mysql and mariadb; `-U`, `-d` with a plain name, `-c`, `-v`, `-X` and the other output flags for psql). Any other option (`-h`, `-wh`, `--ho=`, an option file), a URI or conninfo database (`hostaddr=`), a `PG*`, `MYSQL*` or `MARIADB*` variable handed to the exec but `PGPASSWORD`, `PGUSER` or `MYSQL_PWD`, any other program run in the same container by the same command (by name or id), a host variable in the container's env, and a statement holding a client command or SQL that reaches another server or runs a program (`connect`, `\c`, `source`, `system`, `dblink`, `program`, `install`, a FDW, FEDERATED or Spider table) refuse the pass.
- **`docker volume rm` of names that do not exist when the command is judged passes:** whatever it removes, the same command made.
- Both read the daemon as it stands before the command runs, so both deny again behind `ssh`, `sudo` or a remote daemon (`-H`, `--host`, `--context`, `DOCKER_HOST` anywhere in the command, a non-unix current context), and unless every step of the whole command is one the guard lists: `docker exec`, `ps`, `logs`, `inspect`, `volume create|inspect|ls|rm`, `container exec|inspect|ls|logs`, or `echo`, `printf`, `true`, `sleep`, `test`, `cd`, `grep`, `head`, `tail`, `wc`, `cat`, `jq`, each optionally behind `timeout`. Any other step (a script, `make`, `docker context`, `export`, `declare`, `printf -v`), a pipe, a substitution or backtick, a `$` variable, a glob, a control byte, a subshell or a redirect to a file refuses both, and so does a SQL client step on a container that is not tmpfs. A secrets file a tool made earlier in the session is still denied by name, as in 0.12.1. Standing: gate — `scripts/__tests__/destructive-guard.test.sh`.

## 0.12.1 — 2026-12-18

- **Two false blocks from real sessions are gone.** A `for` or `select` header's word list is values, not commands, so a tool-availability loop naming `mkfs.vfat` is no longer "formats a filesystem"; every way of running mkfs still is (in a loop body, behind `sudo -u`, `nice`, `timeout`, `ssh` or `docker exec`), and a full path (`/sbin/mkfs.ext4`) is now caught too. A `.env` file written into a directory the same command made with `mktemp` (`d=$(mktemp -d) … > $d/.env.extra`) is scratch, not "local credentials git has no copy of": were `mktemp` to fail, the path names a file at `/`, never the project's. A `.env` write through any other variable still blocks, and so does one in a string another shell runs (single-quoted or escaped `$`, `ssh`, a container), where the variable has that shell's value. Found by replaying the blocked commands of 12 product sessions mined on 2026-12-18 against this version. Standing: gate — `scripts/__tests__/destructive-guard.test.sh`, nineteen cases.

## 0.12.0 — 2026-12-15

Spellings of a known loss that passed in silence are now judged, and previews and mentions that lose nothing pass. What is still missed is listed in rules.md § Limits.

- **A command is read whole.** A line continued with `\` (`git push origin main \`, then `--force`), a `${X}`, a `$(…)` or a brace list inside a word (`rm ${APP}/.env`, `rm apps/{api,web}/.env`, `docker compose -f ${F} down -v`, `aws s3 rm s3://${B} --recursive`) and a SQL statement over several lines, in quotes, a heredoc or an MCP query, each get the verdict of their one-line form. The splitter cut a command at each of them. A string a shell runs (`-c`, `eval`, `ssh`, `su -c`, `trap`) is cut at every `;`, `&&`, `|` and line break like the command around it: `bash -c 'cd infra; cdk destroy; echo done'` is denied, and `bash -c 'cd x; git reset --hard'` asks. Git commands judged by this folder's state, and `mv`, `cp` or `tee` onto `.env`, pass as they did in a one-line string for `ssh`, or for an `exec` or `run` of `docker`, `podman` or `kubectl`. Not yet so behind an unquoted `$(…)` or `${X}` (`docker exec $(docker ps -q) sh -c '…'`), or for a text piped into `ssh`: there `git reset --hard` asks, which 0.11.6 did not.
- **An option before a CLI's verb hides nothing.** `kubectl -n prod delete pvc x`, `aws --profile prod s3 rm … --recursive`, `terraform -chdir=infra destroy`, `php artisan --env=production migrate:fresh`, `docker --context prod volume rm x` and `helm -n prod uninstall web` get the verdict of their option-last forms, and `kubectl delete -n prod pvc x` is denied instead of asked. It holds behind any wrapper, in a string that a shell's `-c` (`bash -euo pipefail -c` too), `eval`, `ssh`, `su -c` or `trap` runs, and with a `${NS}` or `$(…)` for a value. A read behind the same option, a quoted mention (a PR title, a commit message) and a `--help` or `--version` before the verb stay silent. Still missed: a leading option of `rails`, `alembic`, `flyway`, `wp`, `gh` and the other CLIs rules.md names.
- **SQL is read glued and through more MCP tools.** `psql --command="DROP TABLE users"`, `mysql -e"DROP DATABASE app"`, `psql -c "BEGIN;DROP TABLE users;COMMIT"` and `php artisan tinker --execute="DB::statement('DROP TABLE users')"` get the verdict of the spaced statement, and a client behind a bracket is seen where a command runs it (`X=$(psql -c "DROP TABLE users")`, not a PR body that names `(psql -c)`); `alembic revision --message="drop table users"` stays silent. Supabase's `execute_sql` and Neon's `run_sql` (its `params` too) are judged as `execute_sql_query` is, and lerd's `exec` as `php artisan <args>` when it runs artisan. `apply_migration`, `run_sql_transaction` and a documentation `query` tool do not start the hook.
- **More destroy commands are denied:** `tofu destroy`, `cdk destroy`, `sail down -v`, `podman compose down -v`, `podman volume rm` and `prune`, `dotnet ef database drop`, `mix ecto.drop` and `mix ecto.reset`. Their plan, help and read forms pass, and so does a quoted mention (`npm test -- -t "denies cdk destroy"`), which the older rows still refuse.
- **Every package publish asks, as `npm publish` does,** since a published version can never be reused: `pnpm publish`, `yarn publish` (`yarn workspace <name> publish` too), `cargo publish`, `twine upload`, `gem push` and `poetry publish`. `twine check` and an upload to Test PyPI (`-r testpypi`, and for twine its URL or `TWINE_REPOSITORY`) pass. `/command-guard:check --settings` lists an allow rule that covers one of them.
- **A plain `rm` is judged by what git can give back.** A secrets env file is denied at any path (`rm apps/api/.env`), unless git holds a clean copy; `rm .env` by its bare name is denied in every state, as before. An untracked, ignored or modified `*.sqlite`, `*.sqlite3`, `*.db`, `*.tfstate`, `*.tfstate.backup`, `*.key`, `*.pem`, `*.p12`, `*.pfx`, `id_rsa`, `id_ed25519` or `id_ecdsa` asks. The temp directory, a build directory (`dist/.env`), a symlink, `.terraform/`, a database with `test` or `testing` as a whole word of its path and every other file pass. `rm -rf` of a `~/` path that exists asks; it passed in silence.
- **A downloaded script asks in every spelling that runs it.** `bash -c "$(curl …)"`, `bash <(curl …)`, `eval "$(curl …)"`, `curl … | sudo -E bash -`, `curl … | /bin/bash` and `curl … | python3 -` ask as `curl … | sh` does. So does `curl … | sh` as text for something that runs it: `python3 -c`, `watch`, `crontab -`, a cron file, a shell startup file, a git hook, a file the same command then runs.
- **config-guard asks before a Bash command takes away, empties or replaces a file whose edit asks:** `.claude/settings*.json`, a `hooks.json`, a hook script and the strictness file, by `rm`, `unlink`, `mv`, `git rm`, `git mv`, `truncate`, a `cp` or `mv` onto it, or a redirect in any spelling. Only the strictness file's removal and a plain `>`, `tee` or `sed -i` asked. `git rm --cached .claude/settings.local.json` passes, since the file stays.
- **config-guard notes six more configs:** `playwright.config.*`, `phpstan.dist.neon`, `tsconfig.*.json`, `pint.json`, `biome.jsonc` and `Jenkinsfile`. Names are matched whole, so `Jenkinsfile.md` is silent.
- **A preview passes, on the deny tier too.** `npm publish --dry-run`, `kubectl delete … --dry-run=client` (or `=server`), `helm uninstall … --dry-run`, `aws s3 rm … --recursive --dryrun`, `aws ec2 terminate-instances … --dry-run`, `git push --force --dry-run` (or `-n`) and `dotnet ef database drop --dry-run` pass, as do the new publishers' own. Only that CLI's exact flag counts and the last value wins: `--dry-run=false`, `--no-dry-run`, `--tag dry-run` and `npm publish --dry-run && npm publish` keep their verdict, and so does a preview whose output the same CLI then runs on (`kubectl delete ns x --dry-run=client -o name | xargs kubectl delete`). `cdk destroy` and Yarn 1's `yarn publish` have no dry run and ignore the option, so they keep theirs too.
- **`wrangler d1 execute` is judged by its statement.** `--command "DELETE FROM sessions WHERE id = 1"` was denied as a `wrangler delete` and passes; a `DELETE` with no `WHERE` asks, so under `CLAUDE_DESTRUCTIVE_GUARD=deny-only`, where it was denied, it now runs; a `DROP` is denied.
- **The other verdicts weaker than in 0.11.6.** Nothing is lost in any but the last five. Compared over 23,000 commands run through both versions, 15,000 of them the rule table's commands inside 14 runners (`bash -c`, `ssh`, `git submodule foreach`, `xargs sh -c`, a heredoc …), where none is weaker.
  - A text over several lines that is only recorded or searched may hold `- git push --force is denied` on a line of its own: the message of `git commit`, `tag`, `merge`, `notes` and `stash push`, the title, body and notes `gh pr`, `issue` and `release` write (a published comment asks instead of being denied; `-t` of `gh pr view` is a template it prints, and is judged), and the pattern of `grep`, `egrep`, `fgrep`, `rg`, `ag`, `git grep` and `git log --grep`. Only that option's value is exempt, in `'…'` up to an escaped apostrophe (`it'\''s`). Every other quoted text has each line judged, as before.
  - A brace list is judged by the paths it makes: `rm -rf ./{build,dist}` was denied as `./` and `cp .env{,.bak}` as a write over `.env`. `rm -rf ~/{a,b}` goes from deny to ask, and is silent when neither path exists, as `rm -rf ~/a` is.
  - `rm -rf ${TMPDIR}/x` and `rm -rf ${tmp}` of the command's own `mktemp` pass, as their unbraced forms do, and `git worktree remove --force \` with the path on the next line is judged by that worktree's state.
  - `curl … | sh` no longer asks where the download is not run: `curl … || bash start.sh`, `curl … | bash parse.sh` (a script file of its own, one the command has not named before), `curl … | bash -c 'cat > f'` and `curl … | ssh host 'cat > f'` (one command that stores or filters its stdin, with nothing behind it), a comment, a heredoc written to a document or to a script for a later call, and a quoted mention in a program that only prints, searches or records (`grep`, `jq`, `git commit`, `gh pr create`).
  - `rm .env.example` passes, and in an MCP query a value in quotes is data: `WHERE action = 'truncate users'`. One inside a sub-query (`WITH … AS (SELECT …)`, `EXISTS (…)`) is still denied.
  - Five may lose something, and are named in rules.md: a preview written to a file that a later command feeds to the same CLI (`… --dry-run=client -o name > f; xargs kubectl delete < f` asks, was denied), a command that stands as a default value (`${X:-docker compose down -v}` passes), a download behind a zsh glob qualifier on its line (`ls *(#qN); curl … | sh` passes), one stored in a startup file the guard does not name (`curl … | bash -c 'cat > ~/.bash_login'`), and one in an option by which a printer, a pager or git runs a program (`less '+!curl … | sh' f`).
- **The guard works with macOS's awk.** Four regular expressions with an empty alternative stopped every word-reading check under the one true awk, which macOS ships; all four are older than this release. Both harnesses now pass there (awk 20250116 in a container; macOS itself was not run).
- **The guard's own git calls no longer run a program the repository names:** `core.fsmonitor`, its hooks, an external diff and the clean filters in its `.git/config` are off, and the index is not rewritten. A filter in `config.worktree`, under a name holding `=`, or in a submodule still runs.
- **Cost.** The rule table tests a row with a bash regex before it starts a `grep`. Both Bash hooks together, median of 20 runs, 0.11.6 in brackets: `ls -la` 34 ms (33), `make build` 38 ms (73), `kubectl -n prod get pods` 51 ms (78); over fewer runs, `bash -c "cd x; make build; echo ok"` 73 ms (78), a 200-line script in a heredoc 3.3 s (12.1 s, its deadline) and a 92 KB document 77 ms (110).

Standing: gate — `destructive-guard.test.sh`, where 420 of 1,818 checks fail against 0.11.6, `config-guard.test.sh`, where 43 of 285 do, and their two pins files.

## 0.11.6 — 2026-12-10

- **`settings-lint.sh` lists `CC_SECRET_PROMPT=no`**, which now turns secret-scanning's prompt check off. The harness held that it is silent; that case is flipped. Standing: gate — `settings-lint.test.sh`.

## 0.11.5 — 2026-12-10

- **`false`, `0` and `no` in the environment switch it off too.** `CC_CONFIG_GUARD` was read for `off` alone, so `=false` left the hook on without a word, though the same value in /config turned it off. Any case counts (`FALSE`, `OFF`), spaces around the word do not, and the variable still beats /config. `CLAUDE_DESTRUCTIVE_GUARD` is read as before: there only `off` is off, and `false` leaves the guard on. `settings-lint.sh` (`/command-guard:check --settings`) lists a guard switched off by any of these words, so `"CC_SECRET_SCAN": "false"` in a settings file is named. Standing: gate — `scripts/smoke/option-resolver-tests.sh`, `settings-lint.test.sh`.

## 0.11.4 — 2026-12-09

- **config-guard notes the dependency checkers' baselines and the commands that write them**, the way it notes phpstan's, psalm's and eslint's (a `systemMessage`, no prompt). Files: `deptrac.baseline.y[a]ml`, `depfile.baseline.y[a]ml`, `.dependency-cruiser-known-violations.json`, anything under `archunit_store/`, `stored.rules`, and, under names a project picks, a file beside ArchUnit's `stored.rules` index, a YAML holding deptrac's `skip_violations`, or the JSON a `package.json` script up to the repository root passes to `--ignore-known` or `--baseline`; a symlink to any listed file counts too. Commands: deptrac's `--formatter=baseline` (`-f baseline` after a deptrac word), dependency-cruiser's `--baseline` (after a depcruise word, unless `--baseline-mode shrink-only` or `format`), `depcruise-baseline` and the `baseline` reporter (`--output-type baseline`, `-T baseline`), and ArchUnit's `-Darchunit.freeze.refreeze=true` or `allowStoreCreation=true`. Their configs (`deptrac.yaml`, `deptrac.php`, `depfile.yaml`, `.dependency-cruiser.*`, `.importlinter`, `archunit.properties`) and an Edit of a `[tool.importlinter]` or `[importlinter…]` section draw the lint-config note. A tool word counts only in command position (`grep -rn depcruise-baseline .` stays silent), read through an `@version` suffix, and a `package.json` path counts only from a script that runs dependency-cruiser. A quoted `JAVA_TOOL_OPTIONS` or `_JAVA_OPTIONS` value is read for the ArchUnit properties, only where the line itself assigns it (not inside a commit message). Misses: another quoted flag, `--baseline` behind a script name, a tool word behind another command word, a baseline under a name nothing marks.
- **A settings or hooks write in the same command as a baseline-writing flag asks again.** A command holding `--generate-baseline` (or any flag above) drew only the regenerate note and skipped its write targets, so `mvn test -Darchunit.freeze.refreeze=true; echo … > .claude/settings.json` wrote the settings file with no prompt. The guard-surface target now outranks the flag; the flag still outranks another config's note. A symlink to a settings or hooks file asks as the file does (a `sed -i` through the link too, though sed replaces the link).
- Cost, 21 runs each, two rounds: a non-write Bash call median 10.0 / 9.9 ms before, 9.9 / 10.0 ms after (max 10.7 ms); an Edit of an unlisted `.json` six directories deep 9.3 / 9.1 ms before, 10.6 / 10.7 ms after (max 13.9 ms). Harness: `config-guard.test.sh` 143 → 217 checks; 49 of them fail against 0.11.3.

## 0.11.3 — 2026-12-08

- **The deadline ends the whole judgment, not only its shell.** At the 12 s deadline `judge_in_time` killed the judgment's subshell alone, so a `git`, `awk` or `jq` it had started ran on to its end after the hook had asked. The judgment now starts in a process group of its own (`set -m`, on for that one fork) and the deadline ends the group: TERM first, so a `git` can drop its `index.lock`, and CONT, so a member stopped on the terminal takes it, then KILL about 1 s later to whatever ignored TERM. A judgment that finishes in the race with the deadline keeps a deny it computed; any other verdict still asks. A TERM, HUP or INT the host sends the hook ends the group the same way, removes the temp file and exits 143, 129 or 130. One case got worse: a KILL to the hook's whole process group used to end the judgment, which shared that group, and now misses it, so the judgment runs to its end. That needs a hook still running at the host's 15 s, when the deadline ended the group by about 13 s; whether Claude Code signals a timed-out hook's pid or its group was not checked. Builtins only, no `ps`, `pkill` or `setsid`, so the same code should run under macOS's bash 3.2; no macOS run was made. A call judged in time is unchanged: 32.4 → 32.3 ms under bash 5.3 and 35.6 → 35.5 ms under 3.2, 80 interleaved calls each of a deny. The deadline path takes up to about 1.1 s more when a child ignores TERM, inside hooks.json's 15 s. Standing: gate — `destructive-guard.test.sh` gains nine cases (a fake `git` that hangs, one that ignores TERM, one whose TERM handler must run, one stopped on itself, a TERM, a HUP and an INT to the hook with the TERM-deaf git and their exit codes, a deny computed in the race, a judgment ending in the race without one): eight red on 0.11.2, and with one fix taken out at a time (the KILL step, TERM first, CONT, the trap, the kept deny) its own cases red, under bash 5.3 and 3.2 (940 checks). Recorded, no case: the terminal staying with the host (probed under a pty), the fall back to the pid when `setpgid` fails, and a signal between the fork and the group's assignment.
- **`destructive-guard.test.sh` times in milliseconds under bash 3.2.** Its timing cases read `EPOCHREALTIME`, which bash 3.2 lacks, and fell back to whole seconds there, so a 20 KB command judged in 1.3 s could read 2000 ms and miss its 2 s budget. That is the case that failed once in two 3.2 runs (#342): in the container, 20 runs each, it took 348–476 ms under 3.2 and 316–458 ms under bash 5.2, not a slowdown; on one loaded CPU it took 1.2–1.5 s while the old clock read 2000 ms in 6 of 20. A `took` helper now times with bash's `time` keyword, milliseconds on every version; the budgets are unchanged. Harness only.

## 0.11.2 — 2026-12-08

- **The watchdog leaves no `Terminated` line under bash 3.2.** `judge_in_time` kills its `sleep` timer on every judgment that finishes in time, and the judgment itself at the deadline. bash 3.2 (macOS `/bin/bash`) wrote `<pid> Terminated` to the hook's stderr for each; bash 5 writes neither. The hook's `{ … } 2>/dev/null` already discarded both lines, and neither could reach its stdout or the verdict file, so no verdict changed. The timer's `wait` now runs with `2>/dev/null`, and the judgment is `disown`ed before the deadline kill. No fork or wait added: 28 ms a call under bash 5.3 before and after; under 3.2, 32 to 33 before and 34 after (80 calls each). Standing: gate — two `destructive-guard.test.sh` cases run `judge_in_time` outside that wrapper and hold its stdout to the verdict and its stderr empty; red under bash 3.2 on 0.11.1, green under bash 5 on both, and CI's `plugin-tests-bash32` job runs them under 3.2.

## 0.11.1 — 2026-12-07

- **`destructive-guard.test.sh` parses under bash 3.2.** `expect_mk` read the guard's exit with `case $? in 0) … esac` inside `$(…)`, and bash 3.2 (macOS `/bin/bash`) closes the `$(…)` at `0)`, so the whole harness failed to parse there. The arms now open with `(`. Harness only; the guard changes only the version its `--version` prints.

## 0.11.0 — 2026-12-02

- **The ask tier asks only for production or a loss git cannot undo.** `git reset --hard`/`--merge`, `git checkout -f`, `git checkout .`, `git switch -f`, `git restore .`, `git clean -fd`, `git branch -D`, `git worktree remove --force`, `find … -delete`, `find … -exec rm -r`, `shred` and `truncate -s 0` were asks on their spelling; each now reads git's state and asks only when uncommitted, untracked or ignored work, or commits no other ref holds, would go. A target that would overwrite an untracked or ignored file asks too. After a `cd`, a `git -C`/`--git-dir`/`--work-tree` or a `$` target each asks without looking. Misses a `git fetch` earlier in the same command moving the target, and `git branch --delete --force`. Standing: gate — `destructive-guard.test.sh` gains a clean, untracked, ignored and dirty fixture (929 checks).
- **`git rm -r --cached` no longer asks** (seen 2026-12-02 in an unattended build: `git rm -r --cached -q .cc-artifacts/…` read as a recursive delete). `git rm` never touches untracked files and refuses uncommitted ones without `-f`, so check_rm leaves it to the per-path `-f` check. `rm -rf` of an absolute path inside the task's folder (the git work tree of the command's directory) is judged by recoverability like a relative one. Standing: gate.
- **A `DELETE` asks only without a `WHERE`, as an `UPDATE` already did.** `docker rm -f` asks only with `-v` or a substituted container list, `chmod -R 777` only outside the project, and `history -c` passes. A raw disk under `shred` and a live `.env` under `shred` or `truncate` are denied. Standing: gate.
- **A hook or signing bypass is a note, not a prompt.** `--no-verify`, `core.hooksPath`, `--no-gpg-sign`, `HUSKY=0` and the rest let the command run and show the user a `systemMessage` (`NOTE` under `--check`); publishing review text still asks, and a command doing both asks with the note. `deny-only` drops the note. Standing: gate.
- **config-guard asks only before the agent edits its own guard surface**: an existing `.claude/settings*.json`, `hooks.json`, a hook script under the `hooks/` that holds a `hooks.json`, or the strictness file. A lint, test or CI config, git hook, plugin manifest, analyzer baseline or baseline regenerate draws a note and the write runs. A React app's `src/hooks/*.js` is no longer read as a hook script. Standing: gate — `config-guard.test.sh` (143 checks).
- **Three deny rows moved, on the user's ruling (2026-12-02).** `gh cache delete` is allowed: an Actions cache the next run rebuilds. `git push --delete` and `git push origin :branch` ask instead of denying; `git push --mirror` stays denied. `gh api -X|--method DELETE repos/<o>/<r>`, the whole repository, is denied as `gh repo delete` is, in either word order; a DELETE on a sub-resource still asks. Standing: gate.
- **Harness fixtures.** `settings-lint.sh` drops the `--no-verify` sample, which no longer asks; its test and the pins harness run the git samples in a dirty fixture repo.

## 0.10.2 — 2026-11-21

- **config-guard stops asking on routine `pyproject.toml` and `setup.cfg` edits.** An `Edit` or `MultiEdit` of either asks only when an `old_string` sits under a lint, type-check, coverage or test header (ruff, mypy, pytest, flake8, coverage, pylint, pyright, basedpyright, black, isort, pydocstyle, pycodestyle, bandit, tox; `tool.`/`tool:` optional), under a bare `[tool]` or above every header, when the edit adds or renames such a header, or when an `old_string` is missing or repeated. A `[project]` version or dependency edit passes. A `Write` or Bash write to either still asks. Misses a lint setting placed under another header as a dotted key, and a test command in hatch or poe scripts. Standing: gate — `config-guard.test.sh` gains 20 checks (139); its 5 silent cases fail against 0.10.1.
- **The deny reason no longer offers the allow-file.** It ended "or to allow this exact command with a regex line in .claude/destructive-guard-allow", while the skill says to propose a line only after the user has asked twice; it now ends "give the user the exact command to run themselves". The README still documents the file. Standing: gate — `destructive-guard.test.sh` pins the new text and that it names no allow-file (both fail against 0.10.1).
- **Tests for four documented spellings that had none:** `gh pr review -c`, `-r` and `-F`, a GraphQL `submitPullRequestReview`, `-c core.hooksPath=…` before `revert`, and a PATCH of an existing `pulls/comments/N`. Each already asked; the README's "holds every spelling above" is now true for them (844 checks).
- **Wording.** The README no longer says no hook payload field shows the permission mode: `permission_mode` names `dontAsk`, and the guard does not read it. `commands/check.md`'s "unfixed by design" and the README's "measured" are now the standing labels `unenforceable` and `recorded`, and the skill's three never-do rules carry their standing.

## 0.10.1 — 2026-11-16

- **`scripts/settings-lint.sh` names `CC_SECRET_OUTPUT_SCAN` in place of the retired `CC_SECRET_REDACT`.** secret-scanning 0.19.0 removed tool-output masking (Code Mode refuses a mod that checks tool calls) and its switch; the lint now flags a project or user setting that turns off the PostToolUse flag that replaced it. Standing: gate — `settings-lint.test.sh` holds each name to the root README's off-switch table.

## 0.10.0 — 2026-11-10

- **Asks before a git command that skips the repository's hooks or signing.** `--no-verify` on `git commit`, `push`, `merge`, `rebase`, `am`, `cherry-pick` or `pull` (abbreviations from `--no-veri`); `-n` on `commit` and `am` only, the two subcommands whose git 2.53 docs make it `--no-verify` (it is `--dry-run` on `push`, `--no-stat` on `merge`, `rebase` and `pull`, `--no-commit` on `cherry-pick` and `revert`, so those stay silent); `-c core.hooksPath=…` or `--config-env=core.hooksPath=…` before one of them or `revert`, and `git config` (`--global` too, or `set`/`unset`/`--unset`) writing `core.hooksPath`; `--no-gpg-sign`, `-c commit.gpgsign=false` and `git config commit.gpgsign false`; `HUSKY=0`, `SKIP=…` or `LEFTHOOK=0`/`false` in front of one of them. A later `--verify` or `-S` cancels the bypass, as in git. Words are read with the guard's existing quote removal, so a commit message naming `--no-verify` or `-n` passes, as do `grep -- --no-verify`, `git log --no-verify`, `git log -n 5`, `git commit -m -n` and `HUSKY=0 npm ci`; a shell's `-c` script and `eval`'s words are read too. Misses: an earlier `export HUSKY=0`, a git alias, `GIT_CONFIG_*`, a script that commits.
- **Asks before review or comment text is published under the user's name.** `gh pr review` with `--approve`/`--comment`/`--request-changes`/`--body`/`--body-file` (or `-a -c -r -b -F`), `gh pr comment` and `gh issue comment` (not `--web` or `--help`), `gh api` POST/PATCH/PUT to a pull request's `reviews` or `comments`, an issue's `comments`, a review's `events` or `dismissals`, a review comment's `replies` or an existing `pulls/comments/N` or `issues/comments/N` (gh's `{owner}`/`{repo}` placeholders and full `https://api.github.com/…` URLs included; `gh api` is GET unless `-X` names a method or a `-f`/`-F`/`--input` body makes it POST), and GraphQL `addPullRequestReview…`, `addComment` and `submitPullRequestReview` mutations. Silent: `gh pr view`, a GET of those paths (`-X GET -f per_page=100` too), `gh pr create`, `gh api -X POST …/labels`, and `gh pr merge`, which git-workflow's merge-checks asks about already. Misses: a mutation in a query file or `--input` body, and a script or `curl` posting. The check reads the whole command once rather than `split_segments`' segments, because that splitter cuts on every brace and gh's `repos/{owner}/{repo}/…` arrived as `repos/`; its own word scan splits on a brace only when it stands alone.
- Both asks are prompts, never blocks; `deny-only` silences them with the rest of the ask tier, and under `claude -p`, a headless agent or `dontAsk` an ask is a deny, which the README now says beside them. Standing: gate — `destructive-guard.test.sh` gains 64 checks for the bypass and 41 for publishing (634 → 739; 837 with the review fixes below): the 57 asks and both payload asks fail against 0.9.6; the 45 silent neighbours and the `deny-only` check pass on both. Median through the hook, 21 interleaved runs each against 0.9.6: `git status && ls -la` 29.3 → 29.4 ms, a 21-step install/commit/push/PR command 705.2 → 706.2 ms, a `gh api …/comments --paginate` GET that runs the new parser 68.5 → 69.8 ms.
- **`.claude/command-guard-strict`: a project file that only adds strictness.** `ask <regex>` or `deny <regex>` per line, matched like the allow-file; it raises a command's verdict and never lowers one. A line that would loosen (`allow …`, or `ask` on a built-in deny) is skipped and the call carries one note naming it. Read as data, never sourced: over 16,384 bytes, unreadable, a line that is not `ask`/`deny`/`allow` plus a regex, or a regex that does not compile, and the whole file is ignored with one note while the built-in verdicts stand. The note is a `systemMessage` for the user (`--check` prints it as a `NOTE` line); it repeats on each judged command while the file is broken. The allow-file is read after it and still releases. config-guard asks before an existing one is edited, by `Write`/`Edit` or a Bash redirect, `tee` or `sed -i`; creating one is silent, as it can only add strictness; removing one asks too (review fix below). Standing: gate — `destructive-guard.test.sh` gains 18 checks (757), `config-guard.test.sh` gains 7 (101): its 4 asks fail against 0.9.6.
- **`/command-guard:check --settings` lints the permission settings.** New `scripts/settings-lint.sh` reads `.claude/settings.json`, `.claude/settings.local.json` and the user `settings.json` (under `CLAUDE_CONFIG_DIR` when set) with `jq`, never writes, and prints `<file>: <key path>: <risk>` for a bare `Bash` or `Bash(*)` allow, an allow rule matching one of 18 commands this guard asks on (the host's `*` and `:*` syntax), `bypassPermissions` (from a project file: no effect since CLI 2.1.257, said in the line), `disableAllHooks: true`, `CLAUDE_AI_TRAILER=allow` in `env`, `additionalDirectories` on `/`, `~` or the home folder, and 14 guard off switches set `off` in `env` or as a `/config` option in the user file's `pluginConfigs` (`CLAUDE_DESTRUCTIVE_GUARD=deny-only` only in the user file). Exit 0 nothing found, 1 findings, 2 a file is not a JSON object (the rest still read), 3 no `jq`, 64 usage. Key names verified against code.claude.com/docs/en/settings-reference and permissions on 2026-11-10. `commands/check.md` offers the mode in its body; its frontmatter is unchanged. Standing: gate for what it flags — new `settings-lint.test.sh`, 72 checks (76 with the review fix below), including every sample held to this guard's ask tier and every switch name held to the marketplace README's off-switch table; recorded for running it. On this repository's own and the maintainer's user settings it reads 3 files and finds nothing.
- **Review fixes: the bypass and publishing asks read what the shell runs.** The word scan now reads through an `if`/`then`/`elif`/`else`/`do`/`while`/`until`/`!` head and the `timeout <duration>`, `xargs`, `stdbuf` and `flock <file>` wrappers, so `for n in 12 13; do gh pr comment $n -b LGTM; done`, `if git commit --no-verify …; then …`, `timeout 120 git push --no-verify` and `… | xargs -I{} gh pr comment {} -b hi` ask; it queues a `$( )` or backtick substitution, quoted or bare, for a scan of its own (`out="$(git commit --no-verify -m wip 2>&1)"`); it decodes `$'…'` (`\\` and `\'`; any other escape stays unreadable) where it read the word as `$`; it skips `gh -R`/`--repo` wherever it sits; it normalises `/graphql` and full-URL endpoints (`https://api.github.com/graphql`, a GHES `…/api/graphql`) before the GraphQL test; it adds `updateIssueComment`, `updatePullRequestReview` and `updatePullRequestReviewComment`; and it takes `--no-gpg-sign` down to `--no-g`, which git 2.53 accepts on `commit`, `merge`, `rebase`, `am` and `pull` (checked 2026-11-12). Silent and held so: `gh -R o/r pr view 12`, a GraphQL `query`, `updatePullRequestBranch`, `x="$(git status --short)"`, `timeout 120 git push`, `git commit --no-status`, an escaped backtick in a message. Missed: `flock -c '…'`. Standing: gate — `destructive-guard.test.sh` +46 (757 → 803): its 29 new asks and denies fail against b80faf31, its 17 silent neighbours pass on both.
- **One word reader for both scanners.** `rm_backslash_target` and the bypass scan carried copies of one awk word reader that had already drifted (the brace rule, `$'…'`). `SHELL_WORDS_AWK` holds it once, the brace rule a variable, so the `$'…'` decode and the substitution queue reach the backslash check too: `rm -rf $'\\'` now denies as `rm -rf \\` does (it asked, as a variable), and `x="$( rm -rf \\ )"` denies (it passed). Standing: gate — both denies are among the 29 above; the 757 earlier checks pass unchanged.
- **Review fix: a command substitution is judged whatever leads its segment.** The segment walk keeps a double-quoted span and a backtick inside one segment, so a reader or safe-git lead skipped what the shell runs there: `echo "$(rm -rf /)"`, `` echo "`rm -rf /`" ``, `` echo `rm -rf /` ``, `cat "$(rm -rf ~)"`, `git log "$(…)"` and `x="$(rm -rf /)"` passed, and so did `foo "$(rm -rf /)"`, where quote removal left `$(rm` and `rm` was never a word. Each `$( )` and backtick substitution the shared word reader finds, quoted or bare, at any depth, and an `eval` or shell `-c` text holding one, is now walked as a command of its own after the segments, with the ordinal of the segment holding it for the mktemp credit, so `echo "$(rm -rf "$d"/*)"; d=$(mktemp -d) || exit 1` asks (it passed) and the same `rm` after the assignment stays silent. Silent and held so: single-quoted text, an escaped `\$(`, `"$(date)"`, `"$((1+2))"`, `"$(date) rm -rf /"`, `git commit -m "$(cat msg.txt)"`, a heredoc commit message and a heredoc body no shell reads. Missed: a substitution inside a quoted `$(( ))`, after a `case` pattern's `)`, in an escaped nested backtick, or in an unquoted heredoc body fed to a non-shell. Standing: gate — `destructive-guard.test.sh` +34 (803 → 837): its 20 new denies and asks and the hook-mode deny fail against 7234e0e5 (21 red); its 12 silent neighbours and the bare `$( )` control pass on both. Median through the hook, 25 interleaved runs each against 7234e0e5: `ls` 22.3 → 22.7 ms, `git commit -m x` 24.1 → 24.2 ms, a 9-step build/commit/push/PR command with one `"$( )"` 413.1 → 421.5 ms, `git add`, a heredoc `git commit -m "$(cat <<'EOF' …)"` and `git push` 140.6 → 149.4 ms.
- **config-guard asks before the strictness file is removed.** `rm`, `unlink`, `mv`, `git rm` or `git mv` of an existing `.claude/command-guard-strict` asks ("removing command-guard's strictness file"): removal only loosens, and a strict deny's reason names the file, so a denied agent could delete it and rerun unprompted. Reading, copying or creating it, a `.bak` beside it, the path in a message or a heredoc body no shell reads, and removing an absent one stay silent. Not read: its `.claude` directory removed whole, or a glob. Standing: gate — `config-guard.test.sh` +18 (101 → 119): its 9 new asks fail against b80faf31.
- **settings-lint reads deny-only's aliases and the /config option.** `denyonly` and `deny_only`, which the guard accepts, are flagged like `deny-only`, and so is `claude_destructive_guard` set to any of them under the user file's `pluginConfigs`. Standing: gate — `settings-lint.test.sh` +4 (72 → 76): its 2 new findings fail against b80faf31.
- The README and `rules.md` name the regex dialect of the strictness file and the allow-file: bash `[[ =~ ]]`, POSIX ERE, so `[[:space:]]` and `[0-9]`, not `\d` (a literal `d`) or `\s` (glibc only); `rules.md` gives the settings linter's standing. Standing: recorded. Median through the hook, 21 interleaved runs each against b80faf31: `ls` 22.3 → 22.3 ms, `git commit -m x` 23.8 → 23.7 ms, a 9-step build/commit/push/PR pipeline 366.1 → 367.6 ms, a `gh api …/comments --paginate` GET that runs the parser 69.8 → 70.2 ms, `git commit -n -m wip && git push` 81.3 → 80.4 ms.
- `GUARD_VERSION` follows this release. `lane.tsv` triggers name the new asks, the strictness file and the `--settings` mode; no new `owns` noun. `README.md` and `destructive-commands/references/rules.md` describe each rule with its standing.

## 0.9.6 — 2026-11-08

- **`rm -rf` of a variable the same command set from `mktemp` no longer asks.** `o=$(mktemp -d); cd "$o" && git init -q; cd - >/dev/null; rm -rf "$o"` asked "if that variable is unset the path collapses", twice in one session (retro 2026-11-05 #23); reproduced on 0.9.5 through `--check` and the PreToolUse payload. `$tmp` or `${tmp}` is now silent when the command assigns it a lone `mktemp` substitution (`$( )` or backticks; `-d`, a template, `${TMPDIR:-/tmp}`, `|| mktemp` fallbacks and `2>/dev/null` allowed; `-u`/`--dry-run` not) as a top-level command of its own, before the `rm`, and writes it nowhere else. A path under it (`"$tmp"/*`, `"$tmp/sub"`, no `..`) also needs a failed `mktemp` to stop the shell, because a failed assignment leaves the variable empty and `"$tmp"/*` becomes `/*`. Two guards count: `${tmp:?}` in the target, or a top-level `|| exit` (`|| exit N`, `|| { …; exit N; }` with `exit` a command word of the group, not text in a string) on the variable's only assignment, a plain one (`export` and `declare` return 0 whatever `mktemp` did). `set -e`, `|| return`, an `exit` behind `&&`/`||` in the group and a piped `exit` do not; without a guard the sub-path still asks. A second assignment voids the `|| exit`: when it fires, an EXIT trap (or a function the trap calls) runs with the variable empty. Still asks: any other write to the variable (`tmp=…`, `+=`, `tmp[0]=…`, `read`, `mapfile`, `unset`, `for`, `printf -v`, `${tmp:=…}`, glued `read -r tmp<f` or `printf -vtmp`, or a quoted `"tmp"` too), any `eval`, `source` or `.`, a use before the assignment, an assignment in a subshell, `$( )`, a pipeline, a background job or an and-or list sent to one (`tmp=$(mktemp -d) && x &`), a function, a `{ }` group, an `if` or a heredoc body, or after `&&`/`||`, a top-level `local` (it fails outside a function and assigns nothing), a `declare`/`typeset`/`readonly`/`export` whose flags hold `n`, `i`, `a` or `A` (a nameref or integer fails on a path), a prefix assignment (`tmp=$(mktemp -d) cmd`), a substitution that is not `mktemp` alone, `HOME`, `TMPDIR` and Bash's own variables (`PWD`, `REPLY`, …), and an `rm` another shell expands, which never sees this shell's variable: a single-quoted argument (`bash -c '…'`, `ssh host '…'`, `docker exec … sh -c '…'`) or an escaped `\$tmp` outside `trap`, and the body of a quoted heredoc fed to a shell (`bash <<'EOF'`). Two reviews before release found holes: six another-shell cases in the first cut, then seven more (an assignment inside an unquoted heredoc body credited, `|| return`, `set -e` and an `exit` inside an echo string read as guards, a top-level `local` credited, `read -r tmp<f`, `tmp[0]=` and quoted names missed as writes, a trap's sub-path exempted past a second assignment), and three found while fixing those (`declare -n`/`-i`, a backgrounded and-or list, `printf -vtmp`). Residual: a path through a symlink the command itself planted in the directory; `if tmp=$(mktemp -d); then`, an unquoted `${tmp}` and an assignment after a non-shell heredoc whose delimiter a later reader heredoc reuses still ask. Standing: gate — `destructive-guard.test.sh` gains 106 checks (634): the 26 that expect silence ask on 0.9.5, the 78 asks and one deny (true positives kept) hold on both, and one goes through the PreToolUse payload; 31 of the asks were allowed by this release's first cut. Median on `git status && ls -la` 28.3 → 28.2 ms, on the retro command 265.0 → 266.6 ms (21 interleaved runs each); the review fixes moved them 21.0 → 21.1 and 258.1 → 257.0 ms. `GUARD_VERSION` follows this release.
- `README.md` and `destructive-commands/references/rules.md` describe the rule and the two failure guards it accepts.

## 0.9.5 — 2026-11-08

- **config-guard asks before an analyzer baseline is rewritten.** An edit to an existing `phpstan-baseline.neon[.dist]`, `phpstan-baseline.php`, `psalm-baseline.xml` or `eslint-suppressions.json` now asks ("editing an analyzer baseline"), by `Write`/`Edit` or a Bash redirect, `tee` or `sed -i`. A Bash command that writes baseline entries asks too ("regenerating an analyzer baseline"): `--generate-baseline` (phpstan, and any tool spelling it so), phpstan's `-b` after a `phpstan` word, psalm's `--set-baseline`, eslint's `--suppress-all` and `--suppress-rule`, including through `npm run … --` or a composer script. Flag and file names were read from each tool's source. Silent: psalm's `--update-baseline` and eslint's `--prune-suppressions`, which only drop fixed entries; a flag inside quotes, a `#` comment or a heredoc body no shell reads; `phpstan analyse` without the flag; `grep -b phpstan`; a file named `baseline.md`. Same ask, off switches and marketplace exemption as every other config-guard kind. Misses: a quoted flag, `-b` behind a script name, a custom baseline file name, and a baseline file created by a Write. Standing: gate — `config-guard.test.sh` gains 27 checks (88); the 15 asks fail against 0.9.4, and the 12 silent neighbours (`phpstan.neon` keeping its lint-config ask among them) pass on both. Median cost on `git status && ls -la` 8.4 → 9.0 ms (21 runs each). `GUARD_VERSION` in `hooks/destructive-guard.sh` follows this release.
- `destructive-commands/references/rules.md` lists analyzer baselines among the config guard's file kinds.
- **The regenerate check reads heredocs with the shared scan and quotes across lines.** `baseline_regen` reset its quote state per line and saw no `<<` inside quotes, so Claude Code's own `git commit -m "$(cat <<'EOF' … EOF )"` (and a `gh pr create --body` written the same way) asked on a flag its message named; and it skipped every body it did see, so `sh <<'EOF'`, `ssh host <<'EOF'` or `cat <<'EOF' | bash` running `--generate-baseline` stayed silent. It now pastes `templates/blocks/heredoc-bodies.md` and reads `cc_strip_heredoc_bodies inert`, which keeps a body a shell, `ssh`, `sudo -i`, `xargs` or `eval` reads and drops the rest; a quote left open carries to the next line, and a `#` comment's quotes open nothing. Misses, beside those above: a flag in a body fed to `python3 -`, `node` or a script a later line runs, and lines after a stray quote in a body the scan keeps. Standing: gate — `config-guard.test.sh` 88 → 94 checks: the commit message, a multi-line quoted message and `docker compose exec -T app sh <<'EOF'` fail against the first cut of this version; a flag after `#`, one after a heredoc's terminator and a `# don't …` line before a real flag pass on both. `pc_shared_blocks` holds the pasted block byte-identical. Median through the hook, 21 runs each, two interleaved rounds on a shared machine: `git status && ls -la` 9.0–9.4 → 9.0–10.2 ms, a 20 KB `python3 - <<'EOF'` 9.8–10.3 → 10.9–11.2 ms.

## 0.9.4 — 2026-10-31

- **destructive-guard decides on shapes it let through without a verdict.** Denied now: `git push origin :branch` (an empty-source refspec deletes the ref, as `--delete` does), `rm -rf .git` and `./.git/` (it asked, as an untracked path), `gsutil rm -r` and `gcloud storage rm -r` (beside `aws s3 rm --recursive`), a collection's `.drop()` beside `dropDatabase(`, `ALTER TABLE … DROP COLUMN` beside `DROP TABLE`, and `firebase firestore:delete --all-collections`. Asked now: a recursive `rm` fed by `xargs`, `find -exec`/`-execdir` or a `{}` placeholder (`ls | xargs rm -rf`, `find … -exec rm -rf {} +`, `xargs -I{} rm -rf {}`), `gh api -X|--method DELETE`, `git reset --merge`, `git switch -f`/`--discard-changes`, `git worktree remove --force` (`switch` and `worktree` left the read-only subcommand list, so their segments reach the rules), and in a SQL client an `UPDATE … SET` whose statement has no `WHERE` (a `WHERE` on a later heredoc line counts). A per-path `git checkout -- <path>`, `git checkout <tree> -- <path>`, `git restore <path>` (not `--staged` alone) or `git rm -f <path>` asks only when `git diff` (against `HEAD` where the index is reset too) shows uncommitted changes there, read in the payload's `cwd`; on an unmodified path it stays silent, and after a `cd`, a `git -C`/`--git-dir`/`--work-tree` or a `$` path it asks without looking. One verdict moved: `find . -name '\\' -exec rm -rf {} +` was pinned allow (the `\\` is find's pattern, not a target) and now asks, as every `-exec rm -rf` does; it is still not denied. Still passing, stated in rules.md: `git checkout <path>` with no `--`, `rm -rf sub/.git`, `ALTER TABLE t DROP c` without `COLUMN`, an `UPDATE` whose `SET` is on a later line, and `.drop()`/`dropDatabase()` inside a `mongosh <<EOF` body. Standing: gate — `destructive-guard.test.sh` gains 50 checks (528); its 25 new verdicts and the moved pin fail against 0.9.3, and the 25 silent neighbours (`git push origin feature`, `gh api repos/o/r`, `git restore --staged`, an unmodified file, `UPDATE … WHERE id=1`, `rm -rf node_modules` among them) pass on both. `git status && ls -la` stays at 22–23 ms median (9 runs each).
- **config-guard covers the test, CI and git-hook configs its lane promised.** `lane.tsv` named "linter, type-checker, test, hook or CI config", but `config_kind` listed no CI file, no git hook and few test configs. It now also asks before a write to an existing `phpunit.xml[.dist]`, `jest.config.*`, `vitest.config.*`, `.mocharc*`, `karma.conf.*`, `.coveragerc`, `.nycrc*`, `codecov.yml`, `mypy.ini`, `.stylelintrc*`, `.github/workflows/*.y[a]ml`, `.gitlab-ci.yml`, `.pre-commit-config.yaml`, `lefthook.yml`, `.husky/*` or `.git/hooks/*`, and still never denies. Bash writes reach the new kinds through the same `cc_bash_write_targets` path as the old ones. Standing: gate — `config-guard.test.sh` gains 23 checks (61): an Edit ask per kind and a redirect, `sed -i` and `tee` over a git hook, workflow and husky hook, all 21 failing against 0.9.3; `.github/dependabot.yml` and `jest.setup.js` stay silent.

## 0.9.3 — 2026-10-28

- **Comments cut to what a reader needs; behaviour unchanged.** `hooks/config-guard.sh`, `hooks/destructive-guard.sh` (shared-block comments): each keeps a header saying what it does and misses, and one line per trap the code cannot show; the history moved to the marketplace repository's rationale/derivations/, which an install does not contain. The one code change: `GUARD_VERSION` in `hooks/destructive-guard.sh` follows this release (0.9.3), so `--version` reports the version plugin.json ships.

## 0.9.2 — 2026-10-28

- **Hook comments cut to what a reader needs; behaviour unchanged.** `hooks/config-guard.sh`, `hooks/destructive-guard.sh`: each keeps a header saying what it catches and misses, and one line per trap the code cannot show; the history moved to the marketplace repository's rationale/derivations/plugin-command-guard.md, which an install does not contain. Every hook parses to the same code as before (comments ignored), except `GUARD_VERSION` in `hooks/destructive-guard.sh`, now 0.9.2 so `--version` reports the version this plugin ships.

## 0.9.1 — 2026-10-26

- **Shorter deny and ask messages; what is denied, asked or allowed is unchanged.** Each message now says what was blocked or what to confirm, the alternative, and one way out. A deny still says not to retry the command in another form; for the user it names the narrow exception, a regex line in `.claude/destructive-guard-allow`, instead of turning the whole guard off. The `cd` deny ends "then re-issue the corrected command"; config-guard asks "Confirm this is a real config change, not a way around a failing check." Gate: `destructive-guard.test.sh` and `config-guard.test.sh` pin the new texts; every earlier verdict case passes unchanged.

## 0.9.0 — 2026-10-15

- **A destructive guard that cannot finish now asks or blocks the call, where it used to let it run unjudged.** Both `destructive-guard.sh` entries in `hooks/hooks.json` set `onFailure: "block"` (added in CLI 2.1.295): a run the host cannot start, or one past the 15 s timeout, blocks the Bash, MCP shell, `Write` or `Edit` call. Two changes keep that off ordinary work. The entries start the script as `bash "${CLAUDE_PLUGIN_ROOT}/hooks/destructive-guard.sh"`, through the `bash` on PATH, not its `#!/bin/bash` shebang, so a host with no `/bin/bash` (NixOS) still runs it. And the script stops a judgment still running after 12 s and asks (`GUARD_DEADLINE`, which the harness lowers), on every CLI version and in every mode, `deny-only` included, since it has not ruled out a deny. Measured 2026-10-15 against a fake local Messages API, no model call, one run each: a 10,000-line `bash <<'EOF'` body (109 KB) under 0.8.5's guard was blocked at 15 s on 2.1.300 ("timed out; blocking because onFailure is \"block\"") and ran unjudged on 2.1.291; this version asks at 12 s on both. In a bwrap sandbox with no `/bin/bash` and `bash` on PATH, this version's first cut, which ran the script by path, blocked a plain `ls` on 2.1.300 ("failed; blocking because onFailure is \"block\"", `/bin/sh: … not found`); this version runs it and still denies `php artisan migrate:fresh`, on 2.1.291 as well. The script's own fail-open stays: a missing `jq`, unparseable input or an internal error still exits 0, which is not a hook failure, and with no `mktemp` or `sleep` the judgment runs unwatched. Below 2.1.295 the key is ignored, measured on 2.1.291 in a scratch config dir: `claude plugin validate --strict` passes, the plugin installs from a local marketplace, `claude plugin list` shows it enabled and `claude plugin details` lists its PreToolUse hook; the same copy with an invalid `timeout` fails validation and `details` cannot find the plugin. 2.1.300's validator checks the value (`continue` or `block`). The cost, stated in the README's Failure mode: with no `bash` on PATH at all, or the plugin dir gone under a running session, every such call is blocked from 2.1.295, and `CLAUDE_DESTRUCTIVE_GUARD=off` cannot lift it, since the script reads it; `/plugin disable command-guard` can. The watchdog adds ~3.5 ms a call (median 28.5 → 32 ms on `git status && ls -la`, 21 runs). Standing: **gate** for the key, the `bash` form and the deadline ask (`destructive-guard.test.sh`: "every destructive-guard entry in hooks.json sets onFailure: block", red against 0.8.5; each entry run through `/bin/sh -c` on a copy whose shebang names no interpreter, and a 2,000-line body under `GUARD_DEADLINE=1` asking once inside 3 s, both red against the first cut); **measured** that the host blocks such a run on 2.1.300 and runs it on 2.1.291 (above). config-guard's entry starts its script the same way, `bash "${CLAUDE_PLUGIN_ROOT}/hooks/config-guard.sh"`: run by path, it errored on a host with no `/bin/bash` and the ask never came. It keeps no `onFailure`, so a run that cannot start still lets the write through, as before. Standing: **gate** — `config-guard.test.sh` runs the entry through `/bin/sh -c` on a copy whose shebang names no interpreter and wants the ask; red against the path form.
- **`rm -rf \` is denied.** A recursive `rm` whose target's shell value is only backslashes (`\` ending the command, `'\'`, `\\`, `"\\"`) passed: `norm_cmd` drops backslashes, so the target vanished before the rules read it. `rm`'s own words are now read with the shell's quote removal, and so is a shell's `-c` script or `eval`'s arguments (`bash -c 'rm -rf \'`, `sudo bash -c 'rm -rf \\'`, `eval 'rm -rf \'`), and such a target is denied like `rm -rf /`. A backslash anywhere else is no target: this version's first cut grepped the whole segment, so it denied `rm -rf "$(echo "$p" | tr '\\' '/')"` (an ask), `find . -name '\\' -exec rm -rf {} +` and `rm -rf build # strip '\\' later`, and allowed every wrapped spelling. Git Bash on Windows takes a backslash path for a Windows one, so `\` is the current drive's root (read, not measured); Claude Code's dangerous-`rm` check flags the same target from 2.1.281; on Linux and macOS it names a file called `\`, so the deny costs nothing there. A `\` before a newline is a continuation, not a target, and a `\ ` before a space escapes it. Eleven `destructive-guard.test.sh` checks: the four spellings, `sudo rm -rf \` and `ls; rm -rf \` denied, all six allowed by 0.8.5; a continuation (`rm -rf build \` + newline + `dist`), one joining the next word, `rm -rf \ foo` and a non-recursive `rm -f '\'` stay allowed. Eight more (475 in all, with the failure bullet's six): the four wrapped spellings denied, the three first-cut denials back to 0.8.5's verdicts, and a `#` comment inside a `-c` script. Misses: `$'\\'`, a variable holding `\`, and a command `ssh` or `su -c` runs.
- **Docs.** The README's "Why you might want `deny-only`" names the host's dangerous-`rm` check and what it does not judge, where it said "any general-purpose command-risk check"; `rules.md` and the README state the timeout residual by CLI version, measured on 2.1.291 and 2.1.300.

## 0.8.5 — 2026-10-14

- **destructive-guard no longer times out on a large heredoc, so it no longer fails open on one.** Every heredoc body line went through the per-segment checks, each costing tens of forks, so a 21 KB `python3 - <<'EOF'` took 22.6 s against the hook's 15 s timeout: a 15 s stall, then the whole command ran unjudged. That shape is the batched multi-file write agents make most. A body is now dropped before the command is split, unless the line opening it names a shell (`rbash` and `mksh` too), `ssh`, `su`, `sudo -i`/`-s`, `runuser`, `chroot`, `xargs`, `eval`, `exec`, `source`, `.` or one of the SQL clients the guard already matches on the whole command (`bash <<EOF`, `cat <<EOF | sh`, `. /dev/stdin <<EOF`, `psql <<SQL` keep their bodies, which run). A body is also kept where its reader can sit off that line: an opener line continued with `\` or ending in `|`, `(`, `{` or `do`; a heredoc inside an unquoted `$( )`, `( )` or `<( )` (not an assignment's `x=$(…)`, nor a quoted `"$(…)"`, whose output is one word), or on an fd number (`exec 3<<EOF`); a `$`-named or quoted command (`"$SHELL" <<EOF`); a line led by `done`, `fi`, `esac`, `}` or `)` (`done <<EOF` feeding a loop that `eval`s). Once a body is dropped, the whole command is read when a later line pipes into a shell, `ssh` or SQL client with any words before it (`{ cat <<EOF … EOF; } | sh`, `… } | sudo -u deploy bash`, `… } | timeout 60 bash`, `… } | mysql`) or into a `$`-named command (`… } | $SHELL`), or when a body captured in `x=$( )` or `x="$( )"` is followed by `eval`, a shell's `-c` or a `$`-named command (`eval "$x"`, `bash -c "$x"`, `$x`). A pipe led by `grep`, `egrep`, `fgrep` or `rg` is a filter whatever its pattern names, and a `"$( )"` that is not assigned (a commit message's `-m "$(cat <<'EOF' … )"`) is not run later: on this version's first cut `… | grep -c bash` (or `-i ssh`, `-v su`, `exec`) after a `python3 -` body read the body as commands, so a 19 KB one took 62 s through the hook, past the 15 s timeout, and the `git reset --hard` after it ran unjudged; and `git commit -m "$(cat <<'EOF' … )" && bash -c 'npm test'` was denied on the message text. A `<<` the guard cannot place keeps every line after it: inside quotes (`git commit -m "handle <<END"`), after a `#`, in arithmetic or inside `${ }` or `$[ ]` (`echo ${v%<<EOF }` opens no heredoc), with a delimiter other than letters, digits, `_`, `.` or `-`, on a line a quote or `${` stays open across, after a backtick or an unmatched `)`, or with a terminator line that differs by blanks. A `#` glued to a closing `)` is part of a word, not a comment (`cat <(true)#'` opens a quote). A second heredoc on one line and a heredoc inside a kept body are tracked to their own terminators. A body with no terminator is kept, as bash reads it to the end. A 20 KB command with 7 heredocs now takes ~0.35 s, where the old code took 66 s on the same machine; a plain `git status && ls -la` stays at 26–27 ms median (20 runs), as a command with no `<<` skips the scan.
- Residual, now stated in the hook header and `rules.md`: a destructive command inside a body fed to anything else (`python3 -`, `node -`, `at`, a shell function, alias or `coproc`), written to a script a later line runs (`cat > x.sh <<EOF … EOF; bash x.sh`), or read into a variable by `read` and run later, is not read; all three were read before. A `case` pattern's `)` inside `$( )` closes it early for the scan, so a body there is judged as if outside. A huge body fed to a shell, `ssh` or a SQL client, or kept because its `<<` could not be placed or a later line may run it, is still read line by line and can still time out. The `destructive-commands` skill no longer tells the model an interpreter's heredoc is read through.
- `destructive-guard.test.sh` gains a `heredoc bodies` section (67 checks, 427 in all): the 20 KB / 7-heredoc command judged under 2 s through the hook entry point, silent, and asking once `git reset --hard` follows the bodies; a body fed to `bash`, `sh`, `ssh` and `psql` still judged; a `cat` body is data; `<<-`, a missing terminator, an arithmetic `<<` and a `<<<` here-string hide nothing after them; 24 shapes where the body may run or the `<<` may open nothing — each case above, `exec <<EOF` and `exec 3<<EOF` read by a later `bash`, `source <( )`, two heredocs on one line, `<<IN` inside a kept `<<OUT` body, `x=$((a << b))` — judged as 0.8.4 judged them; a commit message in `"$(cat <<'EOF' … )"`, an assignment's `$(cat <<'EOF' … )`, a body holding `| sh` and one whose opener line ends in a `# it's …` comment stay data. Twenty more pin 0.8.4's verdict where a body may run after all (all but the `eval` pipe fail on the block as first extracted): the seven later-pipe shapes above and `} | eval "$(cat)"` through the hook entry point, `${v%<<EOF }` (deny, and ask with `git reset --hard`), `$[x<<EOF ]`, `cat <(true)#'`, `eval "$x"`, `bash -c "$x"` and `$x` after `x=$(cat <<'EOF' … )`, `eval "$x"` after `x="$(…)"`, and `rbash`, `mksh`, `sudo -i` and `runuser -l deploy` reading a body; three keep a body data when a later `sh -c`, an escaped `\|` or `git push` does not take it. Against 0.8.4 the two timing checks (64–66 s each) and nine body-is-data checks fail. Ten more (446): `| grep -c bash`, `| grep -i ssh`, `| grep -v su`, `| grep exec` and `| rg -l sh` after a `python3 -` body stay silent, and `grep -v "^#" s.sh | bash` after a `cat > s.sh` body is still denied; a 19 KB body before `| grep -c bash` is judged under 2 s through the hook and the `git reset --hard` after it asks; a commit message's `"$(cat <<'EOF' … )"` before `&& bash -c 'npm test'` is data, and `export X="$(cat <<'EOF' … )"` then `bash -c "$X"` is still denied. Seven of them fail on this version's first cut.
- **The heredoc scan is now a shared block, `templates/blocks/heredoc-bodies.md` (`cc_strip_heredoc_bodies`), so the four other hooks that drop bodies before reading a command run this same scan.** destructive-guard calls it in mode `inert` with `SQL_CLIENT_RE` as the extra readers. Its output equaled the in-hook scanner's on 2,611 distinct `<<` Bash commands from local transcripts; the 20 KB / 7-heredoc command takes 350–359 ms (in-hook scanner, same machine and run: 348–351 ms), and `git status && ls -la` 25.9–26.2 ms median over 20 runs (26.3–26.6 ms). Against the block as first extracted, the later-pipe, `x=$( )`, `${ }`/`$[ ]` and shell-name rules change its output on 31 of 2,705 distinct `<<` transcript commands (18 now read whole, at most 3.6 s; 13 drop a body it kept for a `bash` inside `<( )` or an escaped `\|`) and the guard's verdict on none; the 20 KB command 335–365 ms, `git status && ls -la` 24.4–24.8 ms median. Standing: gate — `pc_shared_blocks` fails the build on a copy that is not byte-identical; `destructive-guard.test.sh` (427) and its pins (157) pass.

- **`rm -rf .playwright-mcp` no longer asks.** The Playwright MCP writes its snapshots and screenshots to `.playwright-mcp/` in the directory it runs from, untracked, so every cleanup drew the recursive-delete ask; one session approved the same delete four times. `.playwright-mcp` and `./.playwright-mcp`, with or without a trailing `/`, are now scratch like `node_modules`, when the command does not `cd` first and the dir under the Bash call's own `cwd` (the payload's; `--check` uses its own) is not a symlink, because `rm -rf link/` empties the link's target. Still asks: `.playwright-mcp/../src`, `.playwright-mcp/*`, another target beside it (`rm -rf .playwright-mcp src` judges `src` on its own), `cd sub && rm -rf .playwright-mcp`, and the same `cd` in a subshell, `(cd sub && rm -rf .playwright-mcp/)`, or through `env -C sub` / `--chdir`; the symlink test reads the name as typed, so a symlinked `.PLAYWRIGHT-MCP/` asks. Residual: the match is on the lowercased command, so a real `.PLAYWRIGHT-MCP` dir passes too; a spaced long `env` option before `-C` hides the move (`env --unset X -C sub rm -rf .playwright-mcp` passes). `destructive-guard.test.sh` gains 12 checks: `rm -rf .playwright-mcp` and `rm -rf ./.playwright-mcp/` silent, and silent through the hook when the payload `cwd`'s dir is real, fail against the first cut of this version; the ask for each shape above, a symlinked dir through `--check`, and a payload `cwd` whose dir is a symlink pass on both, except the subshell `cd`, `env -C` and the uppercase symlink, which passed on that first cut.

- **A recursive delete of a capitalised path is checked under its own name.** Every `rm -rf` target was lowercased before the guard asked the filesystem and git whether deleting it loses anything, so on a case-sensitive disk `rm -rf Docs` looked up `docs`, found nothing, and passed as a delete of nothing, with untracked files under `Docs/`; 0.8.4 did the same. The existence, symlink and git checks now use the target as typed; the rules still match the lowercased command. Standing: gate — `destructive-guard.test.sh` "rm -rf Docs" with an untracked file under it asks, and allows on 0.8.4; the harness now runs 450 checks.

## 0.8.4 — 2026-10-05

- **destructive-guard judges a command run through `env`, behind any documented git global option, and a `git clean` whose `-n` belongs to `-e`.** `env rm -rf /`, `env -i terraform destroy`, `git -P push --force`, `git --no-replace-objects push --force` and `git clean -fdx -e -n` used to pass; each now gets its bare form's verdict. `env` is skipped as a wrapper with its `-i`, `-u NAME`, `-C DIR`, `-P PATH`, `-a NAME`/`--argv0`, `--` and `VAR=` arguments (a bare `env` or `env | …` stays a read); a spaced `-S`/`--split-string` string is read as the command it splits into, so `env -S 'rm -rf /'` is denied where it passed. The git option strip covers every documented option that still runs the subcommand, plus `--shallow-file`; past the short list (`-C`, `-c`, `--git-dir` …) it applies only where git leads the segment, so `gh pr create --title "fix git -P push --force docs"` stays a read. `-e`/`--exclude`'s pattern (an `--exc…` abbreviation too) is no longer read as `-n`, nor is a path after `--` (`git clean -f -- -n` asks), and a later `--no-dry-run` cancels the dry run (`git clean -fdx -n --no-dry-run` is denied); git's abbreviations count too, so `git clean -fdx -n --no-dry` is denied (without `-x` both ask) and `git clean -fdx --dry`, a dry run, is no longer denied. The dry-run scan now starts after `git clean`, so a wrapper's `-n` is not clean's: `sudo -n git clean -fd` asks and `sudo -n git clean -fdx` is denied, where both passed. A wrapper's option value is skipped too (`sudo -u -g -h -p -C -D -r -t -U -T` and `--user/--group/--host/--prompt/--chdir`, `doas -a -C -u`, `nice -n`/`--adjustment`, `ionice -c -n -p`, `time -f -o`, `exec -a`), so `sudo -u bob grep "rm -rf /" f` is a read and is no longer denied; when the skip leaves no command word (`sudo -u rm -rf /`) the old reading stands. The `-x` deny now reads only a short-flag cluster holding `x` as a flag: `git clean --exclude=foo -f` and `git clean -fdex` (an `-e` pattern) ask instead of being denied, and `git clean -f -x` and `git clean --force -x` are denied instead of asking. Because the guard reads through quoted text, that wider `-x` match also denies prose that spells it, `gh pr create --body "run git clean -f -x to reset"`, which asked before; and `env -i bash -c 'echo "rm -rf /"'` is now denied like `bash -c 'echo "rm -rf /"'`, the `bash -c` read-through the deny message names. Three of the limits named below are therefore gone (`env`, `git clean … -e -n`, an unlisted git global option). Still refused, as before and as the hook header and rules.md now say: a wrapper named by path other than `env` (`/usr/bin/sudo -u bob grep "rm -rf /" f`) and a reader behind an unlisted wrapper option (`sudo -R /x grep "rm -rf /" f`). Still missed: a `-C`/`-c` value holding a space, `env -S'…'` with the string glued on, an unlisted wrapper option whose value names a reader (`sudo -R cat rm -rf /`), and `bash -c "git -P push"`.
- **destructive-guard reads `--e` and `--ex` as `--exclude`, reports its own version, and finds devops's plan reader on an installed copy.** Git takes `--e` and `--ex` for `--exclude`, so in `git clean -fdx --ex -n` the `-n` is the pattern and ignored files are removed; the guard read it as a dry run and passed it, and now denies it like `git clean -fdx`. `git clean -n --e --no-dry-run`, a dry run whose pattern is `--no-dry-run`, stays allowed, and so do `git clean -fdx --e -- -n` and `git clean -fdx --ex -e -n`, dry runs to git (the `--` or `-e` is the pattern). Without `-x`, `git clean -fd --e -n` and `git clean --ex -n` are no longer read as dry runs and ask where they passed, as `git clean -e -n` now does. `--version` printed 0.7.0 and now prints the plugin's version. The `terraform apply -auto-approve` ask names devops's `plan-audit.sh` only when it finds it; it looked only beside command-guard (`<dir>/devops/`), which an installed copy never is (`cache/<marketplace>/command-guard/<version>/`), so the hint never showed. It now also looks in `cache/<marketplace>/devops/<version>/` and names the highest version, skipping a version dir the host has marked `.orphaned_at` and ranking a release over its pre-release (`1.0.0` over `1.0.0-rc1`). `destructive-guard-pins.test.sh` gains 11 pins (157): the two denies and three dry runs, `--version` against `plugin.json`, and the hint on a fake versioned tree (absent without devops, present with it, naming 0.10.0 over 0.9.0, over 0.10.0-rc1 and over an orphaned 0.11.0, the rest of the ask unchanged).
- **Hook comments cut to contract and limits; behaviour unchanged.** The shared blocks in `hooks/destructive-guard.sh` and `hooks/config-guard.sh` keep each function's contract and limits in a few lines; the derivations and history moved to the marketplace repository's `rationale/`. After this cut both hooks parsed to the same code as before (bash's own parser, comments ignored); the next entry then refactored both.
- **The rest of the hook and test comments are cut to a contract line per file, plus off-switch and `Misses:` lines where it reads one or had a residual; behaviour unchanged.** The derivations and history moved to the marketplace repository's `rationale/derivations/plugin-command-guard.md`, which an install does not contain. `destructive-guard.sh`'s banner-separated blocks are now named functions (`check_cli`, `guard_command`, `guard_file_write`, `match_rule_table`, `strip_git_global_options`), with `rules()` still the one rule table, and `config-guard.sh` caps Bash targets with `MAX_BASH_TARGETS=8`. Those two hooks therefore differ in code, so instead of a parse comparison: new pin tests (20 in `destructive-guard-pins.test.sh`, 2 in `config-guard-pins.test.sh`) passed on the old and the new code, and a run of the old against the new hook found 0 divergences in 812 input pairs for `destructive-guard.sh` and 84 for `config-guard.sh` (output, exit status and every file left behind compared). Both existing tests parse to the same code as before. Limits now written down, behaviour unchanged: the destructive guard's header and README name a command run through `env`, `git clean … -e -n` (read as a dry run), and an unlisted git global option or a `-C`/`-c` value holding a space before a git subcommand (all but the last are fixed in the first bullet above); an allow-file line is matched unanchored on the whole lowercased command, so anchor it (`^…$`) and write it in lowercase; a plain `rm` of a config passes both hooks; config-guard does not judge an MCP `apply_patch` (the README said it asked). Not tested: bash 5, and hooks firing in parallel.

## 0.8.3 — 2026-10-01

- **A write to the allow-file through a differently-cased path is denied.** The Write/Edit check matched the file's name case-sensitively, while a case-insensitive filesystem (the macOS default) opens the same file under any ASCII letter case. The path, and an `apply_patch` body, are now lowercased before the match, as the Bash-command check already did. On a case-sensitive filesystem this over-denies a differently-cased sibling file. If `tr` is missing the check falls back to the exact-case match it had before.
- Not caught on the write path, stated in the hook header: an MCP write tool other than `*apply_patch` and `*create_new_file`, `NotebookEdit`'s `notebook_path`, and a non-ASCII spelling the filesystem folds to the name.
- **config-guard reads a write after a lone `&`.** The shared `cc_bash_write_targets` block now ends a command at a lone `&`: `echo x & sed -i s/a/b/ tsconfig.json` used to return no target, so no ask; it asks now. `sed -i s/a/b/ notes.txt & cat tsconfig.json` used to read `tsconfig.json` as a `sed` operand and ask; it no longer does. `cmd |& tee <config>` is read, and a `-`-led file after `sed … --` or `perl -i` is returned. Still not read: a `>& file` redirect, a bare `-x` operand with no `/` or `.` in it, and operands after a `&` inside `$(( ))` or `${ }`.
- The description no longer says the agent "cannot edit" the allow-file; it says the file is guarded from agent writes. The README made the same change in 0.8.2.
- The allow-file harness pins two more shapes as denied: `git grep -- --output=x <file>` (a known over-denial a later change may relax) and `git grep -e -- -O<cmd> <file>` (not an over-denial: there `--` is `-e`'s argument and `-O` runs a program).

## 0.8.2 — 2026-10-01

- **Reading the allow-file is no longer blocked.** destructive-guard denied any Bash command whose text named `.claude/destructive-guard-allow` unless it was a bare reader with no redirect, so `grep x .claude/destructive-guard-allow 2>/dev/null` and `git log -- .claude/destructive-guard-allow` were refused. A command naming the file now passes when every part of it, piped or chained, is a pure read: `cat`, `head`, `tail`, `wc`, `grep`/`egrep`/`fgrep`, `stat`, `ls`, `file`, `diff`, `cmp`, or `git log`/`show`/`diff`/`blame`/`grep`/`ls-files`/`cat-file` with the subcommand first and no `--output`, `-o`/`-O`, pager, `--ext-diff`, `--textconv`, `--filters` or `-c` option, redirecting only to an unquoted `/dev/null` or a descriptor.
- Everything else naming the file is denied: `awk`, `sed -n` and `find` as before, and any backtick, `$`, `~`, `{}`, unquoted `#` or parenthesis, a leading env assignment, a reader typed with a quote or a path, and a chained step that is not itself a pure read. Two rules are stricter than before. The reader list is closed: `less`, `more`, `jq`, `yq`, `rg`, `ag`, `ack`, `sort`, `uniq`, `tree`, `column`, `comm`, `echo` and `printf` naming the file used to pass and are now denied, because each can write or run a program or is not a reader at all — use `cat` or `grep`. And every chained step is judged: `cat .claude/destructive-guard-allow || echo none` and `cd x && grep y .claude/destructive-guard-allow` used to pass and are now denied.
- Not caught, as before: a path built from a variable or a glob, a script that writes the file, and any program git config names (a diff driver, textconv, clean filter, pager, `core.fsmonitor`, `gpg.program`), set before the command runs. The README no longer says the agent "cannot" write the file.
- **config-guard: the `sed -i` gap listed under 0.7.3 is closed.** The shared `cc_bash_write_targets` block now returns every file a `sed -i` / `perl -i` command edits instead of its last word, never a trailing redirect, and recognises GNU `--in-place[=SUF]` and BSD `-I`. So `sed -i 's/a/b/' tsconfig.json 2>/dev/null`, `sed --in-place … .eslintrc.json` and a config that is not the last operand now ask. Still not read: a globbed operand, a `\` line continuation, sed or perl reached through another word (`gsed`, `/usr/bin/sed`, `xargs`, `find -exec`), and a dot-named file right after a bare `-i` when another file follows (read as BSD's backup suffix). A lone `&` does not split a command, so a config named after one can draw an ask it should not.

## 0.8.1 — 2026-10-01

Security fix: two bypasses in destructive-guard's command splitter, each letting a deny-tier command run unjudged behind a segment led by a reader (`ls`, `cat`, `grep` …). Both are closed in `split_segments` and in `check_cd_chain`'s copy of the same walk.

- **Closed: a backslash inside single quotes (every platform).** The walk treated `\` as an escape inside `'…'`, where the shell reads it literally. `grep 'x\' f; <command>` came back as one `grep` segment, so the command after the `;` was never judged. A backslash in `'…'` is now literal.
- **Closed: a blank line (macOS only).** The awk program set `RS = "\0"`, which the awk macOS ships (BWK, `20200816`) reads as paragraph mode. A blank line started a new record without clearing the segment in progress: `ls a`, a blank line, then `<command>` produced the segment `ls a<command>`. A double quote opened before the blank line and closed after it desynchronised the same way. The walk now runs once over the whole input with the default `RS`. mawk and gawk were not affected.
- `$'…'` keeps `\'` as an escape, as the shell does; making every single-quoted backslash literal would have hidden the command after `grep $'x\'' f;`. After two or more `$` bash opens a plain quote and zsh an ANSI one, so from that quote on the walk splits on every separator, quoted or not. That can deny a command that only quotes a destructive string after `$$'`; it cannot hide one.
- Not changed: a newline inside quotes still ends a segment.
- CI runs Ubuntu only, so it cannot see a regression of the blank-line fix. The harness rows that cover it fail only under BWK awk; run `scripts/__tests__/destructive-guard.test.sh` on macOS after touching either walk.

## 0.8.0 — 2026-09-30

- **Off-switches are now `/config` options:** `cc_config_guard`, `claude_destructive_guard`, under `/config` (or `/plugin configure command-guard`), each with today's default. The environment variable (`CC_CONFIG_GUARD`, `CLAUDE_DESTRUCTIVE_GUARD`) still overrides its option. An interactive `/plugin install` now shows a Configure dialog for these options; it is optional — Esc keeps the defaults.
- `claude_destructive_guard` keeps the variable's values (`deny`, `deny-only`, `off`).

## 0.7.3 — 2026-09-29

- **config-guard sees Bash writes.** Its matcher was the write tools only, so `cat > tsconfig.json <<EOF`, `tee`, `>>` or `sed -i` onto an existing settings, hooks, manifest or lint/test config never reached it. `hooks.json` now matches `Bash` too. The hook reads up to 8 write targets through the shared `cc_bash_write_targets` block (redirect, `tee`, `sed -i`, `perl -i`), resolves a relative one against the payload `cwd` (a `~/` one against `$HOME`), and asks on the first that is a guarded file and already exists, with the same reason text as a Write. destructive-guard still runs on Bash beside it; each emits its own verdict.
- Not caught on Bash: interpreter writes (python `open()`, php `file_put_contents`), `cp`/`mv`/`install` destinations, `{ …; } > f` groups, a path held in a variable, a `sed -i` whose config is not its last word (another file after it, or a trailing redirect such as `2>/dev/null`), a `\` continuation, a relative target after an in-command `cd`, the 9th target on, and `rm` of a config or hook (a deletion, still destructive-guard's).
- non-write Bash: 20.4 ms median, 21.3 ms max (20 runs)

## 0.7.2 — 2026-09-26

- The four meta-bundles (core-, frontend-, craft-, workflow-suite) were retired on 2026-09-26; install through `all-plugins` or `/stack-scan:suggest`. `config-guard.sh`'s comment and its test fixture no longer name a retired bundle; no behaviour changed.

## 0.7.1 — 2026-09-25

### Changed
- `hooks/hooks.json` quotes `${CLAUDE_PLUGIN_ROOT}` in every hook command. Claude Code 2.1.282's `plugin validate --strict` rejects the unquoted form (an install path with a space splits into several words); the marketplace's CI pin moved to 2.1.282 with it.

## 0.7.0 — 2026-09-24

### Added
- **A live `.env` is protected from being overwritten, not only from being deleted.** The rule
  table denied `rm .env` and `> .env` and allowed everything else, so on 2026-09-24 an agent
  ran `cd /tmp/dq-bg && …; cp .env.example .env && php artisan key:generate` with no
  prompt. The worktree it meant to `cd` into had never been created, and both writes landed
  in the real project. The credentials were gone, and so was the `APP_KEY` that the stored
  OAuth tokens and sessions were encrypted with. The guard now denies `cp`/`mv`/`install`/`ln`/`rsync`/`tee`
  onto an existing `.env`/`.env.*` that git has no clean copy of, a truncating `>` onto
  `.env.*`, and `artisan key:generate` when the file already holds an `APP_KEY`. It also
  denies any relative `.env` write after a `cd`, because the guard cannot tell which
  `.env` that is. The decision is based on the file's state, not the command's spelling: `cp .env.example .env` in a clone with
  no `.env` still passes, as do `key:generate --show`, appends, copies aside, and absolute
  paths inside the OS temp directory.
- **A `cd` that must fail is denied before the chain runs.** If the target is an absolute path that does not exist, no earlier segment names
  it, and its `&&` chain ends in `;`, the Bash tool's persisted working directory
  means every step after the `;` runs in the live tree. The deny reason is its own. It
  tells the model to check `test -d` in a separate call and then re-issue the command with `&&`, and to
  treat an earlier call that was meant to create the directory as having run nothing.
  Relative targets are not judged.
- **A `Write` that replaces an existing, untracked `.env` asks.** An `Edit`, a `Write` that
  creates the file, and `deny-only` stay silent.
- 34 harness assertions, including the incident command verbatim and the fresh-clone controls.

## 0.6.8 — 2026-09-23

### Changed
- **Prompt audit (Claude Code's built-in `claude-api` skill, `prompt-audit` subcommand; target Opus 5.5 / Fable 5.1):** `/command-guard:check` states the no-self-exemption rule in the present tense instead of the 0.2.0/0.2.1 attempt history. Method: that built-in skill's `shared/prompt-audit.md`; the full report and diff are in the maintainers' working area, not shipped.

## 0.6.7

### Changed
- **The `terraform apply -auto-approve` ask now names a way to answer it.** When the
  **devops** plugin is installed beside this one, the ask reason carries the resolved path
  to its plan reader — `terraform show -json plan.out | bash <devops>/scripts/plan-audit.sh`,
  exit 2 when the plan deletes or replaces a resource that holds data — so the prompt is
  a read rather than a coin flip. The path is resolved from this hook's own
  `CLAUDE_PLUGIN_ROOT` and named only when the file is actually on disk; with devops
  absent the reason is unchanged. The verdict stays **ask** (panel finding 43).
- **`tofu apply -auto-approve` asks too.** The rule matched `terraform` only, so the
  OpenTofu spelling of the same command was allowed silently.

## 0.6.6

### Changed
- **Both refusals name `CLAUDE_DESTRUCTIVE_GUARD`.** The deny reason named the
  `.claude/<allowfile>` opt-out and not the environment switch; the ask reason named
  neither. Each now states the value that silences it (`off`, and `deny-only` for the ask
  tier), and the deny adds the fact that makes the difference in practice: the variable is
  read from the hook's own process, so prefixing it to the command does nothing. The
  person who needs that fact is the one reading the refusal (panel finding UX 1).

## 0.6.5

### Fixed
- **`destructive-guard.test.sh`'s "guard touched nothing" assert failed on other
  people's edits.** It snapshotted `git status --porcelain` over the whole working tree
  before and after the run, so any concurrent change anywhere in the repo — a parallel
  worker, a generator run, an unsaved-then-saved file — reported the guard as having
  mutated the tree. The snapshot is scoped to `-- plugins/command-guard` now; the assert
  keeps its intent and states its residual (a write outside this plugin's directory is no
  longer seen, and the guard's only filesystem reach is reading `.claude/<allowfile>`).
  221 asserts, 0 failed.

## 0.6.4

### Fixed
- **`config-guard` was undocumented in the README.** The plugin has shipped a second
  `PreToolUse` hook since 0.6.1 — an `ask` on a write to settings, any `hooks.json`, a
  hook script, a plugin manifest or a lint/type-check/test config — and the README named
  it only in the environment-variable table. An installer met the prompt before they met
  the feature. It now has its own section (what it matches, why `ask` and not `deny`, the
  self-exemption, and the three things it does not catch) and a row in "What has teeth".
- **`config-guard.sh`'s header listed one file set and its code matched another.**
  `pyproject.toml` has been in the `case` since 0.6.1 and absent from the header comment
  that enumerates the covered files; `phpstan.neon.dist`, `psalm.xml.dist` and
  `.golangci.yaml` were missing the same way. The header is the list now.
- **`rm -rf ./some-dir` was given as an `ask` example in two places that the
  recoverability check contradicts.** Since 0.4.0 a relative path git can restore is
  `allow`, and the README's own tier table and the hook header both used the bare form
  as the canonical ask. Measured: `rm -rf ./tracked` → allow, `rm -rf ./untracked` →
  ask, `rm -rf ./absent` → allow. Both now say "when git cannot restore it".
- **`references/rules.md`'s "Tuning it" section listed two of the four switches.**
  `deny-only` was argued in the limits paragraph above it and absent from the list, and
  `config-guard` and `CC_CONFIG_GUARD` appeared nowhere in the file the command sends a
  reader to for "the guard's stated limits". Both are named now.

## 0.6.3

### Fixed
- **`config-guard` now honours `CLAUDE_DESTRUCTIVE_GUARD=deny-only`.** core-suite's README tells installers that variable buys the click-free half of this plugin, but config-guard read only its own `CC_CONFIG_GUARD` — so the documented setting left an ask tier running on every config write. Both values that mean "no ask tier" (`off`, `deny-only`) now silence it.

## 0.6.2

### Fixed
- **The allow-file guard now covers MCP file writes.** 0.6.1 widened the matcher to
  `*apply_patch|*create_new_file` but left the script gating on the four host tool
  names, so the matcher fired and the script exited — silent coverage, and the file
  that disarms this guard stayed editable through any MCP server while the host tools
  were blocked. `create_new_file` is read from `pathInProject`; `apply_patch` carries
  no single path, so its patch body is checked for the basename. Four assertions.

## 0.6.1

Two releases shipped under this one version number — `config-guard` landed after the
MCP allow-file fix without a bump, so the entries are merged here rather than split
across two `0.6.1` headings that a consumer could not order or tell apart.

### Added
- **`config-guard`: an `ask` before the agent edits its own guardrails.** Settings
  files, any `hooks.json`, any hook script, plugin manifests, and lint/type-check/test
  configs (eslint, biome, rubocop, ruff, phpstan, psalm, golangci, pytest, tsconfig,
  clippy). Given a gate it cannot satisfy, the cheapest path out is to edit the gate —
  turn off the rule, add an ignore, delete the hook — and it reads in a diff summary as
  "updated config". `ask`, not `deny`, because editing these is often exactly the task;
  the point is that it becomes a decision someone made. It reads the PATH, not the
  diff: it cannot tell adding a rule from deleting one, and says so in the prompt. It
  self-exempts inside a marketplace repository, which edits these files as its product.
  `CC_CONFIG_GUARD=off` disables it; `scripts/__tests__/config-guard.test.sh` drives
  21 cases.

### Fixed
- **The allow-file cannot be edited through an MCP file tool.** The second matcher
  protecting `.claude/destructive-guard-allow` covered the four host write tools only;
  an IDE-MCP write bypassed the protection on the file that disarms this guard.
- **"187 assertions" in the README is 217** — the harness has printed the larger number
  since 0.6.0 added thirty.

## 0.6.0

### Fixed
- **`git push -f` was allowed.** The deny rule ` git push .*(--force( |$)| -f( |$))`
  could not match `-f` as the first word after `push`: the pattern's own literal
  space consumed the only space, so `git push -f origin main` — the commonest
  spelling of a force push — fell through to allow while `git push origin main -f`
  denied. The rule is now ` git push( [^ ]+)* (--force|-[a-eg-z]*f[a-z]*)( |$)`, which
  also catches clustered short flags (`-uf`, `-fu`). `--force-with-lease` stays on
  the ask tier. Found by classifying a corpus of common commands through `--check`.
- **git global options bypassed every git rule.** Each rule is written
  ` git <subcommand> …`, so `git -C /path push --force`, `git -c core.pager=cat
  reset --hard` and `git --git-dir=… clean -fd` matched nothing. `-C`, `-c`,
  `--git-dir`, `--work-tree`, `--namespace`, `--no-pager`, `--no-optional-locks`,
  `--literal-pathspecs` and `--bare` are now stripped from the normalised segment
  before matching. `-C` is the form an agent reaches for whenever it works outside
  its cwd, so this was the live gap, not a theoretical one.

### Changed
- **`git clean -n` / `--dry-run` no longer asks.** A dry run deletes nothing; it is
  the preview the ask tier's own alternative text recommends, so prompting on it
  trained a click-through on the one command that makes the real one safe.
  `-fdxn` and `-fdx --dry-run` are dry runs too and skip the `-x` deny.
- `git checkout .` now asks, as `git checkout -- .` already did — same act, different
  spelling. `git checkout -f` / `--force` (throws away local changes to switch) and
  `git restore --source=<rev> .` / `--worktree .` join the ask tier; `git restore
  --staged .` (index only) stays allowed.
- `crontab -r` asks: it removes every cron job for the user with no confirmation and
  no backup, one key away from `crontab -e`.
- The `DELETE FROM` ask reason no longer claims "no WHERE on this line": the rule
  asks on every shell-run DELETE and always did. The message now says so.
- `GUARD_VERSION` 0.6.0. 30 new classification assertions in the harness cover each
  of the above in both directions.

## 0.5.3

- `lane.tsv` comment names `approaches:consult-remind` as the prompt-time nudge on
  irreversible tokens — fresh-take merged into approaches on 2026-09-14. No
  behaviour change.

## 0.5.2

### Added
- `lane.tsv`: the hook, `/command-guard:check` and the `destructive-commands` skill
  now declare their territory, phase and trigger in the marketplace's lane graph
  (`scripts/lib/plugin-checks.sh`, `pc_lanes_*`). All three are `any`-phase guards —
  a command can be about to run in every phase. Declaration only; no behaviour change.

## 0.5.1

### Changed
- Citations of the four-laws / has-teeth doctrine now point at
  `.claude/skills/authoring-skills/SKILL.md` in the marketplace repository — the
  authoring plugin was demoted to a tracked project skill on 2026-09-03. Prose only;
  no behaviour change.

## 0.5.0

### Changed
- **`rm -rf` on a path inside the OS temp directory no longer asks.** Reported
  case: `rm -rf /tmp/pintcheck && echo cleaned` drew a permission prompt. Every
  absolute path was classified "outside the project" and sent to the ask tier,
  so the guard interrupted on the one directory the operating system itself
  clears on boot and every `mktemp -d` on the machine writes into. Recognised
  roots: `/tmp`, `/private/tmp`, `/var/tmp` (and their `/private` prefixes),
  macOS's `/var/folders/<ab>/<hash>/<T|C>/`, and `$TMPDIR`/`$TMP` resolved from
  the hook's own environment.

  Three boundaries are deliberate, and each is a paired assertion in the harness
  so that loosening one shows up as a failing test rather than as a wider
  exemption:
  - **The roots stay denied.** `rm -rf /tmp`, `/tmp/`, `/tmp/*`, `/private/tmp`
    and `/var/tmp` are hard stops — emptying the shared temp directory destroys
    other processes' state, not just this session's. `/private/tmp` and
    `/var/tmp` are new denies; they are multi-component spellings of the same
    directories that the single-component system-directory rule never reached.
  - **`..` disqualifies the path.** `/tmp/../etc` asks, because a prefix stops
    proving containment once the path can walk back out of it.
  - **An unresolvable variable asks.** `$TMPDIR/build` is silent when `TMPDIR`
    is set in the hook's environment and asks when it is not, since unset makes
    that command `rm -rf /build`. The braced `${TMPDIR}/build` always asks: the
    segment splitter cuts on `{`/`}` before the token forms, and it is not worth
    weakening a splitter that exists for `{ cmd; }` groups and the fork bomb.

  No other tier moved: the rule table, the recoverability check for relative
  paths, and the evasion and fail-open behaviour are untouched.

## 0.4.1

### Changed
- **Every hook entry now declares a `timeout`.** `destructive-guard.sh` 15s. Before this release the
  plugin expressed no opinion about how long its own hook may hold a turn and
  relied entirely on the host default; a hook that blocks — a slow network mount,
  a large transcript — stalled the user with no per-hook ceiling. Sizes are per
  script, not one house number: 5s for a jq-only classifier, 10s for git/find
  work, 15s where the script shells out to the network, a package manager or
  node. No hook logic changed.

## 0.4.0 — 2026-08-26

Cuts the interruptions the ask tier was causing and closes three holes found by
probing the guard against its own claims. (Written as 0.2.0 on a branch cut
before 0.2.1–0.3.1 landed; renumbered on merge, so the entries below are older
than this one despite the collision in the branch's own history.)

- **`CLAUDE_DESTRUCTIVE_GUARD=deny-only`** — keeps every hard stop, drops the
  ask tier. Measured motivation: across 2016 local transcripts the ask tier
  fired in 64 sessions and the deny tier in 69, but only the ask tier costs a
  prompt. A `PreToolUse` ask also *overrides* a host permission classifier, so
  on a host that has one the ask tier converts a silent judgement into a click.
  Not the default — outside such a host nothing replaces the ask tier.
- **`rm -rf <relative path>` no longer asks when git can restore the path.**
  Absent, or tracked with nothing untracked/modified/ignored under it → silent;
  anything else → ask, as before. Ignored content counts as a loss because git
  has no copy of it, which is the `.env`-under-the-directory case. The check is
  skipped entirely when the command contains `cd`/`pushd`, because the process's
  cwd is then not the one the `rm` resolves against. Runs only on the branch
  that was about to prompt, so ordinary Bash calls gain no `git` invocation.
- **Fixed: bare SQL through an MCP SQL tool was never gated.** Every SQL rule
  was conditioned on a client name (`psql`, `mysql`, …) appearing in the string, <!-- removed-ok -->
  which an `execute_sql_query` payload has no reason to contain — so
  `DROP DATABASE prod`, `TRUNCATE TABLE users` and `DELETE FROM users` all
  passed through the one tool family the plugin advertised as covered. SQL
  context is now declared by the hook from `tool_name`/field, not sniffed.
- **Fixed: the `> .env` deny rule could never fire.** A segment whose lead word
  reads (`echo`, `printf`, `cat`, `true`) was skipped before the rule table ran,
  so `rm .env` was denied but `echo x > .env` was allowed. A segment carrying a
  redirect now skips both the reader and the git-safe exemption — the redirect
  is the effect, whatever the lead word claims.
- **Fixed: `git push origin +main` was allowed.** The force-push rule matched
  only `--force`/`-f`, not the `+refspec` form that does the same thing.
- Harness reaches 173 assertions, including a throwaway git repo fixture for
  the recoverability rules (a mocked git would only test the mock).

## 0.3.1

### Fixed
- `commands/check.md` claimed "ask- and allow-tier targets run fine" after 0.3.0
  removed the self-exemption. Measured: false for **ask**. With no exemption the
  check invocation is itself classified, so checking an ask-tier target draws a
  confirmation prompt worded as though something will be destroyed — for a
  command that only classifies. Allow-tier is genuinely silent. The doc now
  carries a measured tier-by-tier table instead of a claim.

### Added
- **Hook-mode assertions in the `no self-exemption` harness section.** Every
  assertion added in 0.3.0 drove CLI mode (`--check`), which reaches `classify()`
  directly. A reviewer planted the 0.2.0 substring bug one layer up — a `case` on
  the raw command string in the HOOK path, before `classify()` is called — and
  the whole section passed 141/0 with the hole live. That is the same
  CLI-mode/hook-mode composition gap that let the original defect ship,
  reappearing in the tests written to close it. Four vectors now drive the real
  `PreToolUse` entry point; verified against the planted hole, which they fail.

### Changed
- Removed two byte-identical duplicate assertions. The section asserts 9 distinct
  vectors, not the 10 the 0.3.0 changelog claimed. Measured against the real
  historical guards, those 9 split three ways: **5** discriminate against a
  0.2.1-style positional exemption; **3** (the `-c` wrapper forms) fail only
  against a 0.2.0-style substring exemption; **1** (the `eval` form) catches
  NEITHER prior release, because both required a `bash`/`sh` lead word — it pins a
  hypothetical looser exemption only. Kept deliberately, and labelled rather than
  counted as coverage it does not provide.

## 0.3.0

### Security
- **Reverts the self-exemption entirely.** 0.2.0 added it and 0.2.1 rewrote it;
  both were bypassable, so the convenience it bought is withdrawn rather than
  patched a third time.
  - 0.2.0 matched `bash` / the guard path / `--check` as substrings ANYWHERE in a
    segment. `bash -c PAYLOAD name arg...` executes PAYLOAD and demotes the rest
    to `$0`/`$1`, so appending the magic words to a destructive `bash -c` call
    unlocked it.
  - 0.2.1 matched by argv POSITION, which closed that vector and left three
    others open: command substitution, backticks, and redirection to a raw disk.
    An exemption that `continue`s past classification skips the WHOLE segment,
    and a shell segment carries side effects the shell evaluates independently of
    argv — the payload runs before or beside the classifier that argv claims is
    all that happens.
  - The general rule this settles: an exemption keyed on what a command LOOKS
    like cannot be safe while the shell will evaluate parts of that same string on
    its own terms. A safe version would have to classify the segment anyway and
    suppress only the verdict arising from the `--check` argument, which means
    parsing shell grammar — something this guard deliberately does not do.

### Changed
- `commands/check.md` now states the limitation instead of the plugin trying to
  engineer around it: for a **deny-tier** target the CLI step is itself denied, so
  the command reports `deny` from `references/rules.md` rather than retrying.
  `ask` and `allow` targets are unaffected. Standing: **unfixed by design**.

### Added
- A `no self-exemption` harness section pinning all ten known bypass vectors plus
  two controls as DENY. Verified against both prior releases: 5 assertions fail
  against 0.2.1 and 10 against 0.2.0. If a third exemption is ever added, this
  section is what should stop it.

## 0.2.1

### Security
- **Fixes a bypass introduced by 0.2.0.** That release's self-exemption matched
  its three tokens anywhere in the command segment. But `bash -c PAYLOAD name arg...`
  executes PAYLOAD and turns everything after it into `$0`/`$1`/..., so appending
  the literal words `destructive-guard.sh --check y` to a `bash -c "<destructive>"`
  call satisfied all three substrings while the shell still ran the payload --
  re-opening the exact `bash -c` wrapper hole this guard's own deny text warns
  models not to attempt. Four vectors confirmed allowed, including a `bash -lc`
  filesystem wipe with the magic tail appended.
- The exemption now matches by POSITION: word 1 must be `bash`/`sh`, word 2 must
  be the guard's own path, word 3 must be `--check`. `-c` lands in word 2, where
  only that path is accepted. Seven bypass vectors plus a control are asserted in
  the harness and fail against 0.2.0.

## 0.2.0

### Fixed
- The guard denied its own `/command-guard:check` CLI. That command's stated
  primary use is unpacking why a command was blocked, so it was broken for
  exactly the deny-tier targets it exists to explain — and because the deny text
  says "Do NOT retry", the model abandoned the check rather than working around
  it. `bash <path>/hooks/destructive-guard.sh --check '<cmd>'` is now exempt, on
  three clauses: bash/sh lead word, a path ending in `hooks/destructive-guard.sh`,
  and `--check` present. `--check` classifies and exits without ever executing
  its argument; any other flag still falls through to normal classification.

### Added
- A `self-exemption` section in the harness. The previous 128 assertions drove
  CLI mode and hook mode separately and never sent the HOOK a Bash payload whose
  command IS the CLI invocation, so the composition was nobody's case. The new
  section also asserts the exemption does not leak: the bare targets are still
  denied, a non-`--check` flag on the same script is still denied, and a
  lookalike path does not inherit it. Verified against the old code: 3 of the new
  assertions fail on it.

### Known limitation
- The guard still cannot distinguish MENTIONING a destructive command from
  RUNNING one. A heredoc that writes a file quoting `terraform destroy` is denied
  like the real thing (a reader-led quoted write such as `printf ... >> notes.md`
  passes, so the blast radius is heredoc-shaped and multi-line writes). This is
  unfixed: narrowing it means reasoning about whether written text is later
  executed, which this classifier deliberately does not attempt. Documentation
  and audit records must redact the string or use a non-shell write path.

## 0.1.0 — 2026-08-02

First release.

- `PreToolUse` hook on `Bash` and on MCP tools that shell out or run SQL
  (`*execute_terminal_command`, `*execute_sql_query`, `*run_command`,
  `*shell_command`, `*run_in_terminal`), classifying the command string into
  `deny` / `ask` / `allow`.
- `deny` covers framework schema resets (Laravel, Rails, Django, Prisma,
  Sequelize, TypeORM, Knex, Alembic, Doctrine, Flyway, Liquibase, Supabase,
  WP-CLI), executed `DROP`/`TRUNCATE`/`FLUSHALL`/`dropDatabase()`, `rm -rf` on
  `/`, `~`, `$HOME`, `.` or a top-level system directory, `rm` of `.env`,
  history-destroying git commands, `docker compose down -v` and volume removal,
  `kubectl delete` of stateful objects, `terraform`/`pulumi destroy`, cloud CLI
  deletes, and raw-device writes.
- `ask` covers scoped destructive commands: `git reset --hard`, `git clean -fd`,
  `git branch -D`, `rm -rf <project path>`, `DELETE FROM`, `kubectl delete pod`,
  `helm uninstall`, `terraform apply -auto-approve`, `npm publish`,
  `curl … | sh`, `find … -delete`, `history -c`.
- Reads through quotes, `bash -c`/`eval` wrappers, whitespace, `&&` chains and
  heredocs; exempts read-only commands, and drops that exemption when output is
  piped into a shell.
- `.claude/destructive-guard-allow` — a user-owned exemption list the agent is
  blocked from writing, via `Write`/`Edit` and via shell redirects.
- `CLAUDE_DESTRUCTIVE_GUARD=ask|off` environment switches, unreachable from a
  command string.
- `/command-guard:check "<command>"` classifies without executing;
  `--check` exits 0/1/2 for allow/ask/deny.
- `destructive-commands` skill: substitution table, the handover protocol for
  when a reset is genuinely needed, and what the guard cannot see.
- 128-assertion harness at `scripts/__tests__/destructive-guard.test.sh`,
  including false-positive controls and fail-open cases; run in CI by the
  repo-wide plugin harness step.
