---
name: component-api
description: Use when designing, extracting or reviewing a reusable UI component in React, Vue, Svelte or Laravel Blade — its props, children and slots, compound parts, variants, controlled state, as/asChild, refs and attribute pass-through, or deciding whether to extract at all.
---

> Last verified: 2026-12-19 — https://react.dev/blog/2024/12/05/react-19 — npm:react@19

# Component API

Standing: **recorded**. No script judges a component's API; `parts/ui-ux/scripts/component-reuse.mjs` finds
candidates and lists what exists, and a reviewer (`ui-ux-reviewer`, `/ccm-code:review`) reads the rest.

## Before you write one

**List what exists.** From the app root:
`node "${CLAUDE_PLUGIN_ROOT}/parts/ui-ux/scripts/component-reuse.mjs" . --inventory` prints every component with its
props and use count. Without `--inventory` it also ranks repeated markup (with the props an extraction
needs), repeated class strings and near-duplicate components.

## When to extract

Reuse or extend a listed component before creating one; a new component is named in your result with the
reason no existing one fit. These rules say when to recommend an extraction. Pulling copies out of files the
request did not name is extra work: offer it with the places it would touch (`/ccm-design:reuse` asks per
candidate).

1. **Rule of three, for copies already in the app.** Worth it at the third copy, or at the second when both copies
   must change together (one pricing card on two pages). Copies whose futures differ (a campaign hero and the docs
   hero) stay copies. Markup you are writing now is the other case: a shape your change would write twice becomes
   one component at the second use, as the ui-ux-engineer worker's rules say.
2. **Small enough to name.** An API that needs more than about five props, or a boolean that switches markup,
   is the wrong cut: extract the smaller piece that repeats exactly, and compose the rest.
3. **Same framework only.** A React page and a Blade view never share a component; share tokens and class
   strings instead.

## Rules

### Content travels as children and slots
A prop per region (`title`, `subtitle`, `footerText`, `icon`) grows one prop per request and cannot
take markup. Pass content as children or slots; keep props for data and behaviour.

```tsx
// a prop per region: <Card title="Team" subtitle="For small teams" footerText="Choose" />
<Card>
  <CardHeader><CardTitle>Team</CardTitle><CardDescription>For small teams</CardDescription></CardHeader>
  <CardFooter><Button>Choose</Button></CardFooter>
</Card>
```

### The boolean-prop trap
`<Button primary large outline loading iconLeft>`: every boolean doubles the states nobody tested, and two
can contradict (`primary outline`). Flags that exclude each other are one enum: `variant="primary" | "outline"`,
`size="sm" | "md"`. A boolean is right for one independent state, ideally one the DOM has: `disabled`,
`open`, `required`.

### One style axis is a variant map; different markup is another component
Same markup with different classes → a variant map. A "variant" that adds an element, a handler or an effect
is two components sharing primitives.

```ts
const button = cva("inline-flex items-center gap-2 rounded-md text-sm font-medium", {
  variants: {
    variant: { primary: "bg-primary text-primary-foreground", outline: "border bg-background" },
    size: { sm: "h-8 px-3", md: "h-9 px-4" },
  },
  defaultVariants: { variant: "primary", size: "md" },
})
type ButtonProps = React.ComponentProps<"button"> & VariantProps<typeof button>
```

`class-variance-authority` gives `cva`; `tailwind-variants` gives `tv`; with neither, a
`Record<Variant, string>` map, merged with `tailwind-merge` when it is installed. Read the project's
manifest first and use what it has; never add a library for one component.

### Pass the rest through, merge the class
A component spreads attributes it does not name onto its root and merges `class` with its own, so callers can
add `id`, `aria-*`, `data-*` and handlers. Replacing `className` drops the base classes without a word.

### Controlled and uncontrolled
A stateful component takes `value` with `onValueChange` (controlled) and `defaultValue` (uncontrolled).
It never copies a prop into local state and then ignores the prop's later changes. Vue spells the pair
`defineModel()` (3.4+); Svelte 5 spells it `$bindable()`.

### Compound parts share state through context
Tabs, accordion, select, menu: the parts talk through React context, Vue `provide`/`inject` or Svelte
`setContext`/`getContext`, never through props threaded by the caller. In Blade a child reads its parent's
props with `@aware`.

### Polymorphism keeps the semantics
When a button must render as a link or a router link: `asChild` with Radix's `Slot.Root` from `radix-ui`
(older code: `Slot` from `@radix-ui/react-slot`), Base UI's `render` prop, or an `as` prop. Navigation
is an `<a>`, an action is a `<button>`; a clickable `div` is never the answer. The bases page
of `shadcn-best-practices` tells which primitive library the project uses.

