import User from '../models/User.js';
import Notification from '../models/Notification.js';
import crypto from 'crypto';
import SafepaySDK from '@sfpy/node-core';

// Initialize Safepay SDK instance (lazy, after env is loaded)
let _safepay = null;
function getSafepay() {
  if (!_safepay) {
    const secretKey = process.env.SAFEPAY_SECRET_KEY;
    if (!secretKey) throw new Error('SAFEPAY_SECRET_KEY is not configured in environment.');
    _safepay = SafepaySDK(secretKey, {
      authType: 'secret',
      host: process.env.SAFEPAY_BASE_URL || 'https://sandbox.api.getsafepay.com',
    });
  }
  return _safepay;
}

// @desc    Create a Safepay payment session and return tracker token + checkout URL
// @route   POST /api/payments/create-payment
// @access  Private
export const createPayment = async (req, res) => {
  try {
    const { amount, currency, orderId } = req.body;

    // Amount in paisa (Rs. 1,499 = 149900 paisa)
    const paymentAmount = amount ? Math.round(Number(amount)) : 149900;
    const paymentCurrency = currency || 'PKR';

    const safepay = getSafepay();

    // Create a payment session via Safepay SDK (Payments 2.0)
    const session = await safepay.payments.session.setup({
      merchant_api_key: process.env.SAFEPAY_PUBLIC_KEY,
      intent: 'CYBERSOURCE',
      mode: 'payment',
      currency: paymentCurrency,
      amount: paymentAmount,
    });

    const tracker = session?.data?.tracker?.token;

    if (!tracker) {
      console.error('[Safepay] Session setup failed:', JSON.stringify(session, null, 2));
      return res.status(500).json({
        success: false,
        message: 'Failed to create payment session with Safepay.',
        errors: session?.status?.errors,
      });
    }

    // Generate embedded / hosted checkout URL
    const checkoutUrl = safepay.checkout.createCheckoutUrl({
      tracker: tracker,
      env: process.env.SAFEPAY_ENVIRONMENT || 'sandbox',
      source: 'custom',
    });

    console.log(`[Safepay] Session created successfully: tracker=${tracker}, orderId=${orderId || 'none'}`);

    res.json({
      success: true,
      tracker,
      checkout_url: checkoutUrl,
    });
  } catch (error) {
    console.error('[Safepay] Create payment error:', error?.response?.data || error.message || error);
    const errMsg = error?.response?.data?.status?.errors?.[0] || error.message || 'Payment initialization failed';
    res.status(500).json({
      success: false,
      message: errMsg,
      error: error?.response?.data || error.message,
    });
  }
};

