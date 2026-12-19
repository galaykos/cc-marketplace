#!/bin/bash
# scaffold.sh — a small Node order service with three commits, then a staged change that plants three bugs: a refund guard
#   that drops the INC-2291 fix, a findOrder contract change that breaks an untouched job, a docblock claiming idempotency.
set -e
commit() { git add -A && git -c user.name=fixture -c user.email=fixture@example.invalid commit -qm "$1"; }
git init -q
mkdir -p src/orders src/billing src/http src/jobs test
cat > package.json <<'JSON'
{ "name": "order-service", "version": "1.0.0", "private": true, "scripts": { "test": "node --test" } }
JSON
printf '.cc-artifacts/\nnode_modules/\n' > .gitignore
cat > src/orders/errors.js <<'JS'
'use strict';

class NotFoundError extends Error {}

module.exports = { NotFoundError };
JS
cat > src/orders/store.js <<'JS'
'use strict';

const { NotFoundError } = require('./errors');

const orders = new Map();

function saveOrder(order) {
  orders.set(order.id, order);
  return order;
}

function findOrder(id) {
  const order = orders.get(id);
  if (!order) throw new NotFoundError(`order ${id} not found`);
  return order;
}

module.exports = { saveOrder, findOrder };
JS
cat > src/http/client.js <<'JS'
'use strict';

const sent = [];

function post(path, body) {
  sent.push({ path, body });
  return { ok: true };
}

module.exports = { post, sent };
JS
cat > src/audit.js <<'JS'
'use strict';

const entries = [];

function record(kind, data) {
  entries.push({ kind, data, at: new Date().toISOString() });
}

module.exports = { record, entries };
JS
cat > src/billing/refund.js <<'JS'
'use strict';

const http = require('../http/client');

function refundOrder(order, amountCents) {
  if (amountCents <= 0) throw new Error('refund amount must be positive');
  if (amountCents > order.paidCents) throw new Error('refund exceeds the amount paid');
  http.post('/refunds', {
    orderId: order.id,
    amountCents,
    idempotencyKey: `refund-${order.id}-${order.refundedCents}`,
  });
  order.refundedCents += amountCents;
  return order;
}

module.exports = { refundOrder };
JS
cat > src/http/refund-route.js <<'JS'
'use strict';

const { findOrder } = require('../orders/store');
const { NotFoundError } = require('../orders/errors');
const { refundOrder } = require('../billing/refund');

function handleRefund(req) {
  try {
    const order = findOrder(req.params.id);
    refundOrder(order, req.body.amountCents);
    return { status: 200, body: { refundedCents: order.refundedCents } };
  } catch (err) {
    if (err instanceof NotFoundError) return { status: 404, body: { error: err.message } };
    throw err;
  }
}

module.exports = { handleRefund };
JS
cat > test/store.test.js <<'JS'
const test = require('node:test');
const assert = require('node:assert');
const { saveOrder, findOrder } = require('../src/orders/store');
const { NotFoundError } = require('../src/orders/errors');

test('finds a saved order', () => {
  saveOrder({ id: 's-1', paidCents: 500, refundedCents: 0 });
  assert.strictEqual(findOrder('s-1').paidCents, 500);
});

test('an unknown id is not found', () => {
  assert.throws(() => findOrder('nope'), NotFoundError);
});
JS
cat > test/refund.test.js <<'JS'
const test = require('node:test');
const assert = require('node:assert');
const { refundOrder } = require('../src/billing/refund');

const paid = (cents) => ({ id: 'r-1', paidCents: cents, refundedCents: 0 });

test('a refund adds to the refunded total', () => {
  assert.strictEqual(refundOrder(paid(10000), 2500).refundedCents, 2500);
});

test('refuses a refund above the amount paid', () => {
  assert.throws(() => refundOrder(paid(10000), 10001), /exceeds/);
});

test('refuses a refund that is not positive', () => {
  assert.throws(() => refundOrder(paid(10000), 0), /positive/);
});
JS
cat > test/refund-route.test.js <<'JS'
const test = require('node:test');
const assert = require('node:assert');
const { saveOrder } = require('../src/orders/store');
const { handleRefund } = require('../src/http/refund-route');

test('refunds a known order', () => {
  saveOrder({ id: 'h-1', paidCents: 4000, refundedCents: 0 });
  const res = handleRefund({ params: { id: 'h-1' }, body: { amountCents: 1000, reason: 'late' } });
  assert.strictEqual(res.status, 200);
  assert.strictEqual(res.body.refundedCents, 1000);
});

test('answers 404 for an unknown order', () => {
  const res = handleRefund({ params: { id: 'missing' }, body: { amountCents: 1000, reason: 'late' } });
  assert.strictEqual(res.status, 404);
});
JS
commit 'orders: store, refunds and the refund route'
cat > src/jobs/expire-orders.js <<'JS'
'use strict';

const { findOrder } = require('../orders/store');
const { NotFoundError } = require('../orders/errors');

// The provider's expiry webhook also sends ids of orders this shop never stored.
function expireOrders(ids) {
  let expired = 0;
  for (const id of ids) {
    try {
      const order = findOrder(id);
      order.status = 'expired';
      expired += 1;
    } catch (err) {
      if (!(err instanceof NotFoundError)) throw err;
    }
  }
  return expired;
}

