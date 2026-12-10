# Plan-before-code — the worked example

The request, the file map, the interfaces and the decisions are in the SKILL body, under
"Worked example". This file adds the task sequencing and the longer narrative — depth a
reader chooses.

**Task sequence:** write `noteExporter.ts` + its test first (no dependencies), then wire
`routes/export.ts` against the now-verified function.

With this map in hand, writing the actual code is close to mechanical — the hard decisions
(what owns what, what crosses the boundary) are already made.
