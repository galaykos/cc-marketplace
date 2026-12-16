---
description: Classify a shell command against the destructive-command rules — deny, ask or allow — without running it. Use before proposing a risky command, when a command was blocked and the reason needs unpacking, or when tuning the project allow-file.
argument-hint: "<command>" [--why]
---

# /command-guard:check

Classify `$ARGUMENTS` without executing anything.

## Steps

1. If `$ARGUMENTS` is empty, ask which command to check and stop. If it is
   `--settings`, lint the permission settings instead and skip steps 2–4:

   ```bash
   bash "${CLAUDE_PLUGIN_ROOT}/scripts/settings-lint.sh"
   ```

   It reads `.claude/settings.json`, `.claude/settings.local.json` and the user
   `settings.json` as data and prints one `<file>: <key path>: <risk>` line per
   finding. Exit `0` nothing found, `1` findings, `2` a file is not a JSON object
   (named on its own line; the others are still read), `3` no `jq`. Report each
   line as printed, grouped by file, and for each say what the safer setting is.
   Never edit a settings file yourself, even when asked to "fix" one: show the
   user the exact change and let them make it. Clean means only that none of the
   listed shapes is present; managed settings and `--settings` files are not read.

2. Run the guard in CLI mode. The command is passed as a single argument, so
   quote it:

   ```bash
   bash "${CLAUDE_PLUGIN_ROOT}/hooks/destructive-guard.sh" --check '<the command>'
   ```

   Exit code: `0` allow, `1` ask, `2` deny. Never run the command itself, not
   even the ones that come back `allow` — this command classifies, it does not
   execute.

   **Known limitation, and it bites exactly where you most want this command.**
   The invocation above goes through the Bash tool, so the plugin's own
   `PreToolUse` hook reads it and sees the deny-tier target quoted inside — and
   denies it. For most deny-tier targets this step therefore fails, which is the case
   where "a command was blocked and the reason needs unpacking" applies. Standing:
   **unenforceable** as a fix: any self-exemption skips classifying a segment the shell
   still evaluates (substitution, backticks, redirection, `bash -c`), and a
   convenience command does not justify a hole in a deny gate.

   **What to do instead when the target is deny-tier.** Do not retry with
   different quoting, a wrapper, or a script file — the guard reads those too, and
   the answer is already known: it is `deny`. Skip step 2 and go straight to step
   3, reporting the verdict as `deny` and reading the reason out of
   `skills/destructive-commands/references/rules.md`, which documents every deny
   family and its rationale. (That file carries family-level reasons, not each
   guard's exact one-line message — quote it as the rationale, not as the guard's
   output.)

   **Tier by tier, measured, because "the rest is fine" was wrong once already:**

   | target tier | what happens to the check invocation | what to do |
   | --- | --- | --- |
   | `allow` | silent — the hook returns no decision | run step 2 normally |
   | `ask` | **the invocation itself draws a confirmation prompt** where a row reads the text (`kubectl delete pod x`, `curl … \| sh`), worded as though something will be destroyed; silent where the guard reads words or git's state (`cargo publish`, `git reset --hard`) | either approve it (nothing is destroyed — `--check` only classifies) or skip step 2 and report `ask` from `rules.md` |
   | `deny` | the invocation is blocked where a row reads the text (`terraform destroy`); silent where the guard reads words: the rows of 0.12.0 (`cdk destroy`), `rm apps/api/.env`, an option before the verb | blocked: skip step 2, report from `rules.md`; silent: step 2 prints the verdict |

   The `ask` row is the awkward one: the user sees a prompt about deleting a
   cluster object for a command that deletes nothing. Say so when it
   happens rather than letting the prompt speak for itself.

3. Report, in this shape:

   - **Verdict** — `deny` / `ask` / `allow`, and for deny/ask the one-line
     reason the guard printed.
   - **Segment that matched** — commands are judged per segment; name the one
     that fired so the user can see which part is the problem.
   - **Non-destructive alternative** — the guard prints one; if the verdict is
     `allow`, skip this.
   - **What `allow` does not mean**, whenever the verdict is `allow`: the guard
     matches known shapes in the command string. It cannot see inside a script,
     a Makefile target, an npm script, or application code. Say this plainly
     rather than reporting `allow` as a safety certificate.

4. If the user asks why a verdict came out the way it did, or wants to change
   it, read `skills/destructive-commands/references/rules.md` — it has the rule
   families, the allow-file format, and the guard's stated limits. Never
   propose editing the allow-file unless the user has asked for the exemption;
   it is theirs, and the guard blocks agent writes to it by design.
