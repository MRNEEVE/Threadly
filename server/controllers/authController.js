import User from '../models/User.js';
import Business from '../models/Business.js';
import Product from '../models/Product.js';
import Sale from '../models/Sale.js';
import Customer from '../models/Customer.js';
import Expense from '../models/Expense.js';
import Notification from '../models/Notification.js';
import SecurityAlert from '../models/SecurityAlert.js';
import jwt from 'jsonwebtoken';
import { send2FACode, sendPasswordResetCode, isEmailConfigured } from '../services/emailService.js';
import { getJwtSecret } from '../utils/jwt.js';
import { validateOptionalPakistaniPhone } from '../utils/phoneValidation.js';
import { isAdminUser } from '../middleware/authMiddleware.js';
import { recordFailedLoginAttempt, clearFailedLoginAttempts } from '../services/anomalyService.js';

const generateToken = (id) => {
  return jwt.sign({ id }, getJwtSecret(), {
    expiresIn: '30d',
  });
};

// @desc    Register a new user
// @route   POST /api/auth/register
// @access  Public
export const registerUser = async (req, res) => {
  let { name, email, password } = req.body;

  try {
    if (!name || !email || !password) {
      return res.status(400).json({ message: 'Please provide name, email and password' });
    }

    name = name.trim();
    email = email.trim().toLowerCase();

    const userExists = await User.findOne({ email });

    if (userExists) {
      return res.status(400).json({ message: 'An account with this email already exists' });
    }

    const user = await User.create({
      name,
      email,
      password,
      lastLogin: new Date(),
    });

    if (user) {
      res.status(201).json({
        _id: user._id,
        name: user.name,
        email: user.email,
        subscriptionTier: user.subscriptionTier,
        role: user.role || 'user',
        isAdmin: isAdminUser(user),
        token: generateToken(user._id),
      });
    } else {
      res.status(400).json({ message: 'Invalid user data' });
    }
  } catch (error) {
    res.status(400).json({ message: error.message });
  }
};

// @desc    Auth user & get token
// @route   POST /api/auth/login
// @access  Public
export const authUser = async (req, res) => {
  let { email, password } = req.body;

  try {
    if (!email || !password) {
      return res.status(400).json({ message: 'Please provide both email and password' });
    }

    email = email.trim().toLowerCase();

    const user = await User.findOne({ email });

    if (user && (await user.matchPassword(password))) {
      if (user.isSuspended && !isAdminUser(user)) {
        return res.status(403).json({
          message: 'Your account has been temporarily suspended due to suspicious activity. Contact support.',
          code: 'ACCOUNT_SUSPENDED',
          reason: user.suspendedReason || '',
        });
      }

      clearFailedLoginAttempts(email);

      // Check if 2FA is enabled
      if (user.twoFactorEnabled) {
        const code = Math.floor(100000 + Math.random() * 900000).toString();
        user.twoFactorCode = code;
        user.twoFactorCodeExpires = new Date(Date.now() + 10 * 60 * 1000); // 10 minutes
        await user.save();

        console.log(`[2FA Security] Login verification code for ${user.email}: ${code}`);

        // Dispatch real email if SMTP is configured in .env
        const emailResult = await send2FACode(user.email, code, user.name);

        const tempToken = jwt.sign(
          { id: user._id, purpose: '2fa_login' },
          getJwtSecret(),
          { expiresIn: '10m' }
        );

        const isProduction = process.env.NODE_ENV === 'production';

        return res.json({
          requires2FA: true,
          email: user.email,
          tempToken,
          ...(isProduction ? {} : { devCode: code }),
          emailSent: emailResult.sent,
          isEmailConfigured: isEmailConfigured(),
          message: emailResult.sent
            ? `A 6-digit verification code has been sent to your email (${user.email}).`
            : isProduction
            ? 'Two-factor verification required, but email delivery is unavailable.'
            : 'Two-factor verification required. Email service is running in local/demo mode (code displayed on screen).',
        });
      }

      user.lastLogin = new Date();
      await user.save();

      res.json({
        _id: user._id,
        name: user.name,
        email: user.email,
        phone: user.phone || '',
        avatar: user.avatar || '',
        twoFactorEnabled: user.twoFactorEnabled || false,
        notificationPreferences: user.notificationPreferences,
        appearance: user.appearance,
        language: user.language || 'English',
        subscriptionTier: user.subscriptionTier,
        role: user.role || 'user',
        isAdmin: isAdminUser(user),
        token: generateToken(user._id),
      });
    } else {
      await recordFailedLoginAttempt(email, user);
      res.status(401).json({ message: 'Invalid email or password. Please verify your credentials.' });
    }
  } catch (error) {
    res.status(401).json({ message: error.message });
  }
};

