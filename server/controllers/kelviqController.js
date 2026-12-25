import crypto from 'crypto';
import mongoose from 'mongoose';
import User from '../models/User.js';
import Notification from '../models/Notification.js';

const VALID_CHARGE_PERIODS = new Set(['MONTHLY', 'YEARLY']);

const SUCCESS_WEBHOOK_EVENTS = new Set([
  'checkout.completed',
  'subscription.created',
  'subscription.active',
  'subscription.activated',
  'subscription.renewed',
  'payment.succeeded',
  'invoice.paid',
  'order.paid',
]);

const CANCEL_OR_FAIL_WEBHOOK_EVENTS = new Set([
  'subscription.canceled',
  'subscription.cancelled',
  'subscription.expired',
  'subscription.revoked',
  'payment.failed',
  'invoice.payment_failed',
  'checkout.expired',
]);

function timingSafeEqualStr(a, b) {
  if (typeof a !== 'string' || typeof b !== 'string') return false;
  const bufA = Buffer.from(a, 'utf8');
  const bufB = Buffer.from(b, 'utf8');
  if (bufA.length !== bufB.length) return false;
  return crypto.timingSafeEqual(bufA, bufB);
}

function getRawBodyString(req) {
  if (Buffer.isBuffer(req.rawBody)) {
    return req.rawBody.toString('utf8');
  }
  if (typeof req.rawBody === 'string') {
    return req.rawBody;
  }
  if (Buffer.isBuffer(req.body)) {
    return req.body.toString('utf8');
  }
  if (typeof req.body === 'string') {
    return req.body;
  }
  return JSON.stringify(req.body ?? {});
}

function verifyKelviqSignature(req, secret) {
  const rawBody = getRawBodyString(req);

  const webhookId = req.headers['webhook-id'];
  const webhookTimestamp = req.headers['webhook-timestamp'];
  const webhookSignature = req.headers['webhook-signature'];

  // Official Kelviq webhook format (matches @kelviq/node-sdk validateEvent)
  if (webhookId && webhookTimestamp && webhookSignature) {
    const rawTs = Number(webhookTimestamp);
    if (!Number.isFinite(rawTs)) {
      return { valid: false, reason: 'Invalid webhook timestamp header' };
    }

    const tsSeconds = rawTs > 1e12 ? Math.floor(rawTs / 1000) : rawTs;
    const nowSeconds = Math.floor(Date.now() / 1000);
    if (Math.abs(nowSeconds - tsSeconds) > 300) {
      return { valid: false, reason: 'Webhook timestamp outside tolerance window' };
    }

    const signedContent = `${webhookId}.${webhookTimestamp}.${rawBody}`;
    const expectedHex = crypto
      .createHmac('sha256', secret)
      .update(signedContent, 'utf8')
      .digest('hex');
    const expectedBuf = Buffer.from(expectedHex, 'hex');

    const signatures = String(webhookSignature).trim().split(/\s+/);
    const matched = signatures.some((entry) => {
      if (!entry.startsWith('v1,')) return false;
      const sigHex = entry.slice(3);
      if (!/^[0-9a-f]+$/i.test(sigHex) || sigHex.length !== expectedHex.length) {
        return false;
      }
      const sigBuf = Buffer.from(sigHex, 'hex');
      return sigBuf.length === expectedBuf.length && crypto.timingSafeEqual(sigBuf, expectedBuf);
    });

    return matched
      ? { valid: true }
      : { valid: false, reason: 'Invalid Kelviq webhook signature' };
  }

  // Secondary fallback: hex HMAC header if configured in custom test tooling
  const fallbackSig = req.headers['x-kelviq-signature'] || req.headers['x-signature'];
  if (fallbackSig) {
    const cleanSig = String(fallbackSig).replace(/^sha256=/i, '').trim();
    const expectedHex = crypto
      .createHmac('sha256', secret)
      .update(rawBody, 'utf8')
      .digest('hex');

    return timingSafeEqualStr(cleanSig.toLowerCase(), expectedHex.toLowerCase())
      ? { valid: true }
      : { valid: false, reason: 'Invalid webhook signature' };
  }

  return { valid: false, reason: 'Missing webhook signature headers' };
}

async function resolveUserFromWebhook(obj, eventData) {
  const candidateIds = [
    obj?.customerId,
    obj?.customer?.externalId,
    obj?.externalCustomerId,
    obj?.metadata?.userId,
    eventData?.customerId,
    obj?.customer_id,
    obj?.customer?.id,
  ].filter(Boolean);

  for (const candidate of candidateIds) {
    const idStr = String(candidate);
    if (mongoose.Types.ObjectId.isValid(idStr)) {
      const found = await User.findById(idStr);
      if (found) return found;
    }
  }

  const candidateEmail =
    obj?.customer?.email ||
    obj?.customerEmail ||
    obj?.email ||
    eventData?.customerEmail ||
    eventData?.email;

  if (candidateEmail) {
    return await User.findOne({ email: String(candidateEmail).toLowerCase().trim() });
  }

  return null;
}

