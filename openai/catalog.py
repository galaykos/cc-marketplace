"""OpenAI plugin selection. Keep the shared implementation in plugins/, the entry points here."""

# Plugin ID → picker title, short description and the parts it holds. Each part is one skill.
PLUGINS = {
    "ccm-work": ("CCM Work", "Plan, run and finish work", [
        "approaches", "brain", "code-architecture", "debugging", "git-workflow", "hindsight",
        "overseer", "task-runner", "taskmaster", "testing", "ultra-deep-research"]),
    "ccm-code": ("CCM Code", "Code review and stack rules", [
        "api-design", "code-review", "database", "devops", "laravel", "resilience", "security",
        "stack-scan", "web-dev"]),
    "ccm-design": ("CCM Design", "Design and build interfaces", [
        "craft-layer", "design-kit", "ui-libraries", "ui-ux"]),
    "ccm-guard": ("CCM Guard", "Check claims, scope, secrets", [
        "ask-ledger", "candor", "secret-scanning"]),
}

# Part → skill name, picker title and short description. Every table below is keyed by part.
LISTINGS = {
    "api-design": ("check-contract", "API Design", "Design and compare contracts"),
    "approaches": ("compare-options", "Approaches", "Weigh engineering trade-offs"),
    "ask-ledger": ("audit-scope", "Ask Ledger", "Find missing deliverables"),
    "brain": ("map-project", "Project Brain", "Map a codebase by area"),
    "candor": ("check-claims", "Candor", "Audit claims against evidence"),
    "code-architecture": ("plan-change", "Code Architecture", "Plan changes across boundaries"),
    "code-review": ("review-diff", "Code Review", "Trace regressions in a diff"),
    "craft-layer": ("direct-interface", "Craft Layer", "Direct layout and motion"),
    "database": ("review-sql", "Database", "Review queries and migrations"),
    "debugging": ("isolate-failure", "Debugging", "Isolate reproducible failures"),
    "design-kit": ("build-preview", "Design Kit", "Build local visual artifacts"),
    "devops": ("audit-deployment", "DevOps", "Check workflows and rollouts"),
    "git-workflow": ("finish-branch", "Git Workflow", "Verify and finish a branch"),
    "hindsight": ("review-sessions", "Hindsight", "Review recurring failures"),
    "laravel": ("develop-laravel", "Laravel", "Review Laravel and Inertia"),
    "overseer": ("track-milestones", "Overseer", "Resume a milestone roadmap"),
    "resilience": ("review-failure-modes", "Resilience", "Design for partial failure"),
    "secret-scanning": ("scan-changes", "Secret Scanning", "Check changes for secrets"),
    "security": ("review-boundaries", "Security", "Review application boundaries"),
    "stack-scan": ("inspect-stack", "Stack Scan", "Inventory dependencies"),
    "task-runner": ("run-cards", "Task Runner", "Execute verified task cards"),
    "taskmaster": ("plan-cards", "Taskmaster", "Turn requirements into cards"),
    "testing": ("verify-behavior", "Testing", "Test fixes and diagnose flakes"),
    "ui-libraries": ("integrate-components", "UI Libraries", "Choose and migrate components"),
    "ui-ux": ("audit-interface", "UI and UX", "Build and audit interfaces"),
    "ultra-deep-research": ("verify-claims", "Ultra Deep Research", "Corroborate disputed claims"),
    "web-dev": ("check-framework", "Web Development", "Check framework-specific code"),
}

NATIVE_FILES = {
    "craft-layer": ["references/motion-kit.md", "references/render-kit.md"],
    "ultra-deep-research": ["scripts/distinct_sources.py"],
    "overseer": ["scripts/roadmap.py", "references/roadmap.md"],
    "taskmaster": ["references/cards.md"],
}

# Parts, and one whole plugin, that work only inside Claude Code.
HOST_ONLY = {"ccm-updater", "later", "plugin-updater", "session-hud", "skill-router"}

