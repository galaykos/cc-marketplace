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
