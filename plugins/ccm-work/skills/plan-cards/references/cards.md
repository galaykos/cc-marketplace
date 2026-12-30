# Specification and card handoff

Write a spec with a goal, exclusions, `Detail: guided` or `Detail: exact`, a
`## Success criteria` section with lines such as `C1. Expired links show a renewal action.`
and a `## Ambiguity ledger (final)` table with Question, Status and Source columns.
Use CLEAR with a real source, such as a file or the user's answer. Put every open choice
to the user with its options and keep it UNKNOWN until they answer. Use ASSUMED only for a
choice the user handed to you. Its Source starts with `delegated` and quotes their words,
as in `delegated — "you pick the expiry"`. For shared state include
`## Shared state & invariants` with six columns (ID, State, Writer(s), Readers,
Invariant, Test), or a `None: <reason>` line if there is none.

Group by outcomes. Use one directory per set with `00-INDEX.md` and numbered
files like `01-renewal.md`. Put the spec path above the first table. Use a
single table with Card, Title, Depends on and Status columns. Use digit ids,
no embedded pipes, and initial status `pending`. Below it add a `## Coverage` table
with columns `Success criterion` and `Covered by` in that order. Give each criterion one
line in the spec and one row in the index. List all and only the cards whose proof
cites that ID, separated by commas. Put the opening and closing proof tags on
their own lines. For example,

    Spec: .cc-artifacts/taskmaster/spec.md

    | Card | Title | Depends on | Status |
    |---|---|---|---|
    | 01 | Offer renewal | none | pending |

    ## Coverage

    | Success criterion | Covered by |
    |---|---|
    | C1. Renewal | 01 |

Check for uncovered outcomes and orphan work.

A card must stand alone. Replace the example paths, role, checks and evidence
with the project's facts. Keep each file, criterion, dependency, role and verify
element on its own line. Use one verify line with a real assertion.

```markdown
# 01 — Offer renewal for an expired link

<card id="01">
<goal>Let a recipient recover from expiry.</goal>
<facts>
<file path="src/expire.ts" mode="edit" line="15">returns a generic error</file>
<file path="tests/expiry.test.ts" mode="create"/>
</facts>
<must>
<change>Show a renewal action only for an expired link.</change>
</must>
<proof>
<criterion ref="C1">Expired links have a working renewal action.</criterion>
<verify>node --test tests/expiry.test.ts → all pass, including expiry and valid link controls</verify>
<walk surface="/expired" widths="1280,375">follow renewal from an expired link</walk>
</proof>
<depends-on>none</depends-on>
<agent>frontend</agent>
</card>
```

For dependencies use comma-separated card numbers. Choose an aptitude from
`skills/task-cards/references/agent-tags.md`. It describes the work and grants
no permission to delegate. Include a walk for visible behavior. Cite shared
state with `<invariant id="I1">exact invariant text</invariant>` in must.
For a producer use `<interface consumer="02" kind="payload">shape</interface>`
and make the consumer depend on it. Verify the negative case as well as the success.
