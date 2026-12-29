#!/usr/bin/env bash
# Contrast: a shadcn theme whose secondary, accent and popover text cannot be read fails, in both copies.
. "$(dirname "$0")/setup.sh"

good='--background:oklch(1 0 0);--foreground:oklch(0.145 0 0);--card:oklch(1 0 0);--card-foreground:oklch(0.145 0 0);--popover:oklch(1 0 0);--popover-foreground:oklch(0.145 0 0);--primary:oklch(0.3 0.1 260);--primary-foreground:oklch(0.985 0 0);--secondary:oklch(0.97 0 0);--secondary-foreground:oklch(0.205 0 0);--accent:oklch(0.97 0 0);--accent-foreground:oklch(0.205 0 0);--muted:oklch(0.97 0 0);--muted-foreground:oklch(0.5 0 0);--destructive:oklch(0.5 0.2 27);--border:oklch(0.6 0 0);--input:oklch(0.6 0 0);--ring:oklch(0.5 0 0);--chart-1:oklch(0.5 0.1 40);--chart-2:oklch(0.5 0.1 100);--chart-3:oklch(0.5 0.1 200);--chart-4:oklch(0.5 0.1 300);--chart-5:oklch(0.5 0.1 340);'
printf ':root{%s}\n' "$good" > "$T/da-good.css"
printf ':root{%s--secondary-foreground:oklch(0.9 0 0);--accent-foreground:oklch(0.92 0 0);--popover-foreground:oklch(0.95 0 0);}\n' "$good" > "$T/da-bad.css"
for copy in parts/ui-ux/scripts parts/craft-layer/template/craft-gates; do
  out=$(CRAFT_TOKEN_SOURCE="$T/da-bad.css" node "$design/$copy/contrast.mjs" 2>&1); rc=$?
  name="contrast in $copy fails unreadable secondary, accent and popover text"
  if [ "$rc" = 1 ] && [ "$(printf '%s\n' "$out" | grep -cE 'FAIL (popover text|secondary button|accent surface text)')" = 3 ]; then ok "$name"; else bad "$name" "exit $rc: $out"; fi
done

# Contrast: the same theme with readable text passes, and the four pairs are measured.
out=$(CRAFT_TOKEN_SOURCE="$T/da-good.css" node "$design/parts/ui-ux/scripts/contrast.mjs" 2>&1); rc=$?
if [ "$rc" = 0 ] && [ "$(printf '%s\n' "$out" | grep -cE 'PASS (card text|popover text|secondary button|accent surface text)')" = 4 ]; then ok "contrast passes a readable shadcn theme"; else bad "contrast passes a readable shadcn theme" "exit $rc: $out"; fi

# Contrast: the two copies differ in the TWIN line only, and that line names a file that ships.
out=$(diff "$design/parts/ui-ux/scripts/contrast.mjs" "$design/parts/craft-layer/template/craft-gates/contrast.mjs")
twin=$(printf '%s\n' "$out" | sed -n 's/^< # TWIN: \([^ ]*\) .*/\1/p')
if [ "$(printf '%s\n' "$out" | grep -c '^[<>]')" = 1 ] && [ -n "$twin" ] && [ -f "$design/$twin" ]; then ok "contrast copies are twins"; else bad "contrast copies are twins" "$out"; fi

finish
