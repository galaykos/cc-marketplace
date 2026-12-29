#!/usr/bin/env bash
# Fixture tests for preview-cleanup.sh — builds a fake project tree with every scratch
# artifact shape the skill names, proves removal + verification + the residual, and that ledgers at any depth are kept.
set -u
CLEAN="$(cd "$(dirname "$0")/.." && pwd)/preview-cleanup.sh"
pass=0; fail=0
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT

mk() { # fresh fixture project
  rm -rf "$T/p"; mkdir -p "$T/p/src/__design-preview__" "$T/p/routes" "$T/p/resources/views"
  echo '<html>' > "$T/p/__design-preview__.html"
  echo 'import x' > "$T/p/src/__design-preview__/main.tsx"
  echo '<div>' > "$T/p/resources/views/__design-preview__.blade.php"
  echo '<?php' > "$T/p/routes/__design-preview__.php"
  printf '<?php\nRoute::get("/");\nrequire __DIR__."/__design-preview__.php"; // __design-preview__\n' > "$T/p/routes/web.php"
  echo 'real file' > "$T/p/src/app.tsx"
}

mk
out=$(bash "$CLEAN" --verify "$T/p"); rc=$?
if [[ $rc -eq 1 ]] && grep -q "REMAIN" <<<"$out"; then pass=$((pass+1));
else echo "FAIL verify-dirty: rc=$rc"; echo "$out" | tail -3; fail=$((fail+1)); fi

out=$(bash "$CLEAN" "$T/p"); rc=$?
if [[ $rc -eq 0 ]] && grep -q "verified clean" <<<"$out"; then pass=$((pass+1));
else echo "FAIL remove: rc=$rc"; echo "$out" | tail -5; fail=$((fail+1)); fi

if [[ -f "$T/p/src/app.tsx" && ! -e "$T/p/src/__design-preview__" && ! -f "$T/p/__design-preview__.html" ]]; then pass=$((pass+1));
else echo "FAIL post-state: real file gone or scratch left"; fail=$((fail+1)); fi

if ! grep -q "__design-preview__" "$T/p/routes/web.php" && grep -q 'Route::get' "$T/p/routes/web.php"; then pass=$((pass+1));
else echo "FAIL web.php: marker line not stripped or real route lost"; fail=$((fail+1)); fi

out=$(bash "$CLEAN" --verify "$T/p"); rc=$?
if [[ $rc -eq 0 ]]; then pass=$((pass+1)); else echo "FAIL verify-clean: rc=$rc"; fail=$((fail+1)); fi

# A ledger or spec that quotes the scratch path is not a leftover: before 0.61.0 it failed every cleanup after a real-component pick.
mk; mkdir -p "$T/p/.cc-artifacts/taskmaster" "$T/p/taskmaster-docs/specs"
echo '| 4 | Card layout | variant B | CLEAR | src/__design-preview__/main.tsx |' > "$T/p/.cc-artifacts/taskmaster/ledger-demo.md"
echo 'Source: src/__design-preview__/main.tsx' > "$T/p/taskmaster-docs/specs/old.md"
out=$(bash "$CLEAN" "$T/p"); rc=$?
if [[ $rc -eq 0 && -f "$T/p/.cc-artifacts/taskmaster/ledger-demo.md" && -f "$T/p/taskmaster-docs/specs/old.md" ]]; then pass=$((pass+1));
else echo "FAIL ledger-quote: rc=$rc"; echo "$out" | tail -3; fail=$((fail+1)); fi

# In the plugin's own repository its pages carry the marker too: they stay, a scratch page beside them goes.
mk; mkdir -p "$T/p/plugins/ccm-work/skills" "$T/p/plugins/other"
echo '<html>' > "$T/p/plugins/ccm-work/skills/__design-preview__.html"; echo '<html>' > "$T/p/plugins/other/__design-preview__.html"
out=$(bash "$CLEAN" "$T/p"); rc=$?
if [[ $rc -eq 0 && -f "$T/p/plugins/ccm-work/skills/__design-preview__.html" && ! -e "$T/p/plugins/other/__design-preview__.html" ]]; then pass=$((pass+1));
else echo "FAIL own-pages: rc=$rc"; echo "$out" | tail -3; fail=$((fail+1)); fi

# --verify after the root is still search-only: it once ran the deleting mode silently.
mk
out=$(bash "$CLEAN" "$T/p" --verify); rc=$?
if [[ $rc -eq 1 && -f "$T/p/__design-preview__.html" && -d "$T/p/src/__design-preview__" ]]; then pass=$((pass+1));
else echo "FAIL verify-trailing: rc=$rc or scratch deleted"; fail=$((fail+1)); fi

out=$(bash "$CLEAN" --verfy "$T/p"); rc=$?
if [[ $rc -eq 2 && -f "$T/p/__design-preview__.html" ]]; then pass=$((pass+1));
else echo "FAIL unknown-option: rc=$rc or scratch deleted"; fail=$((fail+1)); fi

