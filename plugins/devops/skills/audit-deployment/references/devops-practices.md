## CI/CD pipeline

- **Order fail-fast, cheapest first:** lint → test → build → deploy. A 2-second lint
  that fails should never wait behind a 10-minute build.
- **Cache** dependencies and build layers between runs; an uncached pipeline pays
  full install cost every push.
- **One-way gates:** deploy stages depend on test stages passing — never a pipeline
  that can ship on a red test because the deploy job is independent.
- **Reproducible:** the same commit builds the same artifact; no `latest` base images,
  no floating tool versions that drift the build under you.

## Kubernetes

- **Resource requests AND limits on every container** — no requests means the
  scheduler guesses and the node OOMs; no limits means one pod starves its neighbors.
- **Probes:** liveness (restart when wedged), readiness (pull from the load balancer
  when not ready), startup (protect slow-booting apps from liveness killing them
  mid-boot). Wiring probes to real health endpoints is here; what those endpoints
  *report* is the app's job.
- **Explicit rollout strategy** — `maxSurge`/`maxUnavailable` set deliberately, not
  defaulted.

## Deploy strategy

Choose blue-green, canary, or rolling **deliberately and justify it**, and every
deploy-strategy decision **states its rollback path** alongside it. A deploy you
cannot cleanly roll back is an outage you have pre-committed to. Canary needs a
metric and an automatic abort threshold, or it is just a slow full rollout.

## Secrets

- Never baked into images or committed. Environment injection or a secret store
  (Kubernetes Secrets sealed/external, Vault, a cloud secret manager) with
  least-privilege access.
- A secret found already committed is flagged to the user with its location — never
  moved, copied, or rewritten silently (that just spreads it and rewrites history
  someone is relying on). Rotation is the real fix; removal from history is secondary.

## Anti-patterns

- **Ship-on-red:** a deploy stage that can run when tests failed.
- **No resource limits:** one greedy pod starving a node.
- **`latest` base image:** an unreproducible build that changes under you.
- **Deploy with no rollback path:** an outage pre-committed.
- **Secret in image or repo:** permanent leakage; env-inject or a store instead.
- **Unvalidated manifest:** shipped on "looks right" with no dry-run output attached.
