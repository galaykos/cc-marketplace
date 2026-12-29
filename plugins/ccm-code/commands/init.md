---
description: Scan the project's dependencies, propose a service plan, then generate docker-compose.yml (+ Dockerfile) to run it locally.
argument-hint: [path]
---
<!-- host-ok --> Shares its name with the host's /init, which writes a CLAUDE.md; this generates docker-compose.yml and a Dockerfile.

Invoke the `compose-init` skill from this plugin against $ARGUMENTS (or the
repository root if no argument). Steps:

1. Run this plugin's `installed-versions` skill first and reuse that report
   as the version evidence — do not re-scan what it already cited. For what
   it leaves open, follow the skill's version resolution order
   (composer.json/lock, package.json/engines/.nvmrc,
   .env DSNs, CI images, config/database.php). Read-only: never install or
   update anything to observe it.
2. Propose the service plan BEFORE writing files: one table,
   `| service | image:tag | evidence (file → key), or UNKNOWN: the question |`, one row per
   service — plus the topology diagram per the skill's "Diagram before YAML"
   section (SVG on the live preview URL, or ASCII in chat for 3 services or fewer).
   Then ask via AskUserQuestion, first one question per UNKNOWN row and per service the evidence
   leaves in doubt (2-4 options, each with what it gains and costs, one marked (Recommended)
   with why), then the finished plan: "Generate these files (Recommended: every row is
   settled)" / "Change the plan first". No answer or headless: print the plan with its open
   questions, write nothing and stop.
3. Generate docker-compose.yml, and a multi-stage Dockerfile only when an
   official image plus compose config cannot run the project as-is. Never
   overwrite an existing docker-compose.yml, compose.yaml, or Dockerfile
   without showing a full diff against the current file and getting a yes to it; without
   that yes, leave the file as it is.
4. If the compose file `docker compose` loads is not one this run wrote (an existing
   `compose.yaml` or `docker-compose.yml` was left as it is, a Dockerfile written beside it
   included), run only `docker compose config -q` and stop: `up` and migrate would boot the
   user's own services and migrate their dev database. Say the boot check waits until the
   diff is applied. Otherwise run the skill's verification protocol
   (`docker compose config -q`, `up -d --wait`, migrate, smoke curl) and report each
   command with its actual output. If Docker is unavailable, say so and list the exact
   commands the user must run — generated-but-unbooted is not done.