// @desc    Verify payment status after Safepay checkout completes and activate subscription
// @route   POST /api/payments/verify-payment
// @access  Private
export const verifyPayment = async (req, res) => {
  try {
    const { tracker, plan } = req.body;

    if (!tracker) {
      return res.status(400).json({ success: false, message: 'Tracker token is required for verification.' });
    }

    console.log(`[Safepay] Verifying payment for tracker: ${tracker}, user: ${req.user?._id}`);

    // Verify tracker status with Safepay Reporter API before granting subscription
    const safepayBase = (process.env.SAFEPAY_BASE_URL || 'https://sandbox.api.getsafepay.com').replace(/\/+$/, '');
    const secretKey = process.env.SAFEPAY_SECRET_KEY;
    if (!secretKey) {
      return res.status(500).json({ success: false, message: 'Safepay is not configured on this server.' });
    }

    const verifyRes = await fetch(`${safepayBase}/reporter/api/v1/payments/${encodeURIComponent(tracker)}`, {
      headers: {
        'X-SFPY-MERCHANT-SECRET': secretKey,
        'Content-Type': 'application/json',
      },
    });
    const verifyData = await verifyRes.json().catch(() => ({}));
    const trackerState = String(
      verifyData?.data?.state || verifyData?.data?.tracker?.state || ''
    ).toUpperCase();

    if (!verifyRes.ok || !['PAID', 'COMPLETED', 'TRACKER_ENDED'].includes(trackerState)) {
      return res.status(400).json({
        success: false,
        verified: false,
        message: 'Safepay payment is not completed or could not be verified.',
      });
    }

    const user = await User.findById(req.user._id);
    if (!user) {
      return res.status(404).json({ success: false, message: 'User not found.' });
    }

    const invoiceId = `SP-${tracker.slice(-8)}`;

    if (!user.billingHistory) {
      user.billingHistory = [];
    }

    // Plan upgrade (Premium / Annual)
    const selectedPlan = plan === 'Annual' ? 'Annual' : 'Premium';
    let periodDays = 30;
    let amount = 1499;

    if (selectedPlan === 'Annual') {
      periodDays = 365;
      amount = 14390;
    }

    const alreadyRecorded = user.billingHistory.some((b) => b.invoiceId === invoiceId);
    if (!alreadyRecorded) {
      user.subscriptionTier = selectedPlan;
      user.subscriptionExpiresAt = new Date(Date.now() + periodDays * 24 * 60 * 60 * 1000);

      user.billingHistory.unshift({
        planName: `${selectedPlan} Plan (${periodDays === 365 ? '1 Year' : '1 Month'})`,
        amount,
        paymentMethod: 'Easypaisa',
        date: new Date(),
        status: 'Paid',
        invoiceId,
      });

      await user.save();

      await Notification.create({
        user: user._id,
        title: 'Subscription Activated via Safepay',
        message: `Your account was upgraded to ${selectedPlan} Plan via Safepay (Rs. ${amount.toLocaleString()}). Invoice: ${invoiceId}`,
        type: 'system',
        link: '/subscription',
        isRead: false,
      });
    }

    return res.json({
      success: true,
      verified: true,
      subscriptionTier: user.subscriptionTier,
      subscriptionExpiresAt: user.subscriptionExpiresAt,
      billingHistory: user.billingHistory,
      invoiceId,
    });
  } catch (error) {
    console.error('[Safepay] Verify payment error:', error);
    res.status(500).json({
      success: false,
      message: 'Failed to verify payment.',
      error: error.message,
    });
  }
};

// @desc    Safepay Webhook to handle asynchronous payment events
// @route   POST /api/payments/safepay-webhook
// @access  Public (verified via signature)
export const safepayWebhook = async (req, res) => {
  try {
    const signature = req.headers['x-sfpy-signature'];
    const secretKey = process.env.SAFEPAY_SECRET_KEY;

    if (!secretKey) {
      return res.status(500).json({ message: 'Safepay secret key not configured' });
    }
    if (!signature) {
      return res.status(401).json({ message: 'Missing Safepay webhook signature' });
    }

    const payload = Buffer.isBuffer(req.rawBody)
      ? req.rawBody.toString('utf8')
      : JSON.stringify(req.body ?? {});
    const expectedSignature = crypto
      .createHmac('sha256', secretKey)
      .update(payload)
      .digest('hex');

    const sigBuf = Buffer.from(String(signature), 'utf8');
    const expBuf = Buffer.from(expectedSignature, 'utf8');
    if (sigBuf.length !== expBuf.length || !crypto.timingSafeEqual(sigBuf, expBuf)) {
      console.warn('[Safepay Webhook] Signature verification failed');
      return res.status(403).json({ message: 'Invalid webhook signature' });
    }

    const event = req.body;
    console.log('[Safepay Webhook] Received event:', event?.type || event?.event || 'unknown');

    // Handle payment completed event
    if (event?.type === 'payment.completed' || event?.event === 'payment.completed') {
      const tracker = event?.data?.tracker;
      const metadata = event?.data?.metadata || {};
      const userId = metadata?.userId;

      if (userId) {
        const user = await User.findById(userId);
        if (user && user.subscriptionTier !== 'Premium' && user.subscriptionTier !== 'Annual') {
          user.subscriptionTier = metadata.plan || 'Premium';
          user.subscriptionExpiresAt = new Date(Date.now() + 30 * 24 * 60 * 60 * 1000);
          await user.save();
          console.log(`[Safepay Webhook] Upgraded user ${userId} to ${user.subscriptionTier}`);
        }
      }
    }

    res.json({ received: true });
  } catch (error) {
    console.error('[Safepay Webhook] Error processing webhook:', error);
    res.status(500).json({ error: error.message });
  }
};
