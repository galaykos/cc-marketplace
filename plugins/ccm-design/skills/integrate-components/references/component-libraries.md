## 2. Owned code versus a dependency

Two ownership models, and the rules differ:

| Model | Examples | You may | You must not |
|---|---|---|---|
| **Copy-in / registry** | shadcn/ui, ReUI, Aceternity, Park UI, registry blocks | edit the component file, restyle to the project's tokens | re-fetch over local edits; reinstall to "fix" a diff |
| **npm dependency** | MUI, Mantine, Chakra, Ant Design, Astryx, the headless sets | configure the theme, override at the usage site, wrap | patch `node_modules`, fork a component to change one colour, reach into private classnames |

The registry model pins nothing in `package.json`: the version is whatever was
fetched. Record source and date in the file header — nothing else does.

## 5. Composition over configuration

- Compound components (`Dialog.Root`/`.Trigger`/`.Content`, `Select.*`) are
  the library's public API; a wrapper that flattens them into twelve boolean
  props recreates the prop explosion headless libraries were built to escape.
- One wrapper per project-level concept (`AppDialog`, `FormField`) is fine when
  it encodes the project's tokens and defaults; wrap for consistency, not to
  hide the library.
- Variants: use the library's variant API (`variants` in the theme, `cva` for
  Tailwind sets, `data-*` attributes for headless) rather than className
  ternaries per call site.