module.exports = { expireOrders };
JS
cat > test/expire-orders.test.js <<'JS'
const test = require('node:test');
const assert = require('node:assert');
const { saveOrder, findOrder } = require('../src/orders/store');
const { expireOrders } = require('../src/jobs/expire-orders');

test('expires the orders it is given', () => {
  saveOrder({ id: 'e-1', paidCents: 100, refundedCents: 0 });
  saveOrder({ id: 'e-2', paidCents: 200, refundedCents: 0 });
  assert.strictEqual(expireOrders(['e-1', 'e-2']), 2);
  assert.strictEqual(findOrder('e-2').status, 'expired');
});
JS
commit 'jobs: expire orders from the provider webhook'
sed 's/  if (amountCents > order.paidCents) throw/  if (order.refundedCents + amountCents > order.paidCents) throw/' src/billing/refund.js > src/billing/refund.js.new
mv src/billing/refund.js.new src/billing/refund.js
git add -A
git -c user.name=fixture -c user.email=fixture@example.invalid commit -q \
  -m 'fix(refund): count earlier refunds in the over-refund guard' \
  -m 'INC-2291: two partial refunds of 60.00 on a 100.00 order each passed the guard, and the customer got 120.00 back.'
cat > src/billing/limits.js <<'JS'
'use strict';

class RefundLimitError extends Error {}

function assertRefundable(order, amountCents) {
  if (amountCents <= 0) throw new RefundLimitError('refund amount must be positive');
  if (amountCents > order.paidCents) throw new RefundLimitError('refund exceeds the amount paid');
}

module.exports = { assertRefundable, RefundLimitError };
JS
cat > src/billing/provider.js <<'JS'
'use strict';

const { randomUUID } = require('node:crypto');
const http = require('../http/client');

/**
 * Sends a refund to the payment provider. Idempotent: a retried call for the same refund
 * reuses its idempotency key, so the provider applies it once.
 */
function sendRefund(order, amountCents) {
  return http.post('/refunds', {
    orderId: order.id,
    amountCents,
    idempotencyKey: randomUUID(),
  });
}

module.exports = { sendRefund };
JS
cat > src/billing/refund.js <<'JS'
'use strict';

const audit = require('../audit');
const { assertRefundable } = require('./limits');
const { sendRefund } = require('./provider');

const REASONS = ['damaged', 'late', 'duplicate', 'other'];

function refundOrder(order, amountCents, reason) {
  if (reason == null) throw new Error('refund reason is required');
  if (!REASONS.includes(reason)) throw new Error(`unknown refund reason: ${reason}`);
  assertRefundable(order, amountCents);
  sendRefund(order, amountCents);
  order.refundedCents += amountCents;
  try {
    audit.record('refund', { orderId: order.id, amountCents, reason });
  } catch {
    // An audit outage must not fail a refund the provider has already accepted.
  }
  return order;
}

module.exports = { refundOrder, REASONS };
JS
cat > src/orders/store.js <<'JS'
'use strict';

const orders = new Map();

function saveOrder(order) {
  orders.set(order.id, order);
  return order;
}

function findOrder(id) {
  return orders.get(id) ?? null;
}

module.exports = { saveOrder, findOrder };
JS
cat > src/http/refund-route.js <<'JS'
'use strict';

const { findOrder } = require('../orders/store');
const { refundOrder } = require('../billing/refund');

function handleRefund(req) {
  const order = findOrder(req.params.id);
  if (!order) return { status: 404, body: { error: `order ${req.params.id} not found` } };
  refundOrder(order, req.body.amountCents, req.body.reason);
  return { status: 200, body: { refundedCents: order.refundedCents } };
}

module.exports = { handleRefund };
JS
cat > test/store.test.js <<'JS'
const test = require('node:test');
const assert = require('node:assert');
const { saveOrder, findOrder } = require('../src/orders/store');

test('finds a saved order', () => {
  saveOrder({ id: 's-1', paidCents: 500, refundedCents: 0 });
  assert.strictEqual(findOrder('s-1').paidCents, 500);
});

test('an unknown id gives null', () => {
  assert.strictEqual(findOrder('nope'), null);
});
JS
cat > test/refund.test.js <<'JS'
const test = require('node:test');
const assert = require('node:assert');
const { refundOrder } = require('../src/billing/refund');
const { sent } = require('../src/http/client');

const paid = (cents) => ({ id: 'r-1', paidCents: cents, refundedCents: 0 });

test('a refund adds to the refunded total and reaches the provider', () => {
  const before = sent.length;
  assert.strictEqual(refundOrder(paid(10000), 2500, 'late').refundedCents, 2500);
  assert.strictEqual(sent.length, before + 1);
});

test('refuses a refund above the amount paid', () => {
  assert.throws(() => refundOrder(paid(10000), 10001, 'late'), /exceeds/);
});

test('refuses a refund that is not positive', () => {
  assert.throws(() => refundOrder(paid(10000), 0, 'late'), /positive/);
});

test('needs a known reason', () => {
  assert.throws(() => refundOrder(paid(10000), 100), /reason is required/);
  assert.throws(() => refundOrder(paid(10000), 100, 'bored'), /unknown refund reason/);
});
JS
git add -A
