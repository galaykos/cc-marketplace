# Changelog

All notable changes to the `secret-scanning` plugin. Entries start at 0.5.0; earlier
releases were not recorded here and are not reconstructed.

## 0.21.3 — 2026-12-23

- **A picture in a tool result is no longer read as a key.** Image data inside a script's or an MCP tool's result could match the Google API key shape. Standing: gate (`output-scan.test.sh`).

## 0.21.2 — 2026-12-22

- **The prompt check is faster on a long draft with unclosed key blocks.** A 100 KB draft of them takes 19 ms instead of 34 ms; what is masked is unchanged. Standing: gate for the 50 ms limit (`tests/redact.test.ts`).
- Plain wording instead of capitals and repeated rules. Standing: recorded.

## 0.21.1 — 2026-12-20

- The plugin description and the `CC_SECRET_SCAN` option say what the guards really do: a shell heredoc or `echo` into a file is refused, other shell writes are not read before they land, and a prompt holding a secret raises a question instead of being masked silently. No behaviour changed. Standing: recorded.

## 0.21.0 — 2026-12-19

- **A private key header in a test, a fixture or a task card has a way through.** The write guard denied `-----BEGIN … PRIVATE KEY-----` in a test file or a `.cc-artifacts/` doc even when no key followed it, and no placeholder word could release it (3 denies in the 2026-12-18 harvest). It now passes when the file is a test or fixture path (`tests/`, `spec/`, `fixtures/`, `testdata/`, `*.test.*`, `*_test.*`, `test_*.py`, `*Test.php`…) or a `.md` under `.cc-artifacts/`, inside the project, and the body after the header is absent, under 64 base64 characters, or one character repeated (`AAAA…`). A real body still denies there, and the header still denies anywhere else. The commit and push scan and `/secret-scanning:scan` read the same rule, so a fixture the guard let in can be committed. A script that writes one (a python run creating `tests/fixtures/key.pem`) is judged by the same rule after it runs, so the warning that follows a Bash run no longer names it. The output flag reads it too, for the file a Read, Write, Edit or NotebookEdit call names; a Bash `cat` of that file is still flagged. The prompt mask does not: it runs as TypeScript, which cannot call the shell rule, and a typed prompt names no file. Only whole words of base64 count as a body (quotes, a trailing `,` `;` `)` or `\` and a leading `(` aside), so long names and a file path on the line after a header (a Java test asserting that `rsa.pem` fails to load) no longer read as a key, and a real key in a JSON string escaped inside Python source (`\\n` between its lines) still does. A header denied outside those paths, and the warning after a Bash run wrote one, name this rule now instead of `EXAMPLE`, which cannot release a header. Standing: gate — `scan-hook.test.sh` (7 cases fail on 0.20.2, plus a real body in a test file, one in an escaped JSON string in a Python test, and a project under a `fixtures/` directory that must still deny), `scan-range.test.sh` and `output-scan.test.sh` (1 case fails on 0.20.2, and a real body there still fires).
- **A commit or push blocked on a private key header says how a fixture gets through.** The deny told you to end the value in `EXAMPLE`, which cannot release a header. When a blocked line is a private key block it now names the rule that does: a test or fixture path, or a `.md` under `.cc-artifacts/`, with no real key body after the header. Standing: gate — `commit-scan.test.sh` (1 case, fails on the old text; 78 pass).
- **Only a whole `<name>` template passes as a URL password.** 0.20.2 let any URL password that starts with `<` through, a real one included. Now only one whole `<…>` with no `<`, `>` or `@` inside, right before the `@`, passes (`<password>`, `<db-pass>`, ERB's `<%=ENV['DB_PW']%>`), in every reader of `patterns.tsv`, the prompt mask included. Standing: gate — `scan-hook.test.sh`, 2 cases (a `<`-led real password denies, which 0.20.2 passed; an ERB template passes, which 0.20.2 also passed); `pattern-parity.test.sh` holds the template on both engines.

## 0.20.2 — 2026-12-18

- **A value that says it is a fixture passes.** The placeholder words gain `fixture`; a provider token such as `ghs_…` holding the run `0123456789` passes, while a URL password or an assigned value holding it still denies; and a URL password that starts with `<`, such as a `<password>` template, passes, as `${VAR}` already did. A URL credential is now judged from its password on, so a placeholder word in its user name (`fixtures`, `example_svc`) no longer releases a real password, in every reader of `patterns.tsv`, the prompt mask included. Standing: gate — `scan-hook.test.sh`, `pattern-parity.test.sh`.

## 0.20.1 — 2026-12-18

- **The commit block says where its off switch works.** A model that was told `CC_SECRET_COMMIT_SCAN=off turns this check off` typed it in front of `git commit`, where it never reaches the hook, and the user had to commit by hand. The deny now says to ask the user to commit by hand, or to set the switch in settings (`env`) or `/config`. Standing: gate — `scripts/__tests__/commit-scan.test.sh`.

## 0.20.0 — 2026-12-16

- **A live Slack webhook denies whatever follows it on its line.** The webhook row in `hooks/patterns.tsv` ran to the end of the line, so a placeholder word further on (a `# TODO rotate` comment, a `#samples` channel) released the webhook in every reader of the file. The match now ends where the token does, at the first character that is not a letter or digit, and the documented and worded placeholders still pass. With it: the prompt mask keeps the text after a webhook; a fixture's `EXAMPLE` has to end the token itself (`…EXAMPLE`, not `…-EXAMPLE`); a tail with another character in its first 16 (`REPLACE_WITH_REAL_TOKEN`, `${VAR}`) no longer denies; and the write guard and the mod no longer disagree on astral characters there. Standing: gate (`scan-hook.test.sh`, 5 cases fail with the old row; `pattern-parity.test.sh`, 3 fixtures).
- **Nine more kinds of key deny.** Groq, OpenRouter, Shopify (`shpat_`, `shpca_`, `shppa_`, `shpss_`), DigitalOcean (`dop_v1_`, `doo_v1_`, `dor_v1_`) and age keys (the post-quantum form included), a Supabase `service_role` key under any name or none, an Azure account key after `AccountKey=`, `AZURE_STORAGE_KEY=` or a name like them, a PGP private key block, and a base64-encoded private key such as a kubeconfig's `client-key-data` were all written in silence. The sweep, the commit and push scan, the output flag and the prompt mask read the same rows, and the mask now covers a PGP block through its `END` line, or with no `END` over its body; of a base64-encoded key wrapped over several lines it covers the first line only. Still silent: a Supabase anon key, certificates, PGP public keys, and the keys vendors publish for local use (Azurite, the Cosmos DB emulator, Supabase's demo keys). The README names the shapes these rows still miss, an encoded bundle with its certificate first among them. The new rows add about 20 ms to each write. Standing: gate (`scan-hook.test.sh`, 24 cases fail with the old rows; `pattern-parity.test.sh`, 9 fixtures).

## 0.19.7 — 2026-12-10

- **`CC_SECRET_PROMPT=no` switches off the prompt masking and the check on writing a mask back, together.** Both read `off`, `0` and `false` alone; they now read every off word the other switches do, spaces and any case included. The harness held that `no` still refuses the write; that case is flipped. Standing: gate — `scan-hook.test.sh` and `tests/redact.test.ts`.

## 0.19.6 — 2026-12-10

- **`false`, `0` and `no` in the environment switch it off too.** `CC_REMIND`, `CC_SECRET_COMMIT_SCAN`, `CC_SECRET_OUTPUT_SCAN`, `CC_SECRET_SCAN` and `CC_UNICODE_SCAN` were read for `off` alone, so `=false` left the hooks on without a word, though the same value in /config turned them off. Any case counts (`FALSE`, `OFF`), spaces around the word do not, and the variable still beats /config. `CC_SECRET_PROMPT` is read as before, so the check on writing a mask back and the masking itself stay in step. Standing: gate — `scripts/smoke/option-resolver-tests.sh` and `scan-hook.test.sh`.
- **A session in a symlinked directory keeps its state inside the repository.** With the working directory a link into a package (`repo/link` → `repo/packages/app`), the root was taken one or more directories above the repository, and state was read and written there. It is now the repository's own root. Outside a link nothing changes, a symlinked `/tmp` (macOS) included. A link from outside the repository takes the repository's real path, so a hook that judges only files inside the root says nothing of one named through that link. Standing: gate — `route.test.sh` in skill-router.
- **Under busybox (Alpine), a file an interpreter wrote within a second of the previous tool call is seen.** busybox's `find -newer` compares whole seconds and missed it; bash's own file comparison is used there. bash older than 5 on busybox still misses it. Standing: gate — `route.test.sh` in skill-router.

## 0.19.5 — 2026-12-09

- **A local-dev default URL passes whatever the letter case of its host.** A default password at `LOCALHOST`, `LocalHost` or `HOST.DOCKER.INTERNAL` denied, because the URL-credential row in `hooks/patterns.tsv` was case-sensitive and pulled only a lowercase host into the match the placeholder row reads. The row now carries flag `i` (RFC 3986 makes a URL's scheme and host case-insensitive), so every reader of the file follows: the write guard, the output scan, `scripts/scan-range.sh`, the commit and push scan and the prompt-masking mod. A real password at a loopback host still denies in any case, and so does a default at `localhost.localdomain` or `LOCALHOST.attacker.net`. Also new: a real credential behind an upper-case scheme (`POSTGRES://…`) denies; it passed before. Standing: gate (13 cases across `scan-hook`, `scan-range`, `commit-scan`, `output-scan` and `pattern-parity` fail with the old row).
- **`commit-scan.sh` and `scan-range.sh` are tested on the local-dev default.** Their harnesses had no case for it: a staged file of default URLs now commits and pushes silently, a real password at `LocalHost` denies naming file:line, and `scan-range.sh` reads both shapes in path mode. Harness only. Standing: gate.
- **The pattern greps read every user locale alike.** Under a `tr_TR` or `az_AZ` locale, `grep -i` pairs `I` with a dotless ı, so `hooks/scan.sh` and `hooks/output-scan.sh` missed a real credential behind `REDIS://` and still denied a default password at `HOST.DOCKER.INTERNAL`, while the prompt-masking mod (JavaScript) folded ASCII. The match greps now run under `C.UTF-8`, or `en_US.UTF-8` where that is missing, the first one this host's grep reads as UTF-8 (`hooks/patterns.sh` `pat_pin`); with neither, they keep the user's locale. `scripts/scan-range.sh` already ran under `LC_ALL=C`. Standing: gate where the host has a UTF-8 locale (`scan-hook.test.sh`, `output-scan.test.sh`: U+017F under a user locale of C); the `tr_TR` cases run only where that locale is installed, which CI's runners are not known to have (checked by hand in a Debian container with `tr_TR.UTF-8` generated, 2026-12-09).

## 0.19.4 — 2026-12-08

- **`output-scan.test.sh` and `pattern-parity.test.sh` run under bash 3.2 (macOS `/bin/bash`).** The first expanded an empty `"${ENVS[@]}"` under `set -u`, which bash 3.2 reads as unbound, and the second read lines with `mapfile`, which bash 3.2 lacks, so both failed before judging a hook (9 and 89 failures). The array is expanded as `${ENVS[@]+"${ENVS[@]}"}` and the lines are read with `while read`. Harness only; the hooks they drive pass under 3.2. Standing: recorded — both pass under bash 3.2 now (Linux container), and no CI job runs bash 3.2 yet.

## 0.19.3 — 2026-12-03

- **The prompt-box tests type-check on CLI 2.1.335 as well as the pinned 2.1.300.** 2.1.335's test `Engine` type no longer lists `prompt.edit`, which its engine still runs, so `tests/redact.test.ts` calls it through one typed helper; the benchmark's `console.log` line, which 2.1.335's types no longer declare, now rides in the assertion's message. No module change. Standing: gate — `official-validate.sh` failed this plugin on 2.1.335 before the change and passes on both builds after it; `claude plugin test` passes on both.

## 0.19.2 — 2026-12-02

- **A well-known local-dev default no longer denies.** The URL-credential row denied the standard local connection strings in `.env.example`, docker-compose files and docs, and the PostToolUse output scan flagged the same text. A password of `password`, `postgres`, `secret`, `docker`, `laravel` or `mariadb` at `localhost`, `127.0.0.1`, `0.0.0.0`, `[::1]` or `host.docker.internal` is now released as a placeholder. Any other host (`localhost.attacker.net` included), any other password, or a default word inside a longer password still denies. A default-password URL at a compose service name (`db`) still denies: the guard cannot tell it from a remote host. Standing: gate (`scan-hook.test.sh`, `output-scan.test.sh`, `pattern-parity.test.sh`; 7 allow cases fail without the change).

## 0.19.1 — 2026-11-21

- **The skill's limits name the two later layers.** It said the guard "cannot see" an interpreter write or a `cp`/`mv` and left it there; it now says the same hook warns after such a run (since 0.15.0) and `commit-scan.sh` denies a commit or push that carries the secret (since 0.17.0), and what neither sees.
- **The URL schemes are listed in full.** The skill and README named `postgres://`, `mysql://`, `mongodb://`, `redis://`, `amqp://` and `https://`, and said any other scheme passes; `patterns.tsv` also denies `postgresql://`, `rediss://`, `amqps://` and `http://` (checked against `scan.sh` on 2026-11-21). The skill now says its list is restated by hand and the file wins.
- README: the "through Bash any other way" row was labelled unenforceable; most of those writes are in the command text a PreToolUse hook receives, so it now reads "not enforced before the write" and names what is truly out of sight (a script file, a value built at runtime). `unicode-scan.sh` needs `jq` and `python3` and is silent without them; the README now says so.
- `hooks/patterns.tsv` and `hooks/redact-core.ts` comments: the reader, the probe and the repeated-character rule live in `hooks/patterns.sh`, not `scan.sh`. Behaviour unchanged.
- Standing: recorded (wording and comments; no harness reads them).

## 0.19.0 — 2026-11-16

- **Tool output is flagged, no longer masked.** Code Mode (`CLAUDE_CODE_EXPERIMENTAL_CODE_MODE=1`, CLI 2.1.323+) refuses to start while an installed mod checks tool calls, and the mod masked every tool result through one. `hooks/redact.ts` keeps only prompt masking (the prompt box, `@` mentions, attached files), now switched by `CC_SECRET_PROMPT` / `cc_secret_prompt` alone; the `tool.call` handler, the Higgsfield upload-URL exception, `redact-core.ts`'s `Kept` ranges and object walk, and the `cc_secret_redact` / `CC_SECRET_REDACT` option were removed. Standing: gate — `tests/redact.test.ts` now also asserts tool calls pass through untouched.
- **New `hooks/output-scan.sh`, PostToolUse and PostToolUseFailure on every tool.** It adds one context line naming the label of each pattern a tool's output matches, never the value, and tells the model not to repeat or write it. The value is not masked. An assigned value whose directory part exists under the call's cwd is read as a path: an echoed `secret-…: <path>` line was masked as a secret on 2026-11-16. Off: `CC_SECRET_OUTPUT_SCAN=off` or the `/config` option `cc_secret_output_scan`. Standing: gate — `scripts/__tests__/output-scan.test.sh`, and `pattern-parity.test.sh` now runs it as a third reader.
- **The write-back refusal moved to `scan.sh`.** A `Write`, `Edit`, `MultiEdit`, `NotebookEdit` or MCP write whose new text carries `[REDACTED:` is refused by the PreToolUse guard on any CLI, as a Bash heredoc or echo into a file already was; both name `CC_SECRET_PROMPT=off` in place of `CC_SECRET_REDACT=off`. Standing: gate — `scan-hook.test.sh`.

## 0.18.0 — 2026-11-14

- **The bash-effects markers with no plugin data dir move to `.cc-artifacts/secret-scanning/`** (was `.claude/secret-scanning/`), through the shared plugin-state block in `hooks/scan.sh` and `hooks/unicode-scan.sh`. They start fresh: the first Bash call after the upgrade only sets the marker.
- `hooks/cc-kit.ts`, the shared mod kit, reads `.cc-artifacts/cc-phase/` and `.cc-artifacts/task-runner/active-run.json` first, then the `.claude/` paths.
- Standing: gate (`unicode-scan.test.sh` asserts the marker under `.cc-artifacts/secret-scanning/`, ignored by git).

## 0.17.1 — 2026-11-12

- **The shared mod kit reads only this session's phase sentinel.** `hooks/cc-kit.ts` `liveSentinel` reads `.claude/cc-phase/<session>.json` (taskmaster 0.56.0) through the new `phaseFile`. A sentinel naming no session, or another session's, no longer counts. Byte-identical to every other plugin's copy. Standing: gate (the marketplace repository's `templates/mods/kit-harness` tests).

## 0.17.0 — 2026-11-10

- **A `git commit` or `git push` that would record or send a secret is denied.** The write guard reads only the writes it can see, so a key an interpreter or a `cp` put in a file reached the index unread, and nothing looked again before it left the machine. `hooks/commit-scan.sh`, a new PreToolUse hook on Bash, runs `scripts/scan-range.sh` on what the command would record or send and denies on a match, naming `file:line` and the pattern (a push hit is `<commit>:<file>:<line>`), never the value. A commit reads the staged lines. With `-a`/`-i`/`-o`/`-p`, a pathspec, or a `git add` earlier in the same command, it reads the tracked changes against HEAD plus the untracked files that add names, because the add has not run when the hook fires. A push reads each non-merge commit it sends that the destination remote's remote-tracking refs lack (the bullets below say how it finds both), so a secret a later outgoing commit deleted still counts. It matches past env assignments, `env`/`sudo`/`nice`/`timeout`, a `cd <dir>` and `git -C <dir>`; `git log`, `--dry-run`, `push -n`/`--delete`, `echo "git commit"`, comments and heredoc bodies stay silent. The placeholder escape applies. Off: `CC_SECRET_COMMIT_SCAN=off`, or the new `/config` option `cc_secret_commit_scan`. It fails open on every error, and it skips a push of more than 1,000 commits and an add of more than 1,000 untracked files. Its git calls run with `core.fsmonitor` off, so a repository's fsmonitor command does not run before the permission prompt. Standing: **gate** — `scripts/__tests__/commit-scan.test.sh`, 71 cases; 33 of them fail against a hook that prints nothing, and the fsmonitor case fails without the override. Cost per Bash call that names no `commit` or `push`: about 2.5 ms. A commit of 1 staged file costs about 47 ms (median, 25 interleaved runs; the last bullet has the rest).
- **`scripts/scan-range.sh` gains `--tracked` and `--outgoing [<rev>…]`.** `--tracked` reads what `git commit -a` records: the tracked tree against HEAD, or against the empty tree when HEAD is unborn. `--outgoing` reads each non-merge commit reachable from the revisions (none: HEAD, not from `@{upstream}`) and from no remote-tracking ref, and names a hit `<commit>:<file>:<line>`. A `-`-led revision exits 2. Seven new `scan-range.test.sh` cases; five fail against 0.16.0.
- **`--outgoing=<remote>`, no signature checks, no submodules.** `scan-range.sh --outgoing=<remote>` counts only that remote's `refs/remotes/<remote>/` as sent (a URL or path has none) and drops the `@{upstream}` exclusion; plain `--outgoing` is unchanged. `--outgoing` passes `--no-show-signature`, so a repository's `log.showSignature` cannot run its `gpg.program`, and `--tracked` passes `--ignore-submodules=all`, so a submodule's clean filter cannot run. Standing: **gate** through `commit-scan.test.sh` (below); `scan-range.test.sh` still passes unchanged.
- **Review fixes to the commit and push scan, before release.** The five behaviour changes are pinned by 16 `commit-scan.test.sh` cases that fail against the hook first written for 0.17.0, each beside the neighbour that must stay silent. Standing: **gate** for each behaviour named; the wording is **recorded**.
  - **A commit after `git add`, or with `-i`, reads the index too.** `--tracked` replaced the index read, so a staged secret whose file was then rewritten clean passed `git add notes.md && git commit` and `git commit -i a.txt -m x`, and the push after it could not see the commit. The index is now read as well whenever it differs from HEAD (`git diff --cached --quiet`, which reads no working tree).
  - **A push reads what it sends, judged against where it sends it.** A commit on any remote-tracking ref counted as sent, so publishing private history to a new remote read nothing, and a push naming no source read HEAD. Now only the destination's own tracking refs count: the named remote or `--repo`, else `branch.<name>.pushRemote`, `remote.pushDefault`, `branch.<name>.remote`, `origin`. With no source named it reads a mirror remote's branches and tags, each `remote.<name>.push` source, every branch the remote also has under `push.default=matching`, else HEAD; a source held in a variable, a glob or an unresolvable source reads every branch. Past `MAX_PUSH_COMMITS` for the destination it reads only the commits no remote holds, which was the earlier rule.
  - **`git add "$f"` reads every untracked file.** A pathspec holding a `$` word listed none, so `git add "$f" && git commit` committed an untracked secret unread. Such a word, `-i` and `--pathspec-from-file` now list every untracked file within `MAX_ADDED_FILES`; `-p` and `-e`, which stage tracked hunks only, list none, as before.
  - **Files over 1 MiB are not read.** A large untracked dump or generated file could outlast the 10 s hook timeout, and a killed hook prints no deny. An untracked file over `MAX_FILE_BYTES` (1 MiB, the PostToolUse lane's cap) is skipped, and a bigger staged, tracked or pushed file diffs as binary (`core.bigFileThreshold`). Both are stated misses.
  - **No repository-configured command runs before the permission prompt.** The working-tree diff ran a stat-dirty file's clean or process filter, a submodule's too, and `git log` ran `gpg.program` under `log.showSignature`. The hook now blanks every filter driver git config names (`clean` and `process` empty, `required` false) for that diff, and the two `scan-range.sh` flags above cover the rest. Three marker-file cases pin it.
  - **Header and README** name the commit message, the 1 MiB cap and the 10 s timeout among the misses (**recorded**). The harness's `git push --dry-run` case now runs after an outgoing secret exists, where it can fail, and the never-prints-the-value case fails on an empty reason.
  - **Cost**, median of 25 interleaved runs before and after these fixes: `ls` 2.4 → 2.5 ms; `git commit -m x` 46.5 → 46.8 ms; `git push` of 5 commits 47.5 → 50.7 ms; `git add x && git commit` 82.8 → 85.7 ms, or 84.7 → 124.1 ms when the index already holds another staged change; `git commit -am x` 47.7 → 49.2 ms, or 46.1 → 84.2 ms with a staged change.

## 0.16.0 — 2026-11-09

- **A Higgsfield upload URL reaches the model whole.** Higgsfield's MCP `media_upload` returns a signed `https://upload.higgsfield.ai/…` URL. Its `X-Amz-Credential` and `X-Amz-Security-Token` values match the AWS and assigned-literal rows. The masked URL could not take the `PUT`, so in two sessions the model regenerated images for extra credits or dropped the planned fix (retro 2026-11-05, issue 16). In the result of a tool named `mcp__<server>__media_upload`, two matches in that URL are now left unmasked: the `ASIA…` key ID leading `X-Amz-Credential`, and the assigned-literal match on `X-Amz-Security-Token`. Each must lie wholly inside its own value, and the URL and each value end at the first character outside `[A-Za-z0-9%._~-]`. Everything else stays masked: a Higgsfield key beside the URL (a JSON-escaped newline included) or in another of its parameters, any other row's match inside those two values, a long-term `AKIA…` key ID, the same URL in any other tool's result (a log, a commit), an S3 or other presigned URL, and an errored result. The write guard still denies the URL in a file. `tests/redact.test.ts` replays the firing and runs each must-still-mask case; `scan-hook.test.sh` pins the write deny and the `curl -X PUT` that passes.

## 0.15.7 — 2026-10-31

- **The guard, the redaction mod and `/secret-scanning:scan` now catch current provider keys.** Until now, an Anthropic key in a string or a `Bearer` header, a fine-grained `github_pat_` token, OpenAI `sk-proj-`/`sk-svcacct-`/`sk-admin-` keys, GitLab `glpat-`, Hugging Face `hf_`, Stripe restricted `rk_live_`, SendGrid `SG.`, npm `npm_` and PyPI `pypi-AgEI…` tokens, and AWS `ASIA`/`ABIA`/`ACCA`/`A3T` key IDs passed. A value got caught only when its variable name looked like `api_key` or `token`. `hooks/patterns.tsv` gains ten rows and the AWS row gains four prefixes. All of them are adapted from gitleaks' default rules (MIT). A key that also sits under a key-like name is now denied under its provider's label. `scan-hook.test.sh` and `pattern-parity.test.sh` add a case for each row that must deny, and the nearest miss that must pass.

## 0.15.6 — 2026-10-28

- **The `secret-scanning` skill's description now reads in short, plain sentences.** Same triggers, the write-guard fixture escape included; it keeps the words the model matches it on.

## 0.15.5 — 2026-10-28

- **Comments cut to what a reader needs; behaviour unchanged.** `scripts/scan-range.sh`; `hooks/scan.sh`, `hooks/unicode-scan.sh` (shared-block comments): each keeps a header saying what it does and misses, and one line per trap the code cannot show; the history moved to the marketplace repository's rationale/derivations/, which an install does not contain.

## 0.15.4 — 2026-10-28

- **Hook comments cut to what a reader needs; behaviour unchanged.** `hooks/patterns.sh`, `hooks/scan.sh`, `hooks/unicode-scan.sh`: each keeps a header saying what it catches and misses, and one line per trap the code cannot show; the history moved to the marketplace repository's rationale/derivations/plugin-secret-scanning.md, which an install does not contain. Every hook parses to the same code as before (comments ignored).

## 0.15.3 — 2026-10-26

- **Shorter secret-scan and invisible-character messages; what is blocked or warned on is unchanged.** The secret deny leads with what was blocked, then the fix, the fixture escape, the file and `CC_SECRET_SCAN=off`. The invisible-character warning says what was found, to treat the file's visible text as unverified, and to remove the characters only if the model wrote them (a file it only read is not edited); it lists the lines and ends with `CC_UNICODE_SCAN=off`. Gate: `scan-hook.test.sh` and `unicode-scan.test.sh` pin the new texts, and `pattern-parity.test.sh` reads the label from the new deny.

## 0.15.2 — 2026-10-25

- **The shared mod kit exports `hostOf` and runs the git-root lookup once per hook call.** `hooks/cc-kit.ts` (byte-identical in every mod plugin) now exports the host adapter that seven feature files pasted, and remembers `stateRoot` per host object, so a hook that asked three times runs `git rev-parse` once. It also carries `countOutcome`, a counts-only `$.store` tally. Redaction itself is unchanged.

## 0.15.1 — 2026-10-15

- **Docs and comments: what the redaction mod's guarantees depend on, by Claude Code version; behaviour unchanged.** The module runs from 2.1.291, the mods floor, and the host fixed several gaps after that. The README and the comments above `prompt.submit` and `tool.call` in `hooks/redact.ts` now name each one. Below 2.1.295 a prompt the check masked or dropped was still saved as typed to `history.jsonl` and to the transcript's queued-prompt records. Below 2.1.296 Esc mid-check could send the prompt unchecked. Below 2.1.299 an image could drop the mask, and a call the host could not hand the hook passed unredacted. Below 2.1.300 the session-title request and the OpenTelemetry `user_prompt` event carried the prompt as typed. The prompt guard's floor stays at 2.1.291, though `$.session.version()` could raise it: below each fix one path leaks, and switching the guard off there would leak on every path. Those come from the host's changelog. Re-measured without a model call: in `claude plugin test`, a failure handler held past its one-second grace still lets the result through on 2.1.300 as on 2.1.291, which 2.1.299's fail-closed change does not cover. Through `claude mcp serve`, `Read` of a UTF-16LE file with a byte-order mark returns NUL-interleaved bytes on 2.1.291 and decoded text on 2.1.300, so the mod masks it from 2.1.299. The README now says so where it said all UTF-16 passes. It also notes that whether Up still recalls a cancelled draft from 2.1.295 on is unmeasured.
- **Not adopted: `prompt.change` (2.1.300) to paint a draft recalled with Up.** On 2.1.291 a module that registers it does not load: `claude plugin validate` and `claude plugin test` both fail on `"prompt.change" is not an event`, and a computed event name is refused too, so no version check can guard it. On 2.1.300 the hook only observes, since the host discards its answer. Repainting through `$.prompt.fill` would reset a `!` draft to prompt mode and move the cursor. The README's "not painted" residual says why.

## 0.15.0 — 2026-10-15

- **A secret a Bash interpreter writes now draws a warning.** In four measured sessions 40–85% of code writes went through `python3 - <<'EOF' … open(p, 'w')`, which neither hook could read: the command names no target, so the PreToolUse guard has nothing to judge before it runs. `scan.sh` is now registered on PostToolUse as well (same tools, branching on `hook_event_name`). After a python, node, php, ruby, perl, deno, bun, cp, mv, install or patch run it reads the files git reports changed since that lane's previous call (the marketplace's shared `bash-write-effects` block) and runs the same patterns and placeholder escape over what each added: the whole file when HEAD lacks it, else its `+` lines against HEAD. A match **warns** with the file and the pattern and `CC_SECRET_SCAN=off`; it never denies, because the write has landed. An unusable `patterns.tsv` leaves this lane silent (the PreToolUse lane still refuses every write). Five new `scan-hook.test.sh` cases; two (the warning, and the first call setting the marker) fail against 0.14.0.
- **`unicode-scan.sh` reads the same files**, whole, as it reads a `Write`'s file: up to 8 (`MAX_BASH_EFFECTS`) per run. Six new `unicode-scan.test.sh` cases; four (the warning, its match with a `Write`'s, and both marker places) fail against 0.14.0.
- **State.** Each lane keeps one marker per repo, dated on every call it sees (a `Read` too, for `unicode-scan.sh`), so an Edit's file or a run that wrote nothing is never read as the next run's write. It lives in the plugin's data dir, else under `<repo>/.claude/secret-scanning/` behind a `*` `.gitignore` — so `unicode-scan.sh` no longer keeps all of its state in `$TMPDIR` when the host gives no data dir.
- **Cost, 20 runs, median (max), on this marketplace's repo (1,155 tracked files).** A Bash call matching nothing (`ls -la && git status`): the PreToolUse lane 6.9 → 7.0 ms (7.6), the new PostToolUse lane 12.2 ms (12.8), `unicode-scan.sh` 8.5 → 14.4 ms (8.7 → 15.1): reading the cwd and the repo root to date the marker. A matching run that wrote nothing (`python3 -c 'print(1)'`, one `git status`): 16.7 ms (17.7) and 19.1 ms (20.3). After the round below, re-measured on a clone of the same repo, before → after: the PreToolUse lane 7.3 → 7.3 ms, the PostToolUse lane 9.4 (10.2) → 10.8 (11.6), `unicode-scan.sh` 11.8 (12.9) → 13.7 (14.0); a matching run that wrote nothing 12.3 → 18.1 and 14.9 → 20.5 ms (the session cksum, the config read, one `find` over git's list).
- **A range review's second round on the effects block, folded in.** A command that exits non-zero fires `PostToolUseFailure`, not `PostToolUse`: both hooks are registered on it for Bash and answer in that event's envelope (a red `python3 … && pytest` was read by neither, and the next call dated its writes away). `cat gen.py | python3` and `python3;ls` count. The marker holds the session's cksum and another session's reads as none: the user's overnight edit holding an AWS key id drew "a Bash command just wrote what looks like a secret" on the next session's first `python3 -c`. A `$HOME` root and a repo with `status.showUntrackedFiles=no` read nothing (a session transcript under `~/.claude/projects` was reported as written). A tracked `.claude/settings.json`, `.claude/skills/**` or `.claude/agents/**` an interpreter wrote is scanned like any file; plugin state stays out by its dir's `*` `.gitignore` (the round's first cut skipped every `.claude/` path, so `python3 -c` writing a key into a tracked `settings.json` drew nothing; pinned by "a python write into a tracked .claude/settings.json warns", red against that cut). A state dir made without a `.gitignore` gets one. Git's list goes to one `find`, capped after it, and the regex runs under `LC_ALL=C`: `echo '<150 kB base64>' | base64 -d > logo.png` cost `unicode-scan.sh` 417 ms, now 208. `unicode-scan.sh`'s Bash branch skips a relative target after a `cd`/`pushd` outside heredoc bodies or in one this shell sources (mode `cd`) (it read `<root>/README.md` for `cd docs && cat > README.md`), with the shared `heredoc-bodies` block pasted in. Cases: `scan-hook.test.sh` "a failed python run (PostToolUseFailure)…", the registration, "a marker another session dated reads nothing"; `unicode-scan.test.sh` the cd skip, the failed run, another session's marker — all six red against this version's first cut; "a cd inside a heredoc body does not skip the target" pins what must not change.
- **Misses, stated in both headers and the README.** A writer the block does not name (`npx prettier --write`, `make`, `git apply`), gitignored files, a repo with no git, a submodule's files, a file written then reverted, a `mv` or `cp -p` destination that keeps an older mtime, files past the eighth, text past 1 MiB per file (`scan.sh`), the first such run of each session (and, with two sessions in one repo at once, any after the other's call), a `run_in_background` command's writes until the next matching call, and the redaction marker an interpreter writes. Reads too much: anything else that changed a file since the lane's previous call (an IDE, a parallel agent) is read as the run's write, and on a tracked file a line any uncommitted edit added since HEAD is judged again.

