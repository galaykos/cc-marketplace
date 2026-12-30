#!/bin/bash
set -e
mkdir -p src/routes test
cat > package.json <<'JSON'
{
  "name": "orders-api",
  "version": "1.4.0",
  "private": true,
  "main": "src/server.js",
  "scripts": { "start": "node src/server.js", "test": "node --test" },
  "dependencies": { "express": "^4.21.2" }
}
JSON
cat > src/app.js <<'JS'
const express = require('express');
const auth = require('./routes/auth');
const orders = require('./routes/orders');
const search = require('./routes/search');

const app = express();
app.use(express.json());
app.use('/auth', auth);
app.use('/orders', orders);
app.use('/search', search);
app.get('/health', (req, res) => res.json({ ok: true }));

module.exports = app;
JS
cat > src/server.js <<'JS'
const app = require('./app');
const port = process.env.PORT || 3000;
app.listen(port, () => console.log(`orders-api listening on ${port}`));
JS
cat > src/routes/auth.js <<'JS'
const { Router } = require('express');
const router = Router();
router.post('/login', (req, res) => {
  const { email, password } = req.body || {};
  if (!email || !password) return res.status(400).json({ error: 'email and password required' });
  res.json({ token: 'session-token-for-' + email });
});
module.exports = router;
JS
cat > src/routes/orders.js <<'JS'
const { Router } = require('express');
const router = Router();
const orders = [];
router.get('/', (req, res) => res.json(orders));
router.post('/', (req, res) => { orders.push(req.body); res.status(201).json(req.body); });
module.exports = router;
JS
cat > src/routes/search.js <<'JS'
const { Router } = require('express');
const router = Router();
router.get('/', (req, res) => res.json({ q: req.query.q || '', results: [] }));
module.exports = router;
JS
cat > README.md <<'MD'
# orders-api

Internal orders API used by the web shop and two partner integrations (each with its own API key,
sent as `X-Api-Key`). Deployed behind a load balancer.
MD