# N7 (review 2026-12-06): stripping the marker line replaced routes/web.php with a 0600 mktemp file: mode, owner and a symlink were lost.
mk; chmod 664 "$T/p/routes/web.php"
bash "$CLEAN" "$T/p" >/dev/null
m=$(stat -c %a "$T/p/routes/web.php" 2>/dev/null || stat -f %Lp "$T/p/routes/web.php")
if [[ "$m" = 664 ]]; then pass=$((pass+1)); else echo "FAIL web.php mode: want 664 after the strip, got $m"; fail=$((fail+1)); fi
mk; mv "$T/p/routes/web.php" "$T/p/real-web.php"; ln -s ../real-web.php "$T/p/routes/web.php"
bash "$CLEAN" "$T/p" >/dev/null
if [[ -L "$T/p/routes/web.php" ]] && ! grep -q "__design-preview__" "$T/p/real-web.php" && grep -q 'Route::get' "$T/p/real-web.php"; then pass=$((pass+1));
else echo "FAIL web.php symlink: the link was replaced by a file, or its target not stripped"; fail=$((fail+1)); fi
mk; printf 'require __DIR__."/__design-preview__.php"; // __design-preview__\n' > "$T/p/routes/web.php"
bash "$CLEAN" "$T/p" >/dev/null; rc=$?
if [[ $rc -eq 0 && -f "$T/p/routes/web.php" && ! -s "$T/p/routes/web.php" ]]; then pass=$((pass+1)); else echo "FAIL web.php that held only the marker line: rc=$rc"; fail=$((fail+1)); fi

# N8: the removal find pruned only .git, so rm -rf reached node_modules, vendor and .cc-artifacts by NAME, though the header says the last is not searched.
mk; mkdir -p "$T/p/node_modules/pkg" "$T/p/vendor/acme" "$T/p/.cc-artifacts/taskmaster" "$T/p/packages/a/node_modules/q"
echo x > "$T/p/node_modules/pkg/__design-preview__.js"; echo x > "$T/p/vendor/acme/__design-preview__.php"
echo x > "$T/p/.cc-artifacts/taskmaster/__design-preview__-notes.md"; echo x > "$T/p/packages/a/node_modules/q/__design-preview__.js"
out=$(bash "$CLEAN" "$T/p"); rc=$?
if [[ $rc -eq 0 && -f "$T/p/node_modules/pkg/__design-preview__.js" && -f "$T/p/vendor/acme/__design-preview__.php" \
   && -f "$T/p/.cc-artifacts/taskmaster/__design-preview__-notes.md" && -f "$T/p/packages/a/node_modules/q/__design-preview__.js" \
   && ! -e "$T/p/__design-preview__.html" ]]; then pass=$((pass+1));
else echo "FAIL prune: node_modules, vendor or .cc-artifacts was reached (rc=$rc)"; echo "$out" | tail -4; fail=$((fail+1)); fi
# The twin: a scratch dir inside src/vendor/ (not the top-level vendor/) is still removed.
mk; mkdir -p "$T/p/src/vendor/ui"; echo x > "$T/p/src/vendor/ui/__design-preview__.tsx"
bash "$CLEAN" "$T/p" >/dev/null
if [[ ! -e "$T/p/src/vendor/ui/__design-preview__.tsx" ]]; then pass=$((pass+1)); else echo "FAIL prune twin: scratch under src/vendor/ was left"; fail=$((fail+1)); fi

# #330 review: --exclude-dir=vendor skipped vendor at any depth while the scan prunes only the top-level one, so a marker inside src/vendor/ read as "verified clean".
mk; mkdir -p "$T/p/src/vendor/ui"; echo '// __design-preview__ scratch import' > "$T/p/src/vendor/ui/Button.tsx"
out=$(bash "$CLEAN" --verify "$T/p"); rc=$?
if [[ $rc -eq 1 ]] && grep -q "src/vendor/ui/Button.tsx" <<<"$out"; then pass=$((pass+1)); else echo "FAIL nested vendor: a marker in src/vendor/ was not reported (rc=$rc)"; fail=$((fail+1)); fi
mk; mkdir -p "$T/p/vendor/acme"; echo '// __design-preview__ in a dependency' > "$T/p/vendor/acme/x.php"
out=$(bash "$CLEAN" "$T/p"); rc=$?
if [[ $rc -eq 0 ]] && grep -q "verified clean" <<<"$out"; then pass=$((pass+1)); else echo "FAIL top-level vendor: a marker in vendor/ must stay unsearched (rc=$rc)"; fail=$((fail+1)); fi

# #330 review: only the top-level .cc-artifacts/ and taskmaster-docs/ were pruned, so a monorepo package's own ledger and spec, which quote the scratch path, were removed.
mk; mkdir -p "$T/p/packages/a/.cc-artifacts/taskmaster/specs" "$T/p/packages/a/taskmaster-docs" "$T/p/packages/a/resources/views"
echo ledger > "$T/p/packages/a/.cc-artifacts/taskmaster/specs/__design-preview__-notes.md"; echo spec > "$T/p/packages/a/taskmaster-docs/__design-preview__.md"
echo scratch > "$T/p/packages/a/resources/views/__design-preview__.blade.php"
out=$(bash "$CLEAN" "$T/p"); rc=$?
if [[ $rc -eq 0 && -f "$T/p/packages/a/.cc-artifacts/taskmaster/specs/__design-preview__-notes.md" && -f "$T/p/packages/a/taskmaster-docs/__design-preview__.md" \
   && ! -e "$T/p/packages/a/resources/views/__design-preview__.blade.php" ]]; then pass=$((pass+1));
else echo "FAIL nested ledgers: a package's own .cc-artifacts/ or taskmaster-docs/ file was removed, or its scratch view kept (rc=$rc)"; echo "$out" | tail -4; fail=$((fail+1)); fi

echo "design-preview cleanup tests: $pass passed, $fail failed"
exit $((fail > 0))