# Selected domain material becomes optional reading, never a second set of entry points.
GUIDES = {
    "api-design": "api-design api-design/references/docs-upkeep api-design/references/graphql-grpc",
    "approaches": "build-vs-buy pattern-selection rollout-planning",
    "code-architecture": "domain-modeling low-cognitive-load solid-principles system-design yagni-check",
    "code-review": "code-smells reuse-hygiene",
    "craft-layer": ("motion-tiers/references/interaction-fx motion-tiers/references/kinetic-typography "
                    "motion-tiers/references/tier-budgets motion-tiers/references/page-transitions "
                    "motion-tiers/references/physics-motion "
                    "scroll-orchestration/references/css-scroll-driven threejs-best-practices "
                    "motion-tiers/references/effect-pipeline information-design/references/product-packages"),
    "database": "mariadb-best-practices sql-best-practices",
    "devops": "compose-init devops-practices docker-best-practices",
    "laravel": "laravel-best-practices inertia-best-practices inertia-best-practices/references/realtime",
    "resilience": ("concurrency-safety error-handling-design event-driven observability-design "
                   "performance-tuning resilience-design"),
    "security": "api-auth data-privacy threat-modeling security-review",
    "stack-scan": "installed-versions package-hygiene",
    "testing": "tdd testing-best-practices",
    "ui-libraries": ("aceternity-best-practices astryx-best-practices component-libraries "
                     "mui-best-practices primereact-best-practices reui-best-practices"),
    "ui-ux": ("a11y-audit component-api design-tokens motion-best-practices shadcn-best-practices "
              "shadcn-theming tailwind-best-practices"),
    "web-dev": "nextjs-best-practices react-native-best-practices vite-best-practices react-native-best-practices/references/expo",
}

# Script names in each part's scripts/. Use only tracked runtime inputs.
SCRIPTS = {
    "approaches": "brief-lint.sh",
    "code-review": "detect-analyzers.sh quote-check.sh debt-scan.sh",
    "craft-layer": "technique-fingerprint.py motion-kit.mjs motion-tokens.mjs",
    "debugging": "ci-triage.sh",
    "devops": "plan-audit.sh workflow-audit.sh",
    "git-workflow": "gone-branches.sh review-threads.sh where-we-stand.sh combine-branches.sh",
    "laravel": "i18n_parity.py",
    "resilience": "diff-risk.sh",
    "secret-scanning": "scan-range.sh",
    "stack-scan": "scan.sh licence-scan.sh",
    "task-runner": "card-status.sh plan-overlap.sh coverage-close.sh",
    "taskmaster": ("card-shape-lint.sh card-paths-lint.sh card-read.sh card-lint-record.sh "
                   "card-set-lint.sh index-lint.sh spec-ledger-lint.sh verify-teeth-lint.sh"),
    "testing": "mutation-lens.sh flake-hunt.sh",
    "ui-ux": "axe-run.mjs contrast.mjs component-reuse.mjs",
    "ultra-deep-research": "verdict-lint.sh",
    "web-dev": "i18n_parity.py",
}

# Paths under skills/ name a skill of the plugin, also one folded into another skill. Others are inside the part.
RESOURCES = {
    "approaches": ["skills/pattern-selection/references/catalog.md"],
    "craft-layer": ["template/craft-gates/*", "template/motion-kit/*", "template/motion-kit/*/*",
                    "template/render-kit/*", "template/render-kit/examples/*"],
    "database": ["skills/mariadb-best-practices/references/galera.md"],
    "design-kit": ["scripts/*", "vendor/*/*", "skills/artifact/assets/*", "skills/design/assets/*",
                   "skills/slides/assets/*", "skills/system/assets/*", "skills/slides/references/*",
                   "skills/artifact/references/*", "skills/design/references/primitives.md",
                   "skills/design/references/spec-format.md",
                   "skills/system/references/tokens-format.md", "skills/motion/references/motion-system.md"],
    "laravel": ["skills/laravel-best-practices/references/queue-payloads.md"],
    "stack-scan": ["skills/installed-versions/references/ecosystems.md"],
    "taskmaster": ["skills/task-cards/references/agent-tags.md"],
    "ui-libraries": ["skills/mui-best-practices/references/mui.md",
                     "skills/primereact-best-practices/references/v11-migration-map.md"],
    "ui-ux": ["skills/motion-best-practices/references/choreography.md",
              "skills/shadcn-best-practices/references/bases.md",
              "skills/shadcn-best-practices/references/registries.md"],
}

# Claude skill or command without a row above → the guide or Codex skill that has its part of the work.
STANDS_FOR = {
    "approach-deliberation": "compare-options",
    "film": "build-preview",
    "grill": "plan-cards",
    "motion-tiers": "tier-budgets",
    "scroll-orchestration": "css-scroll-driven",
    "security-audit": "review-boundaries",
}

