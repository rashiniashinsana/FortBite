const cors = require('cors');
const express = require('express');
require('dotenv').config();

const authRoutes = require('./routes/auth');
const cafesRoutes = require('./routes/cafes');
const ordersRoutes = require('./routes/orders');
const vendorRoutes = require('./routes/vendor');

const app = express();
const PORT = Number(process.env.PORT || 3000);

app.use(cors());
app.use(express.json());

app.get('/api/v1/health', (req, res) => {
  res.status(200).json({ status: 'ok', service: 'FortBite API' });
});

app.use('/api/v1/auth', authRoutes);
app.use('/api/v1/cafes', cafesRoutes);
app.use('/api/v1/orders', ordersRoutes);
app.use('/api/v1/vendor', vendorRoutes);

app.use((req, res) => {
  res.status(404).json({ message: `Route ${req.method} ${req.originalUrl} not found.` });
});

app.use((err, req, res, _next) => {
  const statusCode = err.statusCode || 500;
  res.status(statusCode).json({
    message: err.message || 'Internal server error.',
  });
});

app.listen(PORT, '0.0.0.0', () => {
  console.log(`FortBite API listening on http://0.0.0.0:${PORT}`);
});
