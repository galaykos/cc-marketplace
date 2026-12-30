---
description: Scaffold Laravel routes, FormRequests, and API Resources from an approved OpenAPI spec (spec-first)
argument-hint: [openapi-spec-path]
---

Turn an approved API design into implementation scaffolding — the spec-first path that
picks up where /ccm-code:api-review's approved spec leaves off, instead of re-deriving the
route→request→resource mapping by hand.

1. Locate the spec from $ARGUMENTS — an OpenAPI/Swagger file, or the approved design doc
   from a prior /ccm-code:api-review. If empty, ask for the spec path. Invoke the
   `api-design` skill so the generated code honors its conventions (status codes,
   pagination, RFC 9457 errors, versioning).

2. Detect the stack. For Laravel, map each spec operation to:
   - a **route** in the correct api version group with the right verb and path;
   - a **FormRequest** with validation rules derived from the request schema
     (types, required, formats, enums) and an authorize() that calls the project's
     existing policy for that resource;
   - an **API Resource** (and ResourceCollection) shaped to the response schema;
   - a **controller** action wired to the above, with a typed return.
   For a non-Laravel stack, produce the equivalent (router + validation + serializer).

   **Ask about the gaps before generating.** Who may call an operation when neither the spec
   nor an existing policy says, an operation with no response schema, a field the spec leaves
   loose: ask with AskUserQuestion, 2-4 options, each with what it gains and costs, one marked
   (Recommended) with why. No answer or headless: leave that operation out and list its
   question. Never emit an authorize() that lets everyone in to fill the gap.

3. Generate additively and idempotently: do not overwrite an existing handler — emit new
   files, and for existing ones show the diff to apply. Preserve the project's naming and
   directory conventions (read a sibling controller/request first).

4. Report the mapping table — operation → route → FormRequest → Resource → controller —
   so the spec-to-code correspondence is auditable, plus every operation left out and the
   question it waits for.

   Then round-trip the validation before offering to write: re-derive the accepted
   input shape from each generated FormRequest's rules and diff it against the
   spec's request schema — every `required`, `enum`, `format`, and type constraint
   must appear on both sides. A silently dropped constraint is a contract violation
   later reviews miss because the generated code is internally valid; report each
   mismatch as a blocking finding, never paper over it. This is the same model
   reading its own output, so each constraint names both sides: the spec's
   `path:line` and the rule's `file:line`; one you cannot point to on both sides is a
   mismatch. A clean round-trip is not proof the endpoint validates as specced; only
   a request sent to it is, and this step sends none. Standing: recorded.

5. Offer via AskUserQuestion: "Write the new files and show me the diffs to existing ones
   (Recommended: nothing you have changes yet; the routes wait for your yes)" / "Write them and
   apply the diffs" / "Show the plan only". On write, dispatch the mapping down the static chain `ccm-code:backend-engineer` when the files are `.php` →
   `ccm-code:web-developer` for other web code → `ccm-work:task-executor` if installed → inline — never
   dead-end on a missing agent. The agent sees only its prompt: give it the mapping
   table, the absolute path of every file to create or diff, the spec's (or approved
   `api.html`'s) absolute path, and the line
   `Read ${CLAUDE_PLUGIN_ROOT}/skills/api-design/SKILL.md before writing`. Its `QUESTIONS` go to
   the user with their options; never answer one yourself. Headless: output the mapping and
   files as a plan, write nothing.
