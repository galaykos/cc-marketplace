---
name: verify-claims
description: "Research a contested question with dated primary sources, counterevidence and a verifiable claim-by-claim record."
---

For local commands, set `S` to the absolute directory containing this SKILL.md and run
from the project root. Follow the project’s runtime and permissions. If tools or files
are unavailable, work from supplied evidence and say which checks remain unrun.

Define the decision, time horizon and strongest competing explanations. Start with the supplied
corpus and use authorized search when needed. Open original sources and record publication,
effective and retrieval dates separately. Trace repeated claims back to their common origin. Seek
the best evidence against each consequential conclusion.

Keep read-only reviews in the response. When a written record is requested, use one
block per claim in working notes. With local tools run
`bash "$S/scripts/verdict-lint.sh" notes.txt`. Example structure:

    CLAIM: <one falsifiable statement>
    VERDICT: confirmed
    FETCH: <primary URL> retrieved <date> "<short supporting phrase>"
    CORROBORATION: <independent URL> <what it establishes>

Use confirmed only with direct support and independent corroboration. Otherwise use contested,
refuted or unverifiable-this-session, recording the failure in FETCH. The lint checks structure and rejects a repeated source URL as sole corroboration.
Different URLs may still repeat the same underlying source. Check entailment and independence yourself. If web access is absent, disclose the corpus boundary.

Lead with the decision-relevant answer. Cite each material claim at its point of use. Explain
contradictions and separate inference from observation. Do not present a second reading of the same
material as independent verification.