// @desc    Verify 2FA Code
// @route   POST /api/auth/verify-2fa
// @access  Public
export const verify2FA = async (req, res) => {
  const { email, code, tempToken } = req.body;

  try {
    if (!code) {
      return res.status(400).json({ message: 'Please enter the 6-digit verification code' });
    }

    let user;
    if (tempToken) {
      try {
        const decoded = jwt.verify(tempToken, getJwtSecret());
        user = await User.findById(decoded.id);
      } catch {
        return res.status(401).json({ message: '2FA session expired. Please log in again.' });
      }
    } else if (email) {
      user = await User.findOne({ email: email.trim().toLowerCase() });
    }

    if (!user) {
      return res.status(404).json({ message: 'User not found' });
    }

    if (user.isSuspended && !isAdminUser(user)) {
      return res.status(403).json({
        message: 'Your account has been temporarily suspended due to suspicious activity. Contact support.',
        code: 'ACCOUNT_SUSPENDED',
        reason: user.suspendedReason || '',
      });
    }

    const trimmedCode = code.toString().trim();
    const isCodeValid = Boolean(
      user.twoFactorCode &&
      user.twoFactorCode === trimmedCode &&
      user.twoFactorCodeExpires &&
      user.twoFactorCodeExpires > new Date()
    );

    if (!isCodeValid) {
      return res.status(400).json({ message: 'Invalid or expired 2FA code. Please try again.' });
    }

    // Clear one-time code & update lastLogin
    user.twoFactorCode = '';
    user.twoFactorCodeExpires = null;
    user.lastLogin = new Date();
    await user.save();

    res.json({
      _id: user._id,
      name: user.name,
      email: user.email,
      phone: user.phone || '',
      avatar: user.avatar || '',
      twoFactorEnabled: user.twoFactorEnabled || false,
      notificationPreferences: user.notificationPreferences,
      appearance: user.appearance,
      language: user.language || 'English',
      subscriptionTier: user.subscriptionTier,
      role: user.role || 'user',
      isAdmin: isAdminUser(user),
      token: generateToken(user._id),
    });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// @desc    Resend 2FA Code
// @route   POST /api/auth/resend-2fa
// @access  Public
export const resend2FACode = async (req, res) => {
  const { email, tempToken } = req.body;

  try {
    let user;
    if (tempToken) {
      try {
        const decoded = jwt.verify(tempToken, getJwtSecret());
        user = await User.findById(decoded.id);
      } catch {
        return res.status(401).json({ message: 'Session expired. Please log in again.' });
      }
    } else if (email) {
      user = await User.findOne({ email: email.trim().toLowerCase() });
    }

    if (!user) {
      return res.status(404).json({ message: 'User not found' });
    }

    if (user.isSuspended && !isAdminUser(user)) {
      return res.status(403).json({
        message: 'Your account has been temporarily suspended due to suspicious activity. Contact support.',
        code: 'ACCOUNT_SUSPENDED',
        reason: user.suspendedReason || '',
      });
    }

    const code = Math.floor(100000 + Math.random() * 900000).toString();
    user.twoFactorCode = code;
    user.twoFactorCodeExpires = new Date(Date.now() + 10 * 60 * 1000);
    await user.save();

    console.log(`[2FA Resent] Code generated for ${user.email}`);

    const emailResult = await send2FACode(user.email, code, user.name);
    const isProduction = process.env.NODE_ENV === 'production';

    res.json({
      success: true,
      ...(isProduction ? {} : { devCode: code }),
      emailSent: emailResult.sent,
      isEmailConfigured: isEmailConfigured(),
      message: emailResult.sent
        ? `A new 6-digit verification code has been sent to ${user.email}.`
        : isProduction
        ? 'A new verification code was generated, but email delivery is unavailable.'
        : 'A new verification code has been generated. (Email service in local/demo mode: code shown on screen).',
    });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// @desc    Request password reset code
// @route   POST /api/auth/forgot-password
// @access  Public
export const forgotPassword = async (req, res) => {
  let { email } = req.body;

  try {
    if (!email) {
      return res.status(400).json({ message: 'Please provide your registered email address' });
    }

    email = email.trim().toLowerCase();
    const user = await User.findOne({ email });

    if (!user) {
      return res.status(404).json({ message: 'No account found with this email address' });
    }

    const code = Math.floor(100000 + Math.random() * 900000).toString();
    user.resetPasswordCode = code;
    user.resetPasswordExpires = new Date(Date.now() + 15 * 60 * 1000); // 15 mins
    await user.save();

    console.log(`[Password Reset] Code for ${user.email}: ${code}`);

    const emailResult = await sendPasswordResetCode(user.email, code, user.name);

    res.json({
      success: true,
      email: user.email,
      emailSent: emailResult.sent,
      isEmailConfigured: isEmailConfigured(),
      message: emailResult.sent
        ? `A 6-digit password reset code has been sent to ${user.email}. Please check your inbox.`
        : `A 6-digit password reset code has been generated for ${user.email}. Email delivery is currently unavailable from this server; check server logs for the code.`,
    });
  } catch (error) {
    console.error('[forgotPassword Error]:', error);
    res.status(500).json({ message: error.message || 'Server error while requesting password reset' });
  }
};

// @desc    Reset password using reset code
// @route   POST /api/auth/reset-password
// @access  Public
export const resetPassword = async (req, res) => {
  let { email, code, newPassword } = req.body;

  try {
    if (!email || !code || !newPassword) {
      return res.status(400).json({ message: 'Please provide email, verification code, and new password' });
    }

    if (newPassword.length < 6) {
      return res.status(400).json({ message: 'Password must be at least 6 characters long' });
    }

    email = email.trim().toLowerCase();
    const user = await User.findOne({ email });

    if (!user) {
      return res.status(404).json({ message: 'User not found' });
    }

    if (user.isSuspended && !isAdminUser(user)) {
      return res.status(403).json({
        message: 'Your account has been temporarily suspended due to suspicious activity. Contact support.',
        code: 'ACCOUNT_SUSPENDED',
        reason: user.suspendedReason || '',
      });
    }

    const trimmedCode = code.toString().trim();
    const isCodeValid = Boolean(
      user.resetPasswordCode &&
      user.resetPasswordCode === trimmedCode &&
      user.resetPasswordExpires &&
      user.resetPasswordExpires > new Date()
    );

    if (!isCodeValid) {
      return res.status(400).json({ message: 'Invalid or expired verification code. Please request a new one.' });
    }

    user.password = newPassword;
    user.resetPasswordCode = '';
    user.resetPasswordExpires = null;
    await user.save();

    res.json({
      success: true,
      message: 'Password reset successfully! You can now sign in with your new password.',
    });
  } catch (error) {
    console.error('[resetPassword Error]:', error);
    res.status(500).json({ message: error.message || 'Server error while resetting password' });
  }
};

// @desc    Get user profile
// @route   GET /api/auth/profile
// @access  Private
export const getUserProfile = async (req, res) => {
  try {
    const user = await User.findById(req.user._id).select('-password');

    if (user) {
      const userObj = user.toObject();
      res.json({
        ...userObj,
        role: userObj.role || 'user',
        isAdmin: isAdminUser(userObj),
      });
    } else {
      res.status(404).json({ message: 'User not found' });
    }
  } catch (error) {
    res.status(404).json({ message: error.message });
  }
};

// @desc    Update user profile & settings
// @route   PUT /api/auth/profile
// @access  Private
export const updateUserProfile = async (req, res) => {
  try {
    const user = await User.findById(req.user._id);

    if (!user) {
      return res.status(404).json({ message: 'User not found' });
    }

    if (user.isSuspended && !isAdminUser(user)) {
      return res.status(403).json({
        message: 'Your account has been temporarily suspended due to suspicious activity. Contact support.',
        code: 'ACCOUNT_SUSPENDED',
        reason: user.suspendedReason || '',
      });
    }

    if (req.body.name) user.name = req.body.name;
    if (req.body.email && req.body.email !== user.email) {
      const emailExists = await User.findOne({ email: req.body.email });
      if (emailExists) {
        return res.status(400).json({ message: 'Email is already in use by another account' });
      }
      user.email = req.body.email;
    }
    if (req.body.phone !== undefined) {
      const trimmedPhone = String(req.body.phone).trim();
      const phoneError = validateOptionalPakistaniPhone(trimmedPhone);
      if (phoneError) {
        return res.status(400).json({ message: phoneError });
      }
      user.phone = trimmedPhone;
    }
    if (req.body.avatar !== undefined) user.avatar = req.body.avatar;
    if (req.body.twoFactorEnabled !== undefined) {
      user.twoFactorEnabled = req.body.twoFactorEnabled;
      if (!req.body.twoFactorEnabled) {
        user.twoFactorCode = '';
        user.twoFactorCodeExpires = null;
      }
    }
    if (req.body.notificationPreferences !== undefined) {
      user.notificationPreferences = {
        ...(user.notificationPreferences?.toObject ? user.notificationPreferences.toObject() : user.notificationPreferences),
        ...req.body.notificationPreferences,
      };
    }
    if (req.body.appearance !== undefined) {
      user.appearance = {
        ...(user.appearance?.toObject ? user.appearance.toObject() : user.appearance),
        ...req.body.appearance,
      };
    }
    if (req.body.language !== undefined) user.language = req.body.language;

    // Handle password change
    if (req.body.newPassword) {
      if (!req.body.currentPassword) {
        return res.status(400).json({ message: 'Current password is required to change password' });
      }
      const isMatch = await user.matchPassword(req.body.currentPassword);
      if (!isMatch) {
        return res.status(400).json({ message: 'Current password does not match' });
      }
      if (req.body.newPassword.length < 6) {
        return res.status(400).json({ message: 'New password must be at least 6 characters' });
      }
      user.password = req.body.newPassword;
    }

    const updatedUser = await user.save();

    res.json({
      _id: updatedUser._id,
      name: updatedUser.name,
      email: updatedUser.email,
      phone: updatedUser.phone || '',
      avatar: updatedUser.avatar || '',
      twoFactorEnabled: updatedUser.twoFactorEnabled || false,
      notificationPreferences: updatedUser.notificationPreferences,
      appearance: updatedUser.appearance,
      language: updatedUser.language || 'English',
      subscriptionTier: updatedUser.subscriptionTier,
      role: updatedUser.role || 'user',
      isAdmin: isAdminUser(updatedUser),
      token: generateToken(updatedUser._id),
      message: req.body.newPassword ? 'Password updated successfully' : 'Profile updated successfully',
    });
  } catch (error) {
    res.status(400).json({ message: error.message });
  }
};

// @desc    Delete user account and all data
// @route   DELETE /api/auth/profile
// @access  Private
export const deleteUserProfile = async (req, res) => {
  try {
    const user = await User.findById(req.user._id);
    if (!user) {
      return res.status(404).json({ message: 'User not found' });
    }

    if (user.isSuspended && !isAdminUser(user)) {
      return res.status(403).json({
        message: 'Your account has been temporarily suspended due to suspicious activity. Contact support.',
        code: 'ACCOUNT_SUSPENDED',
        reason: user.suspendedReason || '',
      });
    }

    await Promise.all([
      User.findByIdAndDelete(req.user._id),
      Business.deleteMany({ user: req.user._id }),
      Product.deleteMany({ user: req.user._id }),
      Sale.deleteMany({ user: req.user._id }),
      Customer.deleteMany({ user: req.user._id }),
      Expense.deleteMany({ user: req.user._id }),
      Notification.deleteMany({ user: req.user._id }),
      SecurityAlert.deleteMany({ user: req.user._id }),
    ]);

    res.json({ message: 'Account and all data successfully deleted' });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};
