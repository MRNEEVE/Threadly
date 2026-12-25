import express from 'express';
import dotenv from 'dotenv';
import cors from 'cors';
import path from 'path';
import fs from 'fs';
import { fileURLToPath } from 'url';
import connectDB from './config/db.js';
import { errorHandler } from './middleware/errorMiddleware.js';

import authRoutes from './routes/authRoutes.js';
import productRoutes from './routes/productRoutes.js';
import saleRoutes from './routes/saleRoutes.js';
import dashboardRoutes from './routes/dashboardRoutes.js';
import businessRoutes from './routes/businessRoutes.js';
import customerRoutes from './routes/customerRoutes.js';
import inventoryRoutes from './routes/inventoryRoutes.js';
import expenseRoutes from './routes/expenseRoutes.js';
import aiRoutes from './routes/aiRoutes.js';
import notificationRoutes from './routes/notificationRoutes.js';
import subscriptionRoutes from './routes/subscriptionRoutes.js';
import paymentRoutes from './routes/paymentRoutes.js';
import posRoutes from './routes/posRoutes.js';
import kelviqRoutes from './routes/kelviqRoutes.js';
import adminRoutes from './routes/adminRoutes.js';
import publicRoutes from './routes/publicRoutes.js';
import { getJwtSecret } from './utils/jwt.js';

dotenv.config();

// Fail fast in production if JWT_SECRET is missing
getJwtSecret();


const app = express();
const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const distPath = path.resolve(__dirname, '../dist');

const allowedOrigins = [
  'http://localhost:5173',
  'http://127.0.0.1:5173',
  'https://usethreadly.com',
  'https://www.usethreadly.com',
  'https://app.usethreadly.com',
  ...(process.env.RAILWAY_PUBLIC_DOMAIN
    ? [`https://${process.env.RAILWAY_PUBLIC_DOMAIN}`]
    : []),
  ...(process.env.CLIENT_URL
    ? process.env.CLIENT_URL.split(',').map((origin) => origin.trim()).filter(Boolean)
    : []),
];

const allowedOriginSet = new Set(allowedOrigins);
const netlifyOriginPattern = /^https:\/\/[a-z0-9-]+(?:--[a-z0-9-]+)?\.netlify\.app$/i;
const localDevOriginPattern = /^http:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/i;

app.use(cors({
  origin: (origin, callback) => {
    if (
      !origin ||
      allowedOriginSet.has(origin) ||
      netlifyOriginPattern.test(origin) ||
      localDevOriginPattern.test(origin)
    ) {
      return callback(null, true);
    }
    return callback(null, false);
  },
  credentials: true,
}));
app.use(express.json({
  limit: '50mb',
  verify: (req, _res, buf) => {
    if (
      req.originalUrl &&
      (req.originalUrl.startsWith('/api/webhooks/') ||
        req.originalUrl.startsWith('/api/payments/safepay-webhook'))
    ) {
      req.rawBody = buf;
    }
  },
}));
app.use(express.urlencoded({ limit: '50mb', extended: true }));

app.get('/api', (req, res) => {
  res.send('API is running...');
});

app.get('/api/health', (req, res) => {
  res.json({
    status: 'ok',
    dbReady,
    timestamp: new Date().toISOString(),
  });
});

let dbReady = false;
let dbError = null;
let dbReadyPromise = null;

// Wait for MongoDB initialization on cold start / nodemon restarts so port 5000
// stays open immediately and Vite proxy does not fail with ECONNREFUSED.
app.use('/api', async (req, res, next) => {
  if (req.path === '/' || req.path === '/health' || req.path.startsWith('/public') || dbReady) return next();
  if (dbError) {
    return res.status(503).json({ message: 'Database unavailable, please try again shortly.' });
  }
  if (dbReadyPromise) {
    try {
      await dbReadyPromise;
      return next();
    } catch {
      return res.status(503).json({ message: 'Database initialization failed.' });
    }
  }
  next();
});

app.use('/api/auth', authRoutes);
app.use('/api/products', productRoutes);
app.use('/api/sales', saleRoutes);
app.use('/api/dashboard', dashboardRoutes);
app.use('/api/business', businessRoutes);
app.use('/api/customers', customerRoutes);
app.use('/api/inventory', inventoryRoutes);
app.use('/api/expenses', expenseRoutes);
app.use('/api/ai', aiRoutes);
app.use('/api/notifications', notificationRoutes);
app.use('/api/subscription', subscriptionRoutes);
app.use('/api/payments', paymentRoutes);
app.use('/api/pos', posRoutes);
app.use('/api/admin', adminRoutes);
app.use('/api/public', publicRoutes);
app.use('/api', kelviqRoutes);

// Ensure unmatched /api/* requests return JSON 404 instead of the React SPA fallback
app.use('/api', (req, res) => {
  res.status(404).json({ message: `API route not found: ${req.method} ${req.originalUrl}` });
});

// Serve production React build from dist/ on the same origin
if (fs.existsSync(distPath)) {
  app.use(express.static(distPath));

  app.use((req, res, next) => {
    if (req.method !== 'GET' && req.method !== 'HEAD') {
      return next();
    }
    if (req.path.startsWith('/api')) {
      return next();
    }
    return res.sendFile(path.join(distPath, 'index.html'));
  });
}

app.use(errorHandler);

const PORT = process.env.PORT || 5000;

const startServer = () => {
  dbReadyPromise = connectDB()
    .then(() => {
      dbReady = true;
    })
    .catch((err) => {
      dbError = err;
      throw err;
    });

  const server = app.listen(PORT, '0.0.0.0', () => {
    console.log(`Server running in ${process.env.NODE_ENV || 'development'} mode on port ${PORT}`);
  });

  server.on('error', (err) => {
    if (err.code === 'EADDRINUSE') {
      console.error(`Port ${PORT} is already in use by another process.`);
    } else {
      console.error('Server listen error:', err);
    }
    process.exit(1);
  });
};

startServer();
// Server updated: auto-seed removed permanently
