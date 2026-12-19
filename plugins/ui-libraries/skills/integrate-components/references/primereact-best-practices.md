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
  Scheduler. On the free tier, a project that needs one of these needs another library or a Pro budget. Say
  which before writing code.
- **Removed:** twelve components. The reference names what to compose in place of each, or that nothing does.
- **VirtualScroller is not implemented.** `virtualScrollerOptions` on DataTable, Listbox, Select and Tree has
  no equivalent until the `useVirtualizer` hook ships. For a large table, paginate (`paginator` + `rows`) or
  load server-side (`lazy` + `totalRecords` + `onPageChange`). If one view must scroll through thousands of
  rows continuously, that is a reason to stay on v10. Say so before migrating.
