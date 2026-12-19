---
description: Compare 2-3 structurally different approaches to a task — trade-off table, pick, kill-trigger — before any implementation.
argument-hint: "[task]"
---

Run approach deliberation on $ARGUMENTS (if empty, ask for a one-paragraph task
description first). Do not write implementation code.

1. Load the approach-deliberation skill from this plugin and run its INLINE SLATE
   mechanism (the single-context comparison, not the blind panel): its rules for
   structural difference, the trade-off table, honest entries, and the pick +
   kill-trigger are stated once there — apply them, do not restate them here.
2. Surface the pick, never self-approve it: the skill's step 4 proceed rule (CC_AUTOPROCEED,
   a hands-off goal run, headless) applies unchanged. Its one question is also the
   hand-off, so ask it once, as a selectable offer (AskUserQuestion), not typed commands:
   "Proceed with <pick> — continue to the file-level plan (Recommended)" /
   "Proceed with <runner-up> instead" / "Stop here".
3. Plan = plan-before-code (code-architecture) when that plugin is installed, else
   outline the file-level plan inline. If the comparison exposed product-shape
   uncertainty, offer /taskmaster:brainstorm only when taskmaster is installed.