function resolveTierFromWebhook(obj, eventData) {
  const rawPeriod = (
    obj?.chargePeriod ||
    obj?.charge_period ||
    obj?.recurrence ||
    obj?.recurrenceType ||
    obj?.billingPeriod ||
    obj?.billing_period ||
    obj?.interval ||
    obj?.plan?.chargePeriod ||
    obj?.subscription?.chargePeriod ||
    obj?.metadata?.chargePeriod ||
    eventData?.chargePeriod ||
    ''
  )
    .toString()
    .toUpperCase();

  if (rawPeriod === 'YEARLY' || rawPeriod === 'ANNUAL' || rawPeriod === 'YEAR') {
    return {
      tier: 'Annual',
      periodDays: 365,
      amount: 52,
      planLabel: 'Annual Plan (1 Year)',
    };
  }

  return {
    tier: 'Premium',
    periodDays: 30,
    amount: 5,
    planLabel: 'Premium Plan (1 Month)',
  };
}

// @desc    Create a Kelviq Sandbox embedded checkout session
// @route   POST /api/create-checkout
// @access  Private
export const createKelviqCheckout = async (req, res) => {
  try {
    const { chargePeriod, userId, uiMode, successUrl, cancelUrl } = req.body || {};

    if (!chargePeriod || !VALID_CHARGE_PERIODS.has(chargePeriod)) {
      return res.status(400).json({
        message: 'Invalid chargePeriod. Must be "MONTHLY" or "YEARLY".',
      });
    }

    const authenticatedUserId = req.user?._id ? String(req.user._id) : null;
    if (authenticatedUserId && userId && String(userId) !== authenticatedUserId) {
      return res.status(403).json({ message: 'User ID does not match authenticated user.' });
    }

    const customerId = String(userId || authenticatedUserId || '').trim();
    if (!customerId) {
      return res.status(400).json({ message: 'userId is required.' });
    }

    const apiKey = process.env.KELVIQ_SERVER_API_KEY;
    if (!apiKey || apiKey === 'your_kelviq_server_api_key_here') {
      return res.status(500).json({
        message: 'Kelviq server API key is not configured. Set KELVIQ_SERVER_API_KEY in .env.',
      });
    }

    const baseUrl = (process.env.KELVIQ_BASE_URL || 'https://sandboxapi.kelviq.com').replace(/\/+$/, '');
    const planIdentifier =
      (chargePeriod === 'YEARLY'
        ? process.env.KELVIQ_PLAN_IDENTIFIER_ANNUAL || process.env.KELVIQ_ANNUAL_PLAN_IDENTIFIER
        : null) ||
      process.env.KELVIQ_PLAN_IDENTIFIER ||
      'pro-monthly';

    const resolvedUiMode = uiMode === 'hosted' ? 'hosted' : 'embedded';
    const appOrigin = (process.env.APP_URL || 'https://usethreadly.com').replace(/\/+$/, '');
    const resolvedSuccessUrl = successUrl || `${appOrigin}/subscription?checkout=success`;
    const resolvedCancelUrl = cancelUrl || `${appOrigin}/subscription?checkout=cancelled`;

    const checkoutPayload = {
      planIdentifier,
      chargePeriod,
      customerId,
      uiMode: resolvedUiMode,
      successUrl: resolvedSuccessUrl,
      cancelUrl: resolvedCancelUrl,
      metadata: {
        userId: customerId,
        chargePeriod,
      },
    };

    const kelviqResponse = await fetch(`${baseUrl}/api/v1/checkout/`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${apiKey}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify(checkoutPayload),
    });

    const data = await kelviqResponse.json().catch(() => ({}));

    if (!kelviqResponse.ok) {
      const errorMessage =
        data?.message ||
        data?.detail ||
        data?.error ||
        `Kelviq checkout creation failed (${kelviqResponse.status})`;
      console.error('[Kelviq] Checkout API error:', kelviqResponse.status, data);
      const status = kelviqResponse.status >= 400 && kelviqResponse.status < 500 ? kelviqResponse.status : 502;
      return res.status(status).json({ message: errorMessage });
    }

    if (!data?.checkoutUrl) {
      console.error('[Kelviq] Missing checkoutUrl in response:', data);
      return res.status(502).json({ message: 'Kelviq did not return a checkoutUrl.' });
    }

    return res.json({ checkoutUrl: data.checkoutUrl });
  } catch (error) {
    console.error('[Kelviq] Create checkout error:', error);
    return res.status(500).json({ message: error.message || 'Failed to create checkout session.' });
  }
};

