import express from 'express';
import { protect } from '../middleware/authMiddleware.js';
import { createKelviqCheckout, kelviqWebhook } from '../controllers/kelviqController.js';

const router = express.Router();

router.post('/create-checkout', protect, createKelviqCheckout);
router.post('/webhooks/kelviq', kelviqWebhook);

export default router;
