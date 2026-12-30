## CI/CD pipeline

- **Order fail-fast, cheapest first:** lint → test → build → deploy. A 2-second lint
  that fails should never wait behind a 10-minute build.
- **Cache** dependencies and build layers between runs; an uncached pipeline pays
  full install cost every push.
- **One-way gates:** deploy stages depend on test stages passing — never a pipeline
  that can ship on a red test because the deploy job is independent.
- **Reproducible:** the same commit builds the same artifact; no `latest` base images,
  no floating tool versions that drift the build under you.

## Container image hygiene

Dockerfile specifics are the sibling `docker-best-practices` guide — Read it. The pipeline-
level rules that live here:

- Pinned base images (digest or exact tag), multi-stage builds separating build from
  runtime, a non-root user in the final stage.
- A `.dockerignore` excluding secrets, VCS metadata, and build artifacts — the image
  is a distribution surface, not a backup of your working tree.

## Kubernetes

- **Resource requests AND limits on every container** — no requests means the
  scheduler guesses and the node OOMs; no limits means one pod starves its neighbors.
- **Probes:** liveness (restart when wedged), readiness (pull from the load balancer
  when not ready), startup (protect slow-booting apps from liveness killing them
  mid-boot). Wiring probes to real health endpoints is here; what those endpoints
  *report* is the app's job.
- **Explicit rollout strategy** — write `maxSurge`/`maxUnavailable` out, not defaulted.
  Extra pods cost money and missing pods cut capacity during a release; where the repo
  has no convention, ask the user which they accept.

## Deploy strategy

Follow the strategy the repo or the spec fixes. Where neither does, ask the user, and give
each option **its rollback path**: rolling (little extra capacity, two versions live at
once, undone by rolling out the old version), blue-green (switches back at once, double
capacity during the release), or canary (a bad release reaches few users, needs traffic
splitting). Write the chosen one down with its rollback path. A deploy you cannot cleanly
roll back is an outage you have pre-committed to. Canary needs a metric and an automatic
abort threshold, or it is just a slow full rollout.

## Secrets

- Never baked into images or committed. Environment injection or a secret store
  (Kubernetes Secrets sealed/external, Vault, a cloud secret manager) with
  least-privilege access. Use the store the project has; a new one is a service to run
  or pay for, so the user picks it.
- A secret found already committed is flagged to the user with its location — never
  moved, copied, or rewritten unless they ask (that just spreads it and rewrites history
  someone is relying on). Rotation is the real fix; removal from history is secondary.

## Anti-patterns

- **Ship-on-red:** a deploy stage that can run when tests failed.
- **No resource limits:** one greedy pod starving a node.
- **`latest` base image:** an unreproducible build that changes under you.
- **Deploy with no rollback path:** an outage pre-committed.
- **Secret in image or repo:** permanent leakage; env-inject or a store instead.
- **Unvalidated manifest:** shipped on "looks right" with no dry-run output attached.