### Refs
React 19 passes `ref` to function components as a plain prop; `forwardRef` is for React 18 and below and is
slated for deprecation. Vue exposes a component's methods with `defineExpose`; Svelte reaches an instance or
element with `bind:this`.

### Headless logic, styled shell
State, keyboard handling and ARIA live in a hook, a composable or a `.svelte.ts` module; the styled component
composes it. Two looks for one behaviour share the logic, not the markup.

### Name props for the domain
`plan`, `price`, `onSelect`; not `data`, `text1`, `handleClick`. Events are `onX` callback props
(React, Svelte 5), `emit('x')` in Vue. A prop that mirrors a DOM attribute keeps the DOM name (`disabled`,
`href`, `type`).

## Side by side

| | React 19 | Vue 3.4+ | Svelte 5 | Blade |
|---|---|---|---|---|
| props | `function Card({ title, ...rest }: Props)` | `defineProps<{ title: string }>()` | `let { title, ...rest } = $props()` | `@props(['title'])` |
| default | `{ size = "md" }` | `withDefaults(defineProps<P>(), { size: 'md' })` | `let { size = 'md' } = $props()` | `@props(['size' => 'md'])` |
| children | `{children}` | `<slot />` | `{@render children?.()}` | `{{ $slot }}` |
| named slot | a `footer: ReactNode` prop | `<slot name="footer" />`, caller `<template #footer>` | `footer: Snippet`, `{@render footer?.()}` | `{{ $footer }}`, caller `<x-slot:footer>` |
| pass-through | `<div {...rest}>` | automatic on the root (`inheritAttrs: false` + `v-bind="$attrs"` to move it) | `<div {...rest}>` | `{{ $attributes->merge([...]) }}` |
| class merge | `cn(base, className)` | merged on the root automatically | `let { class: cls } = $props()`, then `cn(base, cls)` | `$attributes->merge(['class' => '...'])` |
| two-way | `value` + `onValueChange` | `defineModel()` | `$bindable()` | a Livewire `wire:model` on the caller |
| shared state | context | `provide` / `inject` | `setContext` / `getContext` | `@aware` |

The same card, four ways: content as a slot, a footer slot, attributes and classes passed through.

```tsx
export function Card({ className, children, footer, ...rest }: React.ComponentProps<"div"> & { footer?: React.ReactNode }) {
  return (
    <div className={cn("rounded-xl border bg-card p-6", className)} {...rest}>
      {children}
      {footer && <div className="mt-4 border-t pt-4">{footer}</div>}
    </div>
  )
}
```

```vue
<template>
  <div class="rounded-xl border bg-card p-6">
    <slot />
    <div v-if="$slots.footer" class="mt-4 border-t pt-4"><slot name="footer" /></div>
  </div>
</template>
```

```svelte
<script lang="ts">
  import type { Snippet } from 'svelte'
  let { children, footer, class: cls = '', ...rest }: { children: Snippet; footer?: Snippet; class?: string } = $props()
</script>
<div class="rounded-xl border bg-card p-6 {cls}" {...rest}>
  {@render children()}
  {#if footer}<div class="mt-4 border-t pt-4">{@render footer()}</div>{/if}
</div>
```

```blade
{{-- resources/views/components/card.blade.php, used as <x-card> --}}
@props(['footer' => null])
<div {{ $attributes->merge(['class' => 'rounded-xl border bg-card p-6']) }}>
  {{ $slot }}
  @if ($footer)
    <div class="mt-4 border-t pt-4">{{ $footer }}</div>
  @endif
</div>
```

## Anti-patterns

- **Boolean soup**: three or more booleans that pick an appearance.
- **Config-object prop**: `options={{ showIcon: true, layout: 'row' }}` hides the API from the type checker and
  the reader.
- **A prop per region**: `title`, `subtitle`, `footerText` where children or slots fit.
- **Fork to change a class**: a copied component that differs by one token, where a variant or a merged
  `className` would do.
- **Swallowed attributes**: no rest spread or `$attributes`, so a caller cannot add `aria-*` or `data-*`.
- **Mirror state**: `useState(props.value)` with no controlled branch.
- **Div button**: `onClick` on a non-interactive element instead of a `<button>` or `asChild`.
- **Premature abstraction**: a shared component with one caller and an `if (variant === 'pricingPage')`.