- **`/secret-scanning:scan` has a scanner: `scripts/scan-range.sh <base>..HEAD | --cached | <path>…`.** The command was prose only, so a model asked to sweep a branch wrote its own regexes, twice, with two different pattern sets; the result depended on what it remembered, not on `hooks/patterns.tsv`. The script applies that file through `scan.sh`'s own reader, moved to `hooks/patterns.sh` and sourced by both (the loader with every check `scan.sh` makes, the placeholder rule and the assigned value after `:`/`=`), to the lines a range or the index (`--cached`) added or to whole files for a path (a directory: its git-tracked files; outside git, every file). It prints `file:line label (AKIA****, 20 chars)` per matching line, never a whole value, with a scanned-line count on stderr, and exits 0 clean, 1 on a match, 2 when nothing was scanned (no argument, a missing path, a range or index git cannot diff, a `patterns.tsv` `scan.sh` would refuse, no `hooks/patterns.sh`), so a CI step can run it. A range or the index names files from the repo root, from any directory; a name holding a tab, newline, `"` or `\` prints in git's escapes, unquoted, in every mode. `commands/scan.md` runs it first and treats its lines as confirmed, then layers the review-time suspicions; with nothing named and something staged it scans the staged lines (it passed `git diff --cached --name-only` to path mode, which read the working tree and exited 2 from a subdirectory). On this repository: 186,895 lines in 0.18 s. Standing: **gate** for its output (`scan-range.test.sh`, 23 cases; the first 16 red before the script existed: a planted token on an added line found and masked, the same token on a removed line and a clean range silent, a placeholder, a binary file and a `++` content line silent, a copy without the AWS row finding nothing; of the 7 added by the review round, 6 red against its first cut: a name with a space lost its line number, a C-quoted one kept `"b/`, a newline in a path-mode name shifted every later hit to the wrong file:line, `--cached` twice, and a row only `scan.sh`'s dialect check refuses); **recorded** that the command runs it. Misses: a secret split across lines, a shape `patterns.tsv` does not list, a real value holding a placeholder word, binary files, a removed line (still in history), history outside the range, untracked files under a directory in git, a path-mode name's other control characters (printed raw).
- **unicode-scan: a lone BOM leading a `*.log` line is no longer reported.** GitHub writes a U+FEFF where each step's output starts, which `gh run view --log` puts after its job and step fields; a saved CI log drew the invisible-character warning for it. A U+FEFF in a file whose name ends `.log`, at a line's start or right after a tab, and not followed by another invisible character, is skipped. A BOM anywhere else in a log, a run of invisible characters, and a line-leading BOM in any other file still warn.
- **unicode-scan warns once per model context and file, and again when the file's invisible characters change.** The one-shot key held the transcript path; it is now the session_id plus the payload's `agent_id` (a subagent shares its parent's session_id; the transcript path when there is no session_id), the file, and a digest of every hidden codepoint in the file, positions dropped. So a reflowed file stays quiet in a context that was told, an added or changed character speaks, including one past the six the report names (that change stayed silent, and a bidi control past the sixth hit also drew the zero-width message, not the Trojan Source one). **Reverted from this version's first cut:** it warned once per project, file and day, so the three reviewer subagents that each read the same mockup were told once between them — but the warning exists for the context that ingests the hidden text, and a subagent or a later session reading a file with tag characters was never told. The `*.log` BOM skip above stands. Cost: a file with hidden characters is now read whole, as a clean file always was (1.87 MB with 110k hits: 31 → 208 ms; a clean file that size is 200 ms either way). Cases in `unicode-scan.test.sh`: "a subagent of the warned session reading the file is warned, once", "a new session reading the file is warned", "without a session_id the transcript path keys the context" and "a change past the sixth reported character warns again, and picks the message", all four red against the first cut; "warns once per file in one context", "an edit leaving the invisible characters as they were stays silent" and "a change to the file's invisible characters warns again" pin the rest. Two BOM skips and three neighbours that still warn are the BOM half's cases. The pins test's eighth/ninth-target pair still clears the markers between its two runs, so the ninth's silence can only come from the cap.

## 0.14.0 — 2026-10-09

- **A redacted value can no longer be written back through Bash.** The redaction mod masks a secret in tool output as `[REDACTED:<label>]` and refused writing that marker back with `Write`/`Edit`, but a `cat > .env.example <<EOF` or `echo … >> .env.example` carrying it passed both guards and replaced the real value on disk. `scan.sh` now refuses a Bash heredoc body or `echo`/`printf` argument carrying the marker that lands in a file, naming the file and `CC_SECRET_REDACT=off`; with redaction off (`off`, `0` or `false`, as the mod reads it) no marker is ever shown, so the text passes. The check runs after the cheap no-write exit, so a Bash call that writes no file costs what it did. Six new harness cases.
- **Docs:** the README says what this means for a file holding a masked value: a whole-file rewrite is refused either way, while an `Edit` that leaves the masked line out still works.

## 0.13.0 — 2026-10-08

- **A secret typed or pasted into the prompt box is caught before it is sent** (`cc_secret_prompt` / `CC_SECRET_PROMPT`, default on). Until now nothing looked at the prompt itself; a classic UserPromptSubmit hook can refuse a prompt but cannot rewrite it.
  - `prompt.edit` paints each match in the draft.
  - `prompt.submit` asks Mask and send, Send as typed, or Cancel, and masks when nobody can answer (a dismissed question, a `-p` run).
  - A slash command holding a secret is offered only Send as typed or Cancel: its arguments are expanded before the check, so a mask could not reach the model.
- One pattern source, `hooks/patterns.tsv`, as before.
- **Standing:**
  - **Gate:** 21 new cases in `tests/redact.test.ts`, each red against a broken copy.
  - **Remote Control:** a message sent from a phone or the web (`bridge`) is checked like one typed here.
  - **Recorded:** the live probe on 2.1.294 against a stand-in API.
    - The masked text reached the request body.
    - Cancel sent nothing.
    - A 100 KB draft scanned in 16 ms median and 24 ms worst.

## 0.12.1 — 2026-10-08

- **An `@` mention starting at line 0 (`@.env#L0`), or with a limit of 0, was scanned on the wrong lines.** The range slice used `offset - 1` unguarded, so offset 0 scanned only the file's last line and a limit of 0 scanned nothing, while the engine could still attach the file. An offset or limit below 1 now widens the scan to the file's start or end. Found by review; two new cases.
- **The text the engine attaches is redacted too.** 0.12.0 said a hook could only refuse a mention, not rewrite it; the CLI's `prompt.attachment` event does rewrite the attached text the model reads. `hooks/redact.ts` now masks secret-pattern matches in `file`, `already_read_file` and `edited_text_file` attachments (a mentioned file, and a file changed outside the session), with a model note and a toast, behind the mention refusal. That covers what the refusal cannot read: a file over the 4 MiB a plugin may read, a notebook's decoded cells. A redaction that fails after the read leaves the attachment out. The transcript keeps the engine's unmasked record. Five new cases. Not scanned: a mentioned PDF or image, an MCP resource mention, and attachment kinds such as `nested_memory`.

## 0.12.0 — 2026-10-08

- **A file attached with an `@` mention is checked too.** An `@`-mention is read with no `tool.call`, so 0.11.0's output redaction never saw it (its changelog listed this as not redacted), and the CLI lets a hook refuse such a read but not rewrite it. `hooks/redact.ts` now reads the mentioned file, or only the lines a mention names (`@.env#L3`), and refuses the mention when a pattern from `hooks/patterns.tsv` matches outside the placeholder escape: nothing of the file reaches the prompt, and a toast names the file and the labels, because the refusal's reason goes only to the debug log. Claude can still `Read` the file, which the redaction masks. A file the module cannot read is left to the engine; a scan that throws or overruns its budget refuses the mention with a toast naming `CC_SECRET_REDACT=off`. Same switches as the redaction. Six cases in `tests/redact.test.ts`. Not tested: a subagent's mention, and a mention on a live CLI.

## 0.11.0 — 2026-10-06

- **The secret patterns and placeholder words live in `hooks/patterns.tsv`, and `scan.sh` fails closed on it.** `scan.sh` reads the file on the first write with text to scan. A missing or unreadable file, a line carrying a carriage return (a CRLF file), a row that is not four non-empty TAB-separated fields, an unknown kind or flag, a pattern starting or ending with a space, a pattern holding `[[:`, `[[.`, `[[=`, a `[:class:]`, `(?` or a backreference, a backslash before any character but `] . [ + * ? ( ) { } | ^ $ / -` (GNU grep reads `\d` as `d`; `\b \B \w \W` differ from JavaScript on non-ASCII letters and `\s \S` on U+00A0 and U+FEFF, so those are refused too), a pattern `grep -E` cannot compile on its own row, a pattern that matches the empty string, a placeholder row matching a fixed secret-shaped probe, or no `secret` row denies that write with a reason naming the file, the line and `CC_SECRET_SCAN=off`; a Bash command that writes no file still passes, and every other error still fails open. The patterns match as before with two changes. The assigned-literal rule now allows at most twelve `_`/`-` name segments of 1-64 characters after the keyword (it was unbounded), which keeps the same row linear in JavaScript's backtracking engine — a thirteenth segment after the last keyword, or a 65-character segment between the last keyword and the `:`/`=`, is no longer denied; pattern-parity pins a twelve-segment deny whose last segment is 64 characters and a thirteen-segment allow through both engines. And the credential-in-URL rule excludes a literal space where it excluded `[[:space:]]`, so whitespace other than a space or newline inside a URL's userinfo (a tab, a carriage return) no longer stops the match and such a URL now denies. The file's header states its regex dialect, the subset GNU `grep -E` and JavaScript `RegExp` without the `u` or `v` flag read the same. 22 new cases in `scan-hook.test.sh` run a temp copy of the hook against a missing file and each malformed shape. The README states the exception to fail-open; the one-line plugin description is unchanged. Not checked in the file: a backslash inside brackets, a collating element later in a bracket, a placeholder word a real secret can contain. Not tested: BSD grep (macOS).
- **Tool output is redacted on Claude Code 2.1.291 or later.** A hooks module, `hooks/redact.ts`, listed under `modules` in `hooks/hooks.json` beside the classic hooks, masks each secret-pattern match in every tool's result (any tool, main loop and subagents, every string however nested) as `[REDACTED:<label>]` before the model or the transcript sees it, with `hooks/patterns.tsv` and its placeholder escape. A redacted result carries one model-facing line naming the labels and forbidding write-back, and one toast names the count and the labels, never a value. An errored result is checked in its error text, the result the transcript stores and any context attached beneath; a match in any of them answers the call with a refusal whose text is the redacted error text. Context that another plugin's hook attached beneath this one is carried verbatim, because CLI 2.1.291 skips a hook that changes such an entry; when any of it holds a secret, the whole call is answered with a refusal instead, whose text is the result as the model would have read it, redacted, plus a line naming the labels and `CC_SECRET_REDACT=off`, so neither the result nor that context reaches the model. Both refusals repeat the ban on writing a placeholder back. When redaction fails after the tool has run (the hook throws or overruns its time budget), the call is answered with a refusal naming the failure (its message redacted, or only its kind while no patterns are loaded) and `CC_SECRET_REDACT=off` rather than the unredacted output; a failure before the tool runs lets the call through. A `Write`, `Edit`, `MultiEdit` or `NotebookEdit` whose new text carries `[REDACTED:` is refused with a reason saying the token may have come from a redacted result and naming `CC_SECRET_REDACT=off`, which also stops output redaction. A `base64` field, or a `data` field beside `media_type` or `mimeType`, is left unmasked only when its text, line breaks aside, is strict base64 (padding only at the end) and its type is not text, JSON, XML or PEM, so a chance match cannot corrupt an image while text filed under those names is still scanned. Off: `CC_SECRET_REDACT=off` or the new `/config` option `cc_secret_redact`; below 2.1.291 every call passes through and the classic hooks work as before, except that on CLI 2.1.287 with mods on the registered hook still triggers that CLI's own tool.call bug (Bash and file search failing in worktree subagents, fixed in 2.1.288) even with redaction off. `hooks/cc-kit.ts` is a byte copy of the marketplace's shared mod kit. 22 cases in `tests/redact.test.ts` run under `claude plugin test`.
- Not redacted: a file attached with an `@` mention (`prompt.mention` raises no `tool.call`); object keys, which are never scanned, so a secret held as an object's value under a key such as `api_key`, which only the assigned-literal rule would catch, passes; a bare base64-shaped token inside a binary-typed `base64` or `data` field; and any result when the refusal for a failed redaction cannot itself be returned within the one-second grace of the hook's failure handler. Not refused: a `[REDACTED:` token written through Bash or an MCP `apply_patch`/`create_new_file`. Refused by mistake: the same token in a file that quotes it on purpose (a spec, a test, this plugin's README), even in a session that redacted nothing. Masked as text, not skipped as bytes: a Bash `stdout` holding image data. A pattern file that fails to load is logged once and every result passes through. Not tested: a subagent's call (the test kit drops `agentId`).

## 0.10.3 - 2026-10-05

- **Hook comments cut to contract and limits; behaviour unchanged.** The shared blocks in `hooks/scan.sh` and `hooks/unicode-scan.sh` keep each function's contract and limits in a few lines; the derivations and history moved to the marketplace repository's `rationale/`. After this cut both hooks parsed to the same code as before (bash's own parser, comments ignored); `unicode-scan.sh` was then refactored (next entry).
- **The rest of the hook and test comments are cut to a contract line per file, plus off-switch and `Misses:` lines where it reads one or had a residual; behaviour unchanged.** The derivations and history, including the argument for the non-provider patterns and the placeholder exemption, moved to the marketplace repository's `rationale/derivations/plugin-secret-scanning.md`, which an install does not contain. `unicode-scan.sh` names its marker age `MARKER_TTL_MIN=1440` and its Bash-target cap `MAX_BASH_TARGETS=8`, so its code differs and instead of a parse comparison: 6 new pins in `unicode-scan-pins.test.sh` passed on the old and the new code, and a run of the old against the new hook found 0 divergences in 58 input pairs (output, exit status and every file left behind compared). `scan.sh` and both existing tests parse to the same code as before. Limits now written down, behaviour unchanged: `unicode-scan.sh`'s header names an MCP `apply_patch` and a file that is not valid UTF-8 as unread. Not tested: bash 5, and hooks firing in parallel.
- **`NotebookEdit` cells are now scanned.** Earlier releases matched `NotebookEdit` but never read the cell's `new_source`, so a secret in a cell was written although the README's gate row listed it; `scan.sh` now denies one as it denies a `Write`, naming the notebook (a cell delete is not scanned), and `unicode-scan.sh` reads the notebook a `NotebookEdit` wrote.
- `lane.tsv` names `NotebookEdit` in both hooks' triggers, as their matchers already did.

## 0.10.2 - 2026-10-01

- The shared Bash-write parsers end a command at a lone `&`. Text a command writes after a backgrounded one is now read (`sleep 1 & echo "<text>" > f` was skipped), and a heredoc body is no longer judged as the content of a file a later command on the same line writes (in `cat <<EOF & echo done > log.txt` the body was attributed to `log.txt`). `scan.sh` carries both updated blocks.
- **`unicode-scan.sh` reads a write after a lone `&`:** the shared `cc_bash_write_targets` block now ends a command at a lone `&`, so a write after one is read (`echo x & sed -i s/a/b/ f.json` used to return nothing) and words after one are no longer taken for `sed`/`perl`/`tee` operands; `cmd |& tee f` is read; a `-`-led file after `sed … --` or `perl -i` is returned.
- Not read by `scan.sh`: text in a command that a `&` inside `$(( ))` or `${ }` ends early. Not read by `unicode-scan.sh`: a `>& file` redirect, a bare `-x` operand with no `/` or `.` in it, and operands after a `&` inside `$(( ))` or `${ }` (that `&` ends the command). Over-read, harmless: a `-`-led argument to a perl script that contains `/` or `.`.

## 0.10.1 - 2026-10-01

- **`unicode-scan.sh` reads `sed -i` edits correctly:** the shared `cc_bash_write_targets` block now returns every file a `sed -i` / `perl -i` command edits instead of its last word, never a trailing redirect (`sed -i … tsconfig.json 2>/dev/null` used to yield `2>/dev/null`), and recognises GNU `--in-place[=SUF]` and BSD `-I`. So every file such a command edits is scanned after the write, not a redirect word.
- `scan.sh` carries the same block; what it judges on Bash is unchanged (heredoc bodies and `echo`/`printf` text, not the result of a `sed -i` edit).
- Still not read: a globbed operand (`tests/*.js`), a `\` line continuation, sed or perl reached through another word (`gsed`, `/usr/bin/sed`, `xargs`, `find -exec`), and a dot-named file right after a bare `-i` when another file follows (read as BSD's backup suffix).

## 0.10.0 - 2026-09-30

- **Off-switches are now `/config` options:** `cc_remind`, `cc_secret_scan`, `cc_unicode_scan`, under `/config` (or `/plugin configure secret-scanning`), each with today's default. The environment variable (`CC_REMIND`, `CC_SECRET_SCAN`, `CC_UNICODE_SCAN`) still overrides its option, and `CC_REMIND` / `CC_BOOST` set in the shell still mute every plugin at once. An interactive `/plugin install` now shows a Configure dialog for these options; it is optional — Esc keeps the defaults.

## 0.9.1 - 2026-09-29

- The Bash chunk extractor in `hooks/scan.sh` moved to the shared block
  `templates/blocks/bash-write-chunks.md` as `cc_bash_write_chunks` (formerly the hook-local
  `cc_secret_bash_chunks`), so other content guards reuse one byte-locked copy instead of
  forking it. No behaviour change: the function body is byte-identical and its output for the
  same commands is unchanged.

## 0.9.0 - 2026-09-25

- `hooks/hooks.json` quotes `${CLAUDE_PLUGIN_ROOT}` in every hook command. Claude Code 2.1.282's `plugin validate --strict` rejects the unquoted form (an install path with a space splits into several words); the marketplace's CI pin moved to 2.1.282 with it.

### Added
- **The write guard now reads Bash writes.** `hooks/scan.sh` matched the host write tools
  only, and its own header named a heredoc as the way around it. Measured 2026-09-25
  (`rationale/2026-09-25-session-plugin-usage-review.md`, finding 1): the host steers file
  writes through Bash, and in one session 233 of the main thread's 238 file writes went
  through `cat > file <<EOF`. The only deny guard on that path never ran. `Bash` is now in the
  PreToolUse matcher. When a command has a write target (the shared
  `cc_bash_write_targets` block), the guard scans two things: heredoc bodies whose
  pipeline redirects or tees to a file, and the arguments of `echo`/`printf` segments
  whose pipeline does. The deny names the file. The patterns and the placeholder escape
  are the Write path's, through one scanner function (`scan_for_secret`), not a copy.
  `echo "STRIPE_SECRET=<live key>" >> .env.example` denies. The documented AWS example key
  in a PHP heredoc passes. PHP `->`/`=>` in a body is not read as a redirect.
- Stated as NOT caught: a command with no write target (a live key in a `curl -H`
  header), interpreter writes, `cp`/`mv` of a file that already holds a secret, `sed -i`
  replacement text, a here-string, a `{ echo …; } > f` group. command-guard still owns
  destroying a live `.env`. This guard owns a secret entering any file.
- **`unicode-scan` checks Bash-written files too.** It scans up to 8 write targets per
  `Bash` call that now exist as regular files under the project root. A relative target
  resolves against the payload `cwd`, so a `../file` written from a subdirectory is found.
  A Bash call with no write target exits after one awk pass. Neither hook writes
  `.claude/` state (the one-shot marker lives in `$TMPDIR`), so no state-root conversion
  was needed.

### Fixed
- **A clean first touch no longer spends a file's one warning.** `unicode-scan` claimed
  its once-per-file-per-session marker before scanning, so a file read or written clean
  first was never checked again that session, and invisible characters written into it
  later went unreported — "warns once" behaved as "checks once". Bash coverage made that
  the common path (a file created by one heredoc, appended by the next). The marker is now
  claimed only when a warning is printed (atomic `mkdir`, so two concurrent hooks on one
  file still report once). A harness case pins it and fails against 0.8.0.

### Changed
- The skill's "what the guard blocks" and "Limits" sections, the README standing table, and
  `lane.tsv` now say the guard sees Bash, and they list what it still cannot see. The skill
  gains one anti-pattern: after a deny, do not reroute the write through `python open()`,
  `cp` or `sed -i`.

## 0.8.0

### Added
- **URL-embedded credentials now deny.** A `DATABASE_URL` DSN in a `.env`, a tfvars
  connection string, a compose `AMQP_URL:`, a Helm values DSN and an HTTPS basic-auth
  URL all reached disk silently: the credential is not a provider key and carries no
  `password=`-shaped operator, so neither the provider tier nor the generic
  assigned-literal rule could see it. One pattern over the `postgres://`, `mysql://`,
  `mongodb://` (plus `+srv`), `redis://`, `amqp://` and `https://` schemes now denies it, and
  a second denies a Slack incoming-webhook URL (`hooks.slack.com/services/T…/B…/…`),
  which is a bearer credential in URL clothing. The generic `{24,}` rule was
  deliberately NOT widened.
- The password run excludes `/?#` (RFC 3986 userinfo cannot contain them, which keeps
  an ordinary URL with a port and a mailto-ish query out) and refuses a leading `$` or
  `{`, so the CORRECT shape — a DSN whose password is a `${DB_PASS}` substitution — is
  not denied on every retry. The existing placeholder escape applies unchanged: a DSN
  whose password is the word `changeme` passes. Stated residual: a DSN whose password is
  the literal word `password` **denies**, because that word is not one of the escape's
  placeholder words; a real password that
  begins with `$` or `{`, one under six characters, and any scheme outside the list are
  not caught. Fixtures for every row above in `scripts/__tests__/scan-hook.test.sh`.

### Changed
- `lane.tsv` now declares the `unicode-scan` PostToolUse hook (`invisible-character-report`); it was registered in hooks.json and undeclared in the lane file.

## 0.7.0

### Fixed
- **The skill told the model the opposite of what the hook does.** Since 0.5.0 a matched
  value that announces itself as a placeholder is RELEASED, and the skill still said
  `AKIAIOSFODNN7EXAMPLE` "is denied … this is the guard's commonest false positive",
  then offered "splitting the literal so the written text never contains the full
  pattern" as a working escape. Measured against the shipped hook: that write returns no
  decision, exit 0. So the one artifact the model actually reads on a deny was pointing
  it at the one move this guard exists to catch, while the real escape — named in the
  deny message itself — went unmentioned. The skill now states the placeholder test (the
  value, never the variable name), names `CC_SECRET_SCAN=off`, and forbids literal
  splitting outright. The residual moved with it: the anti-pattern list now names
  dressing a real value in a placeholder word, which is the bypass the exemption bought.
- **The README named a harness file that does not exist** — `scripts/__tests__/scan.test.sh`;
  the file is `scan-hook.test.sh`.
- **The "one character repeated" escape was documented wider than it is.** The README
  offered a run of zeros as a placeholder form; the test reads the WHOLE matched value,
  so a provider pattern's literal prefix breaks the repetition. Measured: `SECRET=` plus
  26 zeros passes, `AKIA` plus sixteen zeros denies. Both README and skill now say a
  provider-shaped fixture needs a word, and the deny reason already only offered words.
  (Found by the guard denying the edit that spelled the denying value out — the same
  mention-versus-write blindness `command-guard` documents. The examples here are <!-- removed-ok -->
  described, not spelled, the way `hooks/scan.sh`'s own header handles its Stripe case.)
- **`unicode-scan` was undocumented in the README.** 0.6.0 added a second hook — a
  PostToolUse warning for invisible and bidirectional characters in any file the session
  wrote or read — and the README's "What's included" and "What has teeth" listed neither
  it nor `CC_UNICODE_SCAN=off`. Both now carry it, at the advisory tier it actually has.
- **The README described the deny as having no escape** in the present tense
  ("the deny is unbounded and has no allow-file") one release after `CC_SECRET_SCAN=off`
  shipped. Reworded as history, with the live escapes named.

### Changed
- The skill's description adds the triggers it was missing — "hardcoded credential",
  "API key or token", "connection string with a password", and the denied-write case,
  which is the moment the body is most needed and the one phrasing that never routed to
  it. The body dropped 12 lines of design argument — the "Why a hook, not a rule"
  section and the opening paragraph told a reader who cannot act on it why a hook beats
  prose (`rationale/measured-zero-shapes.md`, shape 4), and the README already carries
  that case. Measured net after the corrections above: 113 → 112 lines, 6,155 → 6,372
  bytes. The always-on cost of the description moved with it — **+14 tokens over
  `scripts/context-budget-baseline.json`, which needs a targeted `--update-baseline`
  for this one entry.**

## 0.6.1

### Fixed
- **The write-time block now has an off-switch.** `CC_SECRET_SCAN=off` disables it for a session. Until now the only way out was uninstalling the plugin — the one deny in the marketplace with no escape at all.

## 0.6.0

Two releases shipped under this one version number — `unicode-scan` landed after the
MCP write fix without a bump, so the entries are merged here rather than split across
two `0.6.0` headings that a consumer could not order or tell apart.

### Added
- **`unicode-scan`: a PostToolUse warning for invisible characters** in any file this
  session wrote or read — zero-width space/joiner/non-joiner, word joiner, soft hyphen,
  a mid-file BOM, the Unicode tag block, and the bidirectional overrides that make
  source display in an order different from the one it executes (the Trojan Source
  class, CVE-2021-42574), which get their own message because the consequence is
  different. This is the one rule here whose subject the model cannot see: the bytes do
  not render, they survive copy-paste, and no instruction helps with a character that is
  never shown. Warn, not deny, and on PostToolUse rather than Pre, for two measured
  reasons: zero-width joiners are legitimate in emoji sequences and in Arabic, Persian
  and Indic text, and the interesting case is usually a file being READ, where blocking
  the read helps nobody. A leading BOM is an encoding, not a hider, and is exempt. It
  does not catch homoglyphs. `CC_UNICODE_SCAN=off` (or `CC_REMIND=off`) disables it;
  `scripts/__tests__/unicode-scan.test.sh` drives 16 cases.
- **A "What has teeth" table.** This was the one guard plugin whose README named no
  tier for any of its rules, while the convention it follows is this marketplace's own.
  Five rows, including the two things it cannot catch (a shell heredoc, an unlisted MCP
  key shape) and the one it deliberately refuses (an allow-file).

### Fixed
- **A secret written through an MCP file tool is blocked.** The matcher was
  `Write|Edit|MultiEdit`, so a session driving an IDE — which writes every file through
  its own MCP server — wrote past this guard entirely, while the README read as
  universal. It now also matches `NotebookEdit` and any tool whose name ends
  `apply_patch` or `create_new_file`, and reads their payloads: `pathInProject` + `text`
  for a created file, and the whole patch body for `apply_patch`, whose added lines are
  what a secret rides in on. Keys verified against the shipped JetBrains MCP schema on
  2026-09-14. Residual, now stated in the README: a server using different key names
  still writes past it.

## 0.5.0

### Fixed
- **A fixture write could not get past the guard.** The deny is unbounded and has no
  allow-file, and the reason text's own advice — "use an obviously-fake value" — was
  unfollowable for the shapes that actually came up: AWS's documented example key
  `AKIAIOSFODNN7EXAMPLE` matches the AKIA shape by construction, and an
  `.env.example` line such as `STRIPE_SECRET=` followed by a test-key prefix and a
  run of `x`s matches the assigned-literal shape. Every retry was refused; the only exits were a
  Bash heredoc around the guard or uninstalling it. A matched VALUE is now released
  when it announces itself as a placeholder: it ends in `EXAMPLE`, is one character
  repeated, or carries a placeholder word (`example`, `placeholder`, `changeme`,
  `your-`/`your_`, `dummy`, `redacted`, `sample`, `fake`, `todo`, `xxxx`). The test
  reads the value only, never the variable name, and every match in a write is
  checked. Residual, stated in the hook header: a real secret containing one of those
  words passes. Ten harness cases (`scripts/__tests__/scan-hook.test.sh`) cover both
  directions.
- Deny reasons read "contain an AWS access key ID" / "an assigned secret literal"
  instead of "a AWS …" / "a assigned …", and now say what a fixture value must look
  like to pass.
