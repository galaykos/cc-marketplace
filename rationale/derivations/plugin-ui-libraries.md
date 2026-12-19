# ui-libraries: derivations for files whose header points here

Standing: `recorded` — no gate reads this file.

## plugins/ui-libraries/hooks/package-command-guard.sh

What made it exist: two skill rules that were broken, or could be broken, at the moment a command
ran, with nothing reading the skill then. The 2026-11-21 thinking-disciplines follow-up review (UI
and web plugins, findings 2 and 3) proposed both; both were on the build list of the 2026-11-21 fix dispatch.

**Astryx (deny).** `npx astryx` resolves the npm package named `astryx`, which is not Astryx's
CLI (`@astryxdesign/cli`, whose bin is also called `astryx`). On 2026-11-21 the registry held
`astryx@0.0.0` with no bin, so a run failed with "could not determine executable to run"; the
review's own accidental run saw that. The exposure is the package gaining a binary later. npx,
bunx and `npm exec` use a local `astryx` bin when the CLI is installed, so the hook denies only
when no `package.json` at or above the working directory declares `@astryxdesign/cli` (the
approved condition). `pnpm dlx` and `yarn dlx` always fetch from the registry, and
`astryx@<version>` names the registry package by spec, so those are denied even with the CLI
declared: the approved condition is a proxy for "this will fetch the unrelated package", and for
those forms the proxy is wrong. A declared CLI that is not yet installed (a fresh clone) still
fetches through npx; the hook does not look at `node_modules`.

**PrimeReact (ask).** On 2026-11-21 npm's `latest` for `primereact` was 11.2.3 and for
`@primeuix/themes` 3.1.1, so a bare install or `@latest` of either moves a v10 project onto the
v11 line, a rewrite under the keyed PrimeUI licence (`skills/primereact-best-practices/SKILL.md`
§ 9). The hook asks only when the nearest lockfile (package-lock.json, npm-shrinkwrap.json,
pnpm-lock.yaml, yarn.lock classic or berry, bun.lock) resolves `primereact` 10.x. Ask, not deny:
migrating is legitimate when asked for. `bun.lockb` is binary and not read.

Limits: hand edits to `package.json`, `npm update`, ncu and Renovate never pass through a Bash
install line; `npx -p`, a `cd` through a variable, and quoting that splits a package name are not
followed. The harness is `plugins/ui-libraries/scripts/__tests__/package-command-guard.test.sh`.

**The note's undo (0.7.1, 2026-12-19, R8 review finding 1).** The note said a git checkout of
`package.json` and the lockfile undoes the install, and the skill said to restore both with git. In a
project with an uncommitted edit in either file that throws the edit away, and `node_modules` keeps
primereact 11.x until a reinstall. The note now says to undo with the same package manager
(`primereact@^10` again, or a remove of a package the project did not list; `git diff package.json`
shows which) and to restore with git only when neither file held another change, then reinstall. The
harness's note-text case was red on the old string (29 passed, 1 failed) and is green now (30 passed).
Considered and not built: a copy of both files taken by the hook before the install, which would make
the undo exact; it writes outside the hook's read-only habit and was not asked for.

