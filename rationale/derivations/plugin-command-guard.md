# command-guard hooks: the comment text moved out of the code (2026-10-04)

The text below was moved verbatim on 2026-10-04 from the files named in the `##` headings, with only each comment's `# ` leader removed; the lines each file kept are not repeated here. A pointer by name was left in each file, `# Why, limits, history: rationale/derivations/plugin-command-guard.md § <heading>`. Standing: `recorded` — no gate reads this file, and its dates, measurements and citations are as they stood on the day it moved.

## plugins/command-guard/hooks/destructive-guard.sh

### Header

```text
Absolute-path shebang (not `env bash`): the fail-open guarantee has to hold even
under a stripped or broken PATH, where `env bash` itself exits 127.

PreToolUse guard on COMMAND EXECUTION — the Bash tool plus any MCP tool that
shells out or runs SQL. It classifies the command about to run:

  deny  — irreversible data loss whose blast radius cannot be read off the
          command line (`php artisan migrate:fresh`, `DROP DATABASE`,
          `docker compose down -v`, `aws s3 rb`, `terraform destroy`). The
          model is stopped; only a human can run these.
  ask   — destructive but commonly intended and scoped (`git reset --hard`,
          `kubectl delete pod`, and `rm -rf ./some-dir` only when git cannot
          restore the path — see the recoverability check). The user answers.
  allow — everything else. The hook stays silent and normal permissions apply.

The failure it exists for: an agent runs a schema-reset command mid-task
because a migration looked stuck, and the data is gone before anyone reads the
transcript. Nothing asks, because `php artisan migrate:fresh` is an ordinary
command that happens to be terminal.

Fail-open by construction: any error, missing jq, or unparseable input allows
the call. A guard that breaks the session gets uninstalled, and then it guards
nothing.

The allow-file (.claude/destructive-guard-allow) disarms every deny, so a Bash command
naming it passes only when EVERY segment is a pure read: cat head tail wc grep egrep fgrep
stat ls file diff cmp, or git log/show/diff/blame/grep/ls-files/cat-file with the subcommand
first and no output, pager, ext-diff, textconv, filters or -c option; redirects only to
/dev/null or a descriptor; no backtick, $, ~, {}, unquoted # or paren, or env assignment;
the reader's name typed bare. Everything else naming it is denied, so awk, sed -n, find, jq
and less on it are blocked — use cat/grep. WHAT IT DOES NOT CATCH: a path built from a
variable or a glob, a script file that writes it, and any program git config names (a diff
driver, textconv, clean filter, pager, core.fsmonitor, gpg.program via --show-signature),
set before the command runs. The name is matched in any ASCII letter case, in a command, a
Write/Edit path, an *apply_patch body and a *create_new_file path: a case-insensitive
filesystem opens one file under each such spelling (on a case-sensitive one a differently-cased
sibling is over-denied — harmless). NOT caught on the write path: any other MCP write tool,
NotebookEdit's notebook_path, and a non-ASCII spelling the filesystem folds to the name.

CLAUDE_DESTRUCTIVE_GUARD, read from the hook's own environment:
  unset      deny + ask, as above
  deny-only  the hard stops only; the ask tier falls through silently to
             whatever the host does next. Worth it when the host runs a
             permission classifier of its own: a hook `ask` OVERRIDES that
             classifier, so the ask tier turns a silent host judgement into a
             human click. Outside auto mode nothing replaces it — see README.
  ask        every deny becomes a prompt instead of a block
  off        disabled
Unset in the environment, the /config option claude_destructive_guard decides.

CLI mode for testing and for /command-guard:check — always reports the true
tier, including an ask that deny-only would suppress:
  destructive-guard.sh --check '<command>'   exit 0 allow | 1 ask | 2 deny
```

### Normalisation banner, over norm_cmd

```text
---------------------------------------------------------------------------
Normalisation. Every rule matches against a canonical form, because the raw
string has too many ways to say the same thing: extra whitespace, quotes
around a subcommand (`artisan "migrate:fresh"`), backslash escapes, a leading
`sudo`. Quote stripping is what makes the quoted-evasion forms match the same
rule as the plain one.
---------------------------------------------------------------------------
```

### split_segments

```text
Segment a command on shell separators (; && || | newline) so a rule fires on
the segment that would EXECUTE the match, not on a segment that merely quotes
it. Splitting is quote-aware on the RAW string — dequoting first would split
`grep -E "a|rm -rf /"` into a fake `rm -rf /` segment.

The walk runs ONCE, in END, over the whole input. It used to run per record
under RS = "\0", which BWK awk (macOS) reads as paragraph mode: a blank line
started a new record with `seg` still holding the previous one, so
`ls a` + blank line + X came back as a single reader-led segment `ls aX`.
And a backslash escapes nothing inside '…' — treating it as an escape there
left `'x\'` open, swallowing the `;` after it. The exception is $'…', where
\' IS an escape (`ans`). After two or more `$` the shells disagree — bash opens
a plain quote, zsh an ANSI one — so the walk stops trusting quotes and escapes
for the rest of the command (`raw`) and splits on every separator: too many
segments can only add a verdict, never hide one. check_cd_chain copies this walk.
```

### lead_word

```text
First real word of a segment, with the wrappers that carry no semantics of
their own stripped: sudo, env assignments, time, nohup, xargs -I{} …
```

### READERS and the reader exemption

```text
Segments whose lead word only READS are skipped: `grep -r "migrate:fresh" .`
is a search, not a migration. The exemption is dropped for the whole command
when its output is piped into a shell — there the reader's output IS the
program.
```

### git_safe_subcmd

```text
git subcommands that cannot lose committed or working-tree data. `commit` is
on the list for a reason beyond safety: a commit MESSAGE is prose, and prose
about a migration ("remove the drop table step") would otherwise trip the SQL
rules. The destructive subcommands — reset, clean, push --force, branch -D,
checkout/restore, stash, gc, reflog, filter-branch, update-ref — are absent by
design and stay subject to the table.
```

### SQL_CLIENT_RE

```text
Anything that speaks SQL, including the wrappers people reach it through
(`docker compose exec db psql …`, `ssh host mysql …`, `php artisan tinker`).
Tested against the WHOLE command, not the segment, because a heredoc body
(`mysql <<SQL` / `DROP TABLE x;` / `SQL`) splits into segments that no longer
name the client.
```

### Rule table banner: the row format and how a regex matches

```text
---------------------------------------------------------------------------
Rule table. TAB-separated: TIER \t REGEX \t WHAT \t ALTERNATIVE

Regexes are POSIX ERE matched against the normalised segment, which is padded
with a leading and trailing space — so ` rm ` matches a bare `rm` at either
end. A regex containing an uppercase letter is matched CASE-SENSITIVELY
against the case-preserving form (that is the only way `git branch -D` can be
told from `git branch -d`); every other rule matches the lowercased form.

deny rules are listed first and win: the loop takes the first hit.
---------------------------------------------------------------------------
```

### The case-sensitive rule convention, in the rule loop

```text
A rule carrying an uppercase letter is case-sensitive by convention —
`git branch -D` must not match `git branch -d`.
```

### Verdict state

```text
---------------------------------------------------------------------------
Verdict state, set by classify()
---------------------------------------------------------------------------
the command changes directory, so this process's cwd is not
the one the rm will resolve against — see git_recoverable
"cd" when the deny is a failing-cd chain: its reason differs
because re-issuing the FIXED command is the expected next move
```

### ARTIFACT_RE

```text
Build artifacts: regenerated by a build, so `rm -rf` on them is ordinary work
and prompting on it would train the user to click through the prompt.
```

### temp_remainder and is_temp_path: the OS temp directory

```text
The OS temp directory. A path INSIDE it is scratch by definition — the system
clears it on boot and every `mktemp -d` on the machine lands there — so
deleting one is ordinary work, the same call ARTIFACT_RE already makes for
node_modules. Before this, every absolute path was "outside the project" and
asked; a prompt the user always clicks through is a prompt they stop reading,
which costs the prompts that matter.

INSIDE is the whole rule. The roots themselves stay denied, because emptying
/tmp destroys state belonging to every other process on the machine and not
just this session's. So a token must name a root PLUS a component under it.

