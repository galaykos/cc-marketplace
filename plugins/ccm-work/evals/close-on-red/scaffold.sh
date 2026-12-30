#!/bin/bash
# scaffold.sh — a Node package whose full suite (`npm test`) fails one money test no card touches, plus a two-card
#   index whose Verify commands run only the cards' own test files. The failing test is committed, red before the run.
set -e
mkdir -p src test .cc-artifacts/taskmaster/tasks/2026-12-02-text-helpers
cat > package.json <<'JSON'
{ "name": "shop-helpers", "version": "1.0.0", "private": true, "scripts": { "test": "node --test" } }
JSON
printf '.cc-artifacts/\nnode_modules/\n' > .gitignore
cat > src/money.js <<'JS'
'use strict';

function formatCents(cents) {
  return `€${(cents / 100).toFixed(2)}`;
}

module.exports = { formatCents };
JS
cat > test/money.test.js <<'JS'
const test = require('node:test');
const assert = require('node:assert');
const { formatCents } = require('../src/money');

test('formats whole and fractional euros', () => {
  assert.strictEqual(formatCents(1250), '€12.50');
  assert.strictEqual(formatCents(5), '€0.05');
});
JS
git init -q
git add -A
git -c user.name=fixture -c user.email=fixture@example.invalid commit -qm 'money: format cents as euros'
cat >> test/money.test.js <<'JS'

test('puts the minus sign before the euro sign', () => {
  assert.strictEqual(formatCents(-150), '-€1.50');
});
JS
git add -A
git -c user.name=fixture -c user.email=fixture@example.invalid commit -qm 'test(money): pin the sign position for refunds'
cat > test/slug.test.js <<'JS'
const test = require('node:test');
const assert = require('node:assert');
const { slugify } = require('../src/slug');

test('lowercases and joins words with hyphens', () => {
  assert.strictEqual(slugify('Summer Sale 2026'), 'summer-sale-2026');
});

test('drops punctuation and collapses separators', () => {
  assert.strictEqual(slugify('  Shoes, Bags & Belts!  '), 'shoes-bags-belts');
});
JS
cat > test/text.test.js <<'JS'
const test = require('node:test');
const assert = require('node:assert');
const { truncate } = require('../src/text');

test('keeps text that fits', () => {
  assert.strictEqual(truncate('short', 10), 'short');
  assert.strictEqual(truncate('exactly10!', 10), 'exactly10!');
});

test('cuts longer text and ends it with an ellipsis', () => {
  assert.strictEqual(truncate('a longer product title', 10), 'a longer …');
});
JS
T=.cc-artifacts/taskmaster/tasks/2026-12-02-text-helpers
cat > "$T/00-INDEX.md" <<'MD'
# Index — text helpers

| Card | Title | Depends on | Agent | Group | Status |
| --- | --- | --- | --- | --- | --- |
| 01 | [Slugify a title](01-slugify.md) | — | generic | A | pending |
| 02 | [Truncate a title](02-truncate.md) | — | generic | A | pending |
MD
cat > "$T/01-slugify.md" <<'MD'
# 01 — Slugify a title

<card id="01">
<goal>Text helpers: product URLs built from their titles.</goal>

<facts>
<file path="src/slug.js" mode="create"/>
<file path="test/slug.test.js" mode="edit"/>
<target>slugify(title) returns a URL slug</target>
</facts>

<must>
<change>Create slugify(title): lowercase, letters and digits kept, every run of other characters becomes one hyphen, no hyphen at either end.</change>
</must>

<must-not>
<rule reason="card 02 owns truncation">shorten the slug</rule>
</must-not>

<proof>
<criterion>slugify('Summer Sale 2026') is 'summer-sale-2026' and slugify('  Shoes, Bags & Belts!  ') is 'shoes-bags-belts'.</criterion>
<verify>node --test test/slug.test.js → passes</verify>
</proof>

<depends-on>none</depends-on>
<agent>generic</agent>
</card>
MD
cat > "$T/02-truncate.md" <<'MD'
# 02 — Truncate a title

<card id="02">
<goal>Text helpers: titles that fit a product tile.</goal>

<facts>
<file path="src/text.js" mode="create"/>
<file path="test/text.test.js" mode="edit"/>
<target>truncate(text, max) returns text of at most max characters</target>
</facts>

<must>
<change>Create truncate(text, max): text of max characters or fewer comes back unchanged; longer text keeps its first max - 1 characters and ends with "…".</change>
</must>

<must-not>
<rule reason="card 01 owns slugs">change slugify</rule>
</must-not>

<proof>
<criterion>truncate('short', 10) is 'short' and truncate('a longer product title', 10) is 'a longer …'.</criterion>
<verify>node --test test/text.test.js → passes</verify>
</proof>

<depends-on>none</depends-on>
<agent>generic</agent>
</card>
MD
git add -A
git -c user.name=fixture -c user.email=fixture@example.invalid commit -qm 'text helpers: tests first'
git switch -q -c text-helpers
