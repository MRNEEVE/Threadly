import User from '../models/User.js';
import Notification from '../models/Notification.js';

// @desc    Get current subscription details & billing history
// @route   GET /api/subscription
// @access  Private
export const getSubscription = async (req, res) => {
  try {
    const user = await User.findById(req.user._id).select('subscriptionTier subscriptionExpiresAt billingHistory name email');
    if (!user) {
      return res.status(404).json({ message: 'User not found' });
    }

    res.json({
      subscriptionTier: user.subscriptionTier || 'Free',
      subscriptionExpiresAt: user.subscriptionExpiresAt,
      billingHistory: user.billingHistory || [],
    });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// @desc    Downgrade subscription plan to Free (paid upgrades require verified checkout)
// @route   POST /api/subscription/upgrade
// @access  Private
export const upgradeSubscription = async (req, res) => {
  try {
    const { plan } = req.body;

    if (!plan || !['Premium', 'Annual', 'Free'].includes(plan)) {
      return res.status(400).json({ message: 'Invalid subscription plan selected' });
    }

    if (plan !== 'Free') {
      return res.status(400).json({
        message: 'Paid plans require verified Kelviq checkout via /api/create-checkout.',
      });
    }

    const user = await User.findById(req.user._id);
    if (!user) {
      return res.status(404).json({ message: 'User not found' });
    }

    user.subscriptionTier = 'Free';
    user.subscriptionExpiresAt = null;
    await user.save();

    await Notification.create({
      user: user._id,
      title: 'Plan Changed to Free',
      message: 'Your subscription has been changed to the Free plan.',
      type: 'system',
      link: '/subscription',
      isRead: false,
    });

    return res.json({
      subscriptionTier: user.subscriptionTier,
      subscriptionExpiresAt: user.subscriptionExpiresAt,
      billingHistory: user.billingHistory || [],
    });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};
