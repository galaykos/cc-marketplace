## `newArchEnabled: false` stopped being a remedy

The New Architecture is the default from **SDK 53**, and from **SDK 55** it cannot be
turned off: "SDK 55 and later do not support disabling the New Architecture", and a
`newArchEnabled: false` left in the app config "will be ignored". The standard
2024/2025 answer to "this native library breaks under the New Architecture" — set
`newArchEnabled: false` in `app.json` and rebuild — is now a no-op. The key is gone
from the app config schema yet is ignored rather than rejected, which is worse than
an error: the build succeeds, the symptom persists, and the obvious next step is to
blame something else.

The real remedies, in order:

1. Check whether the library ships a New Architecture-compatible release. Most
   maintained ones now do; the pinned version in the lockfile is often just old.
2. Interop layers have been on by default since RN 0.74 and run many old-architecture
   libraries unchanged — but "the interop is not perfect and some libraries will need
   to be updated", so confirm rather than assume.
3. If it is unmaintained and incompatible, that is the finding. Name the replacements
   (React Native Directory carries the per-library compatibility list) with what each
   costs, and let the user choose one or stay; never propose a flag that no longer exists.

To isolate the culprit the docs prescribe removing suspect libraries on a throwaway
branch until the app runs. Check the installed SDK first: **SDK 54 is the last release
with Legacy Architecture support**, so at 54 or below the flag still works and the old
advice is still correct.

## `npm install` is the wrong installer in a managed project

`expo install <pkg>` resolves against the SDK's compatibility matrix; `npm install
<pkg>` resolves against latest. In a managed project the second one installs a
version outside the SDK's tested set and the failure surfaces at build time, or
later, as a native crash with no obvious link to the install.

- `npx expo install --check` — "check which installed packages need to be updated".
- `npx expo install --fix` — "automatically update any invalid package versions". It
  rewrites versions in `package.json`: show the user the `--check` list and ask first.
- Run `--check` before diagnosing any build failure in an Expo project; a
  mismatched dependency explains a surprising share of them and costs one command
  to rule out.

## EAS Update failures are silent by design

Delivery is an exact-match lookup: "the platform of the build and the target platform
of an update must match exactly" and "the runtime version of the build and the target
runtime version of an update must match exactly", with a channel serving whatever its
linked branch holds. An update matching no installed build is therefore never
delivered, and the docs describe no client-side error for that case. This is the
entire content of the "my OTA update isn't showing up" loop.

- The publishing channel and the build's channel must match; channels are fixed at
  build time and point at a branch.
- The `runtimeVersion` policy — the app config accepts `nativeVersion`, `sdkVersion`,
  `appVersion`, `fingerprint` — decides compatibility. `fingerprint` is computed from
  the native project, so an SDK upgrade or added native code produces a NEW runtime
  version and old builds correctly stop receiving updates.
- Diagnose with `eas update:list`, `eas branch:view` and `eas channel:view`, comparing
  the runtime version there against the installed build's, before touching anything else.

## `app.json` vs `app.config.js` precedence

Static config is read from `app.config.json`, falling back to `app.json`; dynamic
config from `app.config.ts` or `app.config.js`, TypeScript winning if both exist.
Where both kinds exist the dynamic one wins and, when it exports a function, receives
the static config as `({ config })` to spread. A project with both, where someone
edited `app.json` and saw no effect, is a common and confusing state — `npx expo
config --type public` prints what is actually embedded in builds and updates, and is
the only thing worth trusting.

## `expo-router` forked React Navigation in SDK 56

From SDK 56 `expo-router` no longer depends on `react-navigation`, so "most code
imported directly from `@react-navigation/*` packages will no longer work out of the
box alongside `expo-router`". A file mixing the two is an SDK 55 shape, not an import
bug to chase symbol by symbol; the migration is a codemod,
`npx expo-codemod sdk-56-expo-router-react-navigation-replace <src-dir>`. It rewrites the
whole folder, so offer it and run it only after the user agrees. React
Navigation on its own remains supported in Expo projects — only the mixture broke. SDK 58
then removed a large part of the fork, so an import from `expo-router/react-navigation` can
be gone too: check the router's migration guide for the installed SDK.