# File → each phrase about a skill, agent or file that Codex does not have, and what the port says there.
WORDING = {
    "card-set-lint.sh": [("coverage-check judges meaning", "a review judges meaning")],
    "card-shape-lint.sh": [("task-cards `references/card-shape.md`", "`references/cards.md`")],
    "component-api.md": [(", as the ui-ux-engineer worker's rules say", "")],
    "compose-init.md": [
        ("Run this plugin's `installed-versions` skill first and consume that report",
         "Follow the installed-versions guide of `inspect-stack` first and consume that report"),
        ("With AskUserQuestion:", "Ask:"),
    ],
    "contrast.mjs": [("theming-system", "surface/ink/accent")],
    "design-tokens.md": [
        (" This skill is the single source for that\nbound; `ui-ux-engineer`'s checklist cites it rather than carrying its own number.", ""),
        ("The DISPLAY tier above these heading steps, the display-to-body CONTRAST that makes\n"
         "hierarchy visible, and the static type contract are `theming-system`'s.\n\n", ""),
    ],
    "divergence.mjs": [
        (" Corpus and limits: skills/creative-direction/references/register-corpus.md", ""),
        ("Shape and standing: '\n      + 'skills/creative-direction/references/voice-contract.md. '", "'"),
        (" (motion-tiers/references/hosted-runtimes.md § Arrival)", ""),
        (" (motion-tiers/references/webgl-3d.md, the arrival contract)", ""),
        (" Names and fields: asset-sourcing/references/licence-discipline.md.", ""),
        ("licence-class token `\n      + '(asset-sourcing/references/licence-discipline.md); this",
         "licence-class token. `\n      + 'This"),
    ],
    "gates.spec.ts": [
        ("craft-reviewer judges", "a reviewer judges"),
        ("Mirrored in skills/motion-tiers/references/tier-budgets.md § The frame-time budget; "
         "frame-time.test.sh fails when they differ.", "Same cap as references/tier-budgets.md § The frame-time budget."),
    ],
    "index-lint.sh": [
        ("task-cards references/index-grammar.md", "references/cards.md"),
        ("copied: this lint runs where task-runner is not installed.", "copied."),
        ("ccm-work's track-orchestration SKILL.md track states (§ Status the orchestrator writes), copied: "
         "scripts/__tests__/index-grammar.test.sh fails when they differ.", "The states a milestone's Status: line can hold."),
    ],
    "install-guard.sh": [("and the vercel-skills-scout skill installs one picked skill per command, project-level (",
                          "while a command that names one picked skill installs it into the project (")],
    "motion-kit.mjs": [("the /ccm-design:motion-kit command does those", "references/motion-kit.md has the steps")],
    "page-transitions.md": [
        ("`ccm-design:motion-best-practices` — point to that skill; do not restate it.",
         "the motion-best-practices guide of `audit-interface`."),
        ("is a creative-direction move (Arrival choreography in\n"
         "`../../creative-direction/references/moves-taxonomy.md`; a 3D loader follows the arrival\n"
         "contract in `webgl-3d.md`); this reference", "is its own art-direction decision; this reference"),
    ],
    "primereact-best-practices.md": [("This plugin's `parts/ui-libraries/hooks/package-command-guard.sh` notes",
                                      "This plugin's optional package\n  check, once the user trusts it, notes")],
    "product-packages.md": [
        ("`information-design`'s chart-vs-table decision", "the chart-vs-table decision"),
        ("The container decision is\n  `information-design`'s and comes first.", "The container decision comes first."),
    ],
    "registries.md": [("ReUI also has its own skill, `ccm-design:reui-best-practices`, and Aceternity a guide in\n",
                       "ReUI and Aceternity each have a guide in ")],
    "reuse-hygiene.md": [("; a yanked or deprecated package is ccm-code's package-hygiene;\n"
                          "pre-existing dead code passed mid-task is `ccm-work`'s plan-before-code —\nmention it,",
                          "; a yanked or deprecated package is ccm-code's package-hygiene.\n"
                          "Pre-existing dead code passed mid-task:\nmention it,")],
    "rollout-planning.md": [(" ccm-work keeps such a comment on its\n"
                             "  later list and names it at the session start once it is due.", "")],
    "shadcn-theming.md": [("Run the `ui-ux-reviewer`\n  agent on the flagged components", "Review the flagged\n  components")],
    "spec-ledger-lint.sh": [
        (" (skills/grill/SKILL.md)", ""),
        (" (grill references/amendments.md)", ""),
        ("grill references/contracts.md", "references/cards.md"),
        ("coverage-check and spec-redteam both read that heading", "coverage_ids.py reads that heading"),
        ("task-cards will cut exact cards; grill asks this every run", "plan-cards will cut exact cards; ask the user which"),
    ],
    "sql-best-practices.md": [("and a filter that empties the result: `references/pgvector.md`.", "and a filter that empties the result.")],
    "system-design.md": [(
        "offer a decision record: `plan-before-code` § Decision records.",
        "offer a short decision record:\nwhat moves and why now, the shape chosen, what gets easier or harder, and why each rejected option lost.\n"
        "Write it only when the user says yes, where the project keeps such records.")],
    "threat-modeling.md": [("and Claude cannot accept", "and you cannot accept for the user")],
    "tier-budgets.md": [
        ("POLICY, like the sequence caps\nabove. It", "POLICY.\nIt"),
        ("../../../parts/craft-layer/template/craft-gates/gates.spec.ts", "template/craft-gates/gates.spec.ts"),
    ],
    "workflow-audit.sh": [("ASKED to security-review a workflow", "ASKED to review a workflow")],
}

