# Questionnaire — for a row only a named third party can answer

grill writes one when a ledger row is "not mine to answer" and a named person holds it.
Standing: **recorded** — no script reads the file or checks its shape.

Ask the user two things: the recipient, and what the answers must settle. Never
interview them about the subject — they do not hold it, which is why the file exists.

Write `.cc-artifacts/taskmaster/questionnaires/YYYY-MM-DD-<slug>-<recipient>.md`, one recipient
per file (`<recipient>` a kebab of the role or name), in this order:

1. **Purpose** — one line: why the file exists and the decision at stake.
2. **Context** — one paragraph for a reader who never saw this session: the task, what
   is settled, what is open. No ledger, no path they cannot open.
3. **How to answer** — the deadline, and that "I don't know" is an answer.
4. **Questions** — most important first, each followed by an empty answer stub (`> `);
   one topic each, as grill's own question rules say.
5. **Catch-all** — one open question last, for whatever the list above missed.

## After writing it: wait, or go on

Give the user the file to send, then ask which they want for this row:

- **Wait for the answer**: nothing is built on a guess; no spec or cards until it arrives. The row stays
  UNKNOWN, Source `awaiting <recipient> — <file>`.
- **Go on with a default you name**: work starts now; what rests on the default is redone if the answer
  differs. The row turns ASSUMED, Source `delegated: "<the user's words>", awaiting <recipient> — <file>`,
  and the spec's Accepted assumptions lists it the same way.

Recommend one, with the reason (how much rests on the row). No reply: the row stays UNKNOWN.

When the answers return, show the user what they change. The row turns CLEAR, Source the file. Before cards
exist, edit the spec in place and run `spec-ledger-lint.sh` again; after, follow `amendments.md`, which
also names the cards to re-cut.
