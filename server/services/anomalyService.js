import SecurityAlert from '../models/SecurityAlert.js';
import Business from '../models/Business.js';
import Product from '../models/Product.js';
import Sale from '../models/Sale.js';
import Expense from '../models/Expense.js';
import User from '../models/User.js';

const FAILED_LOGIN_WINDOW_MS = 15 * 60 * 1000; // 15 minutes
const BULK_PRODUCT_WINDOW_MS = 5 * 60 * 1000; // 5 minutes
const FAILED_LOGIN_THRESHOLD = 5;
const BULK_PRODUCT_THRESHOLD = 15;

// In-memory rolling tracker for failed login timestamps keyed by lowercase email
const failedLoginTracker = new Map();

function escapeRegex(value) {
  return String(value || '').replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

async function resolveBusinessId(userId, explicitBusinessId) {
  if (explicitBusinessId) return explicitBusinessId;
  const biz = await Business.findOne({ user: userId }).select('_id').lean().catch(() => null);
  return biz?._id;
}

export async function logSecurityAlert({
  userId,
  businessId,
  type,
  severity = 'medium',
  title,
  details = {},
  incrementWarning = false,
}) {
  if (!userId) return null;

  const resolvedBusiness = await resolveBusinessId(userId, businessId);
  const alert = await SecurityAlert.create({
    user: userId,
    business: resolvedBusiness || undefined,
    type,
    severity,
    title,
    details,
    status: 'open',
  });

  if (incrementWarning) {
    await User.findByIdAndUpdate(userId, { $inc: { warningCount: 1 } }).catch(() => {});
  }

  return alert;
}

/**
 * Evaluate duplicate product, unrealistic price/stock spike, and bulk spam on product creation.
 * Returns { warning?: string, warnings: string[] }.
 */
export async function checkProductAnomalies({
  userId,
  name,
  category,
  productId,
  price,
  costPrice = 0,
  stock = 0,
  createdProductId,
}) {
  const warnings = [];
  const trimmedName = String(name || '').trim();
  const trimmedCategory = String(category || '').trim();
  const trimmedSku = String(productId || '').trim();
  const businessId = await resolveBusinessId(userId);

  try {
    // 1. Duplicate product detection (same user + normalized name + category, excluding current doc)
    if (trimmedName && trimmedCategory) {
      const dupQuery = {
        user: userId,
        name: { $regex: new RegExp(`^\\s*${escapeRegex(trimmedName)}\\s*$`, 'i') },
        category: { $regex: new RegExp(`^\\s*${escapeRegex(trimmedCategory)}\\s*$`, 'i') },
      };
      if (createdProductId) {
        dupQuery._id = { $ne: createdProductId };
      }

      const duplicate = await Product.findOne(dupQuery).select('_id productId name category').lean();
      if (duplicate) {
        const msg = `Possible duplicate product: "${trimmedName}" already exists in "${trimmedCategory}" (${duplicate.productId}).`;
        warnings.push(msg);
        await logSecurityAlert({
          userId,
          businessId,
          type: 'DUPLICATE_PRODUCT',
          severity: 'medium',
          title: 'Duplicate Product Detected',
          details: {
            name: trimmedName,
            category: trimmedCategory,
            existingProductId: duplicate.productId,
            newProductId: trimmedSku,
          },
          incrementWarning: true,
        });
      }
    }

    // 2. Unrealistic price / costPrice / stock spike
    const numPrice = Number(price);
    const numCost = Number(costPrice || 0);
    const numStock = Number(stock);
    const priceReasons = [];

    if (Number.isFinite(numPrice) && numPrice > 500000) {
      priceReasons.push(`selling price Rs. ${numPrice.toLocaleString()}`);
    }
    if (Number.isFinite(numPrice) && numPrice < 0) {
      priceReasons.push(`negative selling price (${numPrice})`);
    }
    if (Number.isFinite(numCost) && numCost > 500000) {
      priceReasons.push(`cost price Rs. ${numCost.toLocaleString()}`);
    }
    if (Number.isFinite(numStock) && numStock > 50000) {
      priceReasons.push(`stock quantity ${numStock.toLocaleString()}`);
    }

    if (priceReasons.length > 0) {
      const msg = `Unrealistic product values detected (${priceReasons.join(', ')}). Please verify pricing and stock.`;
      warnings.push(msg);
      await logSecurityAlert({
        userId,
        businessId,
        type: 'UNREALISTIC_PRICE',
        severity: 'high',
        title: 'Unrealistic Product Price or Stock Spike',
        details: {
          productId: trimmedSku,
          name: trimmedName,
          price: numPrice,
          costPrice: numCost,
          stock: numStock,
          reasons: priceReasons,
        },
        incrementWarning: true,
      });
    }

    // 3. Bulk product spam (> 15 products in rolling 5-minute window)
    const since = new Date(Date.now() - BULK_PRODUCT_WINDOW_MS);
    const recentCount = await Product.countDocuments({
      user: userId,
      createdAt: { $gte: since },
    });

    if (recentCount > BULK_PRODUCT_THRESHOLD) {
      const msg = `High-frequency product creation detected (${recentCount} items added in 5 minutes).`;
      warnings.push(msg);
      await logSecurityAlert({
        userId,
        businessId,
        type: 'BULK_SPAM',
        severity: 'high',
        title: 'Bulk Product Creation Spike',
        details: {
          productsCreatedLast5Min: recentCount,
          latestProductId: trimmedSku,
          latestName: trimmedName,
        },
        incrementWarning: true,
      });
    }
  } catch (err) {
    console.error('[Anomaly Service] Product check error:', err.message);
  }

  return {
    warnings,
    warning: warnings.length > 0 ? warnings.join(' ') : undefined,
  };
}

/**
 * Track failed login attempts per email and log FAILED_LOGIN_SPIKE after 5 failures within 15 minutes.
 */
export async function recordFailedLoginAttempt(email, userDoc = null) {
  const normalized = String(email || '').trim().toLowerCase();
  if (!normalized) return;

  const now = Date.now();
  const cutoff = now - FAILED_LOGIN_WINDOW_MS;
  const recent = (failedLoginTracker.get(normalized) || []).filter((ts) => ts >= cutoff);
  recent.push(now);
  failedLoginTracker.set(normalized, recent);

  if (recent.length >= FAILED_LOGIN_THRESHOLD && recent.length % FAILED_LOGIN_THRESHOLD === 0) {
    const targetUser = userDoc || (await User.findOne({ email: normalized }).select('_id').lean().catch(() => null));
    if (targetUser?._id) {
      await logSecurityAlert({
        userId: targetUser._id,
        type: 'FAILED_LOGIN_SPIKE',
        severity: 'high',
        title: 'Repeated Failed Login Attempts',
        details: {
          email: normalized,
          attemptsIn15Min: recent.length,
        },
        incrementWarning: true,
      }).catch((err) => console.error('[Anomaly Service] Failed login alert error:', err.message));
    }
  }
}

export function clearFailedLoginAttempts(email) {
  const normalized = String(email || '').trim().toLowerCase();
  if (normalized) {
    failedLoginTracker.delete(normalized);
  }
}

/**
 * Check unusual high-value sale or expense (> 1,000,000 OR > 10x historical store average when >= 5 prior records exist).
 * Returns { warning?: string, warnings: string[] }.
 */
export async function checkTransactionAnomaly({
  userId,
  kind, // 'sale' | 'expense'
  amount,
  referenceId,
  extraDetails = {},
}) {
  const numAmount = Number(amount);
  if (!Number.isFinite(numAmount) || numAmount <= 0) {
    return { warnings: [], warning: undefined };
  }

  try {
    const Model = kind === 'expense' ? Expense : Sale;
    const amountField = kind === 'expense' ? '$amount' : '$totalAmount';

    const matchStage = { user: userId };
    if (referenceId) {
      matchStage._id = { $ne: referenceId };
    }

    const stats = await Model.aggregate([
      { $match: matchStage },
      {
        $group: {
          _id: null,
          avgAmount: { $avg: amountField },
          count: { $sum: 1 },
        },
      },
    ]);

    const priorCount = stats[0]?.count || 0;
    const historicalAvg = Number(stats[0]?.avgAmount || 0);

    const exceedsAbsolute = numAmount > 1000000;
    const exceedsRelative = priorCount >= 5 && historicalAvg > 0 && numAmount > historicalAvg * 10;

    if (!exceedsAbsolute && !exceedsRelative) {
      return { warnings: [], warning: undefined };
    }

    const reasons = [];
    if (exceedsAbsolute) {
      reasons.push(`amount ${numAmount.toLocaleString()} exceeds 1,000,000`);
    }
    if (exceedsRelative) {
      reasons.push(
        `amount is ${(numAmount / historicalAvg).toFixed(1)}x above your store average (${Math.round(historicalAvg).toLocaleString()})`
      );
    }

    const label = kind === 'expense' ? 'expense' : 'sale transaction';
    const warning = `Unusually high ${label} flagged (${reasons.join('; ')}).`;

    await logSecurityAlert({
      userId,
      type: 'UNUSUAL_TRANSACTION',
      severity: exceedsAbsolute ? 'high' : 'medium',
      title: kind === 'expense' ? 'Unusual High-Value Expense' : 'Unusual High-Value Sale Transaction',
      details: {
        kind,
        amount: numAmount,
        historicalAverage: Math.round(historicalAvg),
        priorRecordCount: priorCount,
        referenceId: referenceId ? String(referenceId) : undefined,
        ...extraDetails,
      },
      incrementWarning: true,
    });

    return { warnings: [warning], warning };
  } catch (err) {
    console.error('[Anomaly Service] Transaction check error:', err.message);
    return { warnings: [], warning: undefined };
  }
}