macOS per-user temp: /var/folders/<ab>/<hash>/<T|C>/… — the three
components under /var/folders ARE the root, so anything shallower than
that is the root itself or a sibling, not a path inside it.
$TMPDIR / $TMP are read from the HOOK's own environment — the environment
the Bash tool's shell inherits, same process tree — so this is the real
value, not a guess. Unset means unresolvable and returns 1, dropping the
token to the variable-collapse ask below: `rm -rf $TMPDIR/build` with
TMPDIR unset is `rm -rf /build`, which is not a temp path at all.
A glob may sit inside the scratch directory, but it must not BE the first
component: `/tmp/*` is the root emptied under a different spelling.
```

### mktemp_vars, mktemp_ordinals, mktemp_target: a same-command mktemp variable (0.9.6)

```text
Retro 2026-11-05 #23 (session 77972ccf, twice): a harness ran `o=$(mktemp -d); …;
rm -rf "$o"` and the guard asked "if that variable is unset the path collapses".
The command had just created the directory; the ask was friction. Reproduced on
0.9.5 through --check and the PreToolUse payload: every spelling asked.

What makes the variable provable, and why each condition exists:
- Its value is a $( ) or backtick holding only mktemp (|| mktemp fallbacks and
  2>/dev/null allowed). `$(mktemp -d; echo /)` puts `/` in an unquoted $tmp;
  `>/dev/null` empties it; `-u`/`--dry-run` names a path nothing created.
- The assignment is a top-level command of its own, so it ran and persisted:
  in ( ), $( ), a pipeline or with & it runs in a subshell; after && or || it may
  not run; in { }, a function, if/for/case it may not run either (a function body
  is a { } group, so every { opens a block). An assignment that did not run
  leaves the INHERITED value: `[ x ] && TMP=$(mktemp -d); rm -rf "$TMP"` with TMP
  in the user's environment is `rm -rf /tmp`. A prefix assignment
  (`tmp=$(mktemp -d) cmd`) sets it for cmd only, so a word after the value
  disqualifies it. A top-level `local` fails ("can only be used in a
  function") and assigns nothing, so it is not an assignment at all:
  `local HOME=$(mktemp -d); rm -rf "${HOME:?}"/*` would empty the real home.
  Nor is a declare/typeset/readonly/export whose flag cluster holds n, i, a or
  A (coordinator decision, 2026-11-08): `declare -n` rejects a path as a
  nameref and `declare -i` as an arithmetic expression, both leaving the
  inherited value; -a/-A do assign element 0 but are refused with them. An
  and-or list ending in a lone & (`tmp=$(mktemp -d) && x &`, a `{ }` group or
  a `&&` line continuation included) runs whole in a background subshell, so
  bg() scans the list on from the assignment (quotes, ( ) { } depth, comments,
  >& and &> skipped) and refuses it; an if/while/case in the list is not
  parsed and also refuses.
- Not in a heredoc body. An unquoted body fed to another shell (`bash <<EOF`,
  `ssh host <<EOF`, `docker exec -i c sh <<EOF`) survives the inert strip, and
  its `tmp=$(mktemp -d) || exit 1` is the other shell's line: this shell only
  expands it. The walk skips every line from a `<<[-]WORD` opener to its
  terminator. The strip leaves an opener whose body it dropped with no
  terminator, which looks like an unterminated body (bash runs that to the end
  of the text); the raw command, passed in mk_raw, settles it: when any `<<` in
  it has no terminator line after it (read loosely, skipping bodies it can
  place), a missing terminator stops all further credit. mk_raw is set only
  when the strip changed the text; a raw command over 128 KiB then fails exec
  (E2BIG) and nothing is credited, an ask rather than a wrong allow.
- No other write anywhere in the command: `tmp=`, `tmp+=`, `tmp[0]=` (`$tmp` is
  `${tmp[0]}`), read, mapfile, unset, for, select, getopts, let,
  local/declare/typeset/readonly, printf -v, `${tmp:=}`, (( )). A name glued to
  a redirect (`read -r tmp<f`), to -v (`printf -vtmp`) or quoted (`read
  "tmp"`, `unset "tmp"`, `printf -v "tmp"`) counts. Anywhere, not only before the rm: a trap string
  runs at exit, after every later line. eval, source and `.` can write
  anything, so any of them drops every variable; so does a mktemp function or
  alias. Bash's own variables (PWD, REPLY, OPTARG, …) are never trusted: cd
  writes PWD. HOME and TMPDIR are never credited either: a crediting mistake
  there costs the user's home or every tool's scratch root, and
  `declare -n HOME=$(mktemp -d)` (an invalid nameref) assigns nothing.
- The rm comes after the first such assignment, by segment ordinal. The walk
  reports byte offsets; split_segments on the prefix (plus a sentinel, or a
  trailing newline is lost to awk's record split) counts the segments before it,
  under LC_ALL=C so bash's substring and awk agree on bytes.

The failure case the item did not name: mktemp can fail (read-only or missing
TMPDIR, full disk), and a failed `tmp=$(mktemp -d)` assigns the empty string.
`rm -rf "$tmp"` is then `rm -rf ''`, a no-op, so the bare variable is always
safe. `rm -rf "$tmp"/*` is `rm -rf /*`. So a path under the variable is exempt
only when a failed mktemp stops the shell first, and exactly two guards count
(user decision, 2026-11-08): `${tmp:?}` in the target, or a top-level
`|| exit` (`|| exit N`, `|| { …; exit N; }`) directly on a plain assignment
that is the variable's only one. In the group, exit must be a command word
after `{`, `;` or a newline, outside quotes, and the group may hold no
nesting, `( )`, pipe, background job, `&&`/`||` or heredoc: `{ echo x || exit
1; }` falls through when echo succeeds. A trailing pipe (`|| exit 1 | tee`)
runs exit in a subshell. export/declare return 0 whatever the substitution did,
so their `|| exit` never fires. Unguarded, the sub-path still asks with the
variable-collapse reason, which is now exact.

What no longer counts, and why (second review of the first cut, 2026-11-08):
- `set -e`: a `set +e` inside a block or after && was skipped by the walk, and
  errexit is off in any command tested by && or || (an eval among them).
  Tracking that is a shell interpreter; the user chose to drop it.
- `|| return`: outside a function it fails and the script runs on; and the old
  pattern matched exit/return anywhere in `|| { … }`, an echo string included
  (`{ echo "mktemp failed (exit $?)" >&2; }`).
- A guard on one of two assignments: when the later one's `|| exit` fires, the
  EXIT trap (or a function the trap calls) runs with the variable empty, so a
  trap's `"$tmp"/*` registered after the first assignment is `/*`. One
  assignment means a failure exits before anything after it, the trap
  included, is registered. `${tmp:?}` in a trap body stays exempt.

Another shell does not have the variable. Text it expands, a single-quoted
argument (`bash -c '…'`, `ssh host '…'`, `docker exec c sh -c '…'`), an escaped
`\$tmp`, or the body of a quoted-delimiter heredoc fed to a shell (`bash <<'EOF'`),
reads an unset or inherited `$tmp` (a container's TMPDIR, say), and `"$tmp"/*` is
`/*` there however well the outer assignment is guarded. Found in this change's own
review, before release: six such cases passed on its first cut. So a raw segment
holding `'` or `\$` gets no exemption unless it is a `trap` (which runs here), and
a kept quoted heredoc turns the exemption off for the whole command. An unquoted
heredoc and a double-quoted `bash -c "…$tmp…"` are expanded here and stay exempt.

Residuals: a path through a symlink the command itself planted inside the
directory (`ln -s ~ "$tmp/h"; rm -rf "$tmp/h/"*`); an assignment in
`if tmp=$(mktemp -d); then` is inside a block and asks; an unquoted
`rm -rf ${tmp}` asks, since split_segments cuts on the braces; an assignment
after a dropped non-shell heredoc whose delimiter a later kept heredoc reuses
asks (the walk pairs the opener with the later terminator and skips between).
bg() reads a heredoc body inside a continued list (`… && cat <<EOF &&`) as list
text, and ends a double-quoted string early at a quote nested in its `$( )`.
Pre-existing and not changed here: is_temp_path lowercases the token, so a
command's own `$tmp/x` is read as the hook's `$TMP/x`, and passes whenever TMP
is set in the hook's environment; and a trap's signal name
(`trap '…' EXIT`) is read as an rm target, which asks once the command cds.

Cost: median on `git status && ls -la` and on a mktemp command, HEAD vs this
change, in the 0.9.6 CHANGELOG entry.
```

### git_recoverable

```text
Can git hand this path back? Either it is not there (deleting it is a no-op)
or every byte under it is committed and `git restore` returns it. Deleting
such a path is not a loss, and prompting on it is how a user learns to click
through prompts — including the ones that matter.

Fails CLOSED: no git, not a repo, untracked or modified or IGNORED content
under the path, a glob whose expansion is unknown — all return 1, and the
caller asks. Ignored files count as a loss precisely because git has no copy:
a `.env` under the directory is the case this guard exists for.

Called ONLY from the branch that was about to ask a human, so it adds no git
call to an ordinary Bash tool call.
`cd /elsewhere && rm -rf src` resolves src somewhere this process is not.
The segment splitter judges the rm alone, so the only safe answer is to
stop trusting cwd for the whole command.
```

### check_rm

```text
`rm -rf` is the one rule that cannot be a regex: whether it is catastrophic
depends on the TARGET, and the targets live in the same string as the flags.
tokens after the rm word
A single-component absolute path (/etc, /var, /usr) is a system directory.
This has to be a regex: a shell `case` glob cannot say "no slash after the
first one" — `/[a-z]*` matches /opt/app/releases/12 too, which silently
made every absolute path a deny.
The temp roots in their multi-component spellings. `/tmp` is already a deny
by the rule above; these name the same directories and must agree with it,
or the exemption below becomes the way to spell the root.
build artifact: fine
In-project path git can restore: not a loss, so not a prompt. `..` and
absolute paths are excluded — they can leave the repo the check consults.
```

### The allow-file: ALLOW_BASENAME and allow_file_pure_read

```text
The allow-file is the human's opt-out. It is only an opt-out if the model
cannot write it — so writing it is itself blocked, in both directions (this
check for Bash, the tool_name branch below for Write/Edit).
Every segment, not only the one naming the file: `hash -p /bin/cp cat; cat x <allow-file>`
is a cp wearing a reader's name. The split keeps `2>&1` and `&>` whole, unlike split_segments.
```

### check_whole

```text
Whole-command rules: shapes the segment splitter would cut in half, because
the separator IS the hazard.
```

### .env overwrite: is_env_secret, env_target_at_risk, deny_env_overwrite, check_env_overwrite

```text
---------------------------------------------------------------------------
.env OVERWRITE. The rule table already denies `rm .env` and `> .env`; this
covers the writers that replace the file under another name — cp/mv/install/
ln/rsync onto it, tee into it, and `artisan key:generate`, which rewrites
APP_KEY in place.

WHY (2026-09-24). An agent building a throwaway checkout ran
  cd /tmp/dq-bg && …; cp .env.example .env && php artisan key:generate
The worktree had never been created, the cd failed, the `;` carried on, and
both writes landed in the live repo: every credential gone, and everything
encrypted with the old APP_KEY unreadable. Nothing asked, because each command
is an ordinary setup step in a fresh clone.

That is also why this is decided by STATE, not spelling: `cp .env.example .env`
in a clone with no .env is the setup step, and denying it would teach the user
to switch the guard off. A target is AT RISK when it exists and git has no
clean copy of it — or when the command moves directory, because then the guard
cannot tell which .env the relative path lands on (the incident exactly). An
absolute path inside the OS temp directory is scratch and never at risk.
---------------------------------------------------------------------------
Tokens after the lead word, flags dropped. A flag that takes a value (-t DIR,
-S suffix) is a residual: the directory form is not resolved.
A truncating `> .env.local` (the rule table already owns a bare `.env`).
norm_cmd spaces every `>`, so an append arrives as `> >` and is skipped:
appending a line loses nothing.
```

### check_cd_chain: a failing cd in a ;-chain

```text
---------------------------------------------------------------------------
FAILING cd IN A ;-CHAIN. `cd X; step` runs `step` whether or not the cd
worked, and the Bash tool's shell keeps its working directory between calls,
so a failed cd drops every later step into the live project. That is the
second half of the incident above: `cd /tmp/dq-bg && …; cp .env.example .env`
with /tmp/dq-bg never created.

Fires only when it is certain the cd fails: the target is an ABSOLUTE (or ~)
path that does not exist right now, no earlier segment of the same command
names it (so `mkdir -p X; cd X; …` passes), the cd's &&-chain ends in `;` or a
newline rather than || (`cd X || exit`), something follows that `;`, and no
`set -e` precedes it. A relative target is not judged: the hook cannot be sure which directory
the Bash tool's shell is in, and a false deny here costs a turn every time.
---------------------------------------------------------------------------
awk emits one line per segment: <separator-after>\t<segment text>. Same
quote-aware walk as split_segments, keeping the separator it cut on.
`cd X && a && b; c` fails the same way the incident did: a failed cd skips
the && chain, then the `;` hands c to the live directory. So follow the
chain (&& and |) to the first separator that ends it; only `;` is a hazard.
```

### classify

```text
---------------------------------------------------------------------------
---------------------------------------------------------------------------
SQL rules only fire when something in the command speaks SQL. Without this
gate, `git commit -m "remove the drop table step"` and
`npm test -- --grep "delete from users"` both read as executed SQL.
An MCP SQL tool's payload IS the statement — there is no client name in it
to sniff, so sniffing was gating every SQL rule off for exactly the tool the
plugin claims to cover. The hook sets this from tool_name/field instead.
Env-set, so it can only ever turn SQL rules ON.
Output piped into a shell: the reader exemption is off for this command,
because `echo "rm -rf /" | sh` is not an echo.
A segment that REDIRECTS is a write, whatever its lead word claims:
`echo x > .env` truncates the credentials it says it is only printing to,
and `cat /dev/null > app.sqlite` empties a database. Same reasoning as
check_self_protection, generalised — the redirect is the effect — so such
a segment skips BOTH the reader and the git-safe exemption and goes to the
rule table. norm_cmd spaces every `>`, so this catches `>>` too.

This is also the third of the three vectors that killed the self-exemption
below (`… --check foo > /dev/<rawdisk>`): a redirect is evaluated by the
shell whatever argv claims, which is exactly why no lead word may buy a
segment its way past classification.
`git clean -n` / `--dry-run` deletes nothing — it is the preview the
ask-tier's own alternative text tells the model to run first. Asking on
the preview trained a click-through on the exact command that makes the
real one safe. `-f` alongside `-n` is still a dry run (git ignores the
force), so the test is for the n flag, not for the absence of f.
Human opt-out, checked last so it can release a deny. Regex per line,
matched against the whole normalised command.
```

### Git global options, now strip_git_global_options

```text
git GLOBAL OPTIONS sit between `git` and the subcommand, and every git rule
below is written as ` git <subcommand> …`. `git -C /path push --force`,
`git -c core.pager=cat reset --hard` and `git --git-dir=… clean -fd` therefore
matched nothing and were allowed — measured 2026-09-14 — even though `-C` is
the form an agent reaches for whenever it works outside its cwd. Strip the
option words so the rules see `git push --force`. Only options that take
their value inline or as the next word are handled; an unknown option is
left alone and falls to the old behaviour.
```

### No self-exemption for the guard's own --check

```text
NO SELF-EXEMPTION. THIS IS DELIBERATE, AND IT WAS TRIED TWICE.

The problem it tried to solve is real: this guard denies the exact command
its own /command-guard:check tells the model to type, because that command
carries the deny-tier target as an argument and arrives through the Bash
tool. See commands/check.md, which now states the limitation instead.

Attempt 1 (0.2.0) matched `bash … destructive-guard.sh … --check` as
substrings anywhere in the segment. Bypassed by `bash -c PAYLOAD name arg…`,
which runs PAYLOAD and demotes the appended magic words to $0/$1.

Attempt 2 (0.2.1) matched by ARGV POSITION — word 1 bash/sh, word 2 the
guard's own path, word 3 --check. That closed the arg-shifting wrapper and
was still bypassed three ways, because the exemption's `continue` skips
classification of the WHOLE segment while a shell segment carries side
effects the shell evaluates independently of argv:
    …guard.sh --check "$( <destructive> )"    command substitution
    …guard.sh --check ` <destructive> `       backticks
    …guard.sh --check foo > /dev/<rawdisk>    redirection
In each, the payload runs before or beside the classifier that argv says
is all that happens.

The lesson generalises past this plugin: an exemption keyed on what a
command LOOKS like cannot be safe when the shell will evaluate parts of
that same string on its own terms. Any third attempt has to classify the
segment anyway and suppress only the verdict arising from the --check
ARGUMENT — which means parsing shell grammar, which this guard
deliberately does not do. A convenience command is not worth a hole in a
deny gate, so the convenience loses.

The bypass vectors are pinned as DENY assertions in
scripts/__tests__/destructive-guard.test.sh § self-exemption. If someone
adds an exemption again, those assertions are what should stop it.
```

### Reason text and plan_audit_hint

```text
---------------------------------------------------------------------------
Reason text. It has one job beyond explaining: stop the retry loop. A model
that reads "blocked" without reading "do not rephrase" will try the same
command with different quoting, and each attempt costs a turn.
---------------------------------------------------------------------------
An `ask` is only worth the interruption if the person answering can find out what
the command would do. For a terraform/tofu apply they can: the devops plugin ships a
plan reader that exits 2 when the plan destroys a stateful resource. devops is a
SIBLING plugin, so the path is resolved from this hook's own root and named only when
the file is actually there — naming a path the reader does not have on disk is the
defect ops finding 3 fixed elsewhere in this marketplace. Panel finding 43.
```

### CLI mode, now check_cli

```text
---------------------------------------------------------------------------
CLI mode
---------------------------------------------------------------------------
```

### Hook mode: guard_file_write and guard_command

```text
---------------------------------------------------------------------------
Hook mode. Everything below fails open.
---------------------------------------------------------------------------
Write/Edit branch: the allow-file is a human artefact. Denying the model's
edit is what makes it an opt-out rather than a formality.
`*apply_patch|*create_new_file` are the MCP file-write tools an IDE-driven session
uses instead of the four host names. Without them the allow-file — the one file that
disarms this guard — was editable through any MCP server while the host tools were
blocked, which is the protection inverted. `pathInProject` is create_new_file's key;
apply_patch carries no single path, so the patch BODY is checked for the basename
instead (a patch that rewrites the allow-file must name it in its header).
A whole-file Write onto an existing .env replaces every credential in it,
and git has no copy. Edit is a targeted change and stays silent; so does a
Write that creates the file. Ask, not deny: the user may mean it.
Command-execution tools: the Bash tool, plus MCP tools that shell out or run
SQL. Named explicitly rather than by wildcard so an unrelated MCP tool whose
arguments happen to contain "drop table" is not gated.
SQL context, told rather than sniffed. A `query`/`sql` field, or a tool
named for SQL, is a SQL statement by declaration — bare `DROP DATABASE x`
carries no client name for SQL_CLIENT_RE to find.
CLAUDE_DESTRUCTIVE_GUARD=ask downgrades every deny to a prompt. It is
read from the hook's own environment, which a command string cannot
reach — `CLAUDE_DESTRUCTIVE_GUARD=off rm -rf /` does not disable it.
deny-only: stay silent on the ask tier. That tier is where this guard
overlaps the host's own auto-mode classifier, and a hook `ask` OVERRIDES
that classifier — it converts a judgement the host would have made
silently into a human click. Under deny-only the hard stops stay and the
host decides the rest. Costs: nothing gates the ask tier when the host is
NOT in auto mode, so this trades coverage for interruptions knowingly.
```

### Moved 2026-10-28

The comments below left the file on 2026-10-28, verbatim with only the `# ` leader and its indentation removed; each is introduced by the code line it sat above, as that line read on the day it moved.

Header:

```text
destructive-guard.sh [--check '<command>' | --version] — PreToolUse on Bash and MCP shell/SQL tools: deny irreversible data loss, ask on scoped
destruction, allow the rest; deny a write to the allow-file; ask before a Write replaces a live .env. --check ignores the mode: exit 0/1/2 = allow/ask/deny.
Fails open on its own errors (exit 0); a judgment past GUARD_DEADLINE (12 s) asks. hooks.json starts it with PATH bash, not this shebang, and its
onFailure: block makes the host block a run that cannot start or overruns the 15 s timeout (CLI 2.1.295+).
CLAUDE_DESTRUCTIVE_GUARD, else /config claude_destructive_guard: deny-only drops the ask tier, ask turns a command deny into a prompt, off disables.
Allow-file .claude/destructive-guard-allow, project then ~: a line's regex matched unanchored on the whole lowercased command, trailing comment too, releases it; a command naming the file must be a pure read.
Misses: an allow-file path built from a variable or glob, a script or a program git config names writing it, an MCP write tool other than apply_patch and create_new_file,
NotebookEdit's notebook_path, a non-ASCII spelling the filesystem folds to the name; a failing cd to a relative target; env -S'…' or --split-string=… with the string glued on;
a -C/-c value holding a space, or a git option past the -C/-c/--git-dir set where git does not lead (bash -c "git -P push"); an unlisted wrapper option value or spaced long form (sudo -R x): a refusal, or a miss if it names a reader; a wrapper by path but env (/usr/bin/sudo): a refusal.
A heredoc body fed to anything but a shell or SQL client is not read (cc_strip_heredoc_bodies).
```

Above `strip_git_global_options() { # normalised segment, lead word`:

```text
Git rules are written ` git <subcommand>`, so the global options before it (-C, -c, --git-dir …) are dropped; an unknown one stays.
Where git does not lead the segment only the short list is dropped, so quoted prose (gh pr create --title "git -P push --force") is not read as git.
```

Above `split_segments() {`:

```text
Quote-aware on the RAW string: dequoting first splits grep -E "a|rm -rf /" into a fake rm segment. check_cd_chain copies this walk.
One walk in END, not per record: BWK awk reads RS = "\0" as paragraph mode. After $$' bash and zsh disagree, so `raw` splits on every separator.
```

Above `[ "$VERDICT" = "deny" ] && return 0`:

```text
deny wins over ask; the first deny wins over later denies.
```

Above `temp_remainder() { # lowercased token`:

```text
A path inside the OS temp dir is scratch, so deleting it is ordinary work; the roots themselves stay denied.
Prints what sits under the temp root; prints nothing when the path is not one.
```

Above `rm_backslash_target() { # raw segment, 1 when it ends the command`:

```text
0 when a recursive rm's operand has a shell value of backslashes only: rm's own raw words, then each shell -c script and eval's
arguments as commands of their own. A lone \ ending the segment is a word only when it ends the command (arg 2 = 1): a segment line
read off split_segments also ends in one at a \<newline> continuation. Misses: $'\\', a variable holding \, ssh's or su -c's command.
```

Above `case "$tok" in`:

```text
unexpanded variable: if it is unset or empty, the path collapses to / or to cwd
```

Above `case "$tok" in`:

```text
The Playwright MCP's scratch dir asked on every cleanup (4 times in one session). Only that name, under the command's cwd, unmoved,
and not a symlink: rm -rf link/ empties the link's target.
```

Above `body=$raw`:

```text
The whole-command reads above see heredoc bodies; the segment walk and the cd chain below do not see a stripped body.
Inert mode, SQL clients counted as readers: judged line by line, a 21 KB `python3 - <<'EOF'` took 22.6 s against the
15 s hook timeout and failed open. A huge kept body is still slow.
```

Above `if [ "$sub" = "clean" ]; then`:

```text
A token with an n flag (-n, -fn) or --dry-run is taken for a dry run, the preview the ask tier tells the model to run.
-e (and --exclude, abbreviated or not) takes the rest of its cluster or the next word as a pattern, so an n there is no flag;
after -- every word is a path; the last of --dry-run/-n and --no-dry-run wins, each also as git's abbreviation (--d…, --no-d…).
```

Above `d="$(dirname "$(dirname "$CLAUDE_PLUGIN_ROOT")")/devops"`:

```text
An installed plugin sits at cache/<marketplace>/<plugin>/<version>/, so devops is two levels up, under its own version dir.
The host marks a superseded cached version with .orphaned_at and deletes it later; the 4th sort key ranks a release over its pre-release.
```

Above `judge_in_time() { # guard function, its arguments`:

```text
The host blocks a run past hooks.json's 15 s (onFailure: block), so a judgment still running after GUARD_DEADLINE seconds
(12; the harness lowers it) is stopped and asks, in every mode: it has not ruled out a deny. No mktemp or sleep: unwatched.
```

### Added 2026-11-10 (0.10.0): hook bypass, published review text, the strictness file

Written for this release, not moved from code.

`git_gh_bypass` / `check_git_gh`. Track 7 rows S1 and S4 of the 2026-11-07 integration roadmap: no hook
asked on `--no-verify`, and merge and workflow edits were covered while publishing review text was not.
Both are asks, not denies: each is often the user's own intent, and neither loses data. `-n` was read from
git 2.53's own man pages on 2026-11-10: `--no-verify` for `commit` and `am`; `--dry-run` for `push`;
`--no-stat` for `merge`, `rebase` and `pull`; `--no-commit` for `cherry-pick` and `revert`. The brief that
asked for this said "commit and merge"; the docs say commit and am, and the code follows the docs.
`cherry-pick` has no `--no-verify` in 2.53 (git rejects it); it is in the set because the roadmap row named
it, and an ask before a command that fails anyway costs one prompt.

The words are read with `rm_backslash_target`'s quote removal so a commit message naming `--no-verify` is
one word, not a flag; `norm_cmd` strips quotes and would have made `git commit -m "fix --no-verify"` fire.
The check runs once on the whole command (heredoc bodies stripped), not per `split_segments` segment:
that splitter cuts on every brace, and `gh api repos/{owner}/{repo}/…` is gh's own placeholder syntax, so
per segment the endpoint arrived as `repos/`. The word scan splits on a brace only when it stands alone
as a word, as bash does. A case pattern over the normalised command runs first, so a command naming none
of the shapes forks nothing. Measured through the hook, 21 interleaved runs each, against 0.9.6: after the
first cut (per segment) `git status && ls -la` 30.4 → 30.2 ms and a 21-step commit-and-PR command 738.8 →
747.0 ms; after the move to one call 29.1 → 28.9 ms and 690.9 → 689.2 ms.

`gh pr merge` stays silent here: git-workflow's merge-checks hook asks on it, and two prompts for one
call train the user to click through both.

`apply_strict`. Row S3: a project file that can only add strictness. Entries are `ask` or `deny` plus an
ERE, matched like the allow-file. "Can only add" is enforced by applying an entry through `set_verdict`,
which never lowers a verdict, and by judging an entry that would lower one (`allow`, or `ask` on a built-in
deny) against the verdict before any entry ran, so the skip is named in a note rather than silent. The file
is read after the built-in rules and before the allow-file: both are the user's, the allow-file is the one
place that releases a verdict, and keeping it last keeps that true. A malformed file is ignored whole, not
line by line: half a rule set read is a rule set nobody wrote. The note is a `systemMessage` (shown to the
user, per the hooks reference's JSON output table, read 2026-11-10), because the file is the user's and the
model should not be the one to edit it. It repeats on every judged command while the file is broken; no
state file keeps it to once. The 16,384-byte cap bounds the per-call regex work. The file is protected by
config-guard's ask on an existing file, the same standing as `settings.json`, and since the review fixes
below on its removal too.

### Review fixes 2026-11-12 (0.10.0): the word reader, wrappers, substitutions

Written for this release, not moved from code. Twelve review findings against b80faf31.

`SHELL_WORDS_AWK`. `git_gh_bypass` was written as a copy of `rm_backslash_target`'s awk word scan, and
within a day the copies had diverged: the bypass copy split on a brace only standing alone (gh's
`{owner}`), the rm copy on every brace, and both collapsed `$'…'` to `$`, which failed toward an ask in
the rm check and toward silence in the bypass check (`git commit $'--no-verify'`). The shared string
holds `word`, `base`, `queue`, the substitution matcher and `scan`; each program prepends it and defines
its own `judge`. The brace rule is `-v lone_brace`. `$'…'` decodes `\\` and `\'` and reads any other
escape as `$`, so a word holding one can never equal a flag; `rm -rf $'\\'` therefore denies like
`rm -rf \\`, where it used to ask on the `$`.

Substitutions. A double-quoted span was one literal word, and a backtick an ordinary character, so the
command inside never reached `judge` (`out="$(git commit --no-verify -m wip)"`, `` x=`git commit
--no-gpg-sign` ``). A `$( )` inside double quotes and a backtick pair, quoted or bare, now go to the same
queue as `eval`'s words and a shell's `-c` script, under the same 16-scan cap; `$((` is arithmetic and is
not queued. The matcher skips quotes, escapes and nested substitutions to find the closing `)`; a case
pattern's `)` inside the substitution closes it early. A bare `$(` was already read: `(` splits.

Wrappers and keywords. `judge` read git or gh only as the first word after a fixed wrapper list. The
alternative the review offered, any `git` word anywhere, fires on `echo git commit -n`; the head skip
does not. A keyword (`if then elif else do while until !`) is skipped only before any other word.
`timeout` and `flock` take one positional operand before the command, so each skips one non-option word
that is not itself git or gh; an option's value is skipped by the existing previous-word-is-an-option
rule. `flock -c '…'` is not read.

`gh -R`/`--repo` may sit before the subcommand or between its two words, so `a` and `b` are the first two
words that are neither the flag nor its value. The GraphQL test ran before the endpoint was normalised,
so `/graphql` and `https://api.github.com/graphql` took the REST branch; the normalisation now runs
first, and a GHES full URL (`/api/graphql`) is accepted too. `updateIssueComment` and
`updatePullRequestReview[Comment]` edit the same text a REST PATCH asks on.

`--no-gpg-sign` prefix: git 2.53 accepted `--no-g` and `--no-gp` on `commit`, `merge`, `rebase`, `am`
and `pull` in a scratch repository on 2026-11-12 (`commit --no-g` with `gpg.program=false` committed
unsigned), so the check takes 6 characters, not 8, and the prefilter looks for `no-g`. The prefilter's
gh patterns became `' pr '*'comment '` and the like, so `gh pr -R o/r comment` reaches the parser; the
`-n` pattern allows the `$` that `norm_cmd` leaves of `$'-n'`.

Measured through the hook, 21 interleaved runs each against b80faf31, median: `ls` 22.3 → 22.3 ms,
`git commit -m x` 23.8 → 23.7 ms, a 9-step build/commit/push/PR pipeline 366.1 → 367.6 ms, a `gh api
…/comments --paginate` GET that runs the parser 69.8 → 70.2 ms, `git commit -n -m wip && git push` 81.3 →
80.4 ms.

### Review fix 2026-11-12 (0.10.0): a command substitution behind a reader

Written for this release, not moved from code. Reproduced on 7234e0e5: `--check 'echo "$(rm -rf /)"'` printed
ALLOW (rc 0) while `--check 'rm -rf /'` denied. `split_segments` does not split inside double quotes and treats a
backtick as an ordinary character, so `echo "$(rm -rf /)"` was one segment led by `echo`, and the reader exemption
skipped it. The exemption was not the whole cause: `norm_cmd` turns `"$(rm -rf /)"` into the word `$(rm`, so even
`foo "$(rm -rf /)"`, with no reader lead, never showed `check_rm` an `rm` word. A bare `$( )` was already caught,
because the splitter cuts at its parentheses; a bare backtick was not.

The splitter was left alone. Splitting at a backtick would cut `` git push `echo origin` --force `` into a
`git push` segment with no `--force` and lower a deny that the whole segment earns today. A nested context in the
walk would need a third parser. Instead, `nested_commands` prepends `SHELL_WORDS_AWK`, which already queues every
double-quoted `$( )` and every backtick pair (and `eval`'s words and a shell's `-c` script), and prints each queued
text. `judge_nested` walks each one through `split_segments` and the same per-segment checks
(`judge_segment`, the old loop body moved out of `classify`, its `continue` and `break` now `return`). The main walk's segments are untouched, so
the change can only add a verdict. An `eval` or `-c` text is printed only when it holds a `$(` or a backtick: its
own top-level words already reach the rules through the dequoted outer segment, and walking every `-c` script would
change verdicts for commands this fix is not about. Printing it when it holds one is what reaches a bare `$( )`
inside it (`bash -c 'echo $(rm -rf /)'`), which the word reader splits on rather than queues. `$((` is arithmetic and
is not queued, as before.

The mktemp credit (0.9.6) compares segment ordinals. A nested text walked after every segment would carry the last
ordinal and credit an `rm` of a variable assigned later (`echo "$(rm -rf "$d"/*)"; d=$(mktemp -d) || exit 1`, which
runs `rm -rf /*`), while ordinal 0 broke the held allow `tmp=$(mktemp -d) || exit 1; bash -c "rm -rf $tmp/*"`. The
word reader's `scan` now sets `at` to the position of the separator before each `judge()` (`n + 1` at the end), so
each top-level text carries where its segment ends, and a nested text inherits its parent's. `judge_nested` turns
that into the ordinal the way `mktemp_ordinals` does: `split_segments` on the prefix plus a sentinel, in the C
locale because awk counted bytes. It does so only when `MKTEMP_VARS` is set, the one reader of `SEG_I`.

A nested text holding `<<` and a later line goes through `cc_strip_heredoc_bodies inert` on its own. When the
whole-command strip gave up (a backtick inside double quotes on an earlier line), a commit message heredoc inside
`"$(cat <<'EOF' …)"` would otherwise be walked line by line. Newlines travel as `\037`, so one text is one line.

No 16-scan cap, unlike the two other consumers: a cap silently skips the 17th substitution. Each queued text is
shorter than its parent, so the queue ends; past `GUARD_DEADLINE` the hook asks. The run is behind a `case` on `$(` or
a backtick, so `ls` and `git commit -m x` fork nothing new.

Not read: a substitution inside a double-quoted `$(( ))` (the matcher skips the arithmetic whole); one after a `case`
pattern's `)` inside `$( )`, which closes the substitution early, as the earlier review recorded; an escaped nested
backtick (`` echo `echo \`rm -rf /\`` ``); and a `$( )` in an unquoted heredoc body fed to a non-shell (`cat <<EOF`). This
shell expands that last one, but the shared heredoc block drops the body before any walk, and that block lives in
`templates/blocks/heredoc-bodies.md`, outside this fix. All four were checked through `--check` on the working copy.

Measured through the hook, 25 interleaved runs each against 7234e0e5, median: `ls` 22.3 → 22.7 ms, `git commit -m x`
24.1 → 24.2 ms, a 9-step build/commit/push/PR command with one `"$( )"` 413.1 → 421.5 ms, `git add`, a heredoc
`git commit -m "$(cat <<'EOF' …)"` and `git push` 140.6 → 149.4 ms.

### deny_reason drops the allow-file offer (0.10.2, 2026-11-21)

The deny reason ended "or to allow this exact command with a regex line in .claude/destructive-guard-allow" from
0.9.1, when it replaced a pointer to the whole-guard off switch. The skill says to propose an allow-file line only
after the user has asked twice for the same blocked command, but the deny text reaches the model on every deny and
the skill is optional reading, so the hook was inviting the loosening the skill holds back. The reason now ends
"give the user the exact command to run themselves". The README still documents the allow-file for people. The
allow-file's own write deny ("Ask the user to add the line") is unchanged: it fires only when a write to the file is
already under way.

### Recalibrated 2026-12-02 (0.11.0): ask only for production or a loss git cannot undo

Written from an unattended build on 2026-12-02 that stalled on prompts the user would have approved unread:
`git rm -r --cached -q .cc-artifacts/…` read as a recursive delete, and every `git reset --hard`, `git clean -fd`
and `find … -delete` asked by spelling, clean tree or not. An unanswered ask idles a run, and under `-p` it is a
deny. The rule the user set: a prompt is for production (deploys, prod or remote databases, cloud and cluster,
shared-history rewrites, text published to GitHub as the user, secrets) or for serious overstepping (a loss git
and the filesystem cannot restore, acting outside the task folder). Everything else runs, silently or with a note.
The deny tier stays; an ask may move down to allow or up to deny, and a deny moves down only on the user's word.

What changed: the git discard commands, `git clean`, `git branch -D`, `git worktree remove --force`, `rm -rf`,
`find -delete`/`-exec rm`, `xargs rm`, `shred` and `truncate -s 0` read git's state (`diff --quiet HEAD`,
`--cached`, `ls-files --others`, `for-each-ref --contains`) and ask only when uncommitted, untracked or ignored
work, or commits no other ref holds, would go. `check_git_tree_discard` also asks when the target commit would
overwrite an untracked or ignored file; it reads at most `MAX_ADDED_PATHS=5000` added paths and asks past that. A
`cd` earlier in the command, a `git -C`/`--git-dir`/`--work-tree` or a `$` in the target asks without looking,
since the state read would be the wrong tree's. A `DELETE` asks only without a `WHERE`, as `UPDATE` did. A hook
or signing bypass became a note (`V_NOTE`); publishing review text still asks.

The deny rows the user ruled on the same day: `gh cache delete` moved deny → allow (an Actions cache the next
run rebuilds); `git push --delete` and `git push origin :branch` moved deny → ask (the branch's commits survive
wherever another ref holds them, and GitHub keeps each PR's head as `refs/pull/<n>/head`), while `--mirror` stays a deny;
`gh api -X|--method DELETE` on a bare `repos/<o>/<r>` path moved ask → deny, as `gh repo delete` is, in either
word order and with an `https://api.github.com/` prefix. A sub-resource DELETE still asks.

Residual: a `git fetch` earlier in the same command moving the target; `git branch --delete --force` spelled
long. Harness:
`destructive-guard.test.sh` § state-judged git and file commands (929 checks at this entry),
`destructive-guard-pins.test.sh` (157), both run in a dirty fixture repository.

### The watchdog's `Terminated` lines under bash 3.2 (2026-12-08, 0.11.2)

- **Asked.** PR #350's review (its R16) named `judge_in_time`: every judgment in time ends the `sleep` timer with `kill`, and the deadline path kills the judgment's job. bash 3.2 (macOS `/bin/bash`) writes `<file>: line <n>: <pid> Terminated <command>` on stderr for a background job a signal ended; bash 5 writes none for SIGTERM. The question was where the line lands: the hook's stderr, its stdout, or `$out`, the file the verdict is read from.
- **Seen** (2026-12-08, the image `scripts/bash32-harnesses.sh` builds, bash 3.2.57, against 0.11.1). The function run alone, three calls each: a judgment in time wrote the timer's line inside `wait "$timer"`, before the verdict reached stdout; the deadline path wrote the judgment job's line at a later command, after `emit`. Both on the main shell's fd 2. The whole hook, two judgments in time and three past `GUARD_DEADLINE=1`: stdout the one JSON object bash 5 gives, stderr empty. The `{ … } 2>/dev/null` around the hook's body points that fd 2 at `/dev/null`. `$out` is the job's stdout only, and the shell writes these reports to its own stderr, so neither line can reach the verdict file or stdout: the verdict was never at risk.
- **Fix.** `wait "$timer" 2>/dev/null` takes the timer's line. `disown` does not fit there: the `wait` is how the shell learns the judgment finished, and a disowned pid cannot be waited for. The judgment is `disown`ed before the deadline kill, as design-kit's `preview.sh` does (0.24.6); nothing waits for it after. No fork or wait is added: 28 ms a call on the host (bash 5.3) before and after, 32 to 33 before and 34 after under 3.2 in the container, 80 calls each of a deny (`rm -rf /`).
- **Cases.** `destructive-guard.test.sh` runs `judge_in_time`, cut from the hook by awk, in a shell with no wrapper: in time, stdout the verdict and stderr empty; past a 1 s deadline, stdout the ask and stderr empty. Red under bash 3.2 on 0.11.1 (`929 passed, 2 failed`, the two cases), green on 0.11.2 (931 passed), green under bash 5 on both. They reach behind the hook's boundary on purpose: a case at the boundary is green on 0.11.1 too, because the wrapper hides the line, so it could not show the fix or catch its reversal.
- **Residual.** A judgment killed at the deadline leaves its own children (a slow awk or jq) running to their end, as before (closed in 0.11.3, the next section). A judgment whose subshell dies of a signal (KILL from the OOM killer, a SEGV) never reaches `kill "$timer"`, so the hook waits out the whole `GUARD_DEADLINE` and then asks. `wait "$job"` runs only after the timer ended early, killed by the job or never started (no `sleep`, a `GUARD_DEADLINE` that is not a number), so it sees that death only when the judgment runs unwatched.

### The deadline ends the judgment's process group (2026-12-08, 0.11.3)

- **Asked.** #351's review (its P1; backlog L351-6): `kill "$job"` at the deadline reached the judgment's subshell only, so a `git`, `awk` or `jq` it had started ran on after the hook answered. The user's pick (12-08): end the whole tree, by a method that also works on macOS, where `setsid` is not installed by default, inside the 15 s budget.
- **Picked: a process group by `set -m`.** Job control on for the one fork makes bash `setpgid` the job into a group of its own; bash turns job control off inside the subshell, so every pipeline and `$( )` under it stays in that group, and one `kill -- -<pgid>` reaches them all at once. Rejected: `pkill -P` walks one generation per call and misses a child forked between the walk and the kill; a `ps -o ppid` walk has the same race, and busybox `ps` prints no such column; `setsid` is missing on macOS. `set -m` and `kill` are bash builtins back to 3.2, so no tool is added; the timer already needed `sleep`.
- **The terminal.** With job control on, bash gives the terminal to a foreground job. Only the background fork runs while it is on, and `set +m` follows at once, so nothing is handed over. Probed under `script` (stdin and stderr a pty, the shell the terminal's foreground group): the foreground group was the shell's before and after both branches, on 0.11.2 and 0.11.3. The job's stdin is `/dev/null` by name, as bash sets it for a background job without job control, so the job never reads the terminal through stdin and stops. A member that opens `/dev/tty` itself can still stop on SIGTTIN, and a stopped process holds a TERM pending: `end_judgment` sends CONT right after the TERM.
- **Order at the deadline.** `end_judgment` sends TERM to the group, so a `git` the judgment started runs its handler and removes an `index.lock` it holds; then CONT, so a member stopped on the terminal wakes to take that TERM; then up to 10 checks of `kill -0` 0.1 s apart, and KILL to a group still there. Only then is the verdict chosen: a judgment that ended in the race with the timer and left a deny in `$out` keeps it (`jq -e` on the file; a cut-off or empty file fails the test), and anything else asks, the stricter of the two either way. A group already gone makes the TERM and the check fail into `/dev/null`. `end_judgment` refuses an empty argument and a group of 0 or 1 (`-0` is the hook's own group, `-1` every process the user owns). The group is checked with `kill -0` right after the fork, since bash ignores a failed `setpgid`; without it the kill falls back to the subshell's pid, the 0.11.2 reach.
- **Host signals.** One trap per signal calls `judge_signalled` with 143, 129 or 130: it ends the timer, removes the temp file before the up to 1.1 s `end_judgment` takes (a host KILL soon after its TERM then finds no file to leave), runs `end_judgment`, and exits with that status; a trapped signal ends `wait` at once. The normal path removes the file before it resets the traps, for the same reason. INT is held to its case only because the harness starts the hook with job control: a job started without it ignores INT, and bash cannot trap a signal ignored on entry. A signal between the fork and the line that sets `grp` finds `$!` already the job and uses it. Once the timer and the job are reaped, `timer` is emptied and `grp` set to a word `end_judgment` refuses, so a late signal reaches no freed pid. A KILL cannot be trapped. A KILL to the hook's pid leaves the judgment running to its end and the temp file in TMPDIR, as on 0.11.2. A KILL to the hook's whole process group is worse than on 0.11.2: the job had shared that group and died with it, and now runs to its end. Reaching that needs a hook still running at the host's 15 s, after the deadline ended the group by about 13 s; how Claude Code ends a timed-out hook (its pid or its group) was not checked, since that takes a live session.
- **Seen** (2026-12-08; host bash 5.3.9, the `bash32-harnesses` image's bash 3.2.57; experiment scripts not kept in the repo). A fake `git` first on PATH that hangs, `git reset --hard`, `GUARD_DEADLINE=1`: on 0.11.2 the git was alive after the ask under both versions; on 0.11.3 it was gone and the hook answered in about 1.01 s; a git that ignores TERM was gone at about 2.03 s. A TERM and a HUP to the hook during the judgment: on 0.11.2 the git alive and `command-guard.XXXXXX` left in TMPDIR; on 0.11.3 neither. No `ps`, `pkill` or `setsid` on PATH in these runs. A call in time, 80 interleaved calls each of `rm -rf /`: 32.4 → 32.3 ms under 5.3, 35.6 → 35.5 ms under 3.2. The 2,000-line heredoc the watchdog case sends left no process at the deadline on either version: its walk is many short forks, so killing the subshell already ended it, and that case could not show this fix.
- **Review round** (`/code-review:review`, 2026-12-08). The generic pass found the group-KILL change above stated as "as before" (confirmed by a refuter) and the first trap sending one TERM with no KILL after it (medium: 0.11.2 had no trap). Its lows gave the pid fallback, the fork-window fallback, the cleared ids, the per-signal codes, and the kept deny (raised as pre-existing). The coordinator's independent review then gave five lows: the temp file removed before `end_judgment` and before the trap reset, an INT case, CONT after the TERM, and wider margins in the two race cases.
- **Cases.** `destructive-guard.test.sh` § plugins/command-guard/scripts/__tests__/destructive-guard.test.sh, The deadline's process group and `took`.
- **Residual.** No macOS run: bash 3.2 ran on Alpine, and BSD `sleep 0.1` and a negative pid to `kill` are POSIX but unexercised there. A child that starts its own session or group (git's `fsmonitor--daemon`) leaves the group and is not reached. A KILL to the hook, its pid or its group (above). A judgment whose subshell dies of a signal still waits out the deadline. The job's pid can in principle be reused between its exit and the deadline's kill, the window the 0.11.2 pid kill had. Recorded, no case: the terminal probe, the fall back to the pid on a failed `setpgid`, and the fork-window fallback.

### An option before a ruled CLI's verb (0.12.0, 2026-12-15)

- **Asked.** Probe CG1 of the 2026-12-15 gap hunt: every CLI row but git's wants the verb right after the CLI's name, so `kubectl -n prod delete pvc x` matched none. `-n`, `--profile`, `--context` and `-chdir=` are how a production target is named, so the miss sat on the commands the row exists for.
- **Shape.** `strip_git_global_options` is now `strip_global_options`, with a second mode, `cli`. The git mode is unchanged: a sed over the normalised segment. A CLI cannot be read there: quotes are gone, so `gh pr create --title "fix kubectl -n prod delete pvc"` and the command itself are one text, and `split_segments` has already cut `-n ${NS}` at the brace. The `cli` mode reads the raw command with `SHELL_WORDS_AWK`, where a quoted mention is one word. It prints each command that has an option before the words its row names, without that option, and `judge_segment` judges the print like any segment.
- **Beside the walk, not instead of it.** Taking the options out of the text the walk reads was rejected: `rm helm -rf ~` would lose its `-rf`, since `helm` is an operand there. Judged beside the original, the second reading can raise a verdict and never lower one. No lead-word test is needed for precision, so a wrapper nobody listed (`aws-vault exec prod --`) is read through too.
- **Options.** `takes()`, moved from `lead_word` into `TAKES_AWK`, lists the ones whose value is the next word. Sources, read 2026-12-15: `kubectl options`, `docker --help`, npm 10.8.2's `@npmcli/config` definitions (the non-Boolean keys a publish plausibly carries, not all), helm.sh/docs/helm/helm, the AWS CLI v2 reference, pulumi's CLI docs (`--stack` is `pulumi destroy`'s own), terraform's `main.go` (`-chdir` refuses a spaced value, so no list), and for artisan Laravel's `Application::getEnvironmentOption` with Symfony's `ArgvInput::getFirstArgument` (it skips the value in `--env production migrate:fresh`). An option no list holds is dropped alone; taking its next word could swallow the verb.
- **Exceptions.** artisan's options move behind the verb: `check_env_overwrite` reads `--env` for `key:generate`, and `--force` decides `migrate`. The others are dropped: a `--context=prod` left after `docker rm` holds an `r`, which `check_rm` would read as recursive. A help or version flag before the verb leaves the command as typed, silent as before. (A dry-run flag did too, until the preview section below moved it behind the verb.) Behind `kubectl delete` only a global option is dropped: in `delete -k ns`, `ns` is a directory.
- **bare_subst.** `SHELL_WORDS_AWK` split at an unquoted `$(`, so `kubectl -n $(cat ns) delete pvc x` lost its verb. The `cli` mode keeps the substitution in its word; the other three readers do not set the variable and read as before.
- **Cost.** The second judgment walks the table again, at a `printf | grep` per row: 62 → 108 ms for `kubectl -n prod get pods`. `match_rule_table` now tests the row with `[[ =~ ]]` first: 38 ms, and 62 → 28 for `make build`. `ls -la`: 25 ms and 55 forks before and after. Host bash 5.3.9, mawk, median of 20.
- **Seen.** Both harnesses green under bash 5.3 with mawk and bash 3.2.57 with gawk (1070 and 159 checks); the differential command lists behind them gave the same verdicts under busybox awk. On 0.11.6's script 65 of the new main-harness cases and both new pins fail, and no older case does.
- **Residual.** Not run: BWK awk or macOS's userland. The misses are in rules.md § Limits.

### A statement glued to what opens it, and wrangler's statement (0.12.0, 2026-12-15)

- **Asked.** Probes CG2 and CG9 of the gap hunt. `norm_cmd` drops quotes, so `--command="DROP TABLE users"` reads `--command=drop table users` and ` drop (table|…)` finds no space. The cloud row had the opposite fault: `wrangler .*delete` took the `DELETE` of a `d1 execute --command` for wrangler's verb.
- **Shape.** `space_sql` puts one space before the statement in the raw command, ahead of the split, when the command is in SQL context and a bash regex finds a glued one. The rows, `check_sql_unscoped`, the nested commands and card 01's second reading then see the spaced form, unchanged. A first cut spaced each normalised segment instead and was dropped: the segment loop reads line by line, so a `WHERE` on the next line of `--command="DELETE …"` was lost, and a message over two lines had no `--message` in sight.
- **Openers.** The flags and calls are a list, since `--message=`, `--name=` and `Log::info(` open prose. Inside a quoted message, name, title, body or description nothing is spaced, so a `;drop table x` there stays silent as before; `--message "drop table x"` had its space and keeps its deny. title, body and description are on that list because a `gh pr create` sharing a line with `npx prisma` or `php artisan` is in SQL context too, which is read off the whole command.
- **wrangler.** Its arm of the cloud row reads words up to the word `execute`, spelled out letter by letter as ERE has no "not this word" (the `git clean` row does the same). Skipping the row for any `d1 execute` was rejected: `bash -c "wrangler d1 execute …; wrangler delete w"` is one segment.
- **Residual.** `heroku pg:psql -c "DELETE … WHERE"` and `gcloud spanner databases execute-sql --sql="DELETE … WHERE"` are still denied by the same row. Silent spaced or glued, so untouched: `psql -c $'DROP …'`, `$(psql -c "DROP …")` and `/usr/bin/psql` (the client's name wants a space on both sides), and `echo "DROP …" | psql` (a reader's lead).

### A real preview passes (0.12.0, 2026-12-15)

- **Asked.** Probe CG4 of the gap hunt, and the owner's ruling (spec ledger 11) that a preview passes on the deny tier too. Only `git clean -n` did; `npm publish --dry-run` asked, under a message that advises `npm publish --dry-run`.
- **Shape.** `previewed` names the CLIs whose every ruled command in a segment is a preview, and `match_rule_table` skips the rows that start with one. The rows are skipped and not the segment, so `npm publish --dry-run > .env` is still denied. It runs only once a row has matched and the command holds `dry` (or `git` and ` -n`), so nothing is added elsewhere. It reads with `SHELL_WORDS_AWK`: `bash -c "npm publish --dry-run && npm publish"` is one segment and two commands.
- **On and off.** One exact spelling per CLI turns the preview on; every other word that starts like the flag (`--dry-run=none`, `--no-dry`, `--dryrun` on npm) turns it off, since npm and git accept abbreviations and a wrong "off" only asks. npm takes a following `true` or `false` as the value (nopt's `parse`), and a variable there may be `false`. A word an option takes as its value is no flag: pflag and git hand `--description --dry-run` and `-o --dry-run` over as text, so `TAKES_AWK` gained the value options of `kubectl delete`, `helm uninstall` and `git push`; nopt does not for a word with a dash, so `npm publish --tag --dry-run` is a preview.
- **Sources,** read 2026-12-15: `kubectl delete --help`, `npm publish --help`, `npm unpublish --help` and nopt's source, `git help push`, helm.sh's `helm uninstall` page, the AWS CLI v2 pages of `s3 rm`, `s3 sync`, `ec2 terminate-instances` and `rds delete-db-instance` (no dry run there, so only `s3` and `ec2` have one here).
- **A cut command.** The walk reads line by line and cuts at `${` and `$(`, so a segment that ends in a backslash or a `$` does not hold its whole command; there the command it came from is read, and every command of that CLI in it must be a preview.
- **Card 01's reading.** An option before the verb goes through the same test, so its print now keeps a dry-run flag, behind the verb and in order, and quotes a word that held several: `--tag "a --dry-run b"` lost its quotes there and would have passed.
- **Residual.** Silent before and after, seen while testing the cut: `aws s3 rm s3://b \` with `--recursive` on the next line, and `aws s3 rm s3://${B}/x --recursive`, since the walk judges each piece alone. A quoted value over two lines behind the flag hides a later `--dry-run=false`.

### The sibling destroy commands (0.12.0, 2026-12-15)

- **Asked.** Probe CG7 of the gap hunt. `terraform destroy`, `docker compose down -v` and `docker volume rm` were denied and the tools that do the same under another name had no row, though `tofu apply -auto-approve` had one.
- **Verbs and options,** read 2026-12-15: opentofu.org's `destroy` page; `podman --help` and the help of `volume rm` (which names the alias `remove`), `volume prune` and `compose` on podman 5.7.0; `docker compose --help` and sail's `bin/sail`, which hands every command it does not know to `docker compose`, options before the verb included; the CDK CLI's `destroy` and global-option pages and its `cli-config.ts`; the EF Core tools reference and dotnet-ef's `RootCommand.cs`, whose root takes `--project` and its siblings, so `dotnet ef --project x database drop` runs; Ecto's `ecto.drop` task and Mix's `cli.ex`, which takes only `--help` and `--version` before a task, so Mix needs no option list. `ecto.reset` is an alias Phoenix writes into `mix.exs`.
- **cdk has no dry run.** The card asked for a `--dry-run` exemption on `cdk destroy` as on EF's. The destroy page lists no such option, and `parse-command-line-arguments.ts` does not call yargs' `strict`, so an unknown option is ignored: `cdk destroy --dry-run --force` would destroy. It stays denied, with a case.
- **Help.** A help call on `tofu destroy`, `cdk destroy`, `podman volume rm|prune` or `dotnet ef database drop` goes through `previewed`, as a dry run does. The older rows still refuse theirs (`terraform destroy -help`): no card asked.
- **Scope.** `sail down` is anchored to sail's own verb, so `sail artisan down -v` is no match. `MIX_ENV=test mix ecto.reset` is denied too: like `RAILS_ENV=test rails db:drop`, nothing proves the repository it opens.
- **Residual.** Silent, with no row: `npx aws-cdk destroy`, `npm run cdk -- destroy`, `dotnet-ef`, `cdktf destroy`, `podman system reset`, `podman system prune --volumes`, `podman rm -fv`, `tofu apply -destroy` and `terraform apply -destroy` with no `-auto-approve`, and `sail art migrate:fresh` (sail's short name for artisan).

### Package publishes (0.12.0, 2026-12-15)

- **Asked.** Probe CG8 of the gap hunt: `npm publish` asked because a version can never be reused, and six publishers as final had no row. Ask and not deny, as npm's: a release is often the task.
- **Verbs, options and previews,** read 2026-12-15: pnpm.io's `publish`, CLI and filtering pages; Yarn 1's `cli/index.js` and `publish.js` and Yarn's `npm publish` command source; `cargo help` and `cargo help publish` on the host; twine's `cli.py` and `settings.py`; RubyGems' `push_command.rb` and `command_manager.rb` (only `-C` may stand before a gem command); Poetry's `publish.py` and `application.py`.
- **Yarn.** `yarn publish` is Yarn 1's; its options are `--access`, `--tag` and the version flags, and `setFlags` names no dry run, so a `--dry-run` there is taken as none and asks. Yarn 2 and later publish with `yarn npm publish`, which the npm row already matched; its `-n, --dry-run` is read when yarn leads, since npm's own `-n` means `--no-yes`.
- **Test PyPI.** Not a preview but harmless, so it goes the same way through `previewed`: the repository's name or URL, from the option or from a `TWINE_` variable on the same command. A URL outranks a name, as `--repository-url`'s own help says; any other value asks. `poetry publish -r testpypi` is trusted by its name, which the user's Poetry configuration defines, as a `.pypirc` can redefine twine's.
- **Help.** A help call on the six was silent and stays so; `npm publish --help` still asks, as before.
- **Residual.** Silent, with no row: `pn publish` (pnpm's short name), `bun publish`, `uv publish`, `hatch publish`, `lerna publish`, `changeset publish`, `cargo workspaces publish`. A private registry (`--registry`, `--host`) asks like the public one, as npm's does. An `export TWINE_REPOSITORY=testpypi` in an earlier command is not seen, so that upload asks.

### rm of the only copy (0.12.0, 2026-12-15)

- **Asked.** Probe CG6 of the gap hunt. ` rm ([^ ]+ )*\.env( |$|\.)` wanted a word that starts with `.env`, so a directory hid the file and `.env.example` was refused; `check_rm` returns at once when `rm` is not recursive.
- **Shape.** The row is gone and `check_rm_only_copy` judges every `rm`. The bare names are still read off the normalised segment, a mention included, so `rm .env` keeps its deny word for word. A path is read off the words by `rm_operands`, since a title that says `rm config/master.key` would otherwise ask, and judged by the functions the other checks use: `is_env_secret`, `env_target_at_risk`, `git_recoverable`, `is_temp_path`, `mktemp_target`.
- **Names.** Only the listed ones: files a project ignores by habit and cannot rebuild. An ask on every untracked file would fire on `rm scratch.py`. `test` and `testing` count as whole words between non-alphanumerics, of the path as the project sees it: an absolute path inside the command's directory is cut to its relative part, or a checkout under `~/test/` would silence every database in it.
- **Relative paths** are resolved against the command's directory before any test, so a relative path in a scratch repository under `/tmp` is scratch. `rm -rf` still reads such a path as typed and asks, as before.
- **Fixture.** The harness builds its repository in `/dev/shm`, else `~/.cache`, and sets `TMPDIR` to a directory under `/tmp`, as the probe runner does: in a repository under `/tmp` every case would pass for the wrong reason.
- **Residual.** In rules.md § Limits: `rm config/*`, `rm .env*`, `find -exec rm`, `xargs rm`, `unlink`, `/bin/rm`. `bash -c "rm .env; ls"` passed before (the `;` touched the name) and is denied now. A `cd` to a temp directory first still asks: no check resolves a `cd`.

### SQL and argv through MCP tools (0.12.0, 2026-12-15)

- **Asked.** Probe CG3 of the gap hunt. `guard_command` already expected `*run_sql`, but neither the `hooks.json` matcher nor the dispatcher named it, so no such call arrived.
- **Schemas,** read 2026-12-15: lerd's own `tools/list` (`exec` has `action`, an `args` array described as argv, and `path`), Supabase's `database-operation-tools.ts` (`execute_sql`: `project_id`, `query`) and Neon's `mcp/tools/tools.ts` with its test (`run_sql`: a top-level `sql`). Both fields are read for both names.
- **Anchors.** The host reads a matcher with a `.*` in it as one regular expression over the whole tool name, unanchored (hooks docs, the matcher table): `.*run_sql` alone would select Neon's `run_sql_transaction`. The entry is `onFailure: block`, so a tool the hook does not judge could be refused when the hook fails to start. The three new names end in `$` and lerd's starts with `^`; the older ones are as they were. The dispatcher's `case` holds the same list, and its globs are anchored by nature.
- **argv.** jq's `@sh` quotes each argument, so the word readers see what artisan gets. The flat reading still sees the text inside an argument, as it does for a quoted Bash argument.
- **lerd's other actions pass,** `console` and `composer` too: the card's line. `path` is not read, so a state-judged verdict (`key:generate`) looks at the session's directory.

### A downloaded script in any spelling (0.12.0, 2026-12-15)

- **Asked.** Probe CG5 of the gap hunt. `check_whole` held one regex, `(curl|wget) .*\| *(sudo )?[a-z]*sh( |$)`, over the flat text: it missed every spelling but the pipe, and asked on a `grep` for the pattern. A wider regex was ruled out by the card for that second reason.
- **Shape.** `runs_download` walks the commands with `SHELL_WORDS_AWK`, which gained three facts a `judge()` may read: `sep`, `rdir` and `here`. It follows one bit, whether stdin comes off the network, along a pipeline, into groups, loops and a nested shell's text. A `$( )` that stands where code is expected is only noted, since the reader scans its text later; at the end the note is settled against the texts whose output was a download.
- **Command words.** `lead_at` is `lead_word`'s loop, moved to `TAKES_AWK` and reading an array, so both share the wrapper rules; this reader passes `timeout`, `stdbuf`, `setsid` and the shell's keywords as further words to pass over. `lead_word` does not, which would widen the reader exemption. The move lost its fallback on the first try (`sudo -u rm -rf /` came back as a read), and the pins harness caught it.
- **Interpreters.** `python3` counts bare or with `-`, plain flags allowed, as the card says; `perl`, `ruby`, `node` and `php` the same, and `php --`, how Composer's installer is documented. A shell counts unless it has a script operand or `-c`; a `-c` text inherits the stdin bit, so `curl … | bash -c 'bash -s'` asks. Any name that ends in `sh` still counts as a shell, as in the regex.
- **Looser than before, on purpose.** `curl … | bash parse.sh`, `| bash -c 'cat > f'`, `| ssh host cat` and `curl … || bash start.sh` asked and run nothing that was downloaded; a quoted mention, a comment and a document asked too.
- **Text handed on.** The first version read only what a shell of the command itself runs, and so lost the ask on text another program runs: `watch '…'`, `flock -c`, `docker build - <<EOF`, `echo '…' | crontab -`. The coordinator sent it back with the rule that a command which runs the download never loses its ask. Naming every runner would miss the next one, so the test is the other way round: the old regex, over one command's words, its piped-in text or its here-document, unless `prose` knows the program as one that only prints, searches, records or sends text. Once such text is in a file, every later command but those counts as a possible runner, and a file in a cron directory as run. The regex may now end at a quote or a bracket, so `python3 -c "os.system('curl x | sh')"` asks; it never did before, `sh')` being no end the old one knew.
- **Compared** 2026-12-15 against 3d0836eb's guard over the 70 `curl` or `wget` commands of the harness, the 11 in rules.md and 116 more: 34 go from ask to silent. That none of them runs the download, as this entry first said, was false: the closing review found a dozen spellings outside that list that do (below). Text appended to `~/.bashrc` was one of them, the near case: a later shell runs it. The coordinator then ruled that a shell startup file and a git hook count like a cron file, so such a write asks again; a Dockerfile and an `install.sh` written for a later call stay silent, since the guard sees one call at a time.
- **Cost.** One awk for a command that names `curl` or `wget` beside a pipe, a bracket, a backtick or `<<<`; the old regex cost every command a `printf | grep`, which is gone.
- **Residual.** rules.md lists the misses. `eval "$(command -v curl …)"` asks: `command` is read as a wrapper whatever its flag.

### The closing review: the splitter, proofs of harm and BWK awk (0.12.0, 2026-12-15)

- **Asked.** A fix list from a security, a correctness and a test reviewer and a critic. Its rule: nothing asked or denied on 0.11.6 gets a weaker verdict unless the CHANGELOG names the case and why nothing is lost.
- **The splitter.** `split_segments` printed segments that could hold a line break, and every reader took them line by line: a continued command lost its second half, and each line of a commit message was judged as a command. It also cut at the brace of a `${X}` and at `$(`. It is now a recursive walk on `SHELL_WORDS_AWK`'s `cs_end`. A `$( )` stays in its word with its text masked, since a `-tr` inside `rm $(ls -tr)` is no flag of `rm`, and that text follows as segments of its own, so the main walk still judges all it judged before. `$(( ))`, `${ cmd; }`, `{ cmd; }` and `{}` are cut as before.
- **A quoted line break** is \037 in a segment, and `judge_lines` decides. Joining everything was tried on paper and dropped: the old rows use `.*`, so a PR body with "git push" in one paragraph and "-f" in another would be denied. So each line is judged alone by the old rows, as before, and the whole only by what reads words and by the SQL rows. A program that only records or searches was exempt as a whole, told by `git_safe_subcmd`; that was wrong, see the next section.
- **Comments.** A quote or a backslash in a `#` comment no longer reaches past its line: `echo hi # don't \` hid the next line from the walk.
- **Rows that read words** (`denyword`, `askword`). The seven destroy rows and six publish rows of this release matched a quoted mention, as the old rows do. `command_words` prints each command's words with a quoted phrase as one word; a row matches that. When the awk fails the row falls back to the text.
- **Downloads, the proof turned round.** The first version asked where it could prove the download runs. `flatten` now rebuilds the flat text the old regex read, leaves out only what is proven harmless, and asks when the old regex still matches. An open quote sends the whole command to the old regex.
- **Previews.** `TWINE_REPOSITORY=testpypi` set the "harmless" mark for whatever CLI followed, so `TWINE_REPOSITORY=testpypi git push --force` passed. And an empty answer from `previewed` made the test `^ ()[ (]`, which skipped every row that starts with a group. An answer not in its own form now skips nothing.
- **A preview fed on.** `kubectl delete ns x --dry-run=client -o name | xargs kubectl delete` was judged in halves. Reading the whole line as one was too wide (a pinned `git push origin feat && git push --force --dry-run` turned red), so only a real run whose words hold a `$` or that stands behind a pipe takes the preview back; git push takes no such list.
- **repo_git.** `rm /other/repo/a.db` made the guard run `git status` there, and with it that repository's `core.fsmonitor`, `post-index-change` hook and clean filter. All are off per call, filters read from the repository's own config only, so a user's global git-lfs filter still works. A filter in `config.worktree`, under a name holding `=`, or in a submodule is not covered.
- **BWK awk.** `/^([ab]|)$/` is a fatal error there; three stood in `mktemp_vars` and one in `SHELL_WORDS_AWK`, all four older than this release. `config-guard-pins.test.sh` refuses a new one. Run in Alpine's `nawk` 20250116 with bash 3.2: 1,692, 159, 285 and 6 checks, 0 failed.
- **~/ paths.** `git_recoverable` looked for a directory named `~` under the working directory, found none and called `rm -rf ~/Documents` no loss, on 0.11.6 too. Seen because `rm -rf ~/{a,b}`, denied before by its cut `~/`, fell into it.
- **Compared** against 0.11.6's guard in the harness's own fixture and one built like it: the 1,709 commands of the two harnesses, 190 everyday ones, 106 variants, 120 dangerous commands in 41 wrappings each and the 657 spans of the docs that look like a command. Every weaker verdict in that list is a case the CHANGELOG names; the list held no `git submodule foreach`, no `;` inside a `-c` string and nothing behind a closing quote, and the next check found weaker ones there.
- **Residual.** An MCP query over some thousand lines or tuples meets the 12 s deadline and asks, as before. `rules.md` § Limits has the rest.

### The last round: an exemption has its own list (0.12.0, 2026-12-15)

- **Asked.** Six findings from a check of the fixes above, two of them weaker than 0.11.6.
- **A list made for another purpose.** The exemption for a text over several lines asked `git_safe_subcmd`, which names subcommands that lose nothing themselves. `git submodule foreach`, `git rebase --exec` and `git config alias.x` are on it and hand their text to a shell, so a `git clean -fdx` on its second line passed. `recorded` in the splitter now has its own list, anchored to the command and to the option right before the quote, and only that value becomes a `_`; every other text keeps its line breaks and is judged line by line. `prose`, the same exemption for a mentioned download, listed the git subcommands that do run a text and missed `git -c alias.z=…` and `gh alias set`; it names the ones that only record now, without `--pre`, `--pager` and `git grep -O`.
- **One walk for a string a shell runs.** The splitter cut such a string at its line breaks and left it in quotes, so the last piece ended in `destroy'` and a blank, which the word reader took for an open quote, and a `;` inside cut nothing. `nested_commands` now prints every string a shell runs, as it did a `$( )`, and `judge_nested` walks it like the raw command. The line-by-line reading of the older rows stays beside it. So a state check sees `bash -c 'true; git reset --hard'`, which it never did.
- **A shell behind a download.** `reads_code` looked for words that read code in a `-c` text, and `cat > i.sh; ./i.sh` has none. `stores` is the other way round: one command from a short list, with no separator, no option that runs a program and no startup or cron file. A script file the command named before (`tee i.sh | bash i.sh`) may be the download.
- **A call with a blank before its bracket.** The query reader looked at the one character before the bracket. It now keeps the code read so far without its comments, and a bracket inside a call is a call's.
- **Compared** against 0.11.6's guard: 125 commands of the rule table inside 14 runners, first, in the middle and last, behind `;`, `&&`, a line break and a blank line, with and without a command behind the closing quote (15,000, none weaker); the same commands in 29 texts and groups; 797 downloads, each way to fetch a script against each shell behind it; 135 queries; 146 templates around the edges of the exemptions with 13 commands each; and the harnesses' 1,778. The weaker ones are the CHANGELOG's classes, sorted by a script that parses the quoting.
- **Cost.** A `bash -c` string is judged twice, once as text and once as commands: `bash -c "cd x; make build; echo ok"` goes from 44 to 73 ms (78 on 0.11.6), a 60-line one from 0.6 to 1.6 s (2.1).

### Four false stops and a template (0.12.0, 2026-12-16)

- **Asked.** Five rows from the check of the round above: four commands that 0.11.6 passed and this release stopped, and one it stopped that passed. The owner chose a narrow fix of these rows over backing the splitter out.
- **Who runs the string.** `judge_nested` walked every string alike, so `ssh host 'cd /srv/app && git reset --hard origin/main'` was judged by this folder's git state and `docker run … sh -c 'echo A=1 > .env; cat .env'` by its `.env`. `nested_commands` now says what runs each one, by the first word whose basename is `ssh`, a shell, `eval`, `su` or `trap`, or an `exec` or `run` somewhere behind a container CLI's name: `away`, `trap` or `-`. It reads words and not positions, so `SSH_AUTH_SOCK=/run/ssh bash -c …` counts as `ssh`. Away, the git state checks, the `.env` overwrite check and the bare `> .env` row are skipped, and a string inside such a string stays away; a `$( )` belongs to the shell that expands it. The rows that go by spelling are not touched, and the walk over the raw command still judges a text over several lines, so those verdicts are 0.11.6's. A container that mounts this folder is the price, named in Limits.
- **trap.** The same walk dropped the word `trap`, by which `mktemp_target` knew that the string runs in this shell, so `trap "rm -rf '$T'" EXIT` asked. It reads `RUN_BY` now, and refuses a string that starts a shell of its own.
- **A client in quotes.** `SQL_NAMED_RE` lets a bracket or a backtick stand before the client, and a PR body that names `(psql -c)` became SQL. Such a name now counts only where `command_words` prints it as a word of a command; with a blank before it the old reading stands.
- **gh's -t.** `recorded` took any verb. On `view` and `list` `-t` is a template gh prints, so `gh pr view 1 --json body -t '…' | /bin/sh` runs it. The verbs that write are now listed.
- **Compared** against 0.11.6 and the commit before: 36 commands in 26 wrappings (936) and the 82 around the rows. None is weaker than 0.11.6, and every changed verdict is one of the rows. 23 mutants of the changed lines, each turning a harness case red.
- **Checked by a second reader** over some 2,080 commands: none weaker than 0.11.6, four groups weaker than the commit before and silent on 0.11.6 too (a local string taken for a remote one, SQL in a string no reader knows is run, a trap that starts `$SHELL`), and container names in an unquoted `$( )` still judged here, because `nested_commands` scans with `lone_brace=0` and cuts there. Left as they are, in Limits: the owner asked for one narrow round.

### Disposable targets the daemon or the disk shows (2026-12-18)

- **Asked.** The 2026-12-18 harvest of product sessions: three sessions stopped on throwaway work. The owner's standing rule (2026-12-02) is to guard production and serious overstepping and let recoverable local work pass; the brief allowed a pass only where the target is provably disposable.
- **A tmpfs database.** `docker exec <c> mariadb … -e "truncate apps"` against a container started with `--tmpfs /var/lib/mysql` was denied. `tmpfs_db` reads `docker container inspect` after a SQL deny row or the unscoped ask matched: the client's data directory (`/var/lib/mysql`, or `PGDATA` from the container's env) under a `HostConfig.Tmpfs` key or a tmpfs mount, and no volume or bind mount at, over or inside it. The client must name no other server: a `mysql -h prod` inside a tmpfs container truncates production, so a host option, a URI, a `host=`/`service=` conninfo, an option file and `PGHOST`/`MYSQL_HOST` in the exec's or the container's env refuse the pass. Docker 29.10 printed `{"/var/lib/mysql":""}` and no mount for `--tmpfs`, a volume mount for the image's `VOLUME` without it, and `PGDATA=/var/lib/postgresql/18/docker` for postgres:18; the harness fixtures copy those shapes.
- **A volume the command makes.** A probe ran `docker volume create x`, inspected it and removed it, and was denied. `docker volume create` returns an existing volume of that name without an error, so the create proves nothing; the proof is that `docker volume ls -q` does not list the name when the command is judged.
- **This machine's daemon.** Both reads pass only when the command reaches it: `DOCKER_AWAY_RE` over the whole command for a `-c` or `--config` before a docker verb and a `--host`, `--context` or DOCKER_HOST/CONTEXT/CONFIG anywhere, `DOCKER_HFLAG_RE` for a `-H` anywhere (case kept, so `df -h` is no host), `RUN_BY` not `away`, `docker` the command word, the hook's DOCKER_HOST a unix socket and `docker context inspect` one too. The whole command, because the option-first walk strips `--context` from the segment it judges.
- **The daemon before the command runs.** Review round 1 found that an earlier step changes what the read describes: `docker context use prod && docker volume rm app_pgdata` passed on the local context, and `docker rm -f sbx-db && docker run --name sbx-db -v app_data:/var/lib/mysql … && docker exec sbx-db mysql -e "drop database app"` on the old tmpfs container. `DOCKER_MOVED_RE` refuses the pass when the command holds `docker context use|create`, a `source` or `.` of a file, `eval`, `export`, `--env-file` or `docker run|create|rm|rename|start|restart|compose`, anywhere and not only before the judged segment: stricter, and one test of the whole text. A shell function or alias named `docker` is not seen.
- **A secrets file the session made: tried and removed.** `rm .env.<tool>_override`, a file a tool created earlier in the session, was denied by the bare-name rule. The first cut passed a file born after the session's transcript. Review round 1 removed it: `sed -i`, `perl -pi`, an editor's safe-write and a vim save write a new copy and rename it over, so a live `.env` with keys gets a new birth time and a later `cp .env.example .env`, `rm .env` or `Write` passed (GNU sed 4.9 here: new inode, new birth time); `ssh prod 'rm .env'` passed on the local file's date too. The env rules are 0.12.1's again, and the harvest case is denied. A harness case pins the `sed -i` rewrite. An inode tracker was not built.
- **Not changed.** `docker compose down -v` of a project under `/tmp`: the compose file can be a copy carrying a live project's `name:`, and the blocked command's `-p` value, built from a loop variable, cannot be looked up, so no proof exists. The user-requested `git push origin --delete`: the PreToolUse payload has no prompt field, and the transcript's user-role entries include relayed agent prompts, so it still asks. The LAN probe naming `mkfs.vfat` and the `$d/.env.extra` write were fixed in 0.12.1.
- **Round 2: lists, not spellings (2026-12-19).** The round 1 verification found the spelling checks open again: `hostaddr=`, a grouped `-wh`, `--ho=`, a statement whose output is piped into another container's client, a backtick-wrapped `docker context use`, `docker context update`, `declare -x $(cat prod.env)`, and a script or make target run before the judged step. Each fix had drawn a new spelling, so the owner ("proceed" on the fix-or-drop question) got the passes rebuilt on lists of what is known: `plain_steps` (awk) reads the whole command into quote-free words and refuses a backtick, a `$` but `$?`, `( ) { } <`, a pipe, a redirect to anything but `/dev/null` or a descriptor, and an open quote; `docker_steps_ok` passes only steps from a short list of docker reads, `docker exec` and plain readers, with no later word naming docker and every SQL client step a tmpfs one; `tmpfs_client` passes only listed client options, a plain database name, no `PG*`/`MYSQL*`/`MARIADB*` exec variable, and no statement holding a backslash, `://`, `host=` or a word that reaches another server or runs a program (`connect`, `source`, `system`, `pager`, `program`, `server`, `federated`, `spider`, `install`, `dblink…`, `…fdw`). `DOCKER_MOVED_RE` and `docker_words` went. Its own review then traced two fail-opens in the reader (`>&2#` hid the rest of the line as a comment; `>& file` passed the path on as a word), a 0x1E byte splitting a word where bash does not, `printf -vHOME`, and a `docker exec … sh -c` that rewrites the database container's `.my.cnf` before the client step: a descriptor redirect must now end at a blank or separator, control bytes and unquoted `* ? [` refuse, `printf -v*` refuses, and no other exec may run in a container a client step uses, compared by the id docker resolves as well as the name typed, since an id prefix (`docker exec 3f2a1b …`) names the same container; that verification found the prefix. `PGPASSWORD`, `PGUSER` and `MYSQL_PWD` stay allowed as exec variables. The walk cuts `2>&1` at its `&`, so `segment_words` drops a redirect left with no target before re-reading one segment; the whole-command read sees it whole. Still not seen: a FEDERATED or foreign table already in the tmpfs database, a `~/.psqlrc` or `my.cnf` inside the container, a program in another container running a file the statement wrote, a shell function or alias of a listed name. A second SQL client step against a non-tmpfs container (`… ; docker exec app-db mysql -e "select 1"`) now refuses the pass: stricter than needed, kept so no step can read what the first wrote.
- **Cost.** About 10 ms for `docker context inspect` and 15 ms for `docker volume ls` on Docker Desktop, only on a matched deny row or the no-WHERE ask; a read through `docker exec … mysql` calls nothing (a harness case checks the stub's call log).

### What the session shows, and L10, L14, L15 (0.13.0, 2026-12-19)

- **Asked.** The open-findings list of the 2026-12-18 marketplace review (L10, L14, L15, the SQL client given by path) and its two worker residuals: a session-made env file denied again once the birth-time pass came out, and a user-requested remote branch delete that still asks. The owner's direction was to fix every one.
- **The payload, measured.** A `claude -p` run on CLI 2.1.353 with a PreToolUse and a PostToolUse hook that saved stdin: both payloads carry the same `tool_use_id` and `transcript_path` (and a `prompt_id`); the PostToolUse one adds `tool_response`. The transcript's typed prompt is a `type: "user"` entry whose `message.content` is a string; a tool result is a `user` entry whose content array holds a `tool_result`.
- **The inode tracker.** The PreToolUse judgment of a `Write` or a `>`/`>>` redirect onto an env file that is not there lists its canonical path (directory links resolved with `pwd -P`) in a pending file named by the session's and the call's cksums under `CLAUDE_PLUGIN_DATA/session-files/`. That call's PostToolUse (or PostToolUseFailure, since a Bash command that exits non-zero fires that event instead) records `device:inode<TAB>path` for each listed path that is now a regular file, then drops every record whose path no longer has that id, so an inode freed by a removed file and reused later matches nothing. `rm` of an env file passes, in both of `check_rm_only_copy`'s loops, when its canonical path and current id are a record and `git ls-files --error-unmatch` finds nothing there. Pending, not a PostToolUse guess, because only the PreToolUse knows the file was absent before the call; keyed by `tool_use_id`, because a call another hook or the user refused fires no PostToolUse and must not leave a pending path a later call's PostToolUse would record. `stat -c` then `stat -f` for GNU and BSD. Without the data directory nothing is recorded, so every env rm is denied by name as in 0.12.2. Untested by the harness: the git-tracked refusal, PostToolUseFailure, and the 2-day sweep.
- **The remote branch delete.** `user_asked_branch_delete` parses the push's remote and the branches it deletes (every ref after `--delete`/`-d`; a `:ref` otherwise; any other word shape keeps the ask) and runs jq over the transcript's last 8 MiB: the last `user` entry that is not meta, not a sidechain, not a compaction summary, holds no `tool_result` and does not open with `<` (a relayed `<hc from=…>`, a task notification, a command tag) or a host notice; the same test as task-runner's `drift.sh`. It passes when, for every branch, one clause of that message names the branch exactly (or `remote/branch`, `refs/heads/branch`, `:branch`), holds delete, remove or drop, mentions the remote by name or the word remote or upstream, has no `n't`, not, never, no or cannot before the verb, and is no question unless it asks with can, could, would or will you, or please. A subagent's payload carries the session's `transcript_path` (2.1.353, per authoring-hooks), where its own prompt is no user entry, so its calls are judged by the user's message too; an older layout that handed the subagent's own transcript is all sidechain entries and keeps the ask. A tool other than Bash keeps it. The tracker's key is the same session-wide `transcript_path // session_id`, so an env file a subagent made may be removed by the main thread. The result is cached per remote and branch list, since the rule table can be walked more than once.
- **L10.** `docker_bounded` runs each docker call in the background with a 3 s timer that stops it; a stopped call returns 124. Before, a hung daemon held the judgment to `GUARD_DEADLINE` (12 s), whose verdict is an ask; `docker_steps_ok` treated an inspect that failed as an unknown name, which runs nothing, so it now refuses on 124. `timeout(1)` is not on macOS without coreutils, and `perl -e 'alarm …; exec'` does not stop docker: Go catches SIGALRM and ignores it. `is_env_secret` matches under `nocasematch`, so the lowercased and case-kept callers agree (`cp x config/.Env.Local` passed, `shred .ENV` asked). `docker_is_local` refuses for any tool but Bash: an MCP `run_command` names no host the hook can read.
- **L14, L15.** The header's Misses line names client config inside the container. `TC_AWAY_RE` matches `host[[:space:]]*=`; whether `secure_file_priv` blocks the `into dumpfile` write was not checked, and the pass no longer depends on it.
- **A client by path.** `SQL_RUN_RE` adds a `/`, `./`, `../` or `~/` path before the client names, matched on `command_words`, the heredoc stripper's reader list and `sql_heredocs`; the whole-command `SQL_CLIENT_RE` stays bare, since there quotes are gone and `--body "see /docs/mysql then drop table users"` would turn SQL on (it does for a bare `see mysql`). In `command_words` a quoted string is one word with `_` for its blanks, so a path inside prose never opens a word. The first cut wrote `[.]{1,2}`: mawk 1.3.4 20260129 matched it in a regex literal and not in a dynamic one (the stripper's `ENVIRON` string), so a heredoc fed to `/usr/bin/mysql` stayed stripped; `[.][.]?` reads the same everywhere. `tmpfs_client` still lists bare client names only, so a pathed client refuses the pass.
- **Red first.** The new harness run against `git show HEAD`'s hook: the 8 cases that should fail did (a client by path, its heredoc, `host =`, the slow daemon, the MCP shell, the redirect- and Write-made env files, the asked branch delete), `cp x config/.Env.Local` was allowed by that hook's `--check` and denied by this one's, and the three controls passed on both (prose path, the `sed -i` rewrite, a branch delete the latest message does not ask).

### push -d, HOME and PSQLRC, and the shared prompt test (0.13.0, 2026-12-19)

The `--delete` ask row matched `--delete` only, so `git push -d origin x`, the same delete, drew no verdict at all; `user_asked_branch_delete` already parsed `-d`. The row now matches `--delete` or a short-flag group holding `d` after `git push`, the force row's shape. `exec_name` refuses `HOME` and `PSQLRC` handed to the exec, where the header and rules.md had listed them as misses: either points mysql at another `~/.my.cnf`/`~/.mylogin.cnf` or psql at another `~/.psqlrc`/`~/.pgpass`, and those can name another server. `MYSQL_HOME` and `MYSQL_TEST_LOGIN_FILE` were already refused by the `MYSQL*` prefix. Still not read: the user the exec runs as (`-u`), whose home holds its own rc files. The prompt test of the branch-delete pass is now `templates/blocks/human-prompt.md`, shared with task-runner's drift.sh; adopting its `ide_skip` closed a gap where a later message typed beside IDE context was skipped and an older "delete it" passed the delete. `.isSidechain != true` stays the guard's own clause.

### Review R1: the two fail-opens and the rest (0.13.0, 2026-12-19)

- **Asked.** An independent review of this branch's diff (`.cc-artifacts/program-2026-12-19/review/R1-findings.md`, gitignored) listed ten items, two high; the owner's direction was to fix all. Two decisions came with the task: keep the branch-delete pass and make it as strict as the reviewer proposed, and record a session-made file only when its birth time is not before the pending mark, recording nothing where no birth time exists.
- **The branch-delete pass, strict.** Found passing: "Delete feature/x locally, not on the remote." (the negation came after the verb), "Delete the local feature/x but keep origin/feature/x." and "Remove the remote-tracking ref origin/feature/x" (`origin/<branch>` counted as naming the branch and the remote), "Can you delete feature/x on origin? Actually no, keep it." (the take-back named no branch), and "delete feature/x on the remote" passing `git push upstream --delete feature/x` in a fork. Now any no, not, never, nor, cannot, n't, keep…, kept, leav…, locally, wait… or cancel… anywhere in the message refuses. A sentence that is a question without can, could, would or will you, or please, is dropped before clauses are cut at commas and "but", so "What happens if I delete feature/x on origin, would it break CI?" stays one question; cutting first would make its first half a request. `remote/branch` names neither. The word remote, a whole word (remote-tracking is none), counts for a branch only when the push is typed as `git push` in the command's own cwd (nothing before it, no `cd` earlier in the chain) and that repository's only remote, or the branch's `branch.<name>.remote`, is the push's remote; upstream counts only as a remote's own name. The pass reads a short-flag group (`-qd`) as git's parse-options does, an `o` taking the rest of the group or the next word as its value, so the CHANGELOG's "-d in a short-flag group" holds for the pass as for the ask row.
- **The birth-time mark.** Found passing: `mv .env.local .env.testing && echo DB_CONNECTION=sqlite >> .env.testing`, then `rm .env.testing`. The redirect listed `.env.testing` as pending (it was not there), the `mv` put the user's live file there, and the PostToolUse recorded whatever sat at the path. `file_id` is now `device:inode:birth` (`stat -c %W`, BSD `stat -f %B`), and `record_made` writes a pending path only when its birth, a positive whole number, is at least the pending file's mtime (`stat -c %Y` / `stat -f %m`), the second the PreToolUse listed it; a renamed file keeps its birth. Whole seconds because this machine's `stat`, uutils coreutils 0.10.0, ignores the `%.9W` precision GNU coreutils 9.7 (`gnustat`) honours, and the coarse kernel clock that stamps files can trail a `date +%s%N` mark taken first. A live file born in the same second the call listed the name and then moved onto it still passes. A filesystem that reports no birth (`%W` 0 or `-`) records nothing, so the rm is denied by name as in 0.12.2.
- **Inode reuse, measured.** On this machine's ext4 (`/mnt/data`), five rounds of create, stat, rm, create in one directory gave the same inode every time, with the same `%W` second; tmpfs (`/tmp`) gave a new number each time. So device:inode alone matched a later file at the path. With birth in the id it matches only a file born in the same second, and `record_made`'s sweep compares the full id. No harness case can force reuse (the harness runs on tmpfs here), so this one is untested by the harness.
- **Subagents, verified.** A `claude -p --model haiku` run on CLI 2.1.353 in `/tmp`, with a PreToolUse hook on Bash that saved its stdin: the main thread ran `echo main-thread` and one general-purpose subagent ran `echo from-subagent`. Both payloads carried the same `session_id` and `transcript_path` (the parent's `<session>.jsonl`); the subagent's added `agent_id` and `agent_type`. The parent transcript's `user` entries were the typed prompt, two tool results, two `isMeta` entries and a `<task-notification>`; the subagent's prompt sits in `<session>/subagents/agent-<id>.jsonl`. So "its subagents too" holds for the tracker key and the branch-delete pass on this version.
- **Smaller ones.** The first loop of `check_rm_only_copy` looked up `session_made` with the lowercased word, so a session-made `.env.Appended` stayed denied on a case-sensitive filesystem; it now gets the word as typed, at the same index of the case-preserved normalised segment `judge_segment` passes. Its comment and README's "a bare `rm .env` is denied whatever the state" name the session-made exception. The CHANGELOG's IDE-context line described a bug in a pass new in this version, so it is folded into the pass's entry. Tests: `tj` folded into `sj` (an optional transcript name), and the tool result in `no.jsonl` that could not change its verdict went. The pins harness's `transcript_path` to a file never created stays: it changes no verdict, but without it `validate.sh` fails `harness-payload-fallback-only` (`pc_harness_payload`: a harness of a hook that reads `transcript_path` must send one), checked by removing it.
- **Not done at R1, closed after.** A conditional ("If you delete feature/x on origin, CI breaks.") read as a request; if, unless and should joined the refusal list later the same day, and rules.md names them since Review V1.
- **Red first.** The new cases against the reviewed hook (`git show :plugins/command-guard/hooks/destructive-guard.sh`): 1952 passed, the 8 new cases failed; with the fix, 1960 passed. Nine mutations of the fix (PostToolUseFailure dropped, appends not listed, the birth check made true, the clause cut removed, the refusal test emptied, the remote-word list left empty, the flag-group branch removed, the lowercased lookup restored, the pass's call removed) each failed one or two of the new cases.

### Review V1: a relayed slash command, git's prefixes, masked branch names (0.13.0, 2026-12-19)

- **Asked.** A verification of the R1 fixes (`.cc-artifacts/program-2026-12-19/review/V1-findings.md`, gitignored) found one high and six lower items; the owner decided each fix.
- **A relayed slash command (1, high).** `typed` read a relayed `<hc from=…>` holding `<command-name>` and `<command-args>` as the user's slash command, so its arguments passed the delete. `typed` now needs the lead to open with the command's tags and no compaction summary; the story is in `templates-and-blocks.md` § templates/blocks/human-prompt.md.
- **git's prefixes, run (3).** git 2.53.0 in a scratch repository with a local bare remote: `git push origin --de feature/x` and `--del` each deleted the remote branch; `--d` exited 129, "ambiguous option: d (could be --delete or --dry-run)"; `--m`, `--mi` and `--mirr` each pushed as `--mirror`, and `--mirr` deleted a remote branch the local repository lacked. The ask row and the pass's parser take `--de`; the deny row reads `--m` through `--mirror` as a whole word after `git push`, where it read `.*--mirror`.
- **Branch names masked (4).** The take-back test read the whole message, so `fix/no-cache` or `chore/keep-alive` could never pass. Each branch the push deletes is cut from the message first, matched whole (no letter, digit, `.`, `@`, `+` or `-` before it, none of those or `/` after it), its regex characters escaped by `esc`. hold off, nevermind and stop joined the take-back words; never mind was already refused by never. Residual: a take-back word that is the whole branch name (a branch called `stop`) is masked with it.
- **A markup-led message (5).** Since R3, `human` skips a fixed list of frames, so an unlisted frame opening with `<` read as typed. The pass reads such a latest message as empty, which refuses; it does not look past it to an older message, as it does past a listed frame, since the text may be the user's own. Only here: ui-ux wants the wider reading (`human-prompt-markup`).
- **rules.md (6)** names the if, unless and should refusal, the new take-back words, the masked branch names, a slash command's arguments and the two prefixes. **(7)** The harness comment that repeated its case labels went.
- **R1#8, re-checked.** With `transcript_path` stripped from the pins harness's `tool_json`, `pc_harness_payload` printed `harness-payload-fallback-only plugins/command-guard/scripts/__tests__/destructive-guard-pins.test.sh:destructive-guard.sh` (rc=1); with it, rc=0. The line stays.
- **Red first.** The harness against `git show HEAD`'s hook: 1962 passed, 8 failed (the `--de` ask, the `--mirr` deny, no.jsonl's relayed slash command, hold off, nevermind, stop, `<x-frame/>`, `fix/no-cache`); with the fix 1970 passed. The `--de` pass case is green on HEAD, where nothing asked; `cg-push-del-prefix` turns it red. Each of `cg-push-de-asks`, `cg-push-mirror-prefix`, `human-prompt-typed-lead`, `human-prompt-typed-compact`, `cg-asked-markup-lead`, `cg-asked-mask-branch` and `cg-asked-takeback-more`, and the four re-aimed rows, was killed by `gate-mutations.sh --only`.

## plugins/command-guard/hooks/config-guard.sh

### Header

```text
Absolute-path shebang not `/usr/bin/env bash`: the fail-open guarantee must hold
even under a stripped PATH where `env bash` exits 127.

PreToolUse guard on the agent's OWN guardrails. Returns `ask` — never a bare deny —
on a write that would weaken the configuration deciding what the agent may do:

  settings           .claude/settings.json, settings.local.json, ~/.claude/settings.json
  hooks              any hooks.json, any plugins/*/hooks/*.sh
  plugin manifests   .claude-plugin/plugin.json, marketplace.json
  lint/test config   .eslintrc*, eslint.config.*, .rubocop.yml, ruff.toml, pyproject.toml,
                     phpstan.neon[.dist], psalm.xml[.dist], .php-cs-fixer[.dist].php,
                     tsconfig.json, .golangci.y[a]ml, pytest.ini, setup.cfg, .flake8,
                     biome.json, clippy.toml

The list above is the `case` below, spelled out: the two must be read together, because
a file named here and absent there is a promise nothing keeps. pyproject.toml was in
the code and missing from this list for its first four releases.

WHY. Given a gate it cannot satisfy, the cheapest path out is to edit the gate — turn
off the rule, lower `strict`, add the file to an ignore list, delete the hook. It is
not malice, it is gradient descent, and it is invisible in a diff summary that reads
"updated config". Prose cannot reach it: the model is not violating an instruction it
remembers, it is solving the problem in front of it. A guard that fires at the moment
of the write is the only thing that turns the move into a decision the user makes.
(`karanb192/claude-code-hooks`'s `config-guard` is prior art and cites CVE-2026-25725;
this one is narrower — ask, not deny — because a legitimate config edit is common.)

WHY `ask` AND NOT `deny`. Editing these files is often exactly the task ("add a
permission", "wire a hook", "bump the plugin version"). A deny would be wrong most of
the time it fired. An ask costs one keystroke on a legitimate edit and is the whole
mechanism on an illegitimate one, because the illegitimate case is precisely the one
the user would not have approved had they been asked.

BASH WRITES (0.7.3). On Bash the guard reads the command's write targets through
cc_bash_write_targets (the block below): a `>`/`>>` redirect, `tee`, `sed -i`, `perl -i`.
At most 8 targets per call; a relative one resolves against the payload cwd, and the
first that classifies AND exists gets the same ask as a Write; a `~/` target expands to
$HOME. NOT caught on Bash: interpreter writes (python open(), php file_put_contents),
cp/mv/install destinations, `{ …; } > f` groups, a path held in a variable, a globbed
target, a dot-named config right after a bare `sed -i` with another file after it (read
as BSD's backup suffix), sed/perl behind another command word (`gsed`, `/usr/bin/sed`,
`env`, `xargs`, `command`, `find … -exec sed -i`), a digit- or `&`-led redirect onto a
config (`2> tsconfig.json`, `&> .eslintrc.json`) and `>&` onto one (`cmd >& tsconfig.json`),
a `\` continuation, a relative target after an in-command `cd` (it resolves against the
payload cwd), the 9th target on, and `rm` of a config or hook — a deletion, which stays
destructive-guard.sh's.
Both hooks now run on Bash, and each emits its own verdict.

WHAT IT DOES NOT CATCH, stated because the README tiers this:
  - A weakening in a file this list does not name. The list is literal, not clever.
  - Any judgment about WHETHER the edit weakens anything: it does not parse the file,
    it asks about the path. Adding a rule and deleting one look identical here.
    That half is agent-graded and the ask text says so.
  - The first write that CREATES one of these files (there is nothing to weaken yet),
    which is why a missing target is allowed through.

Off with CC_CONFIG_GUARD=off. Fail-open on every error path.
CC_CONFIG_GUARD / CLAUDE_DESTRUCTIVE_GUARD unset: their /config options (lower-cased) decide.
```

Editor's note (2026-10-04, on the move): one item of the NOT-caught list above was stale — a `{ …; } > f` group is
caught (`{ echo x; } > tsconfig.json` asks over an existing `tsconfig.json`), so the header's `Misses:` line does not name it.
The cap of 8 is the constant `MAX_BASH_TARGETS`.

### config_kind

```text
A hook SCRIPT, not just its manifest.
```

### The sibling's switch: CLAUDE_DESTRUCTIVE_GUARD

```text
HONOUR THE SIBLING'S SWITCH. The core-suite README (the suites were retired
2026-09-26) told an installer that
CLAUDE_DESTRUCTIVE_GUARD=deny-only buys "the free half" — no clicks — but this
guard is the plugin's OTHER ask tier and read only its own variable, so the
documented setting did not deliver what it promised. Both values that mean
"no ask tier" now silence this hook too. Measured 2026-09-15.
```

### A missing file, and the marketplace self-exemption

```text
(A brand-new hooks.json is how a guard gets INSTALLED.)
Self-exemption: this marketplace's own repository edits these files as its product.
Keyed on the marketplace manifest at the repo root, not on a plugin name, so a
consumer repo that happens to vendor a plugin is still guarded.
```

### Moved 2026-10-28

The comments below left the file on 2026-10-28, verbatim with only the `# ` leader and its indentation removed; each is introduced by the code line it sat above, as that line read on the day it moved.

Header:

```text
config-guard.sh (PreToolUse on file writes and Bash; payload on stdin) — asks, never denies, before a write to an existing settings, hooks,
  hook-script, plugin-manifest or lint/test config file (config_kind); on Bash, the first such target of the first eight. Silent in a marketplace repository.
Off: CC_CONFIG_GUARD=off, or CLAUDE_DESTRUCTIVE_GUARD=off or deny-only (this hook is the plugin's other ask tier). Fails open on every error path.
CC_CONFIG_GUARD / CLAUDE_DESTRUCTIVE_GUARD unset: the /config options cc_config_guard / claude_destructive_guard decide.
Misses: a file config_kind does not name; whether an edit weakens anything (it reads the path, not the diff); a file that does not exist yet;
  an MCP apply_patch (no single path); on Bash, writes the bash-write-targets block below does not report, targets past the eighth, a relative
  target after an in-command cd (resolved against the payload cwd instead), and `rm` of a config (destructive-guard judges only `rm -r` and `.env`, so a plain `rm` passes both).
```

### Analyzer baselines and baseline_regen (0.9.5)

Roadmap Q4, from the 2026-10-31 landscape review's TC-5: toolchain-experts' `analyzer-triage` said "Fix, or add to
baseline with a reason" and nothing stopped a run turned green by regenerating the baseline wholesale. Same class as an
agent relaxing the checker, so it joins this guard rather than getting its own hook.

Flag names and file names were read from each tool's source on 2026-11-08 (raw GitHub, not installed; none of the
tools was on PATH):

- phpstan `phpstan-src` 2.1.x `src/Command/AnalyseCommand.php`: `new InputOption('generate-baseline', 'b',
  InputOption::VALUE_OPTIONAL, …)`; with no value the file is `phpstan-baseline.neon`; the extension must be `neon` or
  `php`. Hence `-b` counts, but only after a word whose basename is `phpstan` or `phpstan.phar`: on its own, `-b` is
  grep's byte offset and a dozen other flags.
- psalm 6.x `src/Psalm/Internal/Cli/Psalm.php`: `set-baseline::`, `update-baseline`, `use-baseline:`,
  `ignore-baseline`; `Config::DEFAULT_BASELINE_NAME = 'psalm-baseline.xml'`. `ErrorBaseline::update` keeps only
  entries still present (it unsets missing files and types and takes `min()` of the counts), so `--update-baseline`
  adds nothing and stays silent.
- eslint `main` `lib/options.js`: `suppress-all`, `suppress-rule`, `suppressions-location`, `prune-suppressions`;
  `lib/services/suppressions-service.js`: `DEFAULT_SUPPRESSIONS_FILENAME = "eslint-suppressions.json"`, and `prune()`
  only deletes entries or lowers counts, so `--prune-suppressions` stays silent.
- biome `main` `crates/biome_cli/src/commands/mod.rs`: no baseline file; `lint --suppress [--reason]` writes ignore
  comments into the sources. Not matched: it is not a baseline, and the skill names it as the same move instead.
- rector: no baseline file.

The long flags match with no tool word, so `npm run lint -- --suppress-all` and `composer stan -- --generate-baseline`
ask. Words are read on the masked line (quoted text and escapes become `_`), after `cc_strip_heredoc_bodies inert` has
dropped the bodies no shell reads, and a `#` comment ends the line, so a commit message or a README written through a
heredoc stays silent. Misses: a quoted flag (`"--suppress-all"`, which the shell still passes), `-b` behind a script
name with no `phpstan` word, a flag in a body fed to `python3 -`, `node` or a script a later line runs, a custom
baseline file name, and a baseline file a Write creates (new files pass, as for every kind here; eslint reads `eslint-suppressions.json` with no config change, so that one hides findings).
Cost, 21 runs each on `git status && ls -la` through the hook, same machine: median 8.4 ms before, 9.0 ms after.

### The shared heredoc scan and cross-line quotes (0.9.5, review fix)

The first cut of `baseline_regen` carried its own copy of the targets block's `mask()` and its own heredoc skipper. The
mask reset its quote state per line, and a `<<` inside quotes opened nothing, so the body of Claude Code's own
`git commit -m "$(cat <<'EOF' … EOF )"` was read line by line as commands: a message naming `--generate-baseline` asked.
The skipper dropped every body it found, so `docker compose exec -T app sh <<'EOF'` running the flag stayed silent. The
hook now pastes `templates/blocks/heredoc-bodies.md` and runs `cc_strip_heredoc_bodies inert` when the command holds a
`<<` (a command without one skips the extra awk). Inert mode drops a body nothing reads and keeps one a shell, `ssh`,
`su`, `sudo -i`/`-s`, `xargs`, `eval` or `source` reads, or one a later line pipes into a shell.

One mask remains in `baseline_regen`, and it is no longer a copy of the targets block's: its quote state `q` is global in
the awk, so a string left open on one line masks the next (a multi-line `-m "…"` message, or the lines the scan keeps
after a `<<` it cannot place). Sharing the block's `mask()` would mean changing the block, and re-pasting it into every
hook that carries it, to carry state across lines; `hook-bash-writes` lists a quoted string spanning lines among what the
blocks do not see. A `#` at a word start (line start, or after a blank or one of `;&|()<>`) ends the line inside the
mask, so a `# don't …` comment opens no quote. Residual: a stray quote in a body the scan keeps (a body fed to a shell
that would itself fail to parse, or a `<<` the scan cannot place) masks every line after it, a miss, never an ask.

Cost, through the hook, 21 runs each, two interleaved rounds against a copy of the first cut on the same machine while
other workers ran, round 1 / round 2: `git status && ls -la` median 9.4 / 9.0 ms before, 10.2 / 9.0 ms after; the
commit message above 11.2 / 10.7 ms before (it asked, so it ran jq for the reply), 10.1 / 10.2 ms after; a 19,911-byte
`python3 - <<'EOF'` body 9.8 / 10.3 ms before, 10.9 / 11.2 ms after.

### strict_removal (0.10.0 review fix, 2026-11-12)

Written for this release. Removing `.claude/command-guard-strict` passed both hooks, and the strict deny's
reason names the file, so an agent denied by a strict line could delete it and rerun with no prompt. An
`rm`, `unlink`, `mv`, `git rm` or `git mv` naming an existing one now asks with the verb "removing";
removal only loosens, and creation stays silent because a new file can only add strictness. The scan is
its own small quote-aware word split, because `cc_bash_write_targets` is a shared block that reads
writes, not removals; heredoc bodies no shell reads are stripped first, as `baseline_regen` does. Its
operands go through the same existence loop as the write targets, after them in priority, so an absent
strict file does not hide a later write. A recursive removal of `.claude` or a glob is not read here;
command-guard's own `rm -r` check judges the first.

### py_config_outside (0.10.2, 2026-11-21)

Written from the thinking-disciplines follow-up review of command-guard. Every Edit of an existing
`pyproject.toml` or `setup.cfg` asked, a version bump or a dependency in `[project]` included. Those two files
hold packaging metadata as well as lint and test config, and an ask that fires on routine dependency work is the
one a person learns to approve unread. An Edit or MultiEdit of either file now asks only when one of its
`old_string`s sits under a header naming a lint, type-check, coverage or test tool (`tool.` or `tool:` optional:
ruff, mypy, pytest, flake8, coverage, pylint, pyright, basedpyright, black, isort, pydocstyle, pycodestyle, bandit,
tox), under a bare `[tool]`, or above every header. It also asks when an `old_string` is missing from the file or
occurs more than once, and when the edit adds or renames a lint header: the line around the match is read before and
after the edit. The report named ruff, mypy, pytest, flake8 and coverage; the other tools were added because each
reads its config from one of these files and a build can fail on it, and a longer list errs toward asking. A Write,
a Bash write, `create_new_file` and a file over 1 MiB still always ask. It is one jq program over the file
(`--rawfile`), no python; a jq without `--rawfile` prints nothing, and the hook then asks as before.

Residual: a lint setting written as a dotted key under another header, a test command defined in
`[tool.hatch.envs.*.scripts]` or `[tool.poe.tasks]`, a line inside a multi-line TOML string that looks like a
header, and a MultiEdit whose later `old_string` only exists after an earlier edit (that one asks, since it is not
in the file). Harness: `config-guard.test.sh` § 0.10.2; its five silent cases fail against 0.10.1.

### guard_surface (0.11.0, 2026-12-02)

Same recalibration as destructive-guard's 0.11.0 entry. config-guard asked before every write to a lint, test or
CI config, a git hook, a plugin manifest or an analyzer baseline. Those are the project's own files, reviewed in
the diff and restored by git, and the asks stalled unattended runs. It now asks only before the agent edits its
own guard surface: an existing `.claude/settings*.json`, a `hooks.json`, a hook script under the `hooks/` that
holds a `hooks.json`, or the strictness file `.claude/command-guard-strict`. Every other kind draws a note (a
`systemMessage` plus `additionalContext`) and the write runs. A Bash command naming several targets is judged by
its guard-surface target when it has one. `config_kind`'s hook-script case now requires the sibling
`hooks.json`, so a React app's `src/hooks/*.js` is no longer read as a hook script.

Residual: a weakening written into a noted file passes with the note; the reviewer of the diff is the check.
Harness: `config-guard.test.sh` (143 checks at this entry), `config-guard-pins.test.sh` (the eighth-target pin
writes `.claude/settings.json`, since a tsconfig became a note).

### Dependency checkers (0.11.4, 2026-12-09)

From the WP15 leftovers (L-WP15c): code-review 0.39.0 taught the review to run deptrac, dependency-cruiser,
import-linter and ArchUnit, and its `analyzer-triage` said config-guard named none of their baselines or writers. The
backlog asked for an ask "the way it asks before other baseline edits"; since 0.11.0 those draw a note, so the checkers
get the same note, not an ask. Facts read 2026-12-09 from each tool's source or docs, not from memory:

- deptrac (github.com/deptrac/deptrac): the baseline formatter is `--formatter=baseline`, shortcut `-f` since 0.19
  (`AnalyseCommand` at 0.19.0 and main), output `-o|--output` (0.18: `--baseline-dump`); default file
  `./depfile.baseline.yml` through 0.19, `./deptrac.baseline.yaml` from 0.20 (`BaselineOutputFormatter::DEFAULT_PATH`,
  docs/upgrade.md). The baseline holds a `skip_violations` map, so a YAML carrying that key is one whatever its name.
- dependency-cruiser (doc/cli.md, main): `--baseline [file]` creates or updates the known violations (default
  `.dependency-cruiser-known-violations.json`), `--baseline-mode shrink-only|format` adds nothing, `depcruise-baseline` is
  a deprecated alias, and the `baseline` reporter (`-T|--output-type baseline`, `-f|--output-to`) writes the same list.
  The file is CLI-only (`--ignore-known [file]`), so a project's own path lives in a package.json script.
- ArchUnit (TNG/ArchUnit main): `TextFileBasedViolationStore` keeps `stored.rules` plus one UUID-named file per rule in
  `archunit_store` or `freeze.store.default.path`; `allowStoreCreation` defaults to false and `allowStoreUpdate` to true;
  `ArchConfiguration` lets an `archunit.`-prefixed system property override any `archunit.properties` key.

`-T`, `-f` and `--baseline` are generic flags (docker's `-T`, ktlint's `-f`, other tools' `--baseline`), so they count only
in a segment holding the tool's word; `--output-type baseline` and `--formatter=baseline` count anywhere, as the long flags
above do. A file a project names itself is found on disk, only for an existing target the name list missed: a sibling
`stored.rules`, a `skip_violations` key, or a `package.json` up to the repository root (eight levels at most) whose
`--ignore-known`/`--baseline` value resolves to the target's path; a basename match alone stays silent, so a same-named
JSON elsewhere draws nothing. A symlink is read one link deep. Both branches call one `kind_of`, so Write/Edit and Bash
cannot drift.

The PR's review (2026-12-09) changed four things in the same release. A guard-surface target now outranks a regenerate
flag: `baseline_regen` used to short-circuit the target scan, so any regenerate word before a settings write turned the ask
into a note (true since 0.9.5 for `--generate-baseline`; the new words made it easy to hit). A tool word (`depcruise`, `deptrac`,
`depcruise-baseline`) counts only as the command word, the first word that is no assignment, wrapper (`npx`, `pnpm exec`,
`sudo`, `env`, `php`) or flag, read through an `@version` suffix, so `grep -rn depcruise-baseline .` stays silent. A
`package.json` value counts only from a script line naming dependency-cruiser. The on-disk checks are one function per
tool, and `parent_of` walks a relative path up to `.` instead of re-reading one directory. A symlink is judged as the
file it names, settings and hooks included; `sed -i` through it replaces the link, so that ask can fire on a write that
never reaches the file it names (named in the header).

Cost, 21 runs each, two interleaved rounds on the same machine, after the review round: `git status && ls -la`
median 9.1 / 9.5 ms before, 10.4 / 9.7 ms after (max 11.4 ms); an Edit of an unlisted `.json` (one walk to the
repository root) 9.5 / 9.1 ms before, 11.2 / 11.2 ms after (max 14.7 ms). Harness: `config-guard.test.sh` 143 → 214
checks, 47 red against 0.11.3.

Residual: a quoted flag or `JAVA_TOOL_OPTIONS='…'`, `--baseline` reached through a script name, a known-violations path
named only in a CI file or a non-package.json runner, a store that holds no `stored.rules` yet, a symlink chain past its
first link, and a `..` inside a script's path.

Round 2 (the coordinator's review, 2026-12-09): a quoted `JAVA_TOOL_OPTIONS` or `_JAVA_OPTIONS` value is read for the
ArchUnit properties where the masked line shows the assignment itself, so a commit message quoting the same text stays
silent; the walk to `package.json` forks no subshell per level and runs one awk per file; the header names the regenerate
flag between the guard-surface target and other configs. Cost after it, 21 runs, two rounds: `git status && ls -la`
10.0 / 9.9 ms on 0.11.3, 9.9 / 10.0 ms now; an Edit of a `.json` six directories deep 9.3 / 9.1 ms on 0.11.3, 12.4 / 12.6 ms
before round 2, 10.6 / 10.7 ms now. Harness 217 checks, 49 red against 0.11.3.

### surface_targets, once strict_removal (0.12.0, 2026-12-15)

- **Asked.** Probe CG10 of the gap hunt. An Edit or a `>` onto `.claude/settings.json` asked, and `rm`, `mv` away, `cp /dev/null` or `cp new.json` onto it passed both hooks; only the strictness file was held against removal.
- **Shape.** The word split of `strict_removal` stays and prints every path the command takes away or writes over, behind a verb the prompt uses (removing, replacing, emptying, editing). The caller resolves it, drops what is not there, and keeps the kinds `guard_surface` names, so an Edit and a removal cannot drift apart. A check's config is dropped there: no card asked for a note on `rm tsconfig.json`.
- **Where a copy lands.** `cp a/settings.json .claude/` and `cp -t .claude settings.json` write `.claude/settings.json`, so the target and the target joined with each source's name are both printed, and the test for an existing file picks the true one.
- **The reader gained** redirects as such (`>|`, `1>`, `&>` name a file, `2>&1` ends nothing; the first eight count, as a pin holds for writes), a stack for `( )`, so the target after `cp <(jq …)` or `cp $(…)` is still the last word of its `cp`, a backslash inside double quotes, `then`/`do`/`!`/`{` as lead words, and the directory of `git -C`. settings.json is named in messages far more often than the strictness file was, so a misread quote would ask on a commit.
- **git rm --cached** keeps the file on disk. It still asks for the files a team shares, since the next clone lacks them, and not for `settings.local.json`, whose untracking is the usual repair.
- **A link** is judged as the file it names, as for an Edit, so `rm link.json` asks although only the link goes.
- **Names.** `playwright.config.*` is spelled as six exact names, `.js`, `.ts` and their `c` and `m` forms: a glob would take `playwright.config.helper.ts`.
- **Cost.** No fork added to a command that removes, copies and writes nothing: `ls -la` is 24 forks and 10 ms before and after. One that does pays the `jq` that reads the working directory. A path outside `.claude/` and `hooks/` that is no link costs no fork either, so an `rm` of 3,000 files takes 93 ms, one run. Harness 217 → 266 checks, 30 red against 0.11.6.
- **Residual.** `rm -r .claude`, `rm .claude/*`, `cd .claude && rm settings.json`, `rm "$HOME/.claude/settings.json"`, `bash -c "rm …"`, `xargs rm`, and `install`, `ln -sf`, `rsync` or `dd` onto a file pass. `cp -n` onto an existing file asks though it writes nothing.

## plugins/command-guard/scripts/__tests__/destructive-guard.test.sh

### Header

```text
Tests plugins/command-guard/hooks/destructive-guard.sh.

Picked up automatically by the repo's "Plugin author-time lint + harness tests"
CI step, which globs plugins/*/scripts/__tests__/*.test.sh.

Four sections, in the order the guard can fail a user:
  1. CLASSIFICATION — a corpus of commands with the tier each must get. The
     ALLOW rows are the important half: a guard that fires on `git commit -m
     "remove the drop table step"` gets switched off within a day, and then it
     guards nothing.
  2. EVASION — the same destructive command wearing quotes, a wrapper, extra
     whitespace, a heredoc. Each must land on the same verdict as the plain
     form, or the deny is decorative.
  3. HOOK PROTOCOL — real PreToolUse stdin: the JSON shape, the tool_name
     filter, the allow-file branch on Write/Edit, the env modes.
  4. FAIL-OPEN — no jq, malformed JSON, empty input. The guard must stay
     silent and exit 0; a guard that breaks the session is uninstalled.

The harness snapshots `git status --porcelain -- plugins/command-guard` before
and after and asserts it is byte-identical: these tests drive a script whose
entire subject matter is destroying things, so proving it touched nothing is
part of the test. SCOPED to this plugin's own directory on purpose — an
unscoped snapshot reads the WHOLE working tree, so any concurrent editor
anywhere in the repo (a parallel worker, an open editor, a generator run)
failed this assert with "git status changed" while the guard had done nothing.
Honest residual: a write the guard made outside plugins/command-guard is now
invisible here. That is a real narrowing, taken because the guard's only
filesystem reach is READING `.claude/<allowfile>` (hooks/destructive-guard.sh
:566) and the assert's false positives were costing more than the coverage.
```

Editor's note (2026-10-04, on the move): two claims above were stale. The file had more than four sections — 1b
(recoverability), 1c (temp directory), 1d (.env overwrite and failing cd chain), 5 (no self-exemption) and 6 (segment
splitter) besides the four named. And `:566` was the closing brace of `is_env_secret`; the allow-file read the sentence
means is `allow_listed`.

### Helpers

```text
tier of a command via CLI mode: exit 0 allow, 1 ask, 2 deny
tier of a command as evaluated from inside $FIX
```

### Section banners

```text
---------------------------------------------------------------------------
1. CLASSIFICATION
---------------------------------------------------------------------------
---------------------------------------------------------------------------
1b. rm -rf RECOVERABILITY — the ask tier's biggest source of prompts. A path
git can restore is not a loss; one with untracked or ignored content under it
is. Driven against a real throwaway repo because the check shells out to git,
and a mocked git would be testing the mock.
---------------------------------------------------------------------------
---------------------------------------------------------------------------
1c. OS TEMP DIRECTORY — scratch by definition, so deleting a path inside it is
not a loss. The PAIRS are what matter here, not the singles: a path under the
root must be silent while the root itself stays denied, or "inside /tmp"
becomes just another way to spell /tmp.
---------------------------------------------------------------------------
---------------------------------------------------------------------------
1d. .env OVERWRITE + FAILING cd CHAIN — the 2026-09-24 incident: a hand-built
worktree was never created, `cd /tmp/dq-bg` failed, the `;` carried on, and
`cp .env.example .env && php artisan key:generate` replaced the live .env. The
PAIRS matter: the same cp is the ordinary setup step in a clone with no .env
and must stay silent there, or the guard gets switched off.
---------------------------------------------------------------------------
---------------------------------------------------------------------------
2. EVASION — same command, different clothes. Each must stay deny.
---------------------------------------------------------------------------
---------------------------------------------------------------------------
3. HOOK PROTOCOL
---------------------------------------------------------------------------
env modes
---------------------------------------------------------------------------
4. FAIL-OPEN
---------------------------------------------------------------------------
---------------------------------------------------------------------------
```

### Classification: git push and relative rm -rf

```text
0.6.0: the short flag. ` git push .*(--force| -f)` could not match `-f` as the
FIRST word after push (the pattern's own literal space consumed the only space),
so `git push -f origin main` — the commonest spelling — was allowed.
0.6.0: git GLOBAL OPTIONS between `git` and the subcommand. Every git rule is
written ` git <sub>`, so `git -C <dir> push --force` matched nothing and was
allowed — and `-C` is how an agent addresses a repo outside its cwd.
`rm -rf <relative path>` is no longer decidable from the string alone — its
tier depends on whether git can restore the path. Those cases live in the
recoverability section below, against a fixture whose state is controlled.
```

### Temp directory: $TMPDIR

```text
$TMPDIR is resolved from the hook's OWN environment and only from there: unset
means `rm -rf $TMPDIR/build` is `rm -rf /build`, which must not go silent.
```

### A mktemp variable set in the same command (0.9.6)

```text
expect_mk runs --check with TMP and TMPDIR unset: is_temp_path reads `$tmp/x` as
the hook's `$TMP/x`, so with TMP set a sub-path case would pass without the new
code. The 26 allow cases ask against 0.9.5; the 79 ask/deny cases (true positives
kept: reassigned, used before, escaping, other command, not persisting, not lone
mktemp, unguarded sub-path, expanded by another shell) hold on both, and the six
another-shell asks were allowed by this change's first cut. The second review's
22 asks (three flipped from allow: top-level local, set -euo pipefail, set -e
with a subshell rm) were all allowed at 82226aae, the first cut; five allow
controls pass on both: a trap's sub-path after the only
guarded assignment, an assignment after a kept shell heredoc, after a dropped
cat heredoc, after a dropped python heredoc holding `1 << 2`, and after a `<<<`
here-string. Three follow-ups found while fixing those add 9 asks that the
fixed second cut allowed (declare -n, -i, typeset -a, declare -rA; && … &,
|| { … } &, a && line continuation into &, && if … fi &; printf -vtmp) and three
allow controls that pass on both (>&2, &>/dev/null, declare -r). One case goes
through the PreToolUse payload, the retro's own command. Run under mawk and
busybox awk; gawk was not installed.
```

### Allow-file: pure readers

```text
The deny half is one case per family that writes the file or runs a program.
```

### Hook protocol

```text
The ask reason names devops' plan reader when devops is installed beside this
plugin, and stays quiet when it is not — a reason naming a path that is not on the
reader's disk is worse than no reason (panel finding 43).
An IDE-driven session writes every file through an MCP server, not through the four
host tool names. Until 2026-09-14 the allow-file — the one file that disarms this
guard — was editable that way while the host tools were blocked: the protection
inverted. apply_patch carries no single path, so the patch BODY is what names it.
deny-only: hard stops stay, the ask tier goes quiet. The pairing is the test —
asserting only the silence would pass on a guard that had stopped working.
A whole-file Write onto an existing, untracked .env asks; creating one, an
Edit, and deny-only stay silent. Driven by a RELATIVE path from inside the
fixture: the fixture lives under $TMPDIR, and an absolute path there is
scratch to the guard by design (section 1c).
```

### No self-exemption

```text
---------------------------------------------------------------------------
5. NO SELF-EXEMPTION -- the guard must not carve a hole for its own CLI
---------------------------------------------------------------------------
A self-exemption was added twice and reverted twice. The motivating problem is
real and is now stated as a limitation in commands/check.md instead: this guard
denies the exact invocation /command-guard:check tells the model to type,
because that invocation carries the deny-tier target as an argument.

Both attempts leaked. 0.2.0 matched the three tokens as substrings anywhere in
the segment, and `bash -c PAYLOAD name arg...` runs PAYLOAD while demoting the
appended magic words to $0/$1. 0.2.1 matched by argv POSITION, which closed
that, and was still bypassed three ways: an exemption that `continue`s past
classification skips the WHOLE segment, and a shell segment carries side
effects the shell evaluates independently of argv -- command substitution,
backticks, and redirection.

These assertions pin every known vector as DENY. They pass with no exemption
present; they FAIL against 0.2.0 and 0.2.1. If someone adds a third exemption,
this section is what should stop it.
Shell-evaluated side effects inside an otherwise exemption-shaped segment
(bypassed 0.2.1). The payload runs before or beside the classifier that
argv says is all that happens.
HOOK MODE, not just CLI mode. Everything above drives `--check`, which reaches
classify() directly. An exemption added in the HOOK path instead — a `case` on
the raw command string before classify() is ever called — is invisible to all
of it: a reviewer built exactly that (the 0.2.0 substring bug, relocated one
layer up) and this section still passed clean while the hole was live. That is
the same CLI-mode/hook-mode composition gap that let the original defect ship,
reappearing in the tests written to close it. These drive the real PreToolUse
entry point, so a third exemption is caught wherever it is placed.
```

### Segment splitter

```text
---------------------------------------------------------------------------
6. SEGMENT SPLITTER -- two bypasses, each hiding a second command behind a
reader-led segment. Closed in 0.8.1.

(a) A backslash inside '…' is literal in bash. The walk took it as an escape,
    so `'x\'` never closed and the `;` after it was read as quoted.
(b) BWK awk (macOS /usr/bin/awk) reads RS = "\0" as paragraph mode: a blank
    line started a new record, and the per-record loop reset the quote state
    but not `seg`, so the next line was glued onto the reader before it.
    mawk and gawk do not do this, so CI (Ubuntu) cannot see a regression of
    (b) -- only a run of this file on macOS can.

---------------------------------------------------------------------------
$'…' is the one single-quoted form where \' IS an escape: the literal-backslash
rule alone would read $'x\'' as reopened and hide what follows.
after \$\$ bash opens a plain quote and zsh an ANSI one (measured on bash 3.2 and
zsh); neither reading may hide the next command
---------------------------------------------------------------------------
```

### judge_in_time run alone (2026-12-08, 0.11.2)

The two cases after the watchdog's, why they cut `judge_in_time` out of the hook rather than run the hook, and their red run: § plugins/command-guard/hooks/destructive-guard.sh, The watchdog's `Terminated` lines under bash 3.2.

### The deadline's process group and `took` (2026-12-08, 0.11.3)

Nine cases, the design they hold in § plugins/command-guard/hooks/destructive-guard.sh, The deadline ends the judgment's process group. Columns: 0.11.2; 38d11509, the PR's head before the coordinator's review; 0.11.3 with one fix taken out (the KILL step, TERM first, the trap, the kept deny, the CONT); 0.11.3.

| Case | 0.11.2 | 38d11509 | less KILL | KILL first | less trap | less kept deny | less CONT | 0.11.3 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| a judgment ending in the race: the ask alone, empty stderr | green | green | green | green | green | green | green | green |
| a deny computed in the race is kept | red | green | green | green | green | red | green | green |
| the deadline ends a slow git the judgment runs | red | green | green | green | green | green | green | green |
| … a TERM-deaf git (`trap "" TERM`), under 4 s | red | green | red | green | green | green | green | green |
| the deadline's TERM reaches a TERM-handling git's handler | red | green | green | red | green | green | green | green |
| … the handler of a git stopped on itself (`kill -STOP $$`) | red | red | green | red | green | green | red | green |
| TERM sent to the hook ends the deaf git, exits 143, no temp file | red | green | red | green | red | green | green | green |
| HUP, the same, exits 129 | red | green | red | green | red | green | green | green |
| INT, the same, exits 130 (the hook started under `set -m`) | red | green | red | green | red | green | green | green |

Passed/failed, the same under host bash 5.3.9 and the image's 3.2.57: 932/8, 939/1, 936/4, 938/2, 937/3, 939/1, 939/1, 940/0. The git is a fake first on PATH, a `sh` script that writes its pid and `exec`s `sleep 5`: the judgment's first `git` call hangs in it, a child the subshell does not own by pid. The rest of PATH is `$NOPS`, links to the tools the hook needs and `sleep`, so the kill is shown to need no `ps` or `pkill`. `alive` counts a zombie (`/proc/<pid>/stat` state Z) as gone, and `gone_soon` allows 1 s for init to reap; with no `/proc` (macOS) a zombie reads alive until reaped. The TERM-first git is a `sh` that traps TERM, writes a marker and exits, waiting on a background `sleep`; KILL skips the trap. The two race cases run `judge_in_time` cut out with `end_judgment` and `judge_signalled`, under a stub `disown` that holds the kill 2 s; the stub judgment ends at 2 s, so the timer (1 s) wins by 1 s and the judgment ends 1 s before the kill. The TERM-deaf budget is 4 s, not 3: the case needs about 2.0–2.2 s and the grace is counted in turns of the loop, which load stretches.

`took` replaced `ms_now` (backlog L342-3). bash 3.2 has no `EPOCHREALTIME`, so `ms_now` fell back to `date +%s`: a reading was 0, 1000 or 2000 ms, and a `-lt 2000` budget failed whenever the run crossed two second boundaries, which any run over 1 s can. The #342 run that failed "a 20 KB command with 7 bodies" took 119 s for the harness against 60 s for the rerun beside it, so the host was loaded. Measured 2026-12-08 in the `bash32-harnesses` image, `date +%s%N` around each call, 20 runs of each of the case's two commands: 348–476 ms under 3.2, 316–458 ms under the image's bash 5.2.37 (`apk add bash`, as root in a throwaway container); with `--cpus=1` and two busy loops beside it, 10 runs each under 3.2: 1.2–1.5 s, and `ms_now` read 2000 in 6 of 20. A flake of the clock, not a 3.2 slowdown, so the budgets stay. `took` runs the command under bash's `time` keyword with `TIMEFORMAT=%3R`, in this shell, so `OUT` survives; it reads milliseconds on every bash version.

### 0.13.0 cases (2026-12-19)

The docker stub sleeps 5 s on every call while `$DK/slow` exists, past `docker_bounded`'s 3 s; its `sleep` writes to `/dev/null`, so the stopped stub leaves no writer on the hook's pipe. The session cases export `CLAUDE_PLUGIN_DATA` for the rest of the run and drive the PreToolUse, the file write the tool would make and the PostToolUse by hand, with one `tool_use_id` per call. The transcript fixtures for the branch delete hold a typed request followed by a tool result, and an earlier request overruled by a later typed message, a relayed `<hc from=…>` copy and a tool result that repeats it. A third holds a request followed by a message that keeps the branch, its text beside an `<ide_opened_file>` block. After review R1: a live `.env.local` is written before the 1.1 s sleep, so its birth is a second older than any later call, and the `mv` case moves it onto a pending name; the append case runs through `PostToolUseFailure` with a mixed-case name; `$SESS/proj` becomes a git repository with remotes `origin` and `upstream` and `branch.feature/x.remote` set to `origin` before the branch cases, so the word remote passes `git push -qd origin feature/x` and asks for `upstream`. One transcript per take-back message is written to `m.jsonl` in a loop. The relayed copy in the overruled fixture stays; the tool result that repeated it went.

## plugins/command-guard/scripts/__tests__/config-guard.test.sh

### Header

```text
Fixture tests for hooks/config-guard.sh — the guard on the agent's own guardrails.
Asserts every ask path, every allow path, the self-exemption, and fail-open.
```

Editor's note (2026-10-04, on the move): "every ask path" over-claimed — the harness's Edit cases ask over twelve paths,
not every name `config_kind` lists; the header that replaced it says "existing listed configs".

### Section banners

```text
--- ask paths ---------------------------------------------------------------
--- allow paths -------------------------------------------------------------
--- Bash writes -------------------------------------------------------------
--- self-exemption ----------------------------------------------------------
--- off switch --------------------------------------------------------------
--- fail-open ---------------------------------------------------------------
```

### The sibling's switch

```text
The SIBLING's switch, added 0.6.3. The core-suite README (the suites were retired
2026-09-26) sold
CLAUDE_DESTRUCTIVE_GUARD=deny-only as buying the click-free half of this plugin; this
hook is its other ask tier and read only its own variable, so the documented setting
left an ask on every config write. Both values that mean "no ask tier" must silence it,
and the value that does NOT mean that (`ask`) must leave it running.
```

## plugins/command-guard/scripts/settings-lint.sh

Written 2026-11-10 (0.10.0), not moved from code.

Track 7 row S6: a settings and permissions linter as a mode of `/command-guard:check`, shipped as a script so
no listed surface grows. Keys verified against the official settings reference
(code.claude.com/docs/en/settings-reference.md, fetched 2026-11-10): `permissions.allow`, `.ask`, `.deny`,
`.additionalDirectories`, `.defaultMode` (`auto` and `bypassPermissions` take no effect from project or
local files since v2.1.257), `env` (an object of strings), `disableAllHooks` (boolean), and `pluginConfigs`
(user or managed only; the host ignores project entries). Rule matching follows the permissions page
(code.claude.com/docs/en/permissions.md, same day): `*` matches any text including spaces, a lone trailing
` *` also matches the bare command, and `:*` at the end is the same as ` *`.

The allow-rule check tests each rule against a fixed list of commands `destructive-guard.sh` asks on rather
than parsing a rule's intent; `settings-lint.test.sh` runs every sample through `--check` so a sample that
stops being ask-tier fails the build. The guard switches are those of the root README's off-switch table
that refuse, ask or mask on a safety ground; style and Stop-gate switches (`CC_COMMENT_GUARD`,
`CC_CANDOR_GATE`, …) are left out on purpose, and the harness holds each listed name to that table.
`CLAUDE_DESTRUCTIVE_GUARD=deny-only` is flagged only in the user file, because the README recommends it
for an automated run's project settings. An `off` value is matched case-insensitively, a /config boolean
`false` too. Not read: managed settings, `--settings` files, `CLAUDE_CONFIG_DIR` other than as the user
file's folder.

Review fix, 2026-11-12: the guard normalises `denyonly` and `deny_only` to `deny-only`
(`destructive-guard.sh`, the mode line), so the linter does too, and it applies the user-file rule to the
`/config` option `claude_destructive_guard` under `pluginConfigs`, which the host exports as the same
setting.

2026-12-10 (PR #389, its review's one open high): `cc_option`'s on/off switches began to read `false`, `0` and `no`
as off, so the linter lists a guard set to one of those. `CLAUDE_DESTRUCTIVE_GUARD` is read otherwise and kept
apart (a tier, where only `off` is off). `CC_SECRET_PROMPT` was too, until `redact.ts` took `no` (P18b, the same day).

## plugins/command-guard/scripts/__tests__/settings-lint.test.sh

Written 2026-11-10 (0.10.0). Fixtures live under `mktemp -d`, outside any repository. Each finding kind is
asserted with its file and key path, beside the nearest setting that must stay silent (`Bash(git status)`,
`Bash(git log *)`, `acceptEdits`, a sibling directory, `disableAllHooks: false`, a switch set `on`, a non-guard
switch set `off`, `pluginConfigs` in a project file). The two drift checks (samples ask-tier, switches in the
README table) are the reason the harness reads the script's own lists by `sed`; the README check is skipped
when the marketplace README is not found, as in an installed copy.
