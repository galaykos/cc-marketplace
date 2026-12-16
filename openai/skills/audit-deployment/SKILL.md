---
name: audit-deployment
description: "Audit CI workflows or deployment plans, scaffold Compose services and review container builds, Kubernetes readiness and rollback."
---

Infer runtime versions, package manager, services and health endpoints from manifests and existing
deployment files. For local setup honor the project's environment manager. Keep service addresses
distinct from host-published ports. Check fresh volumes, persistence and shutdown on the target
platform.

For GitHub Actions, run `bash "$S/scripts/workflow-audit.sh"` from the repository. Follow data from
untrusted events into checkout, scripts, secrets, caches and artifacts across jobs. Apply least
privilege per job. Scan findings need review in YAML context. For an existing Terraform or OpenTofu
plan JSON use `bash "$S/scripts/plan-audit.sh" plan.json`. Treat plans as sensitive.

For rollout, test readiness separately from process liveness, budget resource peaks during overlap
and preserve compatibility with the old schema. Document the stop signal and how to restore service
after new writes. Report validation separately from a deployment. Do not apply a plan as part of a
review.
