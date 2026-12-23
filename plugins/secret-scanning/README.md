# secret-scanning

Blocks secrets before they reach disk.

## What has teeth

| Rule | Standing |
|---|---|
| A `Write`/`Edit`/`MultiEdit`/`NotebookEdit`, or an MCP `create_new_file`/`apply_patch`, whose new text (for apply_patch, the whole patch; for NotebookEdit, the cell's `new_source`) matches a high-confidence secret pattern | **gate** — PreToolUse `permissionDecision: "deny"`; the write never happens |
| A `Bash` command that writes a file through a heredoc (`cat > config/aws.php <<'PHP'`, `cat <<EOF \| tee -a f`) or `echo`/`printf` (`echo "K=…" >> .env.example`), whose heredoc body or echo/printf arguments match the same patterns (since 0.9.0) | **gate** — same deny, same patterns, same placeholder escape, naming the file the command writes |
| The pattern set itself (which shapes count as high-confidence), held in `hooks/patterns.tsv`, the one source the write guard, the output flag and the prompt mod read | **recorded** — the marketplace repository's `rationale/derivations/plugin-secret-scanning.md` (§ `plugins/secret-scanning/hooks/scan.sh`) argues the non-provider rules and the placeholder exemption, and § `plugins/secret-scanning/hooks/patterns.tsv` names the gitleaks rules the provider rows follow (since 0.15.7); `scripts/__tests__/scan-hook.test.sh` pins the behaviour, nothing pins the coverage |
| An unusable `hooks/patterns.tsv` (missing, CRLF, a malformed row, a pattern outside the regex dialect its header states) | **gate** — the write guard's one exception to fail-open: `scan.sh` denies every write it would scan, naming the file, the line and `CC_SECRET_SCAN=off`; `scan-hook.test.sh` runs each shape. The prompt mod logs it once and passes prompts through instead; the output flag stays silent |
| A secret in any tool's output (since 0.19.0; until 0.18.0 the mod masked it, which stopped Code Mode starting) | **advisory** — `hooks/output-scan.sh`, on PostToolUse and PostToolUseFailure for every tool, adds one context line naming each pattern's label, never the value, and telling the model not to repeat or write it. It never masks: the value has already reached the model and the transcript. An assigned value whose directory part exists under the call's cwd is read as a path, not a secret (an echoed `secret-…: <path>` line was flagged on 2026-11-16). `scripts/__tests__/output-scan.test.sh` runs each case beside the neighbour that must stay silent, and `pattern-parity.test.sh` holds it to `scan.sh`'s verdict. Off: `CC_SECRET_OUTPUT_SCAN=off` or the `/config` option `cc_secret_output_scan` |
| A file attached with an `@` mention, or changed outside the session, whose text holds a secret, on Claude Code ≥ 2.1.291 | **gate** — the mod refuses the mention with a toast, and masks what the engine attaches either way; `tests/redact.test.ts` runs under `claude plugin test` in CI (the marketplace repository's `scripts/mod-tests.sh`). A subagent's mention is not tested |
| A secret typed or pasted into the prompt box, on Claude Code ≥ 2.1.291 | **gate** for the decision: the mod paints it in the draft, and at submit asks Mask and send / Send as typed / Cancel, masking when nobody can answer. A slash command's arguments cannot be masked, so a command holding a secret is offered only Send as typed / Cancel and dropped otherwise (`tests/redact.test.ts`, "prompt box"). **Recorded**: the masked text, not the secret, is what reached the API in a live probe on 2.1.294 (marketplace repository `rationale/2026-10-08-secret-scanning-prompt-guard-probe.md`). Below 2.1.300 the host's changelog says its session-title request still carried the prompt as typed; the residuals below give each CLI version's gap |
| A `Write`/`Edit`/`MultiEdit`/`NotebookEdit`, or an MCP `create_new_file`/`apply_patch`, whose new text carries `[REDACTED:` (since 0.19.0 in `scan.sh`, on any CLI; the mod refused the four file tools before) | **gate** — `scan.sh` refuses it unless `CC_SECRET_PROMPT` is `off`, `0`, `false` or `no`, naming that switch, so a masked prompt or attachment written back cannot replace the real value; `scan-hook.test.sh` runs the four tools and the switch |
| A `Bash` heredoc body or `echo`/`printf` argument carrying `[REDACTED:` that lands in a file (since 0.14.0), on any CLI, with or without mods | **gate** — `scan.sh` refuses it the same way unless `CC_SECRET_PROMPT` is `off`, `0`, `false` or `no`; `scan-hook.test.sh` runs both write shapes, a command writing no file, stdout only and the off switches. Not refused: an MCP write tool, and the Bash writes the guard does not read (`sed -i` text, interpreters, `cp`/`mv`; the "through Bash any other way" row below) |
| The mod, the output flag and the write guard agree on what is a secret (one pattern file, two regex engines) | **gate** — `scripts/__tests__/pattern-parity.test.sh` runs one fixture set through `scan.sh`, `output-scan.sh` and the mod's matcher and fails on any disagreement it does not declare; it proves its fixtures, not every input, and its one declared divergence (a NUL inside a key) is a fixture of its own |
| Invisible characters in a file this session wrote or read | **advisory** — `hooks/unicode-scan.sh` is a PostToolUse **warning**; it never blocks, once per model context (a session's main thread, each subagent) and file, again only when the file's invisible characters change, including past the six it names (`unicode-scan.test.sh` pins each) |
| A secret a Bash python, node, php, ruby, perl, deno, bun, cp, mv, install or patch run put in a file of a git repo (since 0.15.0) | **advisory** — the same `scan.sh`, registered on PostToolUse too (and on PostToolUseFailure for Bash, the event a command that exits non-zero fires), **warns** after the fact, naming the file and the pattern; it cannot deny, because the write has landed. It reads what each file git reports changed since the lane's previous call added: the whole file when HEAD lacks it, else its `+` lines against HEAD, so a line any uncommitted edit added is judged again. `scan-hook.test.sh` runs a python write, the first call in a repo, a run that wrote nothing, a placeholder, an Edit between two runs, a failed run and another session's marker. Misses: a writer it does not name (`npx prettier --write`, `make`, `git apply`), gitignored files, no git, a submodule's files, anything under `.claude/`, a file written then reverted, a `mv` or `cp -p` destination that keeps an older mtime, files past the eighth, text past 1 MiB per file, the first such run of each session (the marker holds the session's cksum; another session's reads as none); a `$HOME` root or a repo with `status.showUntrackedFiles=no` reads nothing; and anything else that changed a file since the lane's previous call (an IDE, a parallel agent) reads as this run's write |
| A secret reaching a file through Bash any other way — an interpreter or `cp`/`mv` before the write lands (the row above warns after it), `sed -i` replacement text, a here-string `<<<`, a `{ echo …; } > f` group, a `printf 'KEY=%s' value` pair the generic assigned-literal rule cannot join (a provider-shaped value still matches alone) — or a live key in a command that writes no file (`curl -H "Authorization: …"`) | **not enforced before the write** (was labelled unenforceable, which overstated it) — the guard reads only heredoc bodies and echo/printf arguments whose pipeline writes a file. Most of these are in the command text a PreToolUse hook receives (an inline `python3 -c` or a heredoc fed to an interpreter, `sed -i` text, `<<<`, a `{ …; } > f` group, `curl -H`), and a `cp` source is on disk, so the gap is this guard's scope, not a host limit; out of its sight are only a script file the command runs and a value built at runtime. The rule against rerouting a denied write is **recorded** (the skill's anti-patterns); the row above warns after an interpreter, `cp` or `mv` run, and the commit and push scan below denies at commit (gate). `scan.sh`'s header `Misses:` line and its `cc_bash_write_chunks` `Misses:` line name each gap, and the marketplace repository's `rationale/derivations/plugin-secret-scanning.md` keeps why. Destroying a live `.env` is not this guard's: permission rules and auto mode cover that |
| A secret introduced by an MCP server whose write tool uses key names this hook does not list | **unenforceable** — the extraction in `scan.sh` names the keys it knows (verified against the JetBrains MCP schema, 2026-09-14); a different server writes past it |
| A `git commit` or `git push` (since 0.17.0) whose added lines match the same patterns outside the placeholder escape: the staged lines; with `-a`/`-i`/`-o`, a pathspec or an earlier `git add` in the same command, also the tracked changes plus the untracked files that add names; for a push, each commit it sends that the destination remote's remote-tracking refs lack | **gate** — `hooks/commit-scan.sh` denies, naming `file:line` and the pattern, never the value; `scripts/__tests__/commit-scan.test.sh` (CI-globbed) runs each case beside the neighbour that must stay silent. Off: `CC_SECRET_COMMIT_SCAN=off` or the `/config` option `cc_secret_commit_scan`. See "Commit and push scan" below for what it misses |
| Secrets already committed before this plugin was installed | **out of scope for the hooks**, except the commits a push would send (the row above) — that is `/secret-scanning:scan`, a command you run. Its scanner, `scripts/scan-range.sh <base>..HEAD \| --cached \| --tracked \| --outgoing[=<remote>] [<rev>…] \| <path>…` (since 0.15.0; `--tracked` and `--outgoing` since 0.17.0), applies `hooks/patterns.tsv` through the write guard's own reader (`hooks/patterns.sh`) to the lines a range or the index added or to whole files, prints `file:line label` with the value masked and exits 1 on a match: **gate** for what it reports (`scan-range.test.sh` in CI) and wherever a CI step runs it, which nothing here wires. **Recorded**: that the command runs it before reading anything itself. Misses: a secret split across lines, a shape `patterns.tsv` does not list, a removed line still in history, binary files |

There is no allow-file: a refused write is refused on every retry (history: the marketplace repository's
`rationale/derivations/plugin-secret-scanning.md` § Header: PLACEHOLDER EXEMPTION (0.5.0)). The escapes it does have
are a value that announces itself as a placeholder (below) and, since 0.6.1,
`CC_SECRET_SCAN=off` for a session — named in the deny message itself, because an
off-switch documented only in a changelog is not reachable by the person it exists for.

## Install

```bash
/plugin marketplace add galaykos/cc-marketplace
/plugin install secret-scanning@cc-plugins-marketplace
```

## What's included

- **PreToolUse hook** (`hooks/scan.sh`) — denies any `Write`/`Edit`/`MultiEdit`/`NotebookEdit`,
  an MCP `apply_patch`/`create_new_file`, or (since 0.9.0) a `Bash`
  command whose heredoc body or `echo`/`printf` arguments land in a file, whose incoming
  text carries a high-confidence secret (cloud keys, private-key blocks, PGP's and a
  base64-encoded one such as a kubeconfig's client key included, provider tokens, a Supabase
  `service_role` key, an Azure account key, assigned secret literals, a credential embedded in a `postgres(ql)://`/`mysql://`/
  `mongodb(+srv)://`/`redis(s)://`/`amqp(s)://`/`http(s)://` URL, a Slack incoming-webhook URL). A well-known local-dev default passes: the password
  `password`, `postgres`, `secret`, `docker`, `laravel` or `mariadb` at `localhost`, `127.0.0.1`, `0.0.0.0`, `[::1]` or
  `host.docker.internal`. At any other host, or with any other password, it denies unless the password carries a placeholder word;
  a word in the user name releases nothing. A password that is one whole `<…>` template with no `<`, `>` or `@` inside (`<password>`, `<db-pass>`, ERB's `<%=ENV['DB_PW']%>`) passes; one that merely starts with `<` denies.
  The Bash path exists because the host steers file writes through heredocs: in one
  measured session 233 of the main thread's 238 file writes went through Bash, and this
  guard saw none of them. Fail-open on every error but one: an unusable
  `hooks/patterns.tsv` (the single pattern source) denies every write it would scan,
  naming the file, the line and `CC_SECRET_SCAN=off`. `CC_SECRET_SCAN=off` disables it
  for a session. Since 0.15.0 the same script also runs on PostToolUse: after a Bash
  interpreter, `cp`, `mv`, `install` or `patch` run it **warns** — never denies, the write
  has landed — on a secret in what each file git reports changed added (the "What has
  teeth" row above names how and what it misses). Its marker lives in the plugin's data
  dir, else under `<repo>/.cc-artifacts/secret-scanning/` (`.claude/secret-scanning/` before 0.18.0)
  behind a `*` `.gitignore`.
- **PostToolUse hook** (`hooks/unicode-scan.sh`) — **warns**, never blocks, when a file
  this session wrote *or read* carries invisible characters — since 0.9.0 including up to
  8 files per `Bash` command that wrote them (redirect, `tee`, `sed -i`) under the
  project root (since 0.15.0 a relative one after a `cd`/`pushd` outside heredoc bodies is
  skipped: it was read against the session cwd, the wrong file), and since 0.15.0 up to 8 files a python, node, php, ruby, perl,
  deno, bun, cp, mv, install or patch run changed in git, each read whole
  (the misses the "What has teeth" interpreter row names): zero-width
  space/joiner/non-joiner, word joiner, soft hyphen, a mid-file BOM, the Unicode tag
  block, and the bidirectional overrides that make source display in an order different
  from the one it executes (the Trojan Source class, CVE-2021-42574), which get their
  own message. This is the one rule here whose subject the model cannot see, so no
  instruction substitutes for a scanner. Warn and PostToolUse on purpose: zero-width
  joiners are legitimate in emoji sequences and in Arabic, Persian and Indic text, and
  the interesting case is usually a file being READ, where blocking the read helps
  nobody. A leading BOM is an encoding and is exempt, and so is a lone BOM leading a line,
  or a tab-separated field, of a `*.log` file (where a CI step's output starts; since
  0.15.0); homoglyphs are out of scope. Once per model context — the main thread and each
  subagent, told apart by `agent_id` — and file, again only when the file's invisible
  characters change (since 0.15.0); every context that reads the hidden text is told. It needs
  `jq` and `python3`: without either it exits silently, so no warning means nothing on such a
  machine. `CC_UNICODE_SCAN=off` (or `CC_REMIND=off`) disables it.
- **PostToolUse hook** (`hooks/output-scan.sh`, since 0.19.0) — after any tool call, names
  each secret pattern its output matches, by label, never the value; it never masks.
  `CC_SECRET_OUTPUT_SCAN=off` disables it.
- **Hooks module** (`hooks/redact.ts`, Claude Code ≥ 2.1.291) — masks a secret in the prompt
  box, an `@` mention or an attached file; it hooks no tool call. See Mods, below.
- **PreToolUse hook** (`hooks/commit-scan.sh`, since 0.17.0) — denies a `git commit` or
  `git push` that would record or send a secret; see "Commit and push scan" below.
- **`/secret-scanning:scan`** — sweeps a path, diff, or the whole repo for secrets
  already in the tree (what the write-time hook never saw). It runs
  `scripts/scan-range.sh` first, so the pattern pass is the hook's `patterns.tsv`, read
  by the hook's own loader, not patterns the model recalls; with nothing named it scans
  the staged lines (`--cached`) when something is staged, then layers the review-time
  suspicions on top.
- **`secret-scanning` skill** — the patterns, the placeholder escape the deny message
  offers, remediation (rotate, don't just delete), and honest limits.

High-confidence by design: it under-flags rather than over-blocks, so pair it with a
full scanner (gitleaks, trufflehog) in CI. A matched value that announces itself as a
placeholder passes — it ends in `EXAMPLE` (AWS's own documentation convention,
`AKIAIOSFODNN7EXAMPLE`), is one character repeated, or carries a
placeholder word (`example`, `placeholder`, `changeme`, `your-`, `dummy`, `redacted`,
`sample`, `fake`, `todo`, `xxxx`, `fixture`), or is a provider token such as `ghs_…` holding the run `0123456789`. Since 0.20.0 so do keys their vendors publish: the Azurite
and Cosmos DB emulators' account key, and Supabase's demo keys (the CLI's and the self-hosting
example's, known by the issuer `supabase-demo` at the place where those two carry it). Since 0.21.0 a private key header passes in a test or fixture file (under `tests/`, `test/`, `spec/`, `fixtures/`, `testdata/`, or named `*.test.*`, `*_test.*`, `test_*.py`, `*Test.php`…) or a Markdown doc under `.cc-artifacts/`, when no real body follows it: none, fewer than 64 base64 characters, or one character repeated. The write guard, the commit and push scan and `/secret-scanning:scan` honour it, and so does the output flag for the file a Read, Write, Edit or NotebookEdit call names (a Bash `cat` of that file is still flagged); the prompt mask does not. The repeated-character form is narrower than it
reads and this line used to claim otherwise: it tests the WHOLE matched value, so
`SECRET=` plus a run of zeros passes while `AKIA` plus sixteen zeros denies — the
provider prefix is part of the match and breaks the repetition. Measured 2026-09-15;
for a provider shape, use a word. Until 0.5.0 that sentence was aspiration: the deny was unbounded,
there was no allow-file and no off-switch, and the AWS example key matches the AKIA
shape by construction, so a fixture write was refused on every retry with no exit but a
heredoc around the guard.
The test reads the VALUE only — `EXAMPLE_TOKEN=<real value>` still denies — and every
match in a write is checked, so a placeholder beside a real key still denies. Residual,
stated: a real secret that happens to contain one of those words passes.

Shapes the key rows still miss, each run through `scan.sh` on 2026-12-17: a base64-encoded
key that does not open the encoded text, such as a bundle with its certificate first (two
start positions in three), or that has an `EC PARAMETERS` block first and is wrapped; an Azure
account key after `=>` or `:=`, as `<add key="StorageAccountKey" value="…"/>`, in
JSON held in a string, or under a numbered name (`AZURE_STORAGE_KEY1`); a Slack webhook whose
slashes are escaped (`https:\/\/`, as PHP's `json_encode` writes them); and Supabase's newer
`sb_secret_` key where no secret-like name stands before it.

Since 0.3.0 the deny path has its own fixture harness (`scripts/__tests__/`,
CI-globbed) — every pattern proven to deny, fail-open proven to stay open. Writing it
found and fixed a real regression: the private-key pattern begins with dashes, and
without `grep -- ` it had been parsed as options and NEVER matched. That deny is live
for the first time; the harness exists so a silent regression like it cannot ship
green again.

## Commit and push scan (since 0.17.0)

The write guard sees only the writes it can read, and the model often writes through an
interpreter or a `cp` it cannot see. `hooks/commit-scan.sh` is the layer after that: on a
`git commit` or `git push` in a Bash call it runs `scripts/scan-range.sh` on what the command
would record or send, and denies on a match, naming `file:line` and the pattern (a push hit is
`<commit>:<file>:<line>`), never the value, not even its masked prefix.

- **What it reads.** A commit: the staged lines (`--cached`). With `-a`/`--all`, `-i`, `-o`,
  `-p`, a pathspec, or a `git add`/`git stage` earlier in the same command: the staged lines too
  when the index differs from HEAD, the tracked changes against HEAD (`--tracked`), and the
  untracked files that add names, read whole (every untracked file when a pathspec holds a `$`
  word). At PreToolUse time a `git add x && git commit` has not staged `x` yet, so the index alone
  would miss it, and the working tree alone would miss a staged line it has since dropped.
- **What a push reads.** Each non-merge commit its sources reach that the destination's own
  remote-tracking refs (`refs/remotes/<remote>/`) lack (`--outgoing=<remote>`), so a secret a
  later outgoing commit deleted is found, and so is history only another remote holds. The
  destination is the named remote or `--repo`, else the one `git push` picks
  (`branch.<name>.pushRemote`, `remote.pushDefault`, `branch.<name>.remote`, `origin`); a URL or
  path has no tracking refs, so everything reachable counts. With no source named it reads what
  git would send: every branch and tag for a mirror remote, each `remote.<name>.push` source,
  every branch the remote also has under `push.default=matching`, else HEAD. `--all` reads every
  branch and `--tags` the tags; a source held in a variable, a glob, or a source git cannot
  resolve reads every branch. Past 1,000 commits for the destination it reads only the commits no
  remote holds, so a fork far behind its upstream still has its own commits read.
- **Where it looks.** Past env assignments (`FOO=1 git commit`), `env`, `sudo`, `nice`,
  `timeout`, after a `cd <dir>`, and through `git -C <dir>`. Silent on `git log`,
  `git commit --dry-run`, `git push --dry-run`/`-n`/`--delete`, `echo "git commit"`, a comment,
  and a heredoc body.
- **What passes.** The placeholder escape the write guard uses (the value ends in `EXAMPLE`, or
  carries a placeholder word); a secret already on the destination's remote-tracking refs.
- **Standing.** **Gate** for the cases `scripts/__tests__/commit-scan.test.sh` runs (a staged
  secret, `-a` over an unstaged tracked one, a staged one the working tree dropped, `git add` of
  an untracked one by name or by a `$` word, a secret an earlier outgoing commit added, each way a
  push names what it sends and where, the 1 MiB cap, and the fsmonitor, filter and `gpg.program`
  commands not running, each beside the neighbour that must stay silent) and for
  `scan-range.sh`'s two new modes (`scan-range.test.sh`). The deny's wording past those
  assertions is **recorded**.
- **Off.** `CC_SECRET_COMMIT_SCAN=off` for a session, or the `/config` option
  `cc_secret_commit_scan`. `CC_SECRET_SCAN=off` does not turn it off: the two layers switch
  separately. The deny names the switch.
- **Fails open.** No `jq` or `git`, a `cwd` outside a repository, an unreadable payload, a
  missing `scan-range.sh`, an unusable `patterns.tsv` (the write guard refuses instead), or
  any git error lets the command run.
- **Runs nothing a repository configures.** The hook runs before the permission prompt, in
  whatever repository the command names, so its git calls run with `core.fsmonitor` off, its
  working-tree diff with every configured clean and process filter blanked and submodules
  skipped, and its push read with signatures unchecked: no fsmonitor, filter or `gpg.program`
  command runs. **Gate** — a case for each leaves no marker file.
- **Misses.** The commit message (`-m`, `-F`, a heredoc); a commit or push inside `bash -c`,
  `eval`, a script, an alias, a function or a variable; a remote held in a variable, against
  which every remote-tracking ref counts as sent; a `cd` or `-C` it cannot resolve (`cd "$DIR"`,
  `cd -`); `--git-dir`, `--work-tree` or `GIT_DIR`; what the same command writes before the
  commit (`python gen.py && git add -A`); a merge commit's own changes; a file over 1 MiB
  (`MAX_FILE_BYTES`: an untracked one is skipped, a staged, tracked or pushed one diffs as
  binary); a push of more than 1,000 commits no remote holds (`MAX_PUSH_COMMITS`, measured at
  about one second per 1,000 on this marketplace's history) or an add of more than 1,000
  untracked files, both of which pass unscanned; a run the host kills at the hook's 10 s
  timeout, which prints no deny (what the host then does was not measured here); and everything
  `scan-range.sh` misses (a secret split across lines, a shape `patterns.tsv` lacks).
- **Reads too much.** With `-a`, a pathspec or an earlier `git add`, every tracked change counts,
  including one in a file that commit leaves out, and so does every staged line, including one
  `-a` or `-o` would replace with the working tree's copy. A `$`-word pathspec reads every
  untracked file. A file a filter would transform is read as the working tree holds it. A commit
  only another remote holds counts as outgoing, even when the destination already has it (a URL
  naming the same repository as `origin`). A `cd` is followed to the end of the command, out of
  a `( )` subshell too.
- **Cost.** Every Bash call pays about 2.5 ms for the hook to exit when the command names no
  `commit` or `push`. A commit of 1 staged file costs about 47 ms. `git add x && git commit` costs
  about 86 ms, or 124 ms when the index already holds another staged change (the staged lines are
  read as well), and a push of 5 commits about 51 ms. Each is the median of 25 interleaved runs,
  measured on 2026-11-12; earlier figures are in the derivation file.

## Mods (Claude Code ≥ 2.1.291)

Since 0.11.0 the plugin also ships a hooks module, `hooks/redact.ts`, listed under
`modules` in `hooks/hooks.json` beside the classic hooks, which fire with or without it.
Since 0.19.0 it hooks no tool call: Code Mode (`CLAUDE_CODE_EXPERIMENTAL_CODE_MODE=1`)
refuses to start with a mod that checks tool calls, so tool-output masking, its Higgsfield
upload-URL exception, its withheld errors and the `CC_SECRET_REDACT` switch were removed.
Tool output is now flagged by `hooks/output-scan.sh`, and the write-back refusal moved to
`scan.sh`. With mods off in the host, on a CLI below 2.1.291, with `CC_SECRET_PROMPT=off`,
or with the `/config` option `cc_secret_prompt` off, the module passes everything through.
An organization that sets `allowManagedModsOnly` refuses the module and leaves only the
classic hooks (per the CLI's built-in sec-default mod documentation, not measured). Each
rule's standing is in the table at the top.

- **Write-back refusal.** A masked prompt or attached file carries `[REDACTED:<label>]`.
  `scan.sh` refuses a `Write`, `Edit`, `MultiEdit`, `NotebookEdit`, MCP write, or Bash
  heredoc or `echo`/`printf` into a file whose new text carries `[REDACTED:`, naming
  `CC_SECRET_PROMPT=off`: writing the placeholder would replace the real secret on disk. An
  `Edit` whose `old_string` and `new_string` leave the masked line out still works.
- **`@` mentions** (since 0.12.0). A file named after an `@` in a prompt is read with no
  tool call, so no tool hook sees it. Two checks cover it. First the
  module reads the file itself, only the mentioned lines when the mention names some
  (`@.env#L3`; an offset or limit below 1 widens the scan), and when a pattern matches
  outside the placeholder escape it refuses the mention: nothing of the file reaches the
  prompt, and a toast names the file and labels, since the refusal's own reason goes only
  to the debug log. Claude can still `Read` the file, unmasked; `output-scan.sh` then names the secret by label. A file the
  module cannot read (missing, or over the 4 MiB a plugin may read) is left to the engine,
  and so to the second check. A scan that throws or overruns its budget refuses the
  mention, with a toast naming `CC_SECRET_PROMPT=off`. **Gate** — `tests/redact.test.ts`,
  "@-mentions".
- **Attached files** (since 0.12.1). The text the engine attaches for a mentioned file
  (`file`, `already_read_file`) and for a file changed outside the session
  (`edited_text_file`) passes the same patterns on its way to the model: each match is
  masked as `[REDACTED:<label>]`, a line for the model names the labels and forbids writing
  them back, and a toast counts them. This catches what the first check cannot read: a file
  over 4 MiB, a notebook's decoded cells. The transcript keeps the engine's unmasked
  record; only the model's copy is masked. A redaction that fails after the file was read
  leaves the attachment out. **Gate** — `tests/redact.test.ts`, "attached files".

- **The prompt box** (since 0.13.0; `cc_secret_prompt` / `CC_SECRET_PROMPT`, default on).
  - **Painting.** While you type, `prompt.edit` paints each secret-pattern match in the draft
    red and underlined. It scans the first 100,000 characters, within the 50 ms that hook is
    allowed; a 100 KB draft measured 16 ms median and 24 ms on the worst input found.
  - **The question at Enter.** A prompt you typed (origin `composer`), sent from a phone or the
    web through Remote Control (`bridge`), or run with `claude -p` (`sdk`) that holds a match
    raises one question: Mask and send, Send as typed, or Cancel.
    - Mask replaces each match with `[REDACTED:<label>]`.
    - Cancel drops the prompt; the draft comes back with Up, from your local history.
    - A dismissed question, a typed answer or a `-p` run with nobody to ask sends the masked
      text, never the secret.
  - **Slash commands.** A slash command's arguments are expanded before this check runs, so a
    rewrite here never reaches the model. A command holding a secret is therefore offered only
    Send as typed or Cancel, and is dropped on anything else.
  - **Failure.** A check that fails keeps back a prompt holding a secret, and sends a clean one.
  - **Standing:** **Gate** — `tests/redact.test.ts`, "prompt box". **Recorded** — the live probe
    named in the table above.

Residuals, stated:

- **Where it fails open.** An unusable `hooks/patterns.tsv` is logged once, and every
  prompt, `@` mention and attachment then passes unscanned (the write guard denies
  instead).
- **Private keys.** A key body arriving without its `BEGIN` line in the same text is never
  matched. In a test or fixture file, a real key whose body is under 64 base64 characters (counted
  in whole words of 16 or more) or one character repeated passes the write guard and the commit scan. A `BEGIN` literal, PGP's included (since 0.20.0), masks everything up to the next
  `END` literal in that text. A base64-encoded key wrapped over several lines is masked on its
  first line only, though the question at submit speaks of the whole value: pick Cancel for such
  a key. A mask can name several labels joined by `, ` and can cover a large region.
- **Not scanned through `@`.** A mentioned PDF or image, which the engine sends as a
  document or image with no text to scan (the mention check's raw read of a compressed PDF
  matches nothing); an MCP resource mention; and text-bearing attachment kinds outside
  `file`, `already_read_file` and `edited_text_file`, such as `nested_memory` (a nested
  `CLAUDE.md`, an `@`-import in it included).
- **The prompt box.**
  - **Not painted:** a large paste that the prompt box collapses to `[Pasted text #1 +N lines]`,
    or a draft recalled with Up. Both are still checked at Enter. CLI 2.1.300's
    `prompt.change` hook, raised for a recall, a clear, an undo or a plugin's fill, does not
    close this. Its hook only observes: the host discards what it returns. Repainting
    through `$.prompt.fill` would rewrite the draft, resetting a `!` shell draft to prompt
    mode and moving the cursor to the end (2.1.300's own code). And registering it at all
    stops this module loading on 2.1.291, where `claude plugin validate` and
    `claude plugin test` both fail on `"prompt.change" is not an event` (measured). An
    event name must be a literal, so no version check can guard it.
  - **Not checked:** a prompt from a plugin, another session, a background task, a scheduled
    task or an MCP channel (any origin but `composer`, `bridge` and `sdk`).
  - **Send as typed sends the secret**, by your choice.
  - **Cancel's history:** the draft it keeps in history holds the secret, in the local
    `history.jsonl` (live probe, 2.1.294). From 2.1.295 the host no longer saves a dropped
    prompt as typed, so whether Up still brings Cancel's draft back is unmeasured.
  - **By CLI version**, each from the host's changelog and none re-measured here, since each
    needs a live session:
    - below 2.1.295, a prompt this check masked or dropped was still saved as typed, to
      `history.jsonl` and to the transcript's queued-prompt records, so Mask and send left
      the secret on disk, though not in the request;
    - below 2.1.296, Esc or an interrupt while the check ran could send the prompt unchecked;
    - below 2.1.299, a prompt with a pasted image, or an image the host could not read,
      could lose the mask and go as typed;
    - below 2.1.300, the session-title request and the OpenTelemetry `user_prompt` event
      carried the prompt as typed.

    The guard still runs from 2.1.291, the mods floor. Below each fix one path leaks, and
    turning the guard off there would leak on every path. Its version check could raise
    the floor; it does not.
- **Not matched.** An assigned literal whose name carries more than twelve `_`/`-` segments
  after its last keyword, or a segment over 64 characters between that keyword and the
  `:`/`=`, passes the mod, `output-scan.sh` and `scan.sh`: the shared pattern bounds the name
  so JavaScript's regex stays linear.
- **Tool output** (`output-scan.sh`). Flagged, never masked: the value stays in the model's
  context and the transcript. Not read: output past 1 MiB, a `base64` field, JSON keys (a
  value under a key such as `password` passes unless a provider pattern matches it alone).
  It repeats on every call that shows the same value. An assigned value whose directory part
  happens to exist under the call's cwd is read as a path and passes; one relative to a
  directory the command `cd`-ed into is not, and is flagged.
- **Not refused.** A `[REDACTED:` token written through a Bash write `scan.sh` does not read
  (`sed -i` text, interpreters, `cp`/`mv`).
- **Refused by mistake.** The same token in a file that quotes it on purpose — a spec, a
  test, this README, a script that greps for it — is refused too, even in a session that
  masked nothing: the refusal reads the new text, not where it came from.
  `CC_SECRET_PROMPT=off` (or `0`, `false`, `no`) gets past it and also stops prompt masking.
  Standing: **gate** — `scripts/__tests__/scan-hook.test.sh` pins each tool and the switch.
- **Signals.** The toast is transient; afterwards only the mask text and the model's note
  show that a prompt or attachment was masked. The parity harness covers only its fixtures.