# Local marketplace only. Separate matchers avoid a subprocess for unrelated tools.
CHECKS = {
    "database": [("PreToolUse", "Bash|apply_patch", "guard.sh")],
    "devops": [("PreToolUse", "Bash|apply_patch", "workflow-guard.sh")],
    "git-workflow": [("PreToolUse", "Bash|apply_patch", "no-ai-trailer.sh")],
    "secret-scanning": [
        ("PreToolUse", "Bash|apply_patch", "scan.sh"),
        ("PreToolUse", "Bash", "commit-scan.sh"),
        ("PostToolUse", "Bash", "scan.sh"),
    ],
    "security": [("PreToolUse", "Bash", "write-scan.sh"),
                 ("PostToolUse", "Bash|apply_patch", "write-scan.sh")],
    "stack-scan": [("PreToolUse", "Bash", "install-guard.sh")],
    "testing": [("PreToolUse", "Bash|apply_patch", "protect-tests.sh"),
                ("PostToolUse", "apply_patch", "test-shape.sh")],
    "ui-libraries": [("PreToolUse", "Bash", "package-command-guard.sh")],
    "web-dev": [("PreToolUse", "Bash", "expo-prebuild-guard.sh")],
}

# Each reference file of the 0.1.4 build with its headings, because people have these: they ship even with a sentence cut. "old => new" marks a heading ccm-* words differently.
SECTIONS = """
audit-deployment/references/compose-init.md
## Evidence before generation
## Version resolution
## Service derivation
## Compose shape
## Verification protocol
## Anti-patterns
audit-deployment/references/devops-practices.md
## CI/CD pipeline
## Kubernetes
## Deploy strategy
## Secrets
## Anti-patterns
audit-deployment/references/docker-best-practices.md
## Layer order is cache strategy
## .dockerignore is first-class
## Multi-stage builds
## Base image choice
## Non-root USER
## HEALTHCHECK
## Secrets never land in layers
## One process per container
## PID 1 and signals
## Compose profiles for optional services
## Resource limits for dev sanity
## EOL base images are vulnerabilities
## Anti-patterns
audit-interface/references/a11y-audit.md
## Core rule
## Semantics first
## First rule of ARIA
## Keyboard
## Focus management
## Contrast (AA)
## Forms
## Status messages (SC 4.1.3)
## Media and images
## Touch and pointer
## Anti-patterns
audit-interface/references/component-api.md
## When to extract
## Rules
### Content travels as children and slots
### The boolean-prop trap
### One style axis is a variant map; different markup is another component
### Pass the rest through, merge the class
### Controlled and uncontrolled
### Compound parts share state through context
### Polymorphism keeps the semantics
### Refs
### Headless logic, styled shell
### Name props for the domain
## Side by side
## Anti-patterns
audit-interface/references/design-tokens.md
## Semantic color tiering
## Wiring tokens to the stack
## Starting a token system
## Anti-patterns
audit-interface/references/motion-best-practices.md
## `prefers-reduced-motion` is a hard rule, not a nice-to-have
## CSS transitions and entry/exit effects
## Scroll-driven animations (CSS, no JS)
## View Transitions API
## Choosing a library
## Common mistakes
audit-interface/references/shadcn-best-practices.md
## You own the code, it isn't a dependency
## Theme via CSS variables, not per-component overrides
## Compose primitives, don't reconfigure through props explosion
## Don't fork the design language per component
## Product screens start from the official recipes
## Common mistakes
audit-interface/references/shadcn-theming.md
## The token inventory
## Pin the format to the installed stack
## Dark mode is a second design, not an inversion
## Applying the theme
## Anti-patterns
audit-interface/references/tailwind-best-practices.md
## Resolve the major from the CSS, not from `package.json` alone
## The v3 answers that land nowhere on v4
## The renames, and which are loud
## Migrating v3 → v4
## RTL: logical utilities, not physical ones
## Anti-patterns
audit-interface/skills/motion-best-practices/references/choreography.md
# Entrance choreography — the defaults that make motion read designed
## Order follows hierarchy, not the DOM
## Stagger numbers
## Distance, opacity, and the fallback rule
## Overlap, proportion, exits
## One easing family
## Reduced motion
audit-interface/skills/shadcn-best-practices/references/bases.md
# Primitive bases: Radix, Base UI, React Aria
## Detect the base; never assume Radix
## What a Radix habit gets wrong on Base UI
## Styling plumbing (Tailwind v4, every base)
## Drawer and Toast differ per base
audit-interface/skills/shadcn-best-practices/references/registries.md
# Third-party shadcn registries: install mechanics
## Three ways a registry resolves
## Look before you write
## Two duplicate-package hazards
## Registries that break the generic rule
## jsrepo, the second copy-in CLI
build-preview/skills/artifact/references/diagrams.md
# Diagram rules
## Which diagram for which question
## SVG rules
## Mermaid fences
## The hand-built SVG fallback
build-preview/skills/artifact/references/page-contract.md
# The page contract
## What a page must have
## What a page may use
## Charts
## Component pages
## Interactions
## Before dk.sh bundle
build-preview/skills/artifact/references/patterns.md
# Artifact patterns
## 1. Walkthrough — a change with reasoning in the margin
## 2. Compare — options side by side
## 3. Dashboard — data the session already pulled
## 4. Checklist — work in progress the reader follows
## 5. Bring-back — a decision returned to the session
## 6. Saved state — what a page keeps between visits
## 7. Live data — values a command refreshes
## Markdown input
## Keep out of every pattern
build-preview/skills/design/references/primitives.md
# Artboard primitives
## Layout
## Navigation
## Content
## Forms and actions
## States
## Play, and notes on the frame
## Type and helpers
build-preview/skills/design/references/spec-format.md
# Board spec format
## JSON
## Markdown
## Flags
build-preview/skills/motion/references/motion-system.md
# Motion system — kinds, stories, cycle and values
## Loading choreography
## Stories
## The cycle (showcase)
## Easing
## Values
## Credits
build-preview/skills/slides/references/outline-format.md
# Outline format — what `deck-build.py` reads
## What the builder enforces (exit 2)
## What it does not enforce
## Theme
## Output
build-preview/skills/system/references/tokens-format.md
# tokens.json — the shape system-extract.py writes
## Groups and types
## Modes (light/dark)
## Provenance
## Aliases
## Names
## What a consumer must tolerate
## components.json — the inventory beside the tokens
check-contract/references/api-design.md
## Resources are nouns
## Status codes: the small honest set
## Errors: RFC 9457, one shape
## Pagination
## Filtering and sorting
## Contract hygiene
## Laravel mapping
## Anti-patterns
check-contract/references/docs-upkeep.md
## Core rule
## The drift catalog — what to check after a change
## Same-change rule
## One fact, one home
## Freshness signals to scan for
## Boundaries
## Anti-patterns
check-contract/references/graphql-grpc.md
## Which paradigm
## GraphQL: the N+1 problem is the default
## GraphQL: authorization at the resolver, not the gateway
## GraphQL: bound the query, shape the errors
## gRPC: the proto is the API
## Anti-patterns
check-framework/references/expo.md
## `newArchEnabled: false` stopped being a remedy
## `npm install` is the wrong installer in a managed project
## EAS Update failures are silent by design
## `app.json` vs `app.config.js` precedence
## `expo-router` forked React Navigation in SDK 56
check-framework/references/nextjs-best-practices.md
## Server Components by default — place client boundaries deliberately
## Request APIs are async — await everything (sync access removed in 16)
## Server actions are public HTTP endpoints
## Route handlers
## Live data: server-sent events, never a socket server in a handler
## Streaming: loading.tsx and Suspense
## Metadata API
## proxy.ts (formerly middleware.ts)
check-framework/references/react-native-best-practices.md
## List virtualization: keyExtractor, getItemLayout, stable renderItem
## Platform-specific code: Platform.select and file splits
## Animated/Reanimated: useNativeDriver's limited scope
## Image sizing and caching
## Minimize JS-to-native crossings
## Common mistakes
## Verify Against Current Docs
check-framework/references/vite-best-practices.md
## Per-version leverage (advise at or below the floor)
## Env security — client bundles are public
## Dep pre-bundling / optimizeDeps
## Code splitting
## base and dev server.proxy
## define pitfalls
## Asset handling
## build.target and browserslist
## SSR
## Library mode
## Plugin order, apply, and HMR
## Anti-patterns
compare-options/references/build-vs-buy.md
## Trigger cues
## Protocol
## When WRITE legitimately wins => ## When WRITE is the one to recommend
## Cost honesty
## Wrap discipline
## Worked micro-example
compare-options/references/pattern-selection.md
## The rule: name the problem first, pattern second
## Problem → pattern map
### Creational
### Structural
### Behavioral
## Look-alikes — same shape, different intent
## The idiom-collapse three
## Anti-patterns to avoid
compare-options/references/rollout-planning.md
## Core rule
## When to plan
## Flag discipline
## Backward compatibility window
## Migration sequencing: expand → migrate → contract
## Exposure stages
## Rollback
## Worked micro-example
## Anti-patterns
compare-options/skills/pattern-selection/references/catalog.md
# Pattern catalog — intent, structure, example
## Creational
### Factory Method
### Abstract Factory
### Builder
### Prototype
### Singleton → Module / DI (do not use the Singleton class)
## Structural
### Adapter
### Bridge
### Composite
### Decorator
### Facade
### Flyweight
### Proxy
## Behavioral
### Chain of Responsibility
### Command
### Interpreter
### Iterator
### Mediator
### Memento
### Observer
### State
### Strategy
### Template Method
### Visitor
## Beyond GoF (worth knowing)
### Repository
### Null Object
### Dependency Injection
develop-laravel/references/inertia-best-practices.md
## Know the version before advising
## Props are the page's contract
## Partial reloads: don't refetch what didn't change
## Forms: useForm is the default
## Shared data: small, lazy, universal
## Laravel starter kits (`laravel new`, Laravel 12+)
## Navigation and redirects
## Anti-patterns
## Major-version deltas
develop-laravel/references/laravel-best-practices.md
## Know the version before advising
## N+1 prevention — eager load, don't lazy load in loops
## Thin controllers — push logic into actions/services
## Authorization — policies and gates, never Blade-only
## Mass assignment — guard model input
## Factories — derive from `$attributes`, not the closure's own draw
## Config/env discipline — `config()`, not `env()`, outside config files
## Migrations — additive-first, honest `down()`, never edit shipped ones
develop-laravel/references/realtime.md
## Pick the transport
## Don't echo the actor's own change back
## One listener per channel, owned by the page
## Missed events: resync after reconnect
## Apply idempotently: id plus version
## Hidden tabs
develop-laravel/skills/laravel-best-practices/references/queue-payloads.md
# Queued job payloads — the worked pair
## Bad → good: hydrated model, non-idempotent handler
direct-interface/references/css-scroll-driven.md
## Two timeline sources
## Reduced-motion gating (mandatory)
direct-interface/references/effect-pipeline.md
## GLSL → TSL port checklist
## Verify the effect
direct-interface/references/interaction-fx.md
## Accessibility (non-negotiable)
## Perf budget
## Anti-patterns
direct-interface/references/kinetic-typography.md
## The kinetic-type decision — does the motion earn its cost?
direct-interface/references/motion-kit.md
# Motion kit
## What each primitive keeps
## Install
## Tokens
direct-interface/references/page-transitions.md
## Decide: does a page transition earn its cost?
## Shared-element choreography
## Unsupported browsers — feature-detect and fall through
## Anti-patterns
direct-interface/references/physics-motion.md
## Decide: does the motion need real physics?
## Driving DOM vs canvas
## Accessibility
## Perf budget
## Anti-patterns
direct-interface/references/product-packages.md
## The sixth question, and why this layer has one motion does not
## The capability areas
## Anti-patterns
direct-interface/references/render-kit.md
# Render kit
## Set up
## A scene script
## Layers that move
## Render, then look
## Budget and provenance
## On the page
direct-interface/references/threejs-best-practices.md
## R3F on WebGPU
## Scene and render-loop discipline
## Disposal — the leak discipline
## react-three-fiber (R3F)
## Anti-patterns
direct-interface/references/tier-budgets.md
## A tier is named for the job, not the package that currently does it
## Reading the budget
inspect-stack/references/ecosystems.md
# Authority conflicts outside PHP and JS
## Go — the shell binary is not the compiler
## Rust — a file in the directory overrides the toolchain manager
## .NET — `dotnet --version` reports a resolution, not a choice
## Python — the lock carries its own floor, and a stale file outranks nothing
## JVM — the version is not in the build script
## Cross-ecosystem overrides
## pnpm `catalog:` is an alias, not a version
## Red flags to add to the SKILL's list
inspect-stack/references/installed-versions.md
## Reading the JS lockfile without drowning
## PHP specifics worth extracting
## Monorepos and workspaces
## When to rescan
## The report
## Red flags to raise
## Anti-patterns
inspect-stack/references/package-hygiene.md
## Version-constraint strategy
## Lockfile discipline
## Upgrade strategy
## Anti-patterns, by name
## Verify version-sensitive flags before quoting them
integrate-components/references/aceternity-best-practices.md
## Install discipline
## The motion dependency is an architectural decision
## Performance budget per effect
## Reduced motion is non-negotiable
## SSR and hydration
## Anti-patterns
integrate-components/references/astryx-best-practices.md
## Installation and imports
## Component and template selection
## Review checklist
## Anti-patterns
integrate-components/references/component-libraries.md
## 2. Owned code versus a dependency
## 5. Composition over configuration
integrate-components/references/mui-best-practices.md
## Installation and imports
## Styling and customisation
## Review checklist
integrate-components/references/primereact-best-practices.md
## 3. Packages and imports
## 4. Theming
## 6. Renames
## 7. Folded, hooks, paid, missing
integrate-components/references/reui-best-practices.md
## What ReUI is and when to reach for it
## Install through the registry, not by hand-copying
## Shared foundations must stay aligned
## Don't run two primitive sets
## Performance and accessibility gates
## Anti-patterns
integrate-components/skills/mui-best-practices/references/mui.md
# Material UI structure digest — packages, imports, theme API, majors
## Package family
## Import shape
## Theme API (v6+)
## What each major removed or changed
## MUI X per major
## Joy UI
## Detection
integrate-components/skills/primereact-best-practices/references/v11-migration-map.md
# PrimeReact v10 → v11: prop-level migration map
## DataTable
## Select (was Dropdown / MultiSelect)
## Menus
## Other folds
## Removed components, and what to compose instead
## Provider (`PrimeReactProvider` from `@primereact/core`)
## Pass-through, types, hooks
## The v10-shape wrapper (the documented migration aid)
plan-cards/references/cards.md
# Specification and card handoff
plan-cards/skills/task-cards/references/agent-tags.md
# Card roles
## Closed vocabulary
## Derivation rule
## Tie-breakers
plan-change/references/domain-modeling.md
## Bounded contexts
## Where to start
## Tactical building blocks
## Aggregate design rules
## Context mapping
## Anti-patterns
plan-change/references/low-cognitive-load.md
## The goal: minimize what a reader has to hold in their head
## Function fits on screen
## Guard clauses over nesting
## Avoid boolean params
## Few live variables per scope
## When to apply
plan-change/references/solid-principles.md
## The lens, not the law
## S — Single Responsibility: one reason to change
## L — Liskov Substitution: subtypes honor the base contract
## I — Interface Segregation: no forced dependence on unused methods
## D — Dependency Inversion: abstractions at module boundaries
## When to apply
plan-change/references/system-design.md
## The rule: boundaries follow data ownership, not org charts
## Questions that decide a split
## Data ownership
## Scaling path
## Caching layers
## Single points of failure
## Present options, record rejections
## Anti-patterns
plan-change/references/yagni-check.md
## The core question
## The "delete until it hurts" test
## Pushing back on requirements bloat
## Before / after
## What YAGNI does not mean
## Quick review checklist
## When to apply
review-boundaries/references/api-auth.md
## Pick the token model
## Laravel: Sanctum vs Passport
## OAuth2 / OIDC — use the right flow
## Scopes and least privilege
## Refresh-token rotation
## Storage and transport
## Decide fast
## Reviewing an auth integration
## Anti-patterns
review-boundaries/references/data-privacy.md
## Know your data (the map)
## Data-subject rights — build the mechanisms => ## Data-subject rights — what the system must be able to do
## Consent and lawful basis
## Retention and deletion
## Audit trail
## Designing a feature that touches personal data
## Reviewing for privacy
## Anti-patterns
review-boundaries/references/security-review.md
## Severity is exploitability times impact
## Injection
## XSS
## Mass assignment
## File uploads
## CSRF
## Secrets
## Sessions and transport
## Errors and logs
## Anti-patterns
review-boundaries/references/threat-modeling.md
## 1. Model the system — assets and trust boundaries
## 2. Enumerate threats — STRIDE
## 3. Write abuse cases
## 4. Decide a response per threat => ## 4. Propose a response per threat
## A worked pass — password reset
## Prioritize by risk
## How much is enough
## Anti-patterns
review-diff/references/code-smells.md
## Detection discipline
## Bloaters — things that grew past comprehension
## Couplers — things that know too much about each other
## Change-preventers — things that make edits expensive
## Review protocol
review-diff/references/reuse-hygiene.md
## Before you reuse a symbol
## The deep pass, when a read cannot settle it
## Prefer the documented replacement
## Composition seams
review-failure-modes/references/concurrency-safety.md
## Core rule
## Check-then-act races
## Optimistic vs pessimistic
## Idempotency
## Queue and consumer safety
## Distributed locks
## Async pitfalls
## Transactions
## Worked micro-example: webhook-driven payment credit
## Boundaries
## Anti-patterns
review-failure-modes/references/error-handling-design.md
## Core rule
## Fail fast vs recover
## Catch placement
## No swallowing
## Fallbacks and quiet defaults
## Wrap and rethrow across boundaries
## Typed errors
## Report once
## Error messages
## User-facing vs internal
## Worked micro-example: order placement handler
## Anti-patterns
review-failure-modes/references/event-driven.md
## Choosing the transport
## Delivery semantics — name yours
## Consumer idempotency — the load-bearing pattern
## The outbox pattern — atomic "change state AND publish"
## Topic and partition design
## Sagas — multi-step workflows without a distributed transaction
## Dead-letter queues and poison messages
## Anti-patterns
review-failure-modes/references/observability-design.md
## Core rule
## Structured logging
## Log hygiene
## Metrics
## Tracing
## Alerting
## Health checks
## Worked micro-example: checkout request
## Anti-patterns
review-failure-modes/references/performance-tuning.md
## The loop
## First, reach for the right measurement
## Backend hotspots
## Cache correctness
## Load testing
## Anti-patterns
review-failure-modes/references/resilience-design.md
## Core rule
## Timeouts
## Retries
## Circuit breaking / fail fast
## Graceful degradation
## Backpressure and queues
## Blast-radius containment
## Worked micro-example: payment webhook handler
## Anti-patterns
review-sql/references/mariadb-best-practices.md
## MariaDB is not MySQL
## Version floors that matter
## InnoDB fundamentals still apply
## Strictness and modes
## System-versioned tables in practice
## Time, charset, replication
## Review checklist
review-sql/references/sql-best-practices.md
## Sargable predicates
## Join correctness
## NULL: three-valued logic
## Aggregation and windows
## Transactions
## Constraints declare truth
## Pagination
## Migrations
## Connection pooling
## Parameterization
## Before optimizing
review-sql/skills/mariadb-best-practices/references/galera.md
# Galera clustering — the failure vocabulary
## Certification failure ≠ deadlock, but wears its error code
## Flow control — the whole cluster runs at the slowest node's pace
## Joining and recovery — SST vs IST
## Quorum and split-brain
## DDL — two modes, pick per migration => ## DDL — two modes, the user picks per migration
## When NOT to apply this file
track-milestones/references/roadmap.md
# Roadmap format
verify-behavior/references/tdd.md
## Red is the point
## Green buys nothing extra
## Refactor includes the tests
## The test list
## Cycle size
## When TDD is the wrong tool
## Anti-patterns
verify-behavior/references/testing-best-practices.md
## PHP: Pest / PHPUnit
## JS/TS: Vitest / Jest
## Mocking discipline
## Assert behavior, never source text
## Anti-patterns
"""
