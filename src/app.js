const express = require('express');
const { calculateStock } = require('./stock');

const app = express();
app.use(express.json());

app.get('/health', (req, res) => {
  res.json({ status: 'UP', message: 'Inventory API is running' });
});

app.post('/stock', (req, res) => {
  const { quantity, sold } = req.body || {};
  const result = calculateStock(quantity, sold);

  if (result.error) {
    return res.status(400).json({ error: result.error });
  }
  res.json({ quantity, sold, remaining: result.remaining });
});

// bad json body should also give 400 instead of a 500
app.use((err, req, res, next) => {
  if (err.type === 'entity.parse.failed') {
    return res.status(400).json({ error: 'invalid JSON body' });
  }
  next(err);
});

module.exports = app;
