import express from 'express';
import { protect, adminAuth } from '../middleware/authMiddleware.js';
import {
  getAdminOverview,
  getAdminUsers,
  getAdminAlerts,
  updateAdminAlertStatus,
  toggleUserSuspension,
} from '../controllers/adminController.js';

const router = express.Router();

router.use(protect, adminAuth);

router.get('/overview', getAdminOverview);
router.get('/users', getAdminUsers);
router.get('/alerts', getAdminAlerts);
router.patch('/alerts/:id', updateAdminAlertStatus);
router.patch('/users/:id/suspend', toggleUserSuspension);

export default router;
