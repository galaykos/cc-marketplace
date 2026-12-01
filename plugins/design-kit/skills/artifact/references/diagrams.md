# Diagram rules

Which diagram answers which question, how to draw one as SVG, and how a Mermaid fence becomes one.
*Standing: agent-graded, read by the session; the render itself is a gate
(`artifact-bundle.test.sh`).*

## Which diagram for which question

| The question | The diagram | Mermaid |
|---|---|---|
| What happens, in what order, with which branches? | flow | `flowchart` |
| Who sends what to whom, over time? | sequence | `sequenceDiagram` |
| What states can it be in, and what moves it between them? | state | `stateDiagram-v2` |
| When did or will each thing happen? | timeline | `timeline` |
| How do two or three options differ? | comparison: a table or cards side by side, not a diagram | none |
| What contains or depends on what? | hierarchy | `flowchart TD` or `classDiagram` |

## SVG rules

- Text as text: every label a `<text>` element, never a path or an image.
- Labels on the shapes they name; a legend only when a shape cannot hold its label.
- A `viewBox` and no fixed width, so it scales; `role="img"` and a `<title>`.
- Colours from the shell's tokens (`var(--ink)`, `var(--line)`, `var(--accent)`), so the dark scheme holds.
- No more than ~12 nodes in one view: split a bigger diagram into views.
- Every diagram has a caption: a hand-built SVG in a `<figure>` with a `<figcaption>` that says what
  the reader should see; a rendered Mermaid figure has no `<figcaption>` and counts as captioned by
  its source in `<details>` and the sentence before the fence (next section).

## Mermaid fences

In a `.md` page a fence tagged `mermaid`, and in an HTML page a `<pre class="mermaid">`, becomes
inline SVG at `dk.sh bundle` and at each edit the hook rebuilds: design-kit renders it in its own
headless browser from its vendored mermaid.js, with no network, and ships no Mermaid in the page. A
`.md` page gets a light and a dark SVG coloured from the shell's tokens, swapped by
`prefers-color-scheme`; an HTML page gets one SVG in Mermaid's default theme on a transparent
background, with no dark copy, and so does a raw `<pre class="mermaid">` line in a `.md` page.
`flowchart`, `sequenceDiagram`, `stateDiagram-v2`, `classDiagram` and `timeline` render. The figure
keeps the fence's source in a `<details>` under the SVG and has no `<figcaption>`: write the sentence that
says what it shows right before the fence.

A fence stays code, and `dk.sh bundle` prints a `diagram:` line saying why, when no browser is found
or it fails, Mermaid cannot parse it, its SVG holds a script, a handler, `foreignObject`, an
element SVG does not define or a reference to another host, or markup this check does not read (not
written as the browser writes it), it is past the 20th on the page, the page's 60 s of rendering
ran out, or the edit hook's deadline came first (the next `dk.sh bundle` renders it). Never leave a
fence as the only form of a diagram: when it stays code, draw the SVG by hand. Labels are measured in
this machine's browser fonts, and a viewer whose font is wider may see one run past its shape: keep
labels short.

## The hand-built SVG fallback

When a fence stays code, or `dk.sh bundle` cannot run, draw the diagram by hand:

```html
<figure>
  <svg viewBox="0 0 360 100" role="img" aria-labelledby="d1-title">
    <title id="d1-title">Request flow: client, API, database</title>
    <defs><marker id="d1-arrow" viewBox="0 0 8 8" refX="7" refY="4" markerWidth="8" markerHeight="8" orient="auto"><path d="M0 0 L8 4 L0 8 z" fill="var(--ink-2)"/></marker></defs>
    <rect x="10" y="30" width="90" height="40" rx="8" fill="var(--surface-2)" stroke="var(--line)"/>
    <text x="55" y="55" text-anchor="middle" fill="var(--ink)">Client</text>
    <path d="M100 50 H130" stroke="var(--ink-2)" marker-end="url(#d1-arrow)"/>
    <rect x="135" y="30" width="90" height="40" rx="8" fill="var(--surface-2)" stroke="var(--line)"/>
    <text x="180" y="55" text-anchor="middle" fill="var(--ink)">API</text>
    <path d="M225 50 H255" stroke="var(--ink-2)" marker-end="url(#d1-arrow)"/>
    <rect x="260" y="30" width="90" height="40" rx="8" fill="var(--surface-2)" stroke="var(--line)"/>
    <text x="305" y="55" text-anchor="middle" fill="var(--ink)">Database</text>
  </svg>
  <figcaption>The API is the only path to the database.</figcaption>
</figure>
```

Give each diagram's ids a prefix of its own (`d1-`, `d2-`), so two diagrams on one page never share one.
