# secret-scanning hooks and harnesses: the comment text moved out of the code (2026-10-04)

The text below was moved verbatim on 2026-10-04 from the files named in the `##` headings, with only each comment's `# ` leader removed; the lines each file kept are not repeated here. A pointer by name was left in each file, `# Why, limits, history: rationale/derivations/plugin-secret-scanning.md § <heading>`. Standing: `recorded` — no gate reads this file, and its dates, measurements and citations are as they stood on the day it moved.

`scripts/scan-range.sh` moved on 2026-10-28: its header as it stood, with the `# ` leader and the indentation before it removed; the file kept a header of three lines.

## plugins/secret-scanning/hooks/scan.sh

### Header: the shebang

```text
Absolute-path shebang not `/usr/bin/env bash`: the fail-open guarantee must hold
even under a stripped PATH where `env bash` exits 127.
```

### Header: what it denies

```text
PreToolUse secret guard. DENIES a Write/Edit/MultiEdit/NotebookEdit, an MCP file
write, or (0.9.0) a Bash command whose heredoc or echo/printf lands text in a file,
when that text introduces a high-confidence secret, before it reaches disk.
Fail-open: any error, or a missing jq, exits 0 (allow) and never blocks legitimate
work. Only high-confidence provider patterns deny — matching is shape-only: a fixture
that still matches a pattern's shape (an AKIA-shaped fake) is denied; non-matching
shapes (sk_live_placeholder, short values) pass.
```

### Header: PLACEHOLDER EXEMPTION (0.5.0)

```text
PLACEHOLDER EXEMPTION (0.5.0), the one departure from shape-only. The deny has no
bound and no allow-file, so a write it refuses is refused on every retry, and the
reason text's own advice — "use an obviously-fake value" — was unfollowable for
the two shapes that came up: AWS's documented example key `AKIAIOSFODNN7EXAMPLE`
matches the AKIA shape by construction (every AWS doc key ends in EXAMPLE), and
an `.env.example` line `STRIPE_SECRET=<test-key prefix + a run of x's>` matches
the assigned-literal shape (the literal is not spelled out here: GitHub's own push
protection flags the x-run form as a Stripe test key, which is the point). The only
exits were a Bash heredoc around the guard (a route 0.9.0 closed, below) or
uninstalling it. So a matched VALUE is released when it is a placeholder by
its own text: it ends in EXAMPLE (the AWS convention), it is one character
repeated (xxxx…, 0000…), or it carries a placeholder word (example, placeholder,
changeme, your-/your_, dummy, redacted, sample, fake, todo). A real secret that
happens to contain one of those words passes — that residual is stated, small,
and smaller than a deny that cannot be satisfied. The check is applied to the
VALUE only, never to the variable name, so `EXAMPLE_TOKEN=<real>` still denies.
```

### Header: BASH WRITES (0.9.0)

```text
BASH WRITES (0.9.0). Until 0.9.0 this guard matched the host write tools only, and the
header above named the heredoc as the way around it. Measured 2026-09-25
(rationale/2026-09-25-session-plugin-usage-review.md, finding 1): the host steers file
writes through Bash (auto mode `bashFirst`), one session's main thread wrote 233 files
through Bash against 5 through Edit/Write, and in that session the one deny guard on
the default write path never ran. On `Bash`, when cc_bash_write_targets (shared block
below) finds at least one write target, the guard scans the text that will land in a
file — heredoc bodies and echo/printf arguments whose pipeline writes a file, read by
cc_bash_write_chunks (shared block below) — with the SAME patterns and placeholder exemption as the
Write path, through one scanner (scan_for_secret). The deny names the file the
offending chunk writes. Every target counts, inside the project or not: the Write
path never filtered by location, and a key in /tmp/deploy.env is a key on disk. No
per-call cap either — the scan reads command text, never a file, and a cap would let
the ninth heredoc through; a pathological command can still outrun the timeout, which
fails open, like every other error here.
```

### Header: NOT caught on Bash

```text
NOT caught on Bash, stated: a command with no write target (a live key in a
`curl -H` header is a different problem — it leaves the machine, not lands on disk);
interpreter writes (python open(), php file_put_contents); `cp`/`mv` of a file that
already holds a secret; sed/perl -i replacement text; and the gaps
cc_bash_write_chunks lists. command-guard owns DESTROYING a live `.env` (truncation,
overwrite); this guard owns a secret ENTERING any file, `.env.example` included, and
never asks whether the target exists.
```

### The off-switch

```text
OFF-SWITCH. Until 2026-09-15 this guard had none: the only way out was
uninstalling the plugin. Every other guard in the marketplace ships one,
and a global install makes "turn it off here" a real need.
```

### The MCP arm: apply_patch and create_new_file

```text
An MCP server that writes files bypasses the four host tool names entirely, and
a session driving the IDE writes every file through one. Keys verified against
the shipped tool schemas on 2026-09-14 (JetBrains MCP): create_new_file takes
`pathInProject` + `text`; apply_patch takes `input` (alias `patch`) carrying the
whole patch, whose added lines are what a secret would ride in on, and no single
path — hence the empty `file` below, which only affects the message, not the deny.
Residual, stated: this covers the servers whose key names are listed here. A
server using different keys writes past this guard, as every non-listed tool did
before. The matcher in hooks.json and this case must widen together.
```

### placeholder and detect

```text
`--` is load-bearing: the private-key pattern starts with dashes, and without
it grep parses the pattern as options and the pattern never matches.
one character repeated for the whole value
detect <label> <ERE>: the first pattern whose match survives the placeholder
test sets the hit. Every match of a pattern is checked, not just the first — a
file can carry a placeholder AND a real value.
```

### detect_i

```text
Case-INSENSITIVE twin, for the generic assigned-literal rule only. The provider
patterns below must stay case-sensitive: `AKIA`, `AIza`, `sk_live_` and the PEM
header are literal provider prefixes, and -i would loosen them toward noise
(`aiza`+35 chars matches far more prose than the real key shape does).
the VALUE is the run of value characters at the end of the match; the
placeholder test must not see the variable name
```

### scan_for_secret

```text
scan_for_secret <text> — THE scanner, one for both paths: resets `hit`, then sets it
to the label of the first pattern whose match survives the placeholder test.
```

### The assigned-literal rule: two widenings

```text
Two widenings, both forced by where assigned literals actually live: .env,
compose `environment:`, Actions `env:`, k8s manifests, Dockerfile ENV.

1. CASE-INSENSITIVE (detect_i). Those surfaces name variables in UPPERCASE by
   convention. Matched case-sensitively, this catch-all tier — the one that
   exists precisely to cover what the provider patterns miss — let `SECRET=`,
   `API_KEY=`, `TOKEN=` and `PASSWORD=` through while denying their lowercase
   twins on identical values.
2. SEPARATOR TAIL `([_-][A-Za-z0-9]+)*`. The trigger word used to have to sit
   immediately before the operator, so the canonical `AWS_SECRET_ACCESS_KEY=`
   missed: after `SECRET` comes `_ACCESS_KEY`, not `=`. The tail is restricted
   to `_`/`-` separated segments on purpose — that is the env-var naming shape.
   It deliberately does NOT match camelCase, so `tokenizerConfig = "<long>"`
   stays clean while `AWS_SECRET_ACCESS_KEY=<long>` denies.

The old harness only exercised `api_key = "..."` — lowercase, no tail — so a
green run never showed either hole.
```

### The URL-credential rule

```text
A credential that lives in a URL rather than in an assignment. `DATABASE_URL=
postgres://admin:<pw>@db/app` in a .env, a tfvars connection string, a compose
`POSTGRES_*` DSN, a Helm values DSN — none of them is a provider key and none of
them has 24 characters after a `secret=`-shaped operator, so the whole file passed.
The password run is bounded at 6+ so `redis://localhost:6379` (no password) and
`https://user:@host` do not match; it excludes `/?#` because RFC 3986 userinfo
cannot contain them, which is what keeps `https://host:8080/mail?to=a@b.com` out;
and it refuses a leading `$`/`{` so the CORRECT shape, `postgres://u:${DB_PASS}@db`,
is not denied on every retry (measured — the first draft denied it). NOT caught,
stated: a real password that itself begins with `$` or `{`, one under 6 characters,
and any credential in a URL whose scheme is not in the list.
```

### The Slack webhook rule

```text
A Slack incoming-webhook URL is a bearer credential in URL clothing: anyone holding
it posts as the app, forever, and it matches no `secrets.`-shaped assignment. NOT
caught: any other vendor's webhook URL — each has its own shape and this is the one
that came up.
```

### The Bash branch

```text
Cheap exit for the common case — a Bash call that writes no file — before any
chunk is read.
Keep the chunks whose writer names a file; remember that file for the message.
```

### The Write branch

```text
Collect the text being written across the tool shapes.
```

### The reason text: the off-switch named

```text
Name the escape in the message that blocks you: an off-switch documented only in a
CHANGELOG is not reachable by the person it exists for.
```

### Moved 2026-10-28

The comments below left the file on 2026-10-28, verbatim with only the `# ` leader and its indentation removed; each is introduced by the code line it sat above, as that line read on the day it moved.

Header:

