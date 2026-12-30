## List virtualization: keyExtractor, getItemLayout, stable renderItem

`FlatList` only renders what's near the viewport, but needs stable identity and layout info to do
it well. Without a `keyExtractor` it uses `item.key`, then `item.id`, then the index, and index keys
break item identity across inserts/removals. `getItemLayout` lets it skip an async measurement pass and jump straight to any
offset — but it's only valid when every row is a fixed, known height; using it with variable
heights produces wrong scroll positions and overlapping items. An inline arrow `renderItem` is
re-created every render, defeating `React.memo` on the row component.

```jsx
// Bad: inline renderItem, no layout hint, index keys when items carry no key or id
<FlatList data={items} renderItem={({ item }) => <Row item={item} />} />
// Good: stable key, fixed-height layout hint, stable renderItem reference
const ITEM_HEIGHT = 72;
const renderItem = useCallback(({ item }) => <Row item={item} />, []);
<FlatList
  data={items}
  keyExtractor={(item) => item.id}
  renderItem={renderItem}
  getItemLayout={(_, i) => ({ length: ITEM_HEIGHT, offset: ITEM_HEIGHT * i, index: i })}
/>
```

For long or frequently-updated lists (chat/feed screens), propose `@shopify/flash-list`, a near
drop-in replacement that recycles views instead of mounting/unmounting them.

## Platform-specific code: Platform.select and file splits

Use `Platform.OS === 'ios'` for small one-off branches. Use `Platform.select` when several values
differ together (the classic: iOS `shadow*` keys vs Android `elevation` in one
`Platform.select` call). Use `.ios.tsx`/`.android.tsx` file splits once a component's
implementation diverges enough that branching in one file hurts readability.

Don't let `.ios.tsx`/`.android.tsx` pairs drift in exported API — Metro picks one per platform at
build time, so a shape mismatch is a runtime error on only one platform, not a type error.

## Animated/Reanimated: useNativeDriver's limited scope

`useNativeDriver: true` runs an animation on the native UI thread instead of JS, so it stays smooth
even when JS is busy — true on the New Architecture too (the only option since RN 0.82: JSI replaces the
async bridge, but JS-thread congestion still janks). What it can animate depends on the version:

- **Up to 0.88**: only `transform` (translate/scale/rotate) and `opacity`. A layout property
  (`width`, `height`, `top`, `left`, `flex`, margin, padding) throws at runtime, e.g. "Style property
  'width' is not supported", unless the app opted into the experimental backend of 0.85.1+.
- **From 0.89**: the Shared Animation Backend is on by default and layout properties run on the
  native driver too, so do not flag them there.

```jsx
// Bad up to 0.88: width is a layout property, not eligible for the native driver
Animated.timing(widthAnim, { toValue: 200, useNativeDriver: true }).start();
// Runs natively, but scale stretches the content: ask the user before it replaces a real resize
Animated.timing(scaleAnim, { toValue: 1.2, useNativeDriver: true }).start();
```

For gesture-driven animation, propose `react-native-reanimated` where it is not installed: it runs
the whole animation on the UI thread via worklets.

## Image sizing and caching

Give images explicit `width`/`height` (or an aspect-ratio-constrained container) rather than
sizing to content — an unsized remote image collapses to 0x0 until the response arrives, shifting
layout. Set `resizeMode` instead of relying on the default: `cover` crops the picture and
`contain` leaves empty bars, so follow the design, and ask when it does not show which.

```jsx
// Bad: no dimensions — layout jumps once the image loads
<Image source={{ uri: avatarUrl }} />
// Good: reserved space, explicit fit behavior
<Image source={{ uri: avatarUrl }} style={{ width: 48, height: 48 }} resizeMode="cover" />
```

React Native's built-in `Image` has limited disk-cache control. For screens with many remote
images, propose `expo-image` or `react-native-fast-image` (maintained again, 10.x in 2026), which
cache images to disk instead of refetching.

## Minimize JS-to-native crossings

Every JS-to-native call has overhead. Batch state updates instead of issuing one per frame, and let
native handle continuous, high-frequency values (scroll position, gesture deltas) instead of
routing them through JS state. "Bridge" here means the Old Architecture/interop layer; on the New
Architecture (default since 0.76, the only option since 0.82) it's the synchronous JSI, not the
async bridge — but per-frame JS work still congests the JS thread and still janks either way.

```jsx
// Bad: a JS state update — and a JS/native crossing — on every scroll frame
<ScrollView onScroll={(e) => setScrollY(e.nativeEvent.contentOffset.y)} scrollEventThrottle={1} />
// Good: drive UI from a shared value updated on the native side
const scrollY = useSharedValue(0);
const handler = useAnimatedScrollHandler((e) => { scrollY.value = e.contentOffset.y; });
<Animated.ScrollView onScroll={handler} scrollEventThrottle={16} />
```

## Common mistakes

- No `keyExtractor` on a `FlatList` whose items carry no `key` or `id`, or using `getItemLayout` with variable-height rows.
- Passing an inline arrow function as `renderItem`, defeating row memoization.
- Deeply nested navigators that break deep linking and `goBack()` predictability.
- Untyped navigation params, turning renamed/removed params into runtime `undefined`.
- Requesting `useNativeDriver: true` for layout properties (width, height, margin, flex) below 0.89.
- Rendering unsized remote images, causing layout shift while they load.
- Driving per-frame JS state updates (e.g. raw scroll position) instead of native/shared values.
- Letting `.ios.tsx`/`.android.tsx` file pairs drift in exported prop shape.

## Verify Against Current Docs

React Native's list components, the new architecture (Fabric/JSI), and Reanimated APIs change
across versions faster than most native platform APIs. Before relying on memory for
version-sensitive behavior, check the current docs: https://reactnative.dev
