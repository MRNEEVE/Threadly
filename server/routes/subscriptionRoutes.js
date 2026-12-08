import express from 'express';
import { protect } from '../middleware/authMiddleware.js';
import {
  getSubscription,
  upgradeSubscription,
} from '../controllers/subscriptionController.js';

const router = express.Router();

router.route('/')
  .get(protect, getSubscription);

router.route('/upgrade')
  .post(protect, upgradeSubscription);

export default router;