**The undo copy (0.7.1, 2026-12-19, built on the owner's ask the same day).** On a note, the hook
copies, before the install runs, the lockfile dir's `package.json` and every lockfile there
(`package-lock.json`, `npm-shrinkwrap.json`, `pnpm-lock.yaml`, `yarn.lock`, `bun.lock`, `bun.lockb`),
plus the nearest `package.json` between the install dir and that dir (a workspace's), to
`cc_plugin_state(cc_state_root(lockdir))/ui-libraries/primereact-undo/`, mirrored by path below the
lockfile dir. The note names the folder, `cp -R <copy>/. <lockdir>/` and `<pm> install` in the install
dir. The folder is emptied before each copy, so a stale workspace file from an earlier note is never put
back; the cost is that only the latest noted install is restorable, and two noted installs in a row
(`@primeuix/themes@3`, which leaves primereact on 10.x in the lockfile, then `primereact@latest`) undo to
the state between them. A copy taken for an install the permission prompt then refused is harmless. A
failed `mkdir` or `cp` falls back to the package-manager text. Not copied: `pnpm-workspace.yaml` catalogs,
`.yarnrc.yml`, `node_modules` (the reinstall rebuilds it). Proof: the harness case "the note's
copy-back restores both package.json files and the lockfile byte for byte" evals the note's own `cp -R`
after overwriting the three files and `diff -r`s against the originals; against the hook without the
copy it fails (29 passed, 2 failed, the other being the old wording); 31 pass now.

**Workspace roots (0.7.1, 2026-12-19, V3 verification, defect 2).** `npm install primereact@latest -w web` and
`pnpm add primereact --filter web` run from the monorepo root, so the install dir is the lockfile dir and the walk to
the nearest `package.json` below it found none: the copy held the root's files only, the note still said "undo it
exactly", and the copy-back left `web/package.json` on `^11`, so the reinstall resolved v11 again. When the lockfile
dir is a workspace root (`pnpm-workspace.yaml` there, or a `workspaces` key in its `package.json`, the npm, yarn and
bun form), the hook now copies every `package.json` below it, skipping `node_modules` and dot folders (`.git`, and
`.cc-artifacts`, which holds the copy itself when `CLAUDE_PLUGIN_DATA` is unset). Outside a workspace root the walk is
unchanged, so a stray lockfile in a home folder cannot send `find` through the whole tree inside the 5 s hook.
Considered and not built: reading `-w`, `--workspace`, `--filter` and `-F` to copy one workspace, since a filter
names a package, a glob or a path, and resolving it needs every workspace's `package.json` anyway. Proof: the harness
case "an install run from the workspace root with -w restores the workspace's package.json too" fails on the hook at
HEAD (31 passed, 1 failed) and passes now (32), bash 3.2 too; gate-mutations row `ui-libraries-undo-workspace-root`.
The row `ui-libraries-undo-no-copy` was re-aimed, since its find text now also occurs in the new copy loop. Misses: a
workspace inside a dot folder, and `yarn workspace web add`, which the hook does not read as an install.

**The note's words from a workspace root (0.7.1, 2026-12-19, final review, Medium).** The copy held every
workspace's `package.json`, but the note said "package.json and the lockfile were copied", so an edit to
`api/package.json` made after `pnpm add primereact --filter web` went back with the undo and nothing said the
undo reached that file. When the lockfile dir is a workspace root, the note now says "every package.json under
<root>"; `ws_root` is the one test both the copy and the note read. Proof: the `-w` copy-back case also reads the
note's words, red on the previous hook (31 passed, 1 failed) and green now (32); gate-mutations row
`ui-libraries-undo-note-workspace`. Not measured: the copy loop's run time in a 200-package workspace against the
5 s timeout. The measuring script was refused by the session's permission check on 2026-12-19, so the loop is
unchanged. By count it starts three processes per `package.json` (`dirname` in a command substitution, `mkdir -p`,
`cp -p`), 600 for 200 workspaces, after one `find`; a hook killed at the timeout loses its note.

## plugins/ui-libraries/skills/ (prompt sweep, 2026-12-19)

A fault sweep of every SKILL.md and reference here, against the files and pages each cites. Fixed: the
PrimeReact skill still described the install guard as an ask after 0.7.0 made it a note, and its Standing
line called the route the only gate beside a second gate; the MUI skill sent the model to the bare
`/migration/` index that mui.md records as a 404; the ReUI skill called "most" blocks paid where reui.md
says all are; two "say so and ask" steps had no path for a headless run or a subagent reviewer; four
Standing lines read "recorded ... (agent-graded)" for one rule. Cut as repeats of the skill body: the
Aceternity "Where it belongs" section and manual-install bullet, ReUI "Pairing guidance", Astryx
"Beta discipline". R8 review: the CHANGELOG said those four lines no longer call one rule both tiers, but each still
names both, now split by subject (the facts recorded, applying them agent-graded); the entry says
that instead. MUI pages re-read with curl on 2026-12-19: `/material-ui/migration/` and `/x/migration/`
answer 404; `upgrade-to-v9`, `upgrade-to-v7`, `migration-data-grid-v8`, `migration-pickers-v8` and
`migration-charts-v7` answer 200. Checked and left: the ReUI MCP URL (https://reui.io/docs/claude gives
`https://mcp.reui.io` and says the short form resolves to `/api/mcp`) and `astryx component --list`
(https://astryx.atmeta.com/docs/cli documents it), both read 2026-12-19.

## plugins/ui-libraries/lane.tsv

Rows added 2026-12-19, when validate.sh warned that most commands and skills had no lane row; each new `owns` noun went into `scripts/lane-vocabulary.txt` under its phase. A command over one skill shares the skill's noun and yields to it, the convention `api-design:check` set. component-libraries now yields to the five sibling skills and ui-ux:shadcn-best-practices: its trigger is a library with no sibling skill, and its routing table names each sibling. That edge also clears the `*.vue` adjacency group it shared with shadcn.

- **Timing, measured 2026-12-19:** a workspace root with 200 packages: the hook copied 202 files (200 package.json, the root one, the lockfile) and returned in 520 ms, inside its 5 s timeout.