```text
scan.sh (PreToolUse on Write, Edit, MultiEdit, NotebookEdit, MCP apply_patch/create_new_file and Bash; payload on stdin) — denies a write whose new text
  (for apply_patch, the whole patch), Bash heredoc body or echo/printf argument landing in a file carries a high-confidence, non-placeholder secret,
  and a Bash write of redact.ts's [REDACTED: marker unless CC_SECRET_REDACT is off (Write/Edit carrying it are redact.ts's to refuse).
  PostToolUse on the same tools, and PostToolUseFailure on a Bash call that exited non-zero (hook_event_name), warning only: after a python,
  node, php, ruby, perl, deno, bun, cp, mv, install or patch run,
  on the same patterns in what each file git reports changed since this lane's previous call added (the whole file when HEAD lacks it, else its
  `+` lines against HEAD, so a line any uncommitted edit added is judged again). State: that lane's marker in the plugin's data dir
  (CLAUDE_PLUGIN_DATA), else <root>/.claude/secret-scanning/ behind a `*` .gitignore.
Off: CC_SECRET_SCAN=off. Fails open: a timeout, a missing jq or any error but a bad pattern file allows the write.
Fails closed: a missing or malformed hooks/patterns.tsv, the pattern source, or a missing hooks/patterns.sh, its reader, denies every write with
  text to scan (the PostToolUse lane stays silent).
CC_SECRET_SCAN unset: the /config option cc_secret_scan decides.
Misses: a URL password under 6 characters or led by `$` or `{`, a URL scheme not listed, a webhook URL other than Slack's; a real value holding a
  placeholder word; an MCP write tool with other key names; on Bash, a command with no write target, interpreter writes and cp/mv before they
  land, sed/perl -i text and what cc_bash_write_chunks misses; a command that outruns the hook timeout (no per-call cap). After the fact: changed
  files past the eighth (MAX_BASH_EFFECTS), text past 1 MiB per file, the redaction marker, and the bash-write-effects block's misses; a file
  anything else changed since the lane's previous call (an IDE, a parallel agent) is read as that run's write.
```

Above `detect() {`:

```text
detect <kind> <label> <flags> <ERE> — sets hit to <label> when a match of <ERE> in $text is no placeholder; a no-op once hit is set.
grep needs `--`: the private-key pattern starts with dashes, which grep would read as options.
```

Above `scan_for_secret() {`:

```text
scan_for_secret <text> — the one scanner for both paths: resets hit, then sets it to the first label whose match is no placeholder.
The first non-empty text loads $pat_file; an unusable one ends the run with a deny.
```

Above `if [ "$event" = PostToolUse ] || [ "$event" = PostToolUseFailure ]; then`:

```text
The PostToolUse lane: the write has landed, so it warns and never denies. It reads what an interpreter, cp, mv, install or
patch run changed (the bash-write-effects block), each file judged on what it added: the whole file when HEAD lacks it, else
its `+` lines against HEAD. The effects are read with the old marker, then the marker is dated, on EVERY call this lane sees,
a failed Bash call's PostToolUseFailure included.
```

2026-12-19 (0.21.0): the lane sets `file` to each path the effects block printed before it scans that file, so `pat_fixture_key` (§ patterns.sh, pat_fake_key) judges a private key header by its own path, as the PreToolUse lane does for a Bash target. Until then `file` was unset here, so a bodiless fixture key a script wrote into `tests/fixtures/` drew the warning the same key passes through a Write or a heredoc without. The path is absolute under the root `cc_state_root` gave the effects block, the root `pat_fixture_key` takes from the same cwd. Proof: `scan-hook.test.sh`, "a bodiless fixture key a python run wrote into tests/fixtures is silent"; the same payload warned with `- tests/fixtures/key.pem: a private key block` against the hook before the edit; 251 pass.

Above `redact=$(cc_option CC_SECRET_REDACT on | tr '[:upper:]' '[:lower:]')`:

```text
redact.ts masks a secret in tool output as [REDACTED:<label>] and refuses Write/Edit carrying it; through Bash, the
same write-back would replace the real value on disk. With redaction off no mask is ever shown, so the text is quoted.
off, 0 and false in any case, as redact.ts's switchOn reads the same variable.
```

## plugins/secret-scanning/hooks/unicode-scan.sh

### Header: the shebang

```text
Absolute-path shebang not `/usr/bin/env bash`: the fail-open guarantee must hold
even under a stripped PATH where `env bash` exits 127.
```

### Header: what it scans

```text
PostToolUse scan for INVISIBLE characters in text the model just wrote or read.
Warns — never blocks — naming the codepoint and the line, on:

  U+200B-U+200D  zero-width space / non-joiner / joiner
  U+2060         word joiner
  U+FEFF         zero-width no-break space (BOM), mid-file only; since 0.15.0 not a
                 lone one leading a *.log line or tab-separated field, where GitHub
                 starts each step's output (gh run view --log puts it after the job
                 and step fields; a saved CI log drew the warning for it)
  U+202A-U+202E  bidirectional overrides (the "Trojan Source" class, CVE-2021-42574)
  U+2066-U+2069  bidi isolates
  U+00AD         soft hyphen
  U+E0000-U+E007F  Unicode tag block — the "invisible instruction" carrier
```

### Header: WHY A SCRIPT AND NOT PROSE

```text
WHY A SCRIPT AND NOT PROSE. The model cannot see these characters. They do not render,
they survive copy-paste, and in the bidi class they make source code display in an
order different from the order it executes — a reviewer reads one program and the
compiler reads another. No amount of instruction helps with a byte that is not shown;
only a scanner reports it. This is the one rule in this plugin whose subject is
invisible by definition.
```

### Header: WHY PostToolUse AND WARN, NOT PreToolUse AND DENY

```text
WHY PostToolUse AND WARN, NOT PreToolUse AND DENY. Two reasons, both measured rather
than assumed: legitimate zero-width joiners appear in emoji sequences and in Arabic,
Persian and Indic text, so a deny would break writing those languages; and the
interesting case is usually a file being READ — content arriving from outside the
session, where blocking the read helps nobody and knowing what is in it does.
```

### Header: WHAT IT DOES NOT CATCH

```text
WHAT IT DOES NOT CATCH, stated because the README tiers it:
  - Homoglyphs (Cyrillic а in an ASCII word). Those are visible, just not distinct;
    a different check with a different false-positive profile.
  - Anything in a file the session never touched, and a file Bash wrote in a way
    cc_bash_write_targets cannot see (see BASH WRITES below).
  - The hostile case specifically: it reports presence, not intent. A zero-width run
    inside a prompt-shaped sentence and one inside a CJK string look identical here.
```

### Header: BASH WRITES (0.9.0)

```text
BASH WRITES (0.9.0). The host steers file writes through Bash heredocs, and in one
measured session the main thread wrote 233 files through Bash against 5 through
Edit/Write (rationale/2026-09-25-session-plugin-usage-review.md, finding 1), so a file
written that way was never scanned. On `Bash` the hook takes the command's write
targets from cc_bash_write_targets (shared block below), resolves a relative one
against the payload `cwd` — the Bash tool's own cwd, which is what the shell resolved
it against — keeps those under the project root (cc_state_root) that now exist as
regular files, and scans each exactly as a Write. Cheap by construction: a Bash call
with no write target costs one awk pass and exits before any root lookup, and at most
8 targets are handled per call, so a mass-write command cannot make one call slow.
Residual, stated: the 9th target on, cp/mv destinations, interpreter writes, and a
path held in a variable are not scanned.
```

### Header: STATE and the off-switch

```text
STATE. None under the project: the one-shot marker lives in $TMPDIR, so the
state-root conversion has nothing to move; cc_state_root is here only to bound WHICH
Bash targets count.

CC_UNICODE_SCAN=off disables it. Fail-open on every error path.
```

### report_file

```text
report_file <path> — prints this file's warning (lead sentence, then one line per
hit), or nothing when the file is clean, too big, unreadable or already reported.
Bound the read: a scanner that stalls on a 2 GB file is a latency bug, not a guard.
`tr -d` is load-bearing: BSD wc pads its output ("      26"), and the numeric
guard below would reject that as non-numeric and silently disable the whole hook.
```

### report_file: the one-shot marker

```text
One-shot per file per session: the same file is read and written repeatedly, and a
warning repeated on every touch is a warning nobody reads. The shot is SPENT only
by a warning (below, after the scan found something). Until 0.9.1 the marker was
claimed before the scan, so a clean first touch used up the file's one warning and
invisible characters written into it later went unreported — "warns once" read as
"checks once". Bash-written files made that the common path: a file is created by
one heredoc and appended by the next.
Claim the shot now. mkdir is atomic: of two concurrent hooks on the same file,
exactly one reports.

0.15.0: the key was the transcript path (else the session id) and the file, so the
same mockup HTML warned once in each of three read-only reviewer subagents in one
measured session. It is now the date, the project root (cc_state_root of the payload
cwd), the file and the codepoints the scan found with their positions dropped: one
warning per project, file and day, and again that day only when the set of invisible
characters changes, so a reflowed file stays quiet and an added character speaks.
Accepted cost: a new session the same day is not told about an unchanged file it
reads, and the day turns at local midnight.

0.15.0, review round (2026-10-15): that per-day key was reverted. The warning exists for
the model context that ingests the hidden text, and a subagent or a later session that
Read a file with tag characters was never told. The key is now the session_id plus the
payload's agent_id (the transcript path when there is no session_id), the file, and a
sha1 of every hidden codepoint in order. Premise checked before keying on session_id:
the 2026-09-29/10-01 candor probes show SubagentStart, SubagentStop and Stop carrying one
session_id and a PostToolUse inside the subagent carrying an agent_id, and a subagent
transcript's own sessionId field reads the parent's session (checked on a local
transcript, 2026-10-15) — so session_id alone dedups subagents, and agent_id is what
tells them apart. The digest covers codepoints past the six the report names: the old
key was built from the report, so six U+200B and a seventh turned into U+202E stayed
silent. Cost: a file with hits is read whole, as a clean one always was (1.87 MB with
110k hits, 31 -> 208 ms; clean, 200 ms).
```

### The Bash branch: resolving a target

```text
Logical `cd && pwd` folds `..` without resolving symlinks, so the result keeps
the spelling cc_state_root used and the prefix test compares like with like.
A relative target resolves against the payload cwd: that IS the shell's cwd.
```

### Moved 2026-10-28

The comments below left the file on 2026-10-28, verbatim with only the `# ` leader and its indentation removed; each is introduced by the code line it sat above, as that line read on the day it moved.

Header:

```text
unicode-scan.sh (PostToolUse on file writes and reads, Bash included, and PostToolUseFailure on Bash; payload on stdin) — warns once per model
  context (a session's main thread, each subagent) and file, again only when the file's invisible characters change, never blocks,
  naming line and codepoint, when a file the call wrote or read holds a zero-width, bidi, soft-hyphen, mid-file BOM or Unicode tag character
  (a lone BOM leading a `*.log` line, or a tab-separated field of one, is a CI step's encoding and skipped);
  after a python, node, php, ruby, perl, deno, bun, cp, mv, install or patch run, also each file git reports changed since this hook's previous call.
Off: CC_UNICODE_SCAN=off or CC_REMIND=off. Fails open on every error path; its one-shot markers live in $TMPDIR, its one bash-effects marker in
  the plugin's data dir (CLAUDE_PLUGIN_DATA), else <root>/.claude/secret-scanning/ behind a `*` .gitignore.
CC_UNICODE_SCAN / CC_REMIND unset: the /config options cc_unicode_scan / cc_remind decide.
Misses: homoglyphs; intent (presence only); a file over 2 MB or not valid UTF-8; naming hits past the sixth in a file (they still pick the
  message and the one-shot); a file the session never touched; a character stored as a JSON backslash-u escape (a .ipynb or .json
  the session only read); an MCP apply_patch (no single path); on Bash, a
  target past the eighth, outside the project root, not an existing regular file or relative after an in-command cd, and cc_bash_write_targets' misses;
  after an interpreter run, changed files past the eighth (MAX_BASH_EFFECTS) and the bash-write-effects block's misses. Reads too much: a file
  anything else changed since this hook's previous call (an IDE, a parallel agent) is read as that run's write.
```

Above `{ IFS= read -r cwd; IFS= read -r sess; IFS= read -r hev; IFS= read -r ctx; } < <(printf '%s' "$input" \`:

```text
Interpreter writes: read the effects with the old marker, then date it, on EVERY call this hook sees (a Read too), so a
file an Edit changed or a command that wrote nothing is never read as the next run's write. A failed Bash call fires
PostToolUseFailure, whose envelope must name that event.
```

Above `key=$(printf '%s|%s|%s' "$ctx" "$file" "$digest" | cksum 2>/dev/null | cut -d' ' -f1)`:

```text
One warning per model context and file while the file holds the same invisible characters: each context that ingests the
text is told once. Claimed only after a hit, so a clean touch keeps the file's one warning; mkdir is atomic, so one of two
racing hooks reports.
```

## plugins/secret-scanning/hooks/patterns.sh

```text
Moved out of scan.sh on 2026-10-15 (0.15.0, review round): scripts/scan-range.sh had
re-implemented the loader, the placeholder rule and the assigned-value extraction, and
checked less — no edge-space, dialect, escape, empty-match or placeholder-probe check —
so a row scan.sh refused was applied by the sweep. One sourced file, as candor's
hooks/cite.sh is for its gate and /candor:check. scan.sh keeps its fail-closed contract:
a missing patterns.sh defines a load_patterns that fails, so every write with text is
refused as for a bad patterns.tsv; scan-range.sh exits 2. pat_value sets a variable
rather than printing, so a secret-row match costs no subshell in the hook.
```

### Moved 2026-10-28

The comments below left the file on 2026-10-28, verbatim with only the `# ` leader and its indentation removed; each is introduced by the code line it sat above, as that line read on the day it moved.

Header:

```text
patterns.sh — sourced, never run, by hooks/scan.sh (the write guard) and scripts/scan-range.sh (/secret-scanning:scan): one reader of
  hooks/patterns.tsv, so the guard and the sweep cannot disagree on what a row means, what is a placeholder, or which value is judged.
load_patterns <file>: reads <file> into pat_kind/pat_label/pat_flags/pat_re (secret and assigned rows, in file order) and the
  ph_i/ph_c placeholder alternations; returns 1 with pat_bad set when it is missing or malformed.
placeholder <value>: 0 when the value announces itself as fake. pat_value <kind> <match>: sets pat_v to the value a match is judged on.
```

### pat_pin and pat_grep (0.19.5, 2026-12-09)

A coordinator review of PR #360 asked for the pattern greps to stop depending on the user's locale. Under `tr_TR` or `az_AZ`, GNU grep's `-i` pairs `I` with U+0131 and `i` with U+0130, so `REDIS://` (an `I`) missed the `i`-flagged URL row and `HOST.DOCKER.INTERNAL` missed the loopback host; the mod folds ASCII in every locale. Checked by hand on 2026-12-09 in a `node:24-trixie-slim` container (GNU grep 3.11, glibc, `tr_TR.UTF-8` generated): with the 0.19.4 hooks under `LC_ALL=tr_TR.UTF-8` a real `REDIS://` credential was allowed and a default at `HOST.DOCKER.INTERNAL` denied; with these hooks, the reverse. `pat_pin` picks `C.UTF-8`, else `en_US.UTF-8`, the first one this grep reads as UTF-8: U+017F (two bytes) must match `-x .`, which a missing locale (read as C) fails. `LC_ALL`, not `LC_CTYPE`, because a user's `LC_ALL` outranks `LC_CTYPE`. A UTF-8 locale, not C, because `pattern-parity.test.sh` holds the hooks to grep's folding of U+017F and U+0131 under `C.UTF-8`, which `redact-core.ts` mirrors. With neither locale the greps keep the caller's locale, as before. `placeholder` keeps its own `LC_ALL=C`, and `scripts/scan-range.sh` exports `LC_ALL=C` and does not call `pat_grep`. Cost: one or two `grep` runs per hook call that loads the patterns. CI's runners are not known to carry `tr_TR`, so the harnesses' `tr_TR` cases print `NOT exercised` there; the U+017F-under-C cases run wherever a UTF-8 locale exists and fail against the 0.19.4 hooks.

### pat_fake_key: a fixture's private key header (0.21.0, 2026-12-19)

The 2026-12-18 harvest of 12 product sessions found 3 denies of a private key header that held no key: a task card under `.cc-artifacts/` quoting the header in prose, and tests asserting that a parser or this guard sees the header. Every other row has a way out through the placeholder words, but the header row's match is the header itself, so no word in the body or beside it released it, and `CC_SECRET_SCAN=off` was the only exit. The owner asked for the same kind of escape, limited to test and fixture paths and `.cc-artifacts/` docs, and only when the key body is absent or plainly fake.

What releases it: a match that starts with `-----BEGIN` (the PEM and PGP rows), in a path that, read relative to the project root, sits under `tests/`, `test/`, `__tests__/`, `spec/`, `fixtures/`, `__fixtures__/` or `testdata/`, or is named `*.test.*`, `*.spec.*`, `*_test.*`, `*_spec.*`, `test_*.py`, `*Test.php`, `*Test.java`, `*Test.kt` or `*.bats`, or is a `.md` under `.cc-artifacts/`; and every header in the text heads a fake body. A body is the base64 runs of 16 or more characters after the header, up to `-----END`, the next header or 12 lines, with a literal `\n` read as a line break. It is fake when it holds fewer than 64 base64 characters, `=` aside, or one character repeated. The 16-character floor is what keeps prose after a header in a task card from counting as a body, and a real key passes it on its first line (64 characters a line in PEM). A real key held in a JavaScript concatenation, flattened with spaces, or encrypted with `Proc-Type`/`DEK-Info` headers and no END was measured to deny in a test path (2026-12-19).

The root: an absolute path is read below the payload cwd's project root (`cc_state_root`), and a path outside it never qualifies, so a project that itself sits under a directory named `fixtures/` or `tests/` gets no escape for its `src/`. A relative Bash target is joined to the cwd first. `scan.sh` sets `file` before each Bash chunk is scanned (it was set after), so a heredoc into `tests/fixtures/key.pem` is judged by its own path. `scan-range.sh` reads the rows after the header's row from the same file (at most 40) as its body, so `commit-scan.sh` and `/secret-scanning:scan` agree with the write guard; a commit of a fixture the guard let in is not refused.

Not changed, stated: `output-scan.sh` still names a fixture header in a tool's output, and the prompt mask (`redact-core.ts`) still masks one; neither has a path. The base64-encoded key row has no such escape. Residual: a real key whose body is under 64 characters in runs of 16 or more, or one repeated character, passes in those paths; a key split into runs under 16 characters passes too.

Proof: `scan-hook.test.sh` 250 pass; a test file's key of one repeated character, a task card naming the header in prose, and a heredoc into `tests/fixtures` fail on 0.20.2. A real body in a test file and a project under `fixtures/` must still deny; dropping the root check turns the second red, and moving `file=` back after the scan turns the heredoc case red. `scan-range.test.sh` 35 pass, its new case red on 0.20.2 and with the body rows emptied.

2026-12-19, one helper. `scan.sh` and `output-scan.sh` each carried a `fixture_key` with the same path handling: join a relative path to the payload's cwd, take the root from `cc_state_root`, compute once per text. Both now call `pat_fixture_key`, which keeps the once-per-text result in `pat_fk` (each caller empties it for a new text) and calls the caller's `cc_state_root`, a pasted block this file does not carry. Each hook now reads cwd, and `output-scan.sh` the named file, in its first jq call, so a header costs no jq of its own. `scan-range.sh`'s `key_fixture` stays apart: its path is a git row name (the rev prefix cut under `--outgoing`), its root `git rev-parse --show-toplevel`, its body the rows after the header from the same file, with no cwd and nothing to remember, so it calls `pat_fake_key` directly. One edge moved: `output-scan.sh` given no cwd and a relative file path now judges the path's shape, as `scan.sh` did; Read, Write and Edit name absolute paths and the host sends cwd on every call, so no real payload reads differently. Proof: the harnesses are unchanged and green: `scan-hook.test.sh` 250, `output-scan.test.sh` 24, `scan-range.test.sh` 35, `pattern-parity.test.sh` 0 mismatches over 107 fixtures (node 24.24.0; node 20 cannot import `.ts`), the first two under bash 3.2 too.

Amended 2026-12-19 after review R4 (findings 2 and 6). The body counter took every run of 16 or more characters from `[A-Za-z0-9+/=]`, so names and a path on the line after a header counted: a Java test holding a quoted RSA key header and `;`, then `assertThatThrownBy(() -> load("src/test/resources/fixtures/keys/rsa.pem")).isInstanceOf(IllegalArgumentException.class)…`, summed 18 + 36 + 24 + 20 and denied. A body now counts whitespace-separated words only: quotes (`"`, `'`, backtick) dropped anywhere, a leading `(`, `[` or `{` and a trailing `,`, `;`, `)` or `}` stripped, a literal `\r` removed and a JSON `\/` read as `/`; a word counts when 16 or more characters remain and every one is base64. A key in a concatenation (`"MIIE…" +`), an array (`["MIIE…",`), a one-line string ending `";` or PHP-escaped JSON still counts. Residual: a body glued to code with no space (`load("MIIE…")` right after the header), or split into words under 16 characters, passes in those paths; four 16-letter words of prose within 12 lines of a header still deny. The deny for a header outside those paths said to end the value in `EXAMPLE` or use a placeholder word, neither of which can release a header; `scan.sh` now keeps the match beside its label (`hit_m`) and names this rule (`key_fix`) for a header, in the deny and in the warning after a Bash run. `commit-scan.sh` still gives the generic advice: it reads `scan-range.sh`'s labelled lines, not the match. Proof: `scan-hook.test.sh` 255 pass; the Java case is red on the earlier counter, the real-body case (now one `"…\n…";` string) is red with the trailing strip removed, and the deny and warning cases are red on the earlier `scan.sh`. The touched harnesses also pass under BWK awk 20250804 (Debian's original-awk, standing in for macOS awk, which is the 20200816 release and was not run) and under bash 3.2.57.