// @desc    Handle Kelviq webhook notifications
// @route   POST /api/webhooks/kelviq
// @access  Public (verified via Kelviq webhook signature)
export const kelviqWebhook = async (req, res) => {
  try {
    const webhookSecret = process.env.KELVIQ_WEBHOOK_SECRET;
    if (!webhookSecret || webhookSecret === 'your_kelviq_webhook_secret_here') {
      console.error('[Kelviq Webhook] KELVIQ_WEBHOOK_SECRET is not configured');
      return res.status(500).json({ message: 'Kelviq webhook secret is not configured.' });
    }

    const verification = verifyKelviqSignature(req, webhookSecret);
    if (!verification.valid) {
      console.warn('[Kelviq Webhook] Signature verification failed:', verification.reason);
      return res.status(401).json({ message: verification.reason });
    }

    let event = req.body;
    if (Buffer.isBuffer(event) || typeof event === 'string') {
      event = JSON.parse(Buffer.isBuffer(event) ? event.toString('utf8') : event);
    }

    const eventType = event?.type || event?.event || '';
    const eventData = event?.data || {};
    const obj = eventData?.object || eventData?.subscription || eventData?.checkout || eventData;

    console.log('[Kelviq Webhook] Verified event received:', eventType || 'unknown');

    const isSubscriptionActiveUpdate =
      eventType === 'subscription.updated' &&
      String(obj?.status || '').toLowerCase() === 'active';

    if (SUCCESS_WEBHOOK_EVENTS.has(eventType) || isSubscriptionActiveUpdate) {
      const user = await resolveUserFromWebhook(obj, eventData);
      if (!user) {
        console.warn('[Kelviq Webhook] No matching user found for event:', eventType);
        return res.status(200).json({ received: true, matched: false });
      }

      const { tier, periodDays, amount, planLabel } = resolveTierFromWebhook(obj, eventData);

      user.subscriptionTier = tier;
      user.subscriptionExpiresAt = new Date(Date.now() + periodDays * 24 * 60 * 60 * 1000);

      if (!user.billingHistory) {
        user.billingHistory = [];
      }

      const referenceId =
        obj?.orderId ||
        obj?.order_id ||
        obj?.invoiceId ||
        obj?.invoice_id ||
        obj?.paymentId ||
        obj?.id ||
        event?.id ||
        event?.event_id;
      const invoiceId = referenceId ? `KQ-${referenceId}` : `KQ-${Date.now()}`;

      const twoMinutesAgo = Date.now() - 2 * 60 * 1000;
      const alreadyRecorded = user.billingHistory.some(
        (rec) =>
          rec.invoiceId === invoiceId ||
          (rec.paymentMethod === 'Kelviq' &&
            rec.planName === planLabel &&
            new Date(rec.date).getTime() >= twoMinutesAgo)
      );

      if (!alreadyRecorded) {
        user.billingHistory.unshift({
          planName: planLabel,
          amount,
          currency: 'USD',
          paymentMethod: 'Kelviq',
          date: new Date(),
          status: 'Paid',
          invoiceId,
        });

        await Notification.create({
          user: user._id,
          title: 'Subscription Activated!',
          message: `You have successfully upgraded to the ${tier} Plan via Kelviq ($${amount}).`,
          type: 'system',
          link: '/subscription',
          isRead: false,
        });
      }

      await user.save();
      console.log(`[Kelviq Webhook] Updated user ${user._id} to ${tier} (${eventType})`);
    } else if (
      CANCEL_OR_FAIL_WEBHOOK_EVENTS.has(eventType) ||
      (eventType === 'subscription.updated' &&
        ['canceled', 'cancelled', 'expired', 'past_due', 'unpaid'].includes(
          String(obj?.status || '').toLowerCase()
        ))
    ) {
      const user = await resolveUserFromWebhook(obj, eventData);
      if (user) {
        const isFailure = eventType === 'payment.failed' || eventType === 'invoice.payment_failed';
        if (!isFailure) {
          user.subscriptionTier = 'Free';
          user.subscriptionExpiresAt = null;
          await user.save();
        }
        await Notification.create({
          user: user._id,
          title: isFailure ? 'Subscription Payment Failed' : 'Subscription Cancelled / Expired',
          message: isFailure
            ? 'Your recent subscription payment could not be processed. Please update your billing details.'
            : 'Your paid subscription ended or was cancelled and reverted to the Free plan.',
          type: 'system',
          link: '/subscription',
          isRead: false,
        }).catch(() => {});
        console.log(`[Kelviq Webhook] Handled ${eventType} for user ${user._id}`);
      }
    }

    return res.status(200).json({ received: true });
  } catch (error) {
    console.error('[Kelviq Webhook] Error processing webhook:', error);
    return res.status(500).json({ message: error.message || 'Webhook processing failed.' });
  }
};
