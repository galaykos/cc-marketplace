## 1. Version first

- Read the RESOLVED `primereact` version from the lockfile, not the `package.json` range. On `10.x`, follow
  § 9 only. On `11.x`, or with `@primereact/ui` present, follow the rest.
- v11 needs `react >=19`; v10 accepted 17–19. On React 18, say that v11 is not an option.
- `@primeuix/themes` has its own major. v11 pairs with `@primeuix/themes@3`, which shares `@primeuix/styled@1`
  with `@primereact/core@11`. Themes 1.x and 2.x belong to the PrimeVue-4-era line on `@primeuix/styled@0.x`, so a
  `^1` or `^2` pin beside `primereact@11` resolves a second styling runtime. Flag it, with `^3` as the fix.
- Take a part's props from its page, never from memory: `https://primereact.dev/docs/styled/components/<name>.md`.
  The index is https://primereact.dev/llms.txt.

## 2. Licence: never call v11 MIT

- v10 (`10.9.9`, npm tag `v10-stable`) is MIT. Every v11 package, `@primeuix/themes@3` included, declares
  `SEE LICENSE IN LICENSE.md`: the **PrimeUI Licence**.
- **Community (free)** applies only while ALL of these hold: under $1M revenue, fewer than 5 developers,
  fewer than 10 employees, and under $3M outside funding. Individuals, students, non-profits and
  non-commercial open source also qualify. It renews annually. Everyone else needs **Commercial**, paid per
  developer.
- **Every tier needs a key**, passed as `<PrimeReactProvider license="…">`. Verification happens offline.
  A missing, invalid or expired key "may cause the software to display a license notice".
- In code, read the key from an env var (`import.meta.env.VITE_PRIMEUI_LICENSE`). In the final message, tell
  the user that a PrimeUI key is required (primeui.dev). Choosing v11 is a licence decision, so ask
  before `npm install`, not after: v11 (the current line; a key, and a paid tier above the thresholds) or
  `primereact@v10-stable` (MIT; the older API).
- Publishing a component library or dev tool built on v11, for third parties to develop with, needs a
  separate OEM licence.

## 3. Packages and imports

| Package | Holds |
|---|---|
| `@primereact/ui` | Themed components, the v10 equivalent: `import { Select } from '@primereact/ui/select'` |
| `primereact` | The same components UNSTYLED. `@primereact/ui` depends on it, so never uninstall it |
| `@primereact/headless` | Behaviour hooks with no markup (`useSelect`) |
| `@primereact/core` | `PrimeReactProvider`, `PrimeReactStyleSheet`, config and the theming runtime |
| `@primereact/hooks` | `useMask`, `useKeyFilter`, `useFilter`, `useScrollTop` (was `primereact/hooks`) |
| `@primeuix/themes` | The Aura, Material, Lara and Nora presets, plus `definePreset` and `updatePreset` |
| `@primeicons/react` | Optional icons: `import { Check } from '@primeicons/react/check'` |

- Install with `npm install @primereact/ui @primeuix/themes`. Also declare `@primereact/core` directly,
  because the provider is imported from it.
- v11 ships no icons. `icon="pi pi-check"`, `primeicons/primeicons.css` and `PrimeIcons` are gone. Pass an
  icon from any library as a child: `<Button><Check /> Save</Button>`.

## 4. Theming

`primereact/resources/themes/*/theme.css`, `primereact/resources/primereact.min.css`, `primeflex/primeflex.css`
and `changeTheme()` do not exist in v11. A theme is a preset passed to the provider:

```tsx
import { PrimeReactProvider } from '@primereact/core';
import { definePreset } from '@primeuix/themes';
import Aura from '@primeuix/themes/aura';

const Brand = definePreset(Aura, { semantic: { primary: { 50: '{indigo.50}', /* … */ 950: '{indigo.950}' } } });

<PrimeReactProvider license={import.meta.env.VITE_PRIMEUI_LICENSE}
  theme={{ preset: Brand, options: { darkModeSelector: '.app-dark' } }}>
  <App />
</PrimeReactProvider>
```

- **Dark mode.** `darkModeSelector` defaults to `'system'` (`prefers-color-scheme`). For a user toggle, set a
  class selector and toggle the class on `<html>`. For always-dark, put the class on `<html>` from the start.
  `false` turns dark mode off. One token can hold both schemes: `'light-dark({surface.300}, {surface.700})'`.
