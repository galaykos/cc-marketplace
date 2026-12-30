# Brief for an outside tool

Read expands no variables: `${CLAUDE_PLUGIN_ROOT}` on this page means this plugin's folder, the one that holds
the `skills/` directory this file is in. Write its absolute path into a command before running it.

For anything handed to a tool that never saw this session: the Claude design canvas, Codex, an
image, 3D or video generator, a render job. The tool reads only the brief. A field left out is
filled by a guess, made for the user by something that never heard them.

Fill each field from the user's own words or from a question you asked them. Where you have only
your own reading, ask the user before the brief goes out, not after the tool has built on it.

## The template

Copy it, fill it, delete the hints in angle brackets.

```markdown
## Who it is for
<the audience>. Confirmed by the user: <their words, or the question they answered>.

## The job
<the one message the piece must land, or the one thing it must make easy>

## References
- <url or attached image>: take <what>; leave <what>
- <a second reference>: take <what>
- Disliked: <url or image>: <why> (when the user named one)

## Assets
<attached files: logo, product screenshots, fonts, earlier renders; what the tool must make itself>

## Constraints, in the user's own words
> "<verbatim quote>" (the user)
<a constraint the user did not state is a choice: ask them, then write their answer here>

## Open
<only what the user said the tool may choose, in their words: "pick the typeface yourself"; else: none>

## Acceptance bar
<how the user will judge it, in their words: "as good as <reference>", "a founder gets it in five
seconds", a check a reviewer can run>

## Deliver
<count, sizes, states, file format>

Ask me questions before you start if anything is unclear.
```

## Rules the template does not show

- **Ask about what the user did not decide.** A typeface, a medium or a headline you picked reads to
  the tool as the user's, and one you leave open is picked by the tool. Ask with 2-4 options, each with
  what it gains and costs; "let the tool choose" may be one, and only its picks go under Open. No answer:
  the brief does not go out.
- **One or two bans the user asked for, not a list.** A long avoid-list steers the tool toward the
  look it bans and leaves no room for what the user wants.
- **The newest verdict wins.** When the user has rejected something, the brief says so in their words
  and does not keep it fixed.
- **Attach, do not describe.** A screenshot or a logo file beats a sentence about one.

## Check it

`bash "${CLAUDE_PLUGIN_ROOT}/parts/task-runner/scripts/brief-lint.sh" <file>` scores the file against the eight fields
(Open is not scored: check by hand that each item there quotes the user) and names each one it cannot find. Exit 1 means at least one is missing.
`parts/task-runner/hooks/brief-check.sh` runs it once per session on a written file whose name contains "brief"
(`.md` or `.txt`) and adds a note. Standing: field presence is a **gate** where run, and advisory
from the hook; whether a field is true (the audience really confirmed, the quote really the user's)
is **agent-graded**.
