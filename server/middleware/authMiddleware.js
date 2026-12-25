import jwt from 'jsonwebtoken';
import User from '../models/User.js';
import { getJwtSecret } from '../utils/jwt.js';

export const isAdminUser = (user) => {
  if (!user) return false;
  if (user.role === 'admin') return true;
  const adminEmailsRaw = [process.env.ADMIN_EMAILS, process.env.ADMIN_EMAIL]
    .filter(Boolean)
    .join(',');
  if (!adminEmailsRaw.trim()) return false;
  const adminEmails = adminEmailsRaw
    .split(',')
    .map((e) => e.trim().toLowerCase())
    .filter(Boolean);
  return adminEmails.includes(String(user.email || '').trim().toLowerCase());
};

export const protect = async (req, res, next) => {
  let token;

  if (
    req.headers.authorization &&
    req.headers.authorization.startsWith('Bearer')
  ) {
    try {
      token = req.headers.authorization.split(' ')[1];

      const decoded = jwt.verify(token, getJwtSecret());

      req.user = await User.findById(decoded.id).select('-password');

      if (!req.user) {
        // User from token not found in DB (e.g. in-memory DB restart)
        return res.status(401).json({ message: 'User not found. Please login again.' });
      }

      if (req.user.isSuspended && !isAdminUser(req.user)) {
        return res.status(403).json({
          message: 'Your account has been temporarily suspended due to suspicious activity. Contact support.',
          code: 'ACCOUNT_SUSPENDED',
          reason: req.user.suspendedReason || '',
        });
      }

      // Throttled activity heartbeat for accurate active-user analytics
      const lastLoginMs = req.user.lastLogin ? new Date(req.user.lastLogin).getTime() : 0;
      if (!lastLoginMs || Date.now() - lastLoginMs > 15 * 60 * 1000) {
        User.updateOne({ _id: req.user._id }, { $set: { lastLogin: new Date() } }).catch(() => {});
      }

      return next();
    } catch (error) {
      console.error('Auth error:', error.message);
      return res.status(401).json({ message: 'Not authorized, token failed' });
    }
  }

  if (!token) {
    return res.status(401).json({ message: 'Not authorized, no token' });
  }
};

export const adminAuth = async (req, res, next) => {
  const verifyAdminRole = () => {
    if (!req.user) {
      return res.status(401).json({ message: 'Not authorized, no user session' });
    }
    if (!isAdminUser(req.user)) {
      return res.status(403).json({ message: 'Forbidden: Super Admin access required' });
    }
    return next();
  };

  if (req.user) {
    return verifyAdminRole();
  }

  return protect(req, res, verifyAdminRole);
};
