---
name: check-framework
description: "Implement or review Next.js, Vite or React Native applications with version-specific routing, bundling, rendering and Expo checks."
---

For local commands, set `S` to the absolute directory containing this SKILL.md and run
from the project root. Follow the project’s runtime and permissions. If tools or files
are unavailable, work from supplied evidence and say which checks remain unrun.

Inspect the installed packages, framework configuration, available local docs and target runtimes.
Pin version-sensitive behavior to those releases. Check the actual user path including loading,
stale data, errors and retry.

- Next.js. Trace server and client boundaries and identify who can see each cached result. Check
  request API signatures, invalidation, hydration, redirects and direct navigation. Verify a
  production build when relevant.
- Vite. Check environment variables exposed to the browser, base paths under the production mount,
  asset URLs and dependencies bundled differently for SSR. Inspect output for unintended client
  data.
- React Native. Check the Expo SDK and platform-specific native changes before prebuild. Protect
  hand-edited native directories. Exercise list recycling, safe areas, font scaling, keyboard
  dismissal and navigation on the target platform.

For supported JSON and PHP locale layouts, use `python3 "$S/scripts/i18n_parity.py" . --json` to
compare keys and interpolation tokens. Distinguish a successful compilation from a runtime or device
check.

## Optional references

Read only the relevant topic. Verify version-sensitive guidance against the installed release.

- [expo](references/expo.md)
- [nextjs best practices](references/nextjs-best-practices.md)
- [react native best practices](references/react-native-best-practices.md)
- [vite best practices](references/vite-best-practices.md)
