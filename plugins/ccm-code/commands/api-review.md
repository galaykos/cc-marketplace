---
description: Review API routes, controllers, resources, or an OpenAPI, GraphQL or proto schema against the contract rules; for endpoints that do not exist yet, draft the contract as a page to approve before any code.
argument-hint: [files-or-diff]
---

Invoke the api-design skill from this plugin first, then decide the branch. When the
surface is GraphQL or gRPC (schemas, resolvers, .graphql/.proto files), apply the
skill's `references/graphql-grpc.md` as the review rubric instead of the REST rules.

Branch decision (do this first): when $ARGUMENTS describes endpoints that do not exist
yet (a design task rather than a review), switch to the skill's contract-preview
protocol. First ask what the request leaves open and a consumer would notice: who may
call each endpoint, pagination, versioning, what a failure says. Use AskUserQuestion, 2-4
options each, with what each gains and costs and one marked (Recommended) with why. Then
render the contract as the live HTML artifact with real example
payloads and get it approved before any implementation. An empty diff on a design task
still routes to contract-preview here — never to a "nothing to review" report.
Otherwise take the review branch below.

Review branch:

1. Resolve scope — the route files, controllers, FormRequests, API Resources, and
   OpenAPI/JSON Schema specs named in $ARGUMENTS, or the current diff if no argument.

2. **Ask when the scope is wider than this rubric.** If the scope includes files
   other than the API files step 1 lists (for GraphQL and gRPC: schemas, resolvers, `.proto`)
   and their tests, ask which review they want: the WHOLE scope through `/ccm-code:review`
   (Recommended: one pass that loads every matching stack skill, `api-design` included, and
   reports nothing twice; it takes longer), or only the API files here, with the rest named
   under `Not checked`. On the first, hand the scope over and stop; never run both, which is
   what produces duplicate findings. No answer or headless: the API files, as asked.
3. Judge the contract the consumer sees (paths, methods, status codes, error shape,
   pagination, filtering, versioning, idempotency), not internal code style. When
   uncertain about semantics, verify against the RFCs (9110 for methods/status codes,
   9457 for problem details) instead of answering from memory. Report findings as
   `path:line — severity — [CONFIRMED|PLAUSIBLE] problem — fix`, ordered by severity;
   `CONFIRMED` needs a traced path or a check you ran. Skip naming nits unless they leak
   into the public contract.

   **A changed OpenAPI spec, when the user already has oasdiff.** When the scope changes
   a spec that also exists at the base ref and `command -v oasdiff` finds it, run from
   the repository root, with `<base>` the ref the diff was resolved against and `<spec>`
   the spec's path from the root: `oasdiff breaking --format json <base>:<spec> <spec>`.
   The `<ref>:<path>` form reads the base through `git show` (oasdiff 1.11.11+, `$ref`s
   across files from 1.15.0); for an older oasdiff, write `git show <base>:<spec>` to a
   temp file and compare that, single-file specs only. No network unless the spec
   `$ref`s a URL. Never pass `--fetch` (it fetches into the user's repository) or
   `--open` (it uploads the comparison to oasdiff.com). Exit 0 with or without breaks;
   non-zero means a spec did not load, and its first line goes under `Not checked`. Each
   change is a finding: locator `revisionSource` `file:line` (`baseSource`, marked
   `(base)`, for a removed element), problem its `text` and `[id]`, fix per the skill's
   Versioning section. `level` 3 (ERR, a definite break) ranks above 2 (WARN, the spec
   cannot decide); merge with your own finding on the same operation. A spec absent at
   `<base>` is new and has nothing to break. Not on PATH: `Not checked: oasdiff (not
   installed)`, and go on — never install it. Standing: recorded — nothing checks the
   run happened.
4. Close with a coverage inventory and a self-refute pass: state `Checked: …` and
   `Not checked: … (why)` so it is explicit what was covered, what was clean, and what
   was skipped — not only what broke. Then run one adversarial self-refute pass over
   your highest-severity findings. Drop or downgrade one only on a cited line or command output that
   contradicts it, named in the note; a doubt with no citation keeps it, as `PLAUSIBLE`.
   Same-model second thoughts with no outside signal flip true findings too (Huang et al.,
   ICLR 2024).

End with an offer, not a bare report. In the review branch, the first line that fits settles
what gets fixed:

- **The user said no fixes**: report and ask nothing.
- **The user already asked for the fixes**: that is the answer. Ask only about a fix with
  more than one way.
- **Headless**: findings only.
- **Otherwise the user picks**: AskUserQuestion, multiSelect, one finding per option, worst
  first, up to 4 questions of 4 a call and further calls for the rest, one slot a call being
  "Stop, fix nothing more". Each option says what the fix changes, for existing clients too,
  and what leaving it costs, with (Recommended) and why on the ones you would fix. A fix with
  more than one way gets its own question. What is not picked stays open in the report.

After an approved contract preview, ask "Start implementing this contract now (Recommended: it
was just approved)" / "Stop here — spec only". Headless: the draft and its open questions; it
is not approved, so nothing is built.

To apply either, dispatch the work down the static chain
`ccm-code:backend-engineer when the fixes land in .php files → ccm-code:web-developer for
other web code → ccm-work:task-executor if installed → inline` — naming the chain is the
only thing that keeps an approved contract from dying in chat. The agent sees only its
prompt: give it the findings with absolute file paths (review branch) or the approved
`api.html`'s absolute path (contract preview), and the line
`Read ${CLAUDE_PLUGIN_ROOT}/skills/api-design/SKILL.md before writing`
(`references/graphql-grpc.md` in place of `SKILL.md` when that reference was the rubric).
Its `QUESTIONS` go to the user with their options; never answer one yourself.
