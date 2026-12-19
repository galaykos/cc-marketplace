---
description: Produce a rollout plan for a feature about to ship — flag strategy, compatibility window, exposure stages, rollback trigger and path.
argument-hint: [feature-description]
---

1. Take the feature to roll out from $ARGUMENTS. If empty, ask the user what is
   shipping — what changes, what data it touches, and who sees it — before doing
   anything else.
2. Apply the rollout-planning skill from this plugin: decide the flag strategy,
   the backward compatibility window, migration sequencing if data is involved,
   exposure stages with gate metrics, and the rollback trigger and path. A change in
   the skill's skip bucket gets one line saying so, and nothing else.
3. Output, in this order: `Flag:` its name and removal date, or why none;
   `Compatibility window:` what must coexist and the release that drops the shims;
   `Migration:` the expand → migrate → contract steps, one release each, or "no data
   change"; then a table with one row per stage: stage / exposure / gate metric /
   bake time / advanced by / rollback trigger. Below the table, state the rollback
   path (flag off, deploy revert, or data restore) and whether it has been exercised.
