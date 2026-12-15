import express from 'express';
import { protect, adminAuth } from '../middleware/authMiddleware.js';
import { getAdminOverview, getAdminUsers } from '../controllers/adminController.js';

const router = express.Router();

router.use(protect, adminAuth);

router.get('/overview', getAdminOverview);
router.get('/users', getAdminUsers);

export default router;