- **Token tiers.** Primitive (`blue.500`), then semantic (`primary.color`), then component
  (`button.root.borderRadius`). Change the semantic tier first. Use component tokens only for one component type.
- **One instance.** The `dt` prop takes that component's token sections, the same shape as
  `definePreset(Aura, { components: { toggleswitch: {…} } })`.
- **Runtime changes.** Switch themes by passing a different preset, or call `updatePreset`,
  `updatePrimaryPalette` or `updateSurfacePalette` (there is no stylesheet to swap).
- **Fallback.** `p-*` class overrides still work. A selector reaches one component; a token reaches every
  component that uses it.
- **Next.js App Router.** The provider is a `'use client'` component. It passes a `PrimeReactStyleSheet` as
  `stylesheet` and flushes it in `useServerInsertedHTML`. Copy it from
  https://primereact.dev/docs/styled/guides/installation/nextjs.

## 6. Renames

`Dropdown`→`Select` · `Calendar`→`DatePicker` · `OverlayPanel`→`Popover` · `Sidebar`→`Drawer` ·
`InputSwitch`→`ToggleSwitch` · `TabView`+`TabPanel`→`Tabs` · `InputTextarea`→`Textarea` · `Password`→`InputPassword` ·
`Chips`→`InputTags` · `ColorPicker`→`InputColor` · `Galleria`→`Gallery` · `ScrollPanel`→`ScrollArea` ·
`SelectButton`→`ToggleButtonGroup`.

v11 also has a component named `Sidebar`, but it is an app navigation shell. v10's Sidebar is v11's `Drawer`.

## 7. Folded, hooks, paid, missing

- **Folded:** `MultiSelect` → `Select multiple` · `TreeTable` → `DataTable treeMode` · `TreeSelect` → `Select` with
  tree options · `TieredMenu` → `Menu` with submenus · `MegaMenu`/`Menubar` → `NavigationMenu` · `ConfirmDialog` → `Dialog`.
- **Hooks:** `InputMask` → `useMask`, `KeyFilter` → `useKeyFilter`, `OrderList` → `useOrderList`,
  `PickList` → `usePickList`.
- **Paid PrimeUI Pro:** `Chart` (`@primeuipro/chart`), `Editor` (`@primeuipro/texteditor`) and the new
  Scheduler. On the free tier, a project that needs one of these needs another library or a Pro budget. Ask
  which before writing code.
- **Removed:** twelve components. The reference names what to compose in place of each, or that nothing does.
- **VirtualScroller is not implemented.** `virtualScrollerOptions` on DataTable, Listbox, Select and Tree has
  no equivalent until the `useVirtualizer` hook ships. For a large table, paginate (`paginator` + `rows`) or
  load server-side (`lazy` + `totalRecords` + `onPageChange`). If one view must scroll through thousands of
  rows continuously, that is a reason to stay on v10: put it to the user before migrating.

## 9. v10 projects: no accidental upgrade

- A lockfile on `10.x` stays on v10 unless the user asks to migrate. On v10, `primereact/dropdown`, `<Column>`
  and `primereact/resources/themes/…` are correct.
- `npm install primereact` now resolves to `11.x`: a new licence and a rewrite. Pin `primereact@^10`, or
  install `primereact@v10-stable`. Adding `@primereact/ui` or `@primeuix/themes@3` is the same migration by
  another route (`@primeuix/themes` bare also resolves 3.x). This plugin's optional package
  check, once the user trusts it, notes
  such an install to you and the user while the lockfile resolves primereact 10.x, copies `package.json` (every
  workspace's, in a workspace root) and the lockfile to its state dir first, and lets it run. It is a net for an
  install nobody asked about, not the question itself. On that note, unless the user already chose v11, ask them:
  keep v11, or go back. Going back is the `cp -R` it names, then the reinstall it names: that is the exact undo. A note with no copy in it: undo with the
  same package manager, `primereact@^10` again, or a remove of a package the project did not list before
  (`git diff package.json` shows which); restoring `package.json` and the lockfile with git is the undo only when
  neither held another change, and needs a reinstall after it. Hand edits to `package.json`, `npm update` and
  Renovate pass it unseen.
- A migration is its own task. Settle the licence with the user first, then migrate screen by screen with the reference open.