Amended 2026-12-19 after review V1 (finding 2). A key in a JSON string escaped inside Python source (a `"private_key"` value whose PEM lines are joined by `\\n`) carries a backslash before each `\n`; reading the `\n` as a line break left that backslash on the end of every body word, so no word counted and a real key passed in a test path, and the commit scan agreed. The trailing class now strips `\` with `,;)}`. The `\n` read itself needed no change: however many backslashes precede an `n`, the ones left over end a word, and the strip takes them, so `gsub(/\\+n/, …)` would add nothing a case can see. The same strip should count a properties file body continued with `\` too; that shape was not run (this session's own write guard refused the scratch fixture). Proof: `scan-hook.test.sh` 256 pass; "a test file's key in a JSON string of Python source" is red on HEAD's patterns.sh (255 passed, 1 failed) and with the backslash taken out of the class (`secret-scanning-key-body-backslash`). mawk 1.3.4 and busybox awk both strip a trailing `\` with the new class (checked on a two-line file); BWK awk was not run.

## plugins/secret-scanning/hooks/patterns.tsv

### The provider rows adapted from gitleaks (0.15.7)

Written 2026-10-31. Unlike the sections above, it was not moved out of code.

What shipped: before this release, a Write into `app.ts` passed `hooks/scan.sh` when it held any of these: `const key = "sk-ant-api03-…AA";`, the same key in an `Authorization: "Bearer …"` header, `GH_PAT=github_pat_…`, or `const t = "github_pat_…";`. Only `apiKey: "sk-ant…"` and `ANTHROPIC_API_KEY=…` were denied, on the generic assigned row. A researcher reported more that passed: OpenAI `sk-proj-`/`sk-svcacct-`/`sk-admin-` keys holding `T3BlbkFJ`, GitLab `glpat-`, Hugging Face `hf_`, AWS `ASIA`/`ABIA`/`ACCA` key IDs, Stripe `rk_live_`, SendGrid `SG.`, npm `npm_` and PyPI `pypi-AgEI…`. The provider rows were written before those formats existed. The redaction mod and `scripts/scan-range.sh` read the same file, so they missed the same values.

Source: gitleaks' default config, `config/gitleaks.toml`, fetched 2026-10-31 at commit `5f6ec56cfa6f8c67648d863582c7ae2f206d5c1c` (master, committed 2026-10-23). gitleaks is MIT-licensed, "Copyright (c) 2019 Zachary Rice" (its `LICENSE` at that commit). Rules used: `anthropic-api-key`, `anthropic-admin-api-key`, `openai-api-key`, `github-fine-grained-pat`, `gitlab-pat`, `huggingface-access-token`, `aws-access-token` (its prefix set only), `stripe-access-token` (`rk_live_` only), `sendgrid-api-token`, `npm-access-token`, `pypi-upload-token`.

How each rule was translated into this file's dialect:

- `\w` became `[A-Za-z0-9_]`, and `\-` inside brackets moved to the bracket's end. `(?i:[a-z]{34})` and `(?i)[a-z0-9=_\-\.]` now list both letter cases. `(?:` became `(`.
- Dropped: the leading `\b`, the trailing `(?:[\x60'"\s;]|\\[nr]|$)` group, every `entropy` filter and every keyword prefilter. Without lookaround, a boundary has to consume a character. That shifts the redaction mask, and it swallows the separator the next key's match needs. So a row also matches a prefix inside a longer word (`xhf_` + 34 letters), and the first N characters of a longer run. Only the provider prefix and the length carry the confidence.
- Some runs are open-ended where gitleaks gives a range: Stripe `{10,99}` and PyPI `{50,1000}` are capped above only so the trailing boundary can fire, and GitLab's `{20}` has no boundary at all. Here they are `{10,}`, `{50,}` and `{20,}`. The same texts match, and the mask covers the whole run instead of leaving its tail readable. Fixed-length formats keep the exact count: `{93}AA`, `{82}`, `{34}`, `{36}`, `{66}`.
- npm keeps its `npm_` prefix case-sensitive. gitleaks' `(?i)` covers the prefix as well, and this file keeps `i` off provider rows.
- AWS: the existing row gained `A3T[A-Z0-9]`, `ASIA`, `ABIA` and `ACCA`. Its `[0-9A-Z]{16}` body stays, rather than gitleaks' base32 `[A-Z2-7]{16}`, so no `AKIA` value that denied before passes now.

Not taken:

- Stripe `test` and `prod` keys, for both `sk_` and `rk_`. Test-mode keys reach no live data, and `.env.example` files carry them (`scan-hook.test.sh`, `.env.example x-run`).
- `huggingface-organization-api-token`. Its `api_org_` prefix reads like a snake_case identifier, and nothing in the report named it.
- `gitlab-pat-routable`. Its prefix is `glpat-`, which the open-ended row already matches.
- Every other gitleaks rule.

Order: the new rows sit after the Stripe live row, ahead of the URL and assigned rows. A key under a key-like name (`apiKey: "sk-ant-…"`) is now denied under its provider's label. The assigned row still matches it, so the mod's mask names both labels (`pattern-parity.test.sh` pins the text). Measured 2026-10-31: each row takes about 10 ms under `grep -oE` on a 1 MB line. The parity harness's redact timings stayed under its 500 ms bound (12 ms on the 300 kB `token-` line).

Residual:

- A real key holding a placeholder word (`todo`, `fake`, `xxxx`) is released, as on every row.
- `hf_` and `SG.` match inside a longer word.
- Any token format newer than that commit is missed.
- So is an OpenAI key whose halves are neither 58 nor 74 characters.

### The URL row reads case-insensitively (0.19.5, 2026-12-09)

Logged as a residual of #322/#323 (backlog L322-1, UNSURE because the loopback placeholder row already carried `i`). Reproduced 2026-12-09 against `scan.sh` before the change: a default password at `LOCALHOST`, `LOCALHOST:5432`, `LocalHost:5432/app` and `HOST.DOCKER.INTERNAL` denied, while the lowercase hosts, `127.0.0.1`, `0.0.0.0:3306` and `[::1]` with or without a port passed. Cause: the credential row was case-sensitive (`-`), so its optional host group did not match an upper-case host, the match ended at the `@`, and the placeholder row, which needs the host inside the match, never saw it. The placeholder row's own `i` could not help.

Fix: flag `i` on the credential row, not a host group spelled `[Ll][Oo]…`. RFC 3986 makes a URI's scheme (3.1) and host (3.2.2) case-insensitive, and the rest of the row is negated classes and digits that case does not touch. Side effect, kept: a real credential behind an upper-case scheme (`POSTGRES://admin:<pw>@db`) passed before, because the scheme alternation did not match it; it now denies. No tracked file in this repository holds such a URL (`git grep`, 2026-12-09), so the change denies nothing here.

The grep/JavaScript folding difference carries over safely: under a UTF-8 locale `grep -i` folds U+0131 into `i`, so `host.docker.` + U+0131 + `nternal` puts the host into the match, but the placeholder read runs under `LC_ALL=C` and does not fold it, so the URL denies; `redact-core.ts` folds the same characters before matching an `i` row and reads the placeholder on the original text, so it denies too (a `pattern-parity.test.sh` fixture). Under a `tr_TR` or `az_AZ` locale `grep -i` folds `I` apart from `i`, which this row's new flag would have carried into `scan.sh` and `output-scan.sh`; the same release pins their greps to a UTF-8 locale (the patterns.sh section, "pat_pin and pat_grep").

Settled without a user decision, as the safer option: `localhost.localdomain` stays out of the loopback list and still denies with a default password. Every surface reads this row, so `output-scan.sh`, `scan-range.sh`, `commit-scan.sh` and the mod changed with it. Harness: 13 cases fail with the 0.19.4 row and pass now (`scan-hook.test.sh` 5, `scan-range.test.sh` 2, `commit-scan.test.sh` 2, `output-scan.test.sh` 1, `pattern-parity.test.sh` 3).

### The Slack webhook row ends at the token (0.20.0, 2026-12-16)

Found by the 2026-12-15 gap hunt (probe SS3). The row ended in `.{16,}`, so its match ran to the end of the line, and the placeholder rows judge the whole match: `TODO` in a trailing comment, or `sample` in a `#samples` channel later in the same JSON line, released a live webhook. So did the documented placeholder URL before or after a live one on the same line, because the two were one match. The sweep, the commit scan, the output flag and the mod read the same row.

Fix: the tail is `[A-Za-z0-9]{16,}`, and the placeholder rows are untouched. The run stays open-ended, so a fixture token that ends in `EXAMPLE` is still inside the match and still passes.

Verdicts that moved besides the gap, measured on 2026-12-16 against `scan.sh` with the old and the new row:

- `<token>-EXAMPLE` passed and now denies: the `-` ends the match, as it does on the other letters-and-digits rows (`ghp_`, `npm_`).
- A tail whose first 16 characters hold anything but letters and digits (`REPLACE_WITH_REAL_TOKEN`, `${VAR}`) denied and now passes, because it is not a token.

`pattern-parity.test.sh`: two fixtures were changed to the new behaviour. A CR inside the tail now passes on both sides (its first run is 8 characters). Eight astral characters now pass on both sides; that was a declared divergence, because `.{16,}` counted 8 code points in grep and 16 UTF-16 units in JavaScript. No row uses an unescaped `.` any more, so no fixture exercises the `s` flag in `redact-core.ts`, which makes JavaScript's `.` match a CR as grep's does. A new row with a `.` needs a CR fixture again.

Residual: a live token that holds a placeholder word (`todo`, `fake`) is released, as on every row.

### The shapes of gap probe SS2 (0.20.0, 2026-12-16)

Found by the 2026-12-15 gap hunt: twelve writes, each holding a key no row matched, passed `scan.sh`.

Where each shape comes from:

- Shopify, DigitalOcean, age: gitleaks' `shopify-*`, `digitalocean-*` and `age-secret-key` rules at the commit named above, translated the same way (boundary groups, entropy and the `(?i)` on `dor_v1_` dropped). The four Shopify and three DigitalOcean rules differ in one or two letters, so each family is one row. The age row adds `PQ-`, which gitleaks lacks: `age-keygen` writes a post-quantum key by default, and its body is also 58 characters (age's `pq.go` and `cmd/age-keygen/keygen.go`, read 2026-12-16).
- Groq, OpenRouter: gitleaks has no rule. Prefix and length as trufflehog's detectors state them, 52 letters or digits and 64 hex characters.
- Azure: an account key is 64 bytes, so 86 base64 characters and `==`. A sha512 digest has the same shape (a lockfile's `integrity`), so the row needs a name ending in `account`, `storage` or `access` and `key`: the connection string, the az CLI's `AZURE_STORAGE_KEY`, `primary_access_key` in a Terraform state. The label says account key because a Cosmos DB connection string uses the same name and length.
- Supabase: an anon key and a `service_role` key differ only in the payload, so the row looks for `"service_role"`, quotes included, inside the base64. Base64 spells a word three ways, by its byte offset modulo 3: one fragment each, cut to the characters that do not depend on the neighbours. The name is not needed, so the assigned row is unchanged. `eyJ` starts the header; the payload starts `ey` only, because an indented one begins `eyAg`.
- Encoded PEM: three fragments of `PRIVATE KEY`, the same way, after the encoded `-----BEGIN `. It matches the value, not the name `client-key-data`, so a TLS secret's `tls.key` denies too. At least 20 characters must follow, so code that compares against the encoded header alone passes. The gap of 120 lets an `EC PARAMETERS` block stand before the key.
- PGP: the private key row takes an optional ` BLOCK`. `redact-core.ts` takes it in its BEGIN and END forms, and reads PGP's armour headers (`Version`, `Comment`, `Hash`, `Charset`, `MessageID`) as header lines, or a block pasted without its END would be masked on its BEGIN line only.

Released by a fragment, as placeholder rows: Azurite's key and the Cosmos DB emulator's key by their first 16 characters, and the issuer `"supabase-demo"` at the offset where the Supabase CLI's demo key and the self-hosting `.env.example`'s both carry it. The Cosmos DB key was not in the probe: the Azure row would have started to deny it. These are the first placeholder rows without flag `i`.

Bounds: BSD grep takes no repeat above 255. `{10,100}` on the JWT header keeps JavaScript linear; without it a 60 kB line of `eyJ` took 1,070 ms, with it 5 ms (`pattern-parity.test.sh` times it).

The payload before the role has no bound. With `{0,200}` there, GNU grep under the C locale, which `scan-range.sh` runs in, slowed down on payloads of varied length: 5.3 MB of JWTs with payloads of 50 to 195 characters took the row 4.0 s, and 0.1 s under C.UTF-8. A commit of ten such files, 9.4 MB, then cost `commit-scan.sh` 7.2 s of its 10. Without the bound it costs 0.5 s, and the row finds a role past 200 characters too. A `.ey` must come first, so JavaScript stays linear. Giving `scan-range.sh` a UTF-8 locale was the other way out, and was not taken: in a file that is not UTF-8, a row with a negated class would stop at the first stray byte.

Measured 2026-12-16, median of 9, old rows against new: a one-line Write 52 and 75 ms, 1 MB of base64 310 and 409 ms, 1 MB of anon keys 299 and 388 ms; `output-scan.sh` on one line 15 and 18 ms. Every tracked text file of this repository, 300,840 lines, gave no new match.

Residual:

- The encoded-key row reads the whole body, so the mask can cover it, and a placeholder word can occur there by chance: 0.19% of random RSA-2048 bodies and 0.33% of RSA-4096 ones, 20,000 each. Such a key passes.
- An encoded key wrapped over several lines denies on its first line, and the mod masks that line only, though its question speaks of the value. Masking on as after a PEM `BEGIN` with no `END` was tried on 2026-12-17 and taken back: after a one-line key with no padding it removed `DEBUG=true` and `PORT=8080`, whose characters are all base64. One with an `EC PARAMETERS` block first is missed when wrapped, since no single line holds both marks.
- The encoded-key row knows `-----BEGIN ` at byte offset 0 only, so a key behind a certificate, or behind one blank line, is missed in two of three positions.
- An Azure key is missed after `=>` or `:=`, as `<add key="StorageAccountKey" value="…"/>`, in JSON held in a string, and under a numbered name. A webhook with `\/` for `/` is missed, and so is Supabase's newer `sb_secret_` key where no secret-like name stands before it. Run on 2026-12-17.
- A `service_role` key with more than 200 payload characters after the role, or a header over 103, is missed. A live key whose payload carries the issuer `supabase-demo` at the demo keys' offset is released; at the two other offsets it denies.
- An Azure key with no such name beside it (an argument, `AZURE_KEY=`) is missed.
- The slowest 1 MB found for `scan.sh`: JWTs that repeat the encoded role ten times in each payload, 1.6 s, and 4,765 real-shaped `service_role` keys, 1.4 s. An earlier run recorded 7 s on a text it did not keep; ten shapes of it tried on 2026-12-16 took at most 2.6 s with the bounded row.

Harness: 46 new cases in `scan-hook.test.sh`, 24 of which fail on the old rows; 12 new fixtures in `pattern-parity.test.sh`, 9 of which fail on the old rows and core. Removing any one alternative, fragment, exemption or `BLOCK` turns a case red.

### A URL password must be a whole <name> template (0.21.0, 2026-12-19)

Open finding L13 (2026-12-18): 0.20.2 released a `<password>` template by adding `<` to the first-character class the credential row refuses, which released every password whose first character is `<`, a real one included. The README said so. The class is back to `[^@ /?#${]`, and a placeholder row, `^<[A-Za-z0-9_-]+>@`, releases a value whose password, read from its start as for every URL credential, is `<`, a name of letters, digits, `_` or `-`, and `>` right before the `@`. The row is anchored, so it can only release a judged value that starts there, and a provider token or an assigned value never does. Both engines read it alike (no [:class:], no backslash); `pattern-parity.test.sh`'s "URL with a <password> template" fixture is its parity proof. `scan-hook.test.sh` gains the case that failed on 0.20.2: a `<`-led real password with no closing `>`. A template with a space, a dot or a brace inside the angle brackets is no longer released by this row; a space already ends the match, so `<your password>` still passes.

Amended 2026-12-19 after review R4 (finding 3): the name class refused ERB, so `<%=ENV['DB_PW']%>` written without spaces denied where 0.20.2 passed it. The row is `^<[^<>@]+>@` now: one bracketed template with no `<`, `>` or `@` inside, right before the `@`; `<Sup3rS3cretVal@` still denies, having no `>`. Proof: `scan-hook.test.sh`, "DSN with an ERB template written without spaces", red on the earlier row; `pattern-parity.test.sh` 0 mismatches under node 24.24.0.

## plugins/secret-scanning/hooks/redact.ts

### The Higgsfield signed upload URL (0.16.0, 2026-11-09)

Session retro 2026-11-05, issue 16. In sessions `5df215ae`/`64de927c` (cowork) and `5d6230d0`/`b1c33fa3` (little-sprito), Higgsfield's
MCP `media_upload` result came back with its `X-Amz-Security-Token` value masked as "an assigned secret literal". The tool was
`mcp__91037719-f36d-439c-a49c-805a84b65a0d__media_upload`, a claude.ai connector named by UUID. The assigned-row mask runs to the
next quote, so it also swallowed `X-Amz-Signature`. The model then said "The upload link came back redacted, so I can't send the
file". It regenerated reference views for about 6 more credits in one session and dropped a planned inpainting fix in the other.
Since 0.15.7 the AWS row also matches the `ASIA…` key ID in `X-Amz-Credential`, so today both values would be masked.

The shape, read from the 2026-10-29 transcript line (`5df215ae`, line 6119) on 2026-11-09:
`https://upload.higgsfield.ai/user_<id>/<uuid>.png?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=<ASIA…>%2F<date>%2Feu-north-1%2Fs3%2Faws4_request&X-Amz-Date=…&X-Amz-Expires=86400&X-Amz-SignedHeaders=content-type%3Bhost%3Bif-none-match&X-Amz-Security-Token=…`.
It is an S3 SigV4 presigned PUT under STS session credentials. The result holds it twice: as `upload_url` in a JSON text block,
and quoted in the `curl -X PUT` line the tool tells the model to run. Higgsfield's public API docs
(https://docs.higgsfield.ai/docs/concepts/file-uploads.md, read 2026-11-09) describe the same flow, an `upload_url` to PUT to that
"expires after one hour", but name no host. So `upload.higgsfield.ai` rests on that one transcript and is not in the docs. The
same docs name the API credentials `HF_API_KEY_ID`/`HF_API_KEY_SECRET` and the legacy `hf-api-key`/`hf-secret` headers
(…/authentication.md); the key format itself is not documented.

The exception: in the successful result of a tool named `mcp__<server>__media_upload`, an `https://upload.higgsfield.ai/…?…` URL
keeps two matches. One is the AWS row's match on the `ASIA…` key ID that leads `X-Amz-Credential`; the other is the assigned row's
match on the `X-Amz-Security-Token` value, judged on its matched run, not on the span to the quote its mask would cover. Each must
lie wholly inside its value. The URL's path and query and each value end at the first character outside the SigV4 query alphabet
`[A-Za-z0-9%._~-]` (plus `/` in the path, `=` and `&` in the query). Every other match in the same result is masked as before: a
Higgsfield key beside the URL, or one carried by another parameter of the same URL. So is that URL in any other tool's result,
Bash and Read included, so it stays masked in a log or in a commit's echoed message. So is an S3, R2 or any other host's presigned URL, and an errored `media_upload`. Nothing changed for writes: `scan.sh` still denies the
URL in a Write or a Bash write (the `ASIA…` key ID), and the mod never rewrites tool input. `tests/redact.test.ts`, "Higgsfield
upload URL", replays the firing and runs each must-still-mask case; `scan-hook.test.sh` pins the write deny and the `curl -X PUT`
that passes.

The first cut (commit 92daeb35) kept any match that began inside any `X-Amz-*` value and ended by the URL's end, with the URL and
each value running to the next `&`, quote, whitespace or `#`. Review the same day found four ways through it. A JSON-escaped `\n` (two
characters) ended nothing, so `HF_API_KEY_SECRET=…` after the URL stayed unmasked. A userinfo URL in `X-Amz-Date` ran across `&db=`
and kept its password. `X-Amz-Meta-*` kept a GitHub token, and `X-Amz-Credential` kept a long-term `AKIA…` key ID. Each now has a
must-still-mask case in "Higgsfield upload URL", and each check fails at least one of them when reverted alone (2026-11-09, `claude
plugin test` on a patched copy).

LIMITATION: the transcript now keeps the signed URL as returned. Its credentials can PUT one object path until `X-Amz-Expires` runs
out (86400 s in the replayed firing, one hour per the docs). The match is on the tool's name and the host, not on the server: any
MCP server with a `media_upload` tool returning an `upload.higgsfield.ai` URL gets it. The policy lives in `redact.ts`, and
`redact-core.ts` only takes the ranges (`Kept`). `scan.sh` has no counterpart, so `pattern-parity.test.sh` runs the core without
ranges. A range names its row by label, so relabelling the AWS or assigned row in `patterns.tsv` silently ends the keep and the URL
is masked again; the test copies the rows and does not read that file. A path or value holding a character outside the alphabet
masks the same way.

### Removed in 0.19.0 (2026-11-16)

Tool-output masking, the Higgsfield exception above, the withheld errors and the write-back refusal for the file tools
left the module, with the `CC_SECRET_REDACT` switch, `redact-core.ts`'s `Kept` ranges and its object walk. Claude Code's
experimental Code Mode (CLI 2.1.323+) refuses to start with an installed mod that checks tool calls, and this was one; the
user chose on 2026-11-16 to keep prompt masking in the mod and flag tool output with a command hook instead
(`hooks/output-scan.sh`, below). The write-back refusal moved to `scan.sh`, switched by `CC_SECRET_PROMPT`, since masks now
come only from the prompt guard. The text above is the history of the removed path.

## plugins/secret-scanning/hooks/output-scan.sh

- 2026-12-23: a 319,580-character PNG in a script result (`{"type":"image","source":{"type":"base64","data":…}}`) matched the Google API key row. `.data` is dropped when `.type` is `base64` or `image` and it is a string of 256 characters or more that opens as base64, so a key in a small or structured `data` is still read; `.base64` was already dropped.

Added 2026-11-16 (0.19.0) in place of the mod's tool-output masking (see the redact.ts section). A command hook can add
context after a call but cannot rewrite its result, so the value has already reached the model and the transcript; the hook
names each label so the model treats the value as a secret, never repeats it, and can tell the user to rotate it. It reads
`hooks/patterns.tsv` through `hooks/patterns.sh` like `scan.sh`, so `pattern-parity.test.sh` runs it as a third reader and
holds its first label to `scan.sh`'s.

Every string leaf of `tool_response` (or a failure's `error`) is joined and scanned, so a JSON text block's escaped quotes
never hide an assigned value; `base64` fields are dropped first. A combined alternation per flag decides most calls before
the validating load: on 2026-11-16 ten clean calls took 0.115 s together on this machine.

The path exception has one source. On 2026-11-16 the mod masked an `ls`/`echo` line shaped `secret-…: <path>` as an
assigned secret literal: the assigned row takes `secret` plus `-scanning`, then `: `, then a path, whose `/` and `-` are in
its value class, so 24 characters of path match. A real value with a `/` is base64, whose segments are no directories, so
an assigned value is read as a path when the part before its last `/` is a directory under the call's cwd (or absolute, or
under `~`). Lowercase-only and dictionary tests were rejected: paths carry `README` and `Components`. The rule is this
hook's only; `scan.sh` and the mod still flag that line, which is a write or a prompt, not something a command printed.

2026-12-09 (0.19.5): the cheap exit and the per-row greps run through `pat_grep` (see the patterns.sh section), so `patterns.sh` is now sourced before the cheap exit; a missing `patterns.sh` still exits 0, as the load did before.

2026-12-19 (0.21.0): a private key header in the file the call names (`tool_input.file_path`, or `notebook_path`) is released by `patterns.sh`'s `pat_fake_key`, the rule the write guard and `scan-range.sh` apply, so a fixture key the guard let into `tests/fixtures/` is no longer flagged when Claude reads it back. The path is made absolute from the payload's cwd and read below `cc_state_root` (the state-root block, pasted), as `scan.sh`'s `fixture_key` does; the result is computed once per output. A call that names no file (Bash, Grep, an MCP tool) keeps flagging the header, so a `cat tests/fixtures/key.pem` still draws the line: its path is in the command, which this hook does not parse. The prompt mask (`redact.ts`) does not apply the rule: it runs in the TypeScript engine, which has no shell to call `pat_fake_key`, a port would be a second copy of the rule for `pattern-parity.test.sh` to hold, and a typed prompt carries no path for a path rule to read. An `@`-mentioned fixture key is still refused there. Proof: `output-scan.test.sh`, a bodiless header read from `tests/fixtures/key.pem` stays silent (red without the `fixture_key` line) and a real-looking body in the same file still fires.


## plugins/secret-scanning/scripts/__tests__/scan-hook.test.sh

### Header

```text
Fixture tests for hooks/scan.sh — the deny path of the marketplace's only
secret guard finally gets a harness: every deny pattern proven to deny, clean
and out-of-scope inputs proven to pass, fail-open proven to stay open.

Trigger strings are ASSEMBLED AT RUNTIME (concatenation / printf) so this file
never contains a secret-shaped literal — the guard denies shape-matching
writes even in fixtures, by design, including a write of this very file.
Runtime-assembled shapes (split so no source literal matches any pattern).
```

### The uppercase twins

```text
UPPERCASE twins. Env-var names are uppercase by convention, so these are the
COMMON real shapes for an assigned literal, not edge cases — and every one of
them passed the guard until the rule was made case-insensitive. Lowercase-only
coverage is what hid that: the rule denied, in the one casing anyone tested.
```

### The allow cases: lowercased provider prefixes and camelCase

```text
The -i applies to the generic rule ONLY; a lowercased provider prefix must still
pass, or the loosening this fix introduces has leaked into the provider tier.
The separator tail must not swallow camelCase: a trigger word that merely PREFIXES
a longer identifier is not an assignment of that secret. Guards the widening.
```

### The placeholder cases

```text
0.5.0 PLACEHOLDER EXEMPTION. A matched VALUE that announces itself as fake is
released; the deny is unbounded and has no allow-file, so before this the AWS
documentation key and an .env.example line were refused on every retry.
The exemption reads the VALUE, never the name, and every match is checked.
```

### The URL-embedded credential cases

```text
0.8.0 URL-EMBEDDED CREDENTIALS. A DSN in a .env, tfvars, compose or Helm values file
is neither a provider key nor an `assigned secret literal` — the trigger word is the
scheme, not a `password=` operator — so every shape below was written to disk silently.
Assembled at runtime, same reason as every other trigger in this file.
The shapes that must stay allowed, or the rule denies correct code on every retry.
The runtime-substitution one is the CORRECT way to write a DSN; a deny there has no
satisfiable fix. `/?#` exclusion is what keeps an ordinary URL with a mailto-ish query
out; the placeholder escape still applies to the whole match.
```

### Fail-open and the Edit shape

```text
Fail-open: malformed JSON must not deny (and must exit 0).
Edit tool shape (new_string) must also be scanned.
```

### The Bash write cases

```text
0.9.0 BASH WRITES. The host steers file writes through Bash heredocs; in the measured
session 233 of 238 main-thread writes went that way and never met this guard
(rationale/2026-09-25-session-plugin-usage-review.md, finding 1). The Bash path scans
heredoc bodies and echo/printf arguments whose pipeline writes a file, with the Write
path's patterns and placeholder exemption. Payloads carry a real `cwd` inside a temp
git repo so the last case can prove the hook leaves no state behind.
Routes the extractor claims beyond the brief's list, each pinned once.
The guard writes no state: nothing may appear under the payload's cwd or the repo root.
```

## plugins/secret-scanning/scripts/__tests__/unicode-scan.test.sh

### Header

```text
Fixture tests for hooks/unicode-scan.sh — the invisible-character scanner.
Bytes are written with printf escapes, never with literal invisible characters in
this file: a fixture whose point is an unreadable byte must not depend on that byte
surviving an editor, a copy-paste, or this repo's own review.
```

### Case notes

```text
the bidi class gets its own message, because the consequence is different
the report names a location, not just a fact
one-shot per project, file and day (0.15.0; per session before)
a clean touch does NOT spend the file's one warning (0.9.1): created clean, then an
invisible character appended — the second touch must still warn.
off switches
fail-open
```

### The Bash write cases

```text
0.9.0 BASH WRITES. A file written by a heredoc never reached this hook
(rationale/2026-09-25-session-plugin-usage-review.md, finding 1). The hook runs AFTER the
command, so each fixture file is created first and the payload carries the command that
wrote it. The cwd is a SUBDIRECTORY of a temp git repo, as after the model's `cd`.
```

## plugins/secret-scanning/scripts/__tests__/scan-range.test.sh

### Header

Moved 2026-12-09 when the header was cut to three lines.

```text
# scan-range.test.sh — fixture cases for scripts/scan-range.sh in a throwaway git repo: a token on an added line is found, named by
#   file:line and masked; the same token on a removed line, a clean range, a placeholder and a binary file are silent; a path is read
#   whole; the patterns come from hooks/patterns.tsv through scan.sh's reader, hooks/patterns.sh (a temp copy without the row finds nothing,
#   a row only scan.sh's checks reject exits 2); names git pads or quotes keep file:line; --cached reads the index; bad input exits 2.
#   Secret shapes are assembled at runtime: the write guard would deny a write of this file.
```

### Local-dev default cases (0.19.5, 2026-12-09)

Backlog L322-2: the loopback placeholder row (0.19.2) was proved through `scan.sh`, `output-scan.sh` and the parity harness only. Two path-mode cases now run it here: five default URLs (lower-, upper- and mixed-case hosts, `[::1]` with and without a port) exit 0, silent; a file holding a default at `LOCALHOST`, a real password at `LOCALHOST` and a default at `localhost.localdomain` names exactly the last two lines. Both fail against the 0.19.4 row, which was case-sensitive.

## plugins/secret-scanning/scripts/__tests__/pattern-parity.test.sh

### Header

Moved 2026-12-09 when the header was cut to three lines.

```text
# pattern-parity.test.sh — one fixture set through hooks/scan.sh (a PreToolUse Write), hooks/output-scan.sh (a PostToolUse Bash
#   stdout) and hooks/redact-core.ts (redact, under node): scan.sh denies exactly when the core reports a label and names the core's
#   first label, output-scan.sh flags exactly then and names that label first, scan.sh passes the core's redacted
#   text, a fixture's exact redacted text holds, both reject a malformed patterns.tsv at the same line, and redact stays under
#   a time bound on an adversarial line. A documented grep/JavaScript difference is a divergence fixture naming the side that
#   flags and its label. Every failure counts in the parity line. Secret shapes are assembled at runtime: the guard would deny
#   a write of this file.
```

## plugins/secret-scanning/scripts/scan-range.sh

### Header

```text
scan-range.sh <base>..<head> | --cached | <path>… — applies hooks/patterns.tsv, the file the write guard and the redaction mod read, to the
  lines a git range or the index ADDED, or to whole files: a file path as given, a directory's git-tracked files (every file under it
  outside git). Prints one `<file>:<line> <label> (<first 4 characters>****, <n> chars)` per matching line, never a whole value; a count
  to stderr. A range or the index names files from the repo root, from any directory. A name holding a tab, newline, `"` or `\` prints
  in git's escapes (`\t`, `\n`, `\"`, `\\`), unquoted, in every mode.
Exit: 0 nothing matched · 1 a match · 2 nothing was scanned (no argument, a missing path, a range or index git cannot diff, an unusable
  patterns.tsv as scan.sh judges it, or no hooks/patterns.sh).
Matching is scan.sh's, through hooks/patterns.sh: secret and assigned rows in file order, the first non-placeholder match names the line.
Misses: a secret split across lines (each line is matched alone), a shape patterns.tsv does not list, a real value holding a placeholder
  word, binary files, a line a range removed (the secret is still in history), history outside the range, untracked files under a
  directory in git; in path mode a name's other control characters print raw.
```

### --tracked and --outgoing (0.17.0, 2026-11-10)

Added for `hooks/commit-scan.sh`. `--tracked` is what `git commit -a` records: `git diff <HEAD>` over the index's paths, so untracked files stay out; an unborn HEAD diffs against the empty tree (`git hash-object -t tree /dev/null`, so a SHA-256 repository gets its own). `--outgoing` reads `git log -p --no-merges`, one patch per commit, not one tree diff over the range: a secret one outgoing commit added and a later one deleted is absent from the tree diff but still sent. Merges are skipped because `log -p` prints no patch for them by default and `--first-parent` style diffs would re-read what the merged branch already pushed. With no revision it takes HEAD and excludes `@{upstream}`; every form excludes `--remotes`, so a commit another remote-tracking branch already holds is not reported (the roadmap row asked for `@{upstream}..HEAD`; that range alone re-reads commits a merge from `origin/main` brought in, which are already public). A `-`-led revision exits 2 because the revisions reach `git log` as arguments and `--output=<file>` would write a file. Measured: 1,040 commits of this repository's history, 362,013 added lines, 0.99 s.

### Review fixes (0.17.0, 2026-11-12)

- **`--outgoing=<remote>`.** `commit-scan.sh` must judge a push against its destination, not every remote: with `--not --remotes`, `git push public main` read nothing when `origin/main` held the history. `--outgoing=<remote>` excludes `--remotes=<remote>` only, after `git check-ref-format "refs/remotes/<remote>/x"` accepts the name; a URL or path fails that check (a `:`, a leading `/`, a `..`) and excludes nothing, as it has no tracking refs. A valid name cannot hold `*`, `?` or `[`, so it is never read as a glob. The `@{upstream}` default is dropped in this form: the upstream may sit on another remote, which is the same mistake.
- **`--no-show-signature`.** `git log` honours `log.showSignature`; with it set in a repository's config and `gpg.program` pointing at a script, a signed outgoing commit ran the script (probed 2026-11-12 on git 2.53 with a hand-built `gpgsig` header: the script left its marker; with the flag it did not). A global `log.showSignature` would also spend a gpg run per signed commit inside the hook's 10 s.
- **`--ignore-submodules=all` on `--tracked`.** `git diff <HEAD>` runs `git status` inside each submodule, and a stat-dirty file there runs the submodule's own clean filter, which the hook's filter blanking (it reads the superproject's config) cannot name. Probed: a `touch`ed submodule file ran the filter under plain `diff HEAD` and not with the flag. A commit records a submodule only as a gitlink, whose `Subproject commit <sha>` line can match no pattern, so nothing scannable is lost.

## plugins/secret-scanning/hooks/commit-scan.sh

### Why it exists

Roadmap Track 7, row S2 (`taskmaster-docs/integration-roadmap-2026-11-07.md`, from the 2026-10-31 cluster's rank 5): no hook ran `scan-range.sh --cached`. The write guard (`scan.sh`) reads Write/Edit text and Bash heredoc or echo writes; the PostToolUse lane only warns after an interpreter or `cp` write. A secret that reached the index any other way went into a commit and out with a push unread. A Stop-time model review of the diff (G2) was rejected in the same roadmap; this is the commit layer it pointed to.

### Decisions

- **Deny, not ask.** The safety brief prefers an ask unless the action is irreversible. A push is irreversible once it lands. A commit is not, but the dispatch for S2 said deny on a hit, and a committed secret is one push from public. The reason names the off switch, and under `claude -p` an ask would have been a deny anyway.
- **Its own switch.** `CC_SECRET_COMMIT_SCAN` / `cc_secret_commit_scan`, not `CC_SECRET_SCAN`: the plugin gives each layer its own (`cc_secret_scan`, `cc_secret_redact`, `cc_secret_prompt`, `cc_unicode_scan`), and the write guard's off switch exists for a fixture write, which should not also open the commit.
- **No value in the reason.** `scan-range.sh` prints the first four characters of each value; the hook drops that part, because the reason lands in the transcript and four characters of an assigned password are most of a short one. `file:line` and the label are enough to find it.
- **Reading through `git add`.** The model's usual commit is `git add <files> && git commit -m …` in one Bash call. PreToolUse fires before the add runs, so `--cached` alone saw none of those files. An earlier `git add`/`git stage` for the same repository switches the commit to `--tracked` and adds the untracked files `git ls-files -o` lists for that add's pathspecs (whole repository for `-A` with none; none for `-u`, `-n`, `-p` or `-e`; whole repository for `-i`, a pathspec file or a `$` word since the 2026-11-12 review), read whole in path mode. `git add --dry-run` would list them exactly, but it runs the model's arguments as options; `ls-files` takes them only after `--`, as pathspecs.
- **A tokenizer of its own.** No shared block splits a command (`templates/blocks/` has none). git-workflow's `no-ai-trailer.sh` `segments()` lowercases each segment and blanks quoted text, so a `-C "My Dir"` path is lost. command-guard's `split_segments` keeps heredoc body lines as segments and cuts on `{`/`}` inside `${HOME}`. debugging's `probe-guard.sh` regex (copied from no-ai-trailer) finds a commit but never resolves `cd dir &&` or `git -C dir`, which this row requires. So the awk walk here keeps case, drops quotes, heredoc bodies (top level and inside `$( )`, the `-m "$(cat <<'EOF' … EOF)"` shape Claude Code's commit instructions use), comments and redirection targets, marks a word holding `$` or a backtick as unknown, and follows `cd`/`pushd` to the end of the command.
- **Caps.** A first push of a long history reads every commit. On this repository 1,040 commits took 0.99 s; `MAX_PUSH_COMMITS=1000` keeps the worst case near one second under the 10 s timeout, and past it the push is not scanned. `MAX_ADDED_FILES=1000` bounds `git add -A` in a tree with an unignored dependency directory. Both pass silently, stated in the header and README. What the host does with a hook it kills at the timeout was not measured here.
- **Timeout 10 s**, the value `authoring-hooks` gives git work and the one the plugin's other hooks use.
- **`core.fsmonitor` off for every git call** (`GIT_CONFIG_COUNT` in the environment, so `scan-range.sh`'s worktree diff inherits it). The hook runs before the permission prompt, in whatever directory the command names. A repository's `core.fsmonitor` command ran on a plain `git diff HEAD` there and did not run under the hook (probed 2026-11-10; the harness pins it, and the case fails without the override). debugging's `probe-guard.sh` passes `-c core.fsmonitor=false` for the same reason. Clean filters a worktree diff may run were at first left on, on the reasoning that `git commit -a` runs them itself; that reasoning missed that the hook runs them before the prompt, so they are now blanked too (below).

### Measurements, 2026-11-10

Interleaved runs on this machine (bash 5.3, git 2.53, mawk 1.3.4), median (max):

| case | runs | ms |
|---|---|---|
| an empty `bash -c 'cat >/dev/null'`, for scale | 25 | 3.0 (3.4) |
| a Bash call naming neither `commit` nor `push` (`ls -la && npm test`) | 25 | 2.3 (2.6) |
| `git log --grep commit --oneline` (parsed, no action) | 25 | 5.0 (5.7) |
| `git commit`, 1 staged file of 40 lines | 25 | 45.0 (47.0) |
| `git commit`, 200 staged files, 8,000 lines | 25 | 53.0 (59.0) |
| `git add -A && git commit`, 200 files already staged | 25 | 57.7 (61.0) |
| `git add -A && git commit`, 200 untracked files, 8,000 lines | 15 | 88.1 (89.8) |
| `git push`, 20 outgoing commits | 15 | 53.2 (55.1) |
| `git push -u origin HEAD`, 1,040 outgoing commits, cap raised | 3 | ~1,000 |

Before 0.17.0 no hook ran on these calls, so each figure is the added cost. The hot path stays under an empty bash process because the hook reads stdin with `read`, not `cat`, and exits on a `case` before `jq`.

### Harness

`scripts/__tests__/commit-scan.test.sh`, against real PreToolUse payloads in a scratch repository with a bare remote. First written with 41 cases, of which 17 failed against a stub hook that prints nothing; the first CHANGELOG entry said 18, but the never-prints-the-value assertion passed on an empty reason. It now fails on one. After the 2026-11-12 review: 71 cases, 33 failing against that stub (every deny and every reason assertion), 16 failing against the first 0.17.0 hook. Required pairs: a staged secret denies, a clean commit is silent; `-a` with an unstaged tracked secret denies, a plain commit beside it is silent; a secret an earlier outgoing commit added (a later one deleted it) denies `git push`, the same after `git push` is silent; a placeholder value is silent. Silent neighbours named by the row: `git log`, `git commit --dry-run`, `echo "git commit"`, `git push --dry-run`.

2026-12-09 (0.19.5, backlog L322-2): three cases run the loopback placeholder row through this hook. A staged file of default URLs at `localhost`, `LOCALHOST` and `[::1]` commits silently, the commit holding it pushes silently, and a staged real password at `LocalHost` denies, naming file:line. The first two fail against the 0.19.4 row.

### Review fixes (2026-11-12)

A review of the first 0.17.0 hook found ten gaps; each behavioural one has a harness case that fails against that hook (run from a copy of the b80faf31 layout) and passes now.

- **The index beside the working tree.** `--tracked` replaced the index read, so with a secret staged and its file rewritten clean, `git add notes.md && git commit` (or `git commit -i a.txt`) recorded the secret unread, and the push scan cannot see a commit not yet made. The hook now also runs `--cached`, but only when `git diff --cached --quiet` says the index differs from HEAD: `load_patterns` costs about 19 ms of each `scan-range.sh` run, and the common `git add x && git commit` fires with nothing staged. With `-a` or `-o` this over-reads a staged line the working tree has since replaced (stated in the README).
- **Filters, before the prompt.** A `.gitattributes` `filter=<name>` with a configured `filter.<name>.clean` ran on `git diff <HEAD>` for a stat-dirty file, and `git diff --name-only HEAD` ran it too (probed: both left the marker), so listing paths first and reading files raw would not have avoided it. Two ways were weighed: blanking the drivers the attribute files name, or blanking every driver git config names. The config is the only place a driver's command can come from, while attribute files sit in every directory, in `info/attributes`, in `core.attributesFile` and in macros. So `nofilter` reads `git config -z --name-only --get-regexp '^filter\..+\.(clean|process)$'` and sets `clean` and `process` empty and `required` false for each name through `GIT_CONFIG_KEY_<n>`, which git reads last. Probed: an empty command runs nothing, but with `required` still true git dies (`clean filter 'mk' failed`, exit 128) and the scan would fail open; with `required` false the diff reads the raw file and runs nothing. The cost is one `git config` call per `--tracked` scan. A git-lfs or git-crypt file then diffs as its working-tree bytes, which are usually binary and so unread.
- **What a push sends.** With no source named the hook read HEAD, though `push.default=matching`, a `remote.<name>.push` refspec or `remote.<name>.mirror` sends more; a `$` source read HEAD, and a glob source failed `rev-parse` and was dropped. The reviewer offered reading every local branch whenever no source is named. That would deny a plain `git push` of a clean branch over a local-only branch holding a secret, so the hook asks git's own config instead (one `git config --get-regexp` read, parsed in bash because macOS ships bash 3.2 without associative arrays). Matching reads only the branches the destination also has under `refs/remotes/<remote>/`. A `$` source, a glob or an unresolvable source reads every branch, the reviewer's rule.
- **Where a push sends.** `--not --remotes` counted a commit on any remote as sent. Now the destination is the named remote, `--repo`, or git's own choice: `branch.<b>.pushRemote`, `remote.pushDefault`, `branch.<b>.remote`, `origin`. Only its refs count. A remote with no tracking refs, a URL or a path makes all reachable history outgoing, so the count runs first (`rev-list --count`, milliseconds even on long history). Past `MAX_PUSH_COMMITS` the hook falls back to the earlier rule, the commits no remote holds, so a fork far behind its upstream still has its own commits read. Past the cap again it reads nothing, a stated miss. A remote in a variable cannot be resolved and keeps the earlier rule.
- **`$` pathspecs.** A `git add` word holding `$` listed no untracked file. It now lists every one, as `-A` does, within `MAX_ADDED_FILES`. `-p` and `-e` were in the same unknown bucket but stage tracked hunks only, so they moved to the tracked-only flag: treating them like `-A` would have denied `git add -p && git commit` over an unrelated untracked file.
- **Byte cap.** `MAX_FILE_BYTES=1048576`, the PostToolUse lane's per-file cap. Untracked files are filtered with one `find … -prune -type f -size -1048577c` (POSIX, GNU and BSD alike), which also drops symlinks, whose commit records a path, not content. Diff modes get `core.bigFileThreshold` at the same value: git's `diff_populate_filespec` marks a blob or working-tree file over the threshold binary before reading it. Probed: a 1.1 MB staged file printed `Binary files … differ` and a 1.0 MB one diffed in full. A `.gitattributes` `diff` attribute set on the path overrides that and reads the file anyway. What the host does with a hook it kills at 10 s is still not measured; the hook prints no deny in that case.
- **Doc-only.** The commit message is never read (`-m`, `-F`, a heredoc; `--format='commit %h'` drops it in `--outgoing`), now named in the header and README.
- **Harness.** The `git push --dry-run` case sat in the commit block, before any commit was outgoing, so it passed against a mutant hook that ignores `--dry-run`. Beside `git push -n` it fails against that mutant.

Measured 2026-11-12, same machine, 25 interleaved runs each, before = the first 0.17.0 hook, after = this one, median ms:

| case | before | after |
|---|---|---|
| `ls` | 2.4 | 2.5 |
| `git commit -m x`, 1 staged file of 40 lines | 46.5 | 46.8 |
| `git push`, 5 outgoing commits | 47.5 | 50.7 |
| `git add b.txt && git commit -m x`, nothing else staged | 82.8 | 85.7 |
| the same with another file staged | 84.7 | 124.1 |
| `git commit -am x`, nothing staged | 47.7 | 49.2 |
| the same with a file staged | 46.1 | 84.2 |

### The private key advice names the path rule (0.21.0, 2026-12-19)

The deny closed with "For a test fixture, end the value in EXAMPLE or use a placeholder word" for every row, and for `a private key block` that advice cannot work: `pat_fake_key` (§ patterns.sh) releases a header only by its path and an absent or fake body, never by a word. The hook now counts the hits labelled `a private key block` (scan-range's label, the `(xxxx****, n chars)` suffix already cut); all of them: the advice is that path rule alone; some: both sentences. Matching the label keeps scan-range's output unchanged. Proof: `commit-scan.test.sh`, "a private key header's deny names the fixture path rule, not EXAMPLE", fails against the hook before the edit (77 passed, 1 failed) and passes after (78). The mixed-hit sentence has no case of its own.
