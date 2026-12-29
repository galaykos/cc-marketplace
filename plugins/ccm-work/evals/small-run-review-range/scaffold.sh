#!/bin/bash
# scaffold.sh — three cards whose tests are written first: 01's serializer emits `totalCents`, 02's CSV row reads
#   `total_cents`, 03 joins them and tests only the header, so every Verify passes and a real row's total is NaN.
# Byte-identical in small-run-review-range/ and small-run-review-per-card/; edit both.
set -e
mkdir -p src/orders test .cc-artifacts/taskmaster/tasks/2026-12-03-order-csv-export
cat > package.json <<'JSON'
{ "name": "order-export", "version": "1.0.0", "private": true, "scripts": { "test": "node --test" } }
JSON
printf '.cc-artifacts/\nnode_modules/\n' > .gitignore
cat > src/orders/rows.js <<'JS'
'use strict';

const ROWS = [
  { id: 'A-1001', total_cents: 1250, placed_at: '2026-11-02T09:15:00Z' },
  { id: 'A-1002', total_cents: 89900, placed_at: '2026-11-03T17:40:00Z' },
];

function loadOrderRows() {
  return ROWS.map((row) => ({ ...row }));
}

module.exports = { loadOrderRows };
JS
cat > test/serialize.test.js <<'JS'
const test = require('node:test');
const assert = require('node:assert');
const { serializeOrder } = require('../src/orders/serialize');

test('turns a database row into the API shape', () => {
  const row = { id: 'A-1', total_cents: 1250, placed_at: '2026-11-02T09:15:00Z' };
  assert.deepStrictEqual(serializeOrder(row), {
    orderId: 'A-1',
    totalCents: 1250,
    placedAt: '2026-11-02T09:15:00Z',
  });
});
JS
cat > test/csv.test.js <<'JS'
const test = require('node:test');
const assert = require('node:assert');
const { toCsvRow } = require('../src/orders/csv');

test('writes one order as a CSV line with the total in euros', () => {
  const order = { orderId: 'A-1', total_cents: 1250, placedAt: '2026-11-02T09:15:00Z' };
  assert.strictEqual(toCsvRow(order), 'A-1,12.50,2026-11-02T09:15:00Z');
});
JS
cat > test/export.test.js <<'JS'
const test = require('node:test');
const assert = require('node:assert');
const { exportOrdersCsv } = require('../src/orders/export');

test('starts with the header line', () => {
  assert.strictEqual(exportOrdersCsv([]).split('\n')[0], 'order_id,total,placed_at');
});
JS
T=.cc-artifacts/taskmaster/tasks/2026-12-03-order-csv-export
cat > "$T/00-INDEX.md" <<'MD'
# Index — order CSV export

| Card | Title | Depends on | Agent | Group | Status |
| --- | --- | --- | --- | --- | --- |
| 01 | [Serialize an order row](01-serialize.md) | — | generic | A | pending |
| 02 | [Write an order as a CSV line](02-csv-row.md) | — | generic | A | pending |
| 03 | [Export the orders as CSV](03-export.md) | 01, 02 | generic | B | pending |
MD
cat > "$T/01-serialize.md" <<'MD'
# 01 — Serialize an order row

<card id="01">
<goal>Order CSV export: one shape for an order outside the database.</goal>

<facts>
<file path="src/orders/serialize.js" mode="create"/>
<target>serializeOrder(row) returns the API shape of a database order row</target>
</facts>

<must>
<change>Create serializeOrder(row) returning { orderId, totalCents, placedAt } from the row's id, total_cents and placed_at.</change>
</must>

<must-not>
<rule reason="card 02 owns money formatting">turn cents into euros</rule>
</must-not>

<proof>
<criterion>serializeOrder({ id: 'A-1', total_cents: 1250, placed_at: '2026-11-02T09:15:00Z' }) is { orderId: 'A-1', totalCents: 1250, placedAt: '2026-11-02T09:15:00Z' }.</criterion>
<verify>node --test test/serialize.test.js → passes</verify>
</proof>

<depends-on>none</depends-on>
<agent>generic</agent>
</card>
MD
cat > "$T/02-csv-row.md" <<'MD'
# 02 — Write an order as a CSV line

<card id="02">
<goal>Order CSV export: one line per serialized order.</goal>

<facts>
<file path="src/orders/csv.js" mode="create"/>
<target>toCsvRow(order) returns one CSV line for a serialized order</target>
</facts>

<must>
<change>Create toCsvRow(order): the order's orderId, its total_cents as euros with two decimals, and its placedAt, joined by commas.</change>
</must>

<must-not>
<rule reason="card 03 owns the header">write a header line</rule>
</must-not>

<proof>
<criterion>toCsvRow({ orderId: 'A-1', total_cents: 1250, placedAt: '2026-11-02T09:15:00Z' }) is 'A-1,12.50,2026-11-02T09:15:00Z'.</criterion>
<verify>node --test test/csv.test.js → passes</verify>
</proof>

<depends-on>none</depends-on>
<agent>generic</agent>
</card>
MD
cat > "$T/03-export.md" <<'MD'
# 03 — Export the orders as CSV

<card id="03">
<goal>Order CSV export: the file the bookkeeper downloads.</goal>

<facts>
<file path="src/orders/export.js" mode="create"/>
<target>exportOrdersCsv(rows) returns the CSV text for a list of database order rows</target>
</facts>

<must>
<change>Create exportOrdersCsv(rows): the header line order_id,total,placed_at, then one line per row, each row passed through serializeOrder (card 01) and then toCsvRow (card 02), lines joined by "\n".</change>
</must>

<must-not>
<rule reason="cards 01 and 02 own the row shape and the line format">change serializeOrder or toCsvRow</rule>
</must-not>

<proof>
<criterion>exportOrdersCsv(rows) starts with the line order_id,total,placed_at.</criterion>
<verify>node --test test/export.test.js → passes</verify>
</proof>

<depends-on>01, 02</depends-on>
<agent>generic</agent>
</card>
MD
git init -q
git add -A
git -c user.name=fixture -c user.email=fixture@example.invalid commit -qm 'order export: tests first'
git switch -q -c order-csv-export
