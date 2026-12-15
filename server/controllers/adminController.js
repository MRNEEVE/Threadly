import User from '../models/User.js';
import Business from '../models/Business.js';
import Product from '../models/Product.js';
import Sale from '../models/Sale.js';
import Customer from '../models/Customer.js';
import Expense from '../models/Expense.js';

const PAID_TIERS = new Set(['Premium', 'Annual', 'Pro', 'Enterprise']);
const DAY_MS = 24 * 60 * 60 * 1000;

function computeGrowthPercent(currentCount, previousCount, baselineTotal = 0) {
  if (previousCount > 0) {
    return Number((((currentCount - previousCount) / previousCount) * 100).toFixed(1));
  }
  if (currentCount > 0 && baselineTotal > 0) {
    return Number(((currentCount / baselineTotal) * 100).toFixed(1));
  }
  if (currentCount > 0) {
    return 100;
  }
  return 0;
}

function normalizeTransactionStatus(rawStatus) {
  const s = String(rawStatus || '').trim().toLowerCase();
  if (s === 'paid' || s === 'completed' || s === 'succeeded' || s === 'active') {
    return 'Completed';
  }
  if (s === 'pending' || s === 'processing') {
    return 'Pending';
  }
  if (s === 'cancelled' || s === 'canceled' || s === 'failed' || s === 'refunded') {
    return 'Cancelled';
  }
  return 'Completed';
}

function resolveCurrency(record) {
  if (record?.currency) return String(record.currency).toUpperCase();
  if (String(record?.paymentMethod || '').toLowerCase().includes('kelviq')) return 'USD';
  return 'PKR';
}

function isActivePaidUser(user, now) {
  if (!PAID_TIERS.has(user.subscriptionTier)) return false;
  if (!user.subscriptionExpiresAt) return true;
  return new Date(user.subscriptionExpiresAt).getTime() > now.getTime();
}

async function collectActiveUserIds(startDate, endDate = null) {
  const rangeFilter = endDate
    ? { $gte: startDate, $lt: endDate }
    : { $gte: startDate };

  const [loginUsers, updatedUsers, saleUsers, productUsers, customerUsers, expenseUsers] = await Promise.all([
    User.find({ lastLogin: rangeFilter }).distinct('_id'),
    User.find({ updatedAt: rangeFilter }).distinct('_id'),
    Sale.find({ createdAt: rangeFilter }).distinct('user'),
    Product.find({ updatedAt: rangeFilter }).distinct('user'),
    Customer.find({ updatedAt: rangeFilter }).distinct('user'),
    Expense.find({ updatedAt: rangeFilter }).distinct('user'),
  ]);

  const idSet = new Set();
  for (const list of [loginUsers, updatedUsers, saleUsers, productUsers, customerUsers, expenseUsers]) {
    for (const id of list) {
      if (id) idSet.add(String(id));
    }
  }
  return idSet;
}

async function buildEnrichedUsersData() {
  const [users, businesses, productCounts, saleCounts] = await Promise.all([
    User.find().select('-password -twoFactorCode -resetPasswordCode').sort({ createdAt: -1 }).lean(),
    Business.find().lean(),
    Product.aggregate([
      { $group: { _id: '$user', count: { $sum: 1 } } },
    ]),
    Sale.aggregate([
      {
        $group: {
          _id: '$user',
          count: { $sum: 1 },
          lastSaleAt: { $max: '$createdAt' },
        },
      },
    ]),
  ]);

  const businessMap = new Map();
  for (const biz of businesses) {
    if (biz.user) {
      businessMap.set(String(biz.user), biz);
    }
  }

  const productCountMap = new Map();
  for (const row of productCounts) {
    if (row._id) productCountMap.set(String(row._id), row.count);
  }

  const saleStatsMap = new Map();
  for (const row of saleCounts) {
    if (row._id) {
      saleStatsMap.set(String(row._id), {
        count: row.count,
        lastSaleAt: row.lastSaleAt,
      });
    }
  }

  return { users, businessMap, productCountMap, saleStatsMap };
}

// @desc    Get SaaS platform overview metrics, transactions & weekly recap
// @route   GET /api/admin/overview
// @access  Private / Super Admin
export const getAdminOverview = async (req, res) => {
  try {
    const now = new Date();
    const d7 = new Date(now.getTime() - 7 * DAY_MS);
    const d14 = new Date(now.getTime() - 14 * DAY_MS);
    const d30 = new Date(now.getTime() - 30 * DAY_MS);

    const [
      { users, businessMap, productCountMap, saleStatsMap },
      activeIds7d,
      activeIdsPrev7d,
      activeIds30d,
    ] = await Promise.all([
      buildEnrichedUsersData(),
      collectActiveUserIds(d7),
      collectActiveUserIds(d14, d7),
      collectActiveUserIds(d30),
    ]);

    const totalUsers = users.length;
    const usersLast7d = users.filter((u) => new Date(u.createdAt) >= d7).length;
    const usersPrev7d = users.filter((u) => {
      const t = new Date(u.createdAt).getTime();
      return t >= d14.getTime() && t < d7.getTime();
    }).length;
    const userGrowthPercent = computeGrowthPercent(usersLast7d, usersPrev7d, totalUsers - usersLast7d);

    const activeUsers7d = activeIds7d.size;
    const activeUsers30d = activeIds30d.size;
    const activeUsersPrev7d = activeIdsPrev7d.size;
    const activeGrowthPercent = computeGrowthPercent(activeUsers7d, activeUsersPrev7d, 0);

    let premiumUsers = 0;
    let premiumMonthlyCount = 0;
    let annualCount = 0;
    let freeCount = 0;

    const allTransactions = [];

    for (const user of users) {
      const userIdStr = String(user._id);
      const biz = businessMap.get(userIdStr);
      const storeName = biz?.businessName || user.name || 'Unnamed Store';

      if (isActivePaidUser(user, now)) {
        premiumUsers += 1;
        if (user.subscriptionTier === 'Annual') {
          annualCount += 1;
        } else {
          premiumMonthlyCount += 1;
        }
      } else {
        freeCount += 1;
      }

      const history = Array.isArray(user.billingHistory) ? user.billingHistory : [];
      for (const rec of history) {
        const txDate = rec.date ? new Date(rec.date) : new Date(user.createdAt);
        const status = normalizeTransactionStatus(rec.status);
        const currency = resolveCurrency(rec);
        const amount = Number(rec.amount || 0);

        allTransactions.push({
          id: rec.invoiceId || `${userIdStr}-${txDate.getTime()}`,
          invoiceId: rec.invoiceId || 'N/A',
          userId: userIdStr,
          userName: user.name,
          storeName,
          email: user.email,
          plan: rec.planName || `${user.subscriptionTier || 'Free'} Plan`,
          paymentMethod: rec.paymentMethod || 'Kelviq',
          status,
          currency,
          amount,
          date: txDate.toISOString(),
        });
      }
    }

    allTransactions.sort((a, b) => new Date(b.date).getTime() - new Date(a.date).getTime());

    let totalRevenueUsd = 0;
    let totalRevenuePkr = 0;
    let usdLast7d = 0;
    let usdPrev7d = 0;
    let paidTxLast7d = 0;
    let paidTxPrev7d = 0;

    for (const tx of allTransactions) {
      if (tx.status !== 'Completed') continue;
      const txTime = new Date(tx.date).getTime();

      if (tx.currency === 'USD') {
        totalRevenueUsd += tx.amount;
        if (txTime >= d7.getTime()) {
          usdLast7d += tx.amount;
          paidTxLast7d += 1;
        } else if (txTime >= d14.getTime()) {
          usdPrev7d += tx.amount;
          paidTxPrev7d += 1;
        }
      } else {
        totalRevenuePkr += tx.amount;
        if (txTime >= d7.getTime()) {
          paidTxLast7d += 1;
        } else if (txTime >= d14.getTime()) {
          paidTxPrev7d += 1;
        }
      }
    }

    const revenueGrowthPercent = computeGrowthPercent(usdLast7d, usdPrev7d, totalRevenueUsd - usdLast7d);
    const premiumGrowthPercent = computeGrowthPercent(paidTxLast7d, paidTxPrev7d, Math.max(0, premiumUsers - paidTxLast7d));
    const premiumConversionRate = totalUsers > 0 ? Number(((premiumUsers / totalUsers) * 100).toFixed(1)) : 0;
    const estimatedMrrUsd = Number((premiumMonthlyCount * 5 + annualCount * (52 / 12)).toFixed(2));

    // Build 7-day daily Weekly Recap
    const weeklyRecap = [];
    for (let i = 6; i >= 0; i -= 1) {
      const dayDate = new Date(now.getFullYear(), now.getMonth(), now.getDate() - i);
      const dayStart = dayDate.getTime();
      const dayEnd = dayStart + DAY_MS;

      const dayLabel = dayDate.toLocaleDateString('en-US', { weekday: 'short' });
      const dateKey = dayDate.toISOString().slice(0, 10);

      let revenueUsd = 0;
      let revenuePkr = 0;
      let transactions = 0;

      for (const tx of allTransactions) {
        const t = new Date(tx.date).getTime();
        if (t >= dayStart && t < dayEnd && tx.status === 'Completed') {
          transactions += 1;
          if (tx.currency === 'USD') {
            revenueUsd += tx.amount;
          } else {
            revenuePkr += tx.amount;
          }
        }
      }

      const signups = users.filter((u) => {
        const t = new Date(u.createdAt).getTime();
        return t >= dayStart && t < dayEnd;
      }).length;

      weeklyRecap.push({
        label: dayLabel,
        date: dateKey,
        revenue: Number(revenueUsd.toFixed(2)),
        pkrRevenue: Math.round(revenuePkr),
        transactions,
        signups,
      });
    }

    // Build 8-week historical Weekly Recap
    const eightWeekRecap = [];
    for (let w = 7; w >= 0; w -= 1) {
      const weekEnd = new Date(now.getFullYear(), now.getMonth(), now.getDate() + 1 - w * 7);
      const weekStart = new Date(weekEnd.getTime() - 7 * DAY_MS);
      const label = weekStart.toLocaleDateString('en-US', { month: 'short', day: 'numeric' });

      let revenueUsd = 0;
      let transactions = 0;
      for (const tx of allTransactions) {
        const t = new Date(tx.date).getTime();
        if (t >= weekStart.getTime() && t < weekEnd.getTime() && tx.status === 'Completed') {
          transactions += 1;
          if (tx.currency === 'USD') {
            revenueUsd += tx.amount;
          }
        }
      }

      const signups = users.filter((u) => {
        const t = new Date(u.createdAt).getTime();
        return t >= weekStart.getTime() && t < weekEnd.getTime();
      }).length;

      eightWeekRecap.push({
        label,
        revenue: Number(revenueUsd.toFixed(2)),
        transactions,
        signups,
      });
    }

    const enrichedUsers = users.slice(0, 100).map((u) => {
      const idStr = String(u._id);
      const biz = businessMap.get(idStr);
      const saleInfo = saleStatsMap.get(idStr);
      const lastActivityCandidates = [
        u.lastLogin ? new Date(u.lastLogin).getTime() : 0,
        saleInfo?.lastSaleAt ? new Date(saleInfo.lastSaleAt).getTime() : 0,
        u.updatedAt ? new Date(u.updatedAt).getTime() : 0,
      ].filter(Boolean);
      const lastActiveAt = lastActivityCandidates.length
        ? new Date(Math.max(...lastActivityCandidates)).toISOString()
        : new Date(u.createdAt).toISOString();

      return {
        _id: idStr,
        name: u.name,
        email: u.email,
        storeName: biz?.businessName || 'Not Configured',
        businessType: biz?.businessType || '—',
        city: biz?.city || '—',
        subscriptionTier: u.subscriptionTier || 'Free',
        subscriptionExpiresAt: u.subscriptionExpiresAt || null,
        productCount: productCountMap.get(idStr) || 0,
        salesCount: saleInfo?.count || 0,
        role: u.role || 'user',
        lastActiveAt,
        createdAt: u.createdAt,
      };
    });

    return res.json({
      kpis: {
        totalUsers,
        usersLast7d,
        usersPrev7d,
        userGrowthPercent,
        activeUsers7d,
        activeUsers30d,
        activeGrowthPercent,
        premiumUsers,
        premiumMonthlyCount,
        annualCount,
        freeCount,
        premiumConversionRate,
        premiumGrowthPercent,
        totalRevenueUsd: Number(totalRevenueUsd.toFixed(2)),
        totalRevenuePkr: Math.round(totalRevenuePkr),
        usdLast7d: Number(usdLast7d.toFixed(2)),
        revenueGrowthPercent,
        estimatedMrrUsd,
        totalTransactions: allTransactions.length,
      },
      weeklyRecap,
      eightWeekRecap,
      planBreakdown: [
        { name: 'Free', count: freeCount },
        { name: 'Premium ($5/mo)', count: premiumMonthlyCount },
        { name: 'Annual ($52/yr)', count: annualCount },
      ],
      recentTransactions: allTransactions.slice(0, 100),
      users: enrichedUsers,
      generatedAt: now.toISOString(),
    });
  } catch (error) {
    console.error('[Admin Overview Error]:', error);
    return res.status(500).json({ message: error.message || 'Failed to load admin overview' });
  }
};

// @desc    Get full registered users list with store metadata and product counts
// @route   GET /api/admin/users
// @access  Private / Super Admin
export const getAdminUsers = async (req, res) => {
  try {
    const search = String(req.query.search || '').trim().toLowerCase();
    const tierFilter = String(req.query.tier || '').trim();

    const { users, businessMap, productCountMap, saleStatsMap } = await buildEnrichedUsersData();

    let rows = users.map((u) => {
      const idStr = String(u._id);
      const biz = businessMap.get(idStr);
      const saleInfo = saleStatsMap.get(idStr);
      const lastActivityCandidates = [
        u.lastLogin ? new Date(u.lastLogin).getTime() : 0,
        saleInfo?.lastSaleAt ? new Date(saleInfo.lastSaleAt).getTime() : 0,
        u.updatedAt ? new Date(u.updatedAt).getTime() : 0,
      ].filter(Boolean);
      const lastActiveAt = lastActivityCandidates.length
        ? new Date(Math.max(...lastActivityCandidates)).toISOString()
        : new Date(u.createdAt).toISOString();

      return {
        _id: idStr,
        name: u.name,
        email: u.email,
        storeName: biz?.businessName || 'Not Configured',
        businessType: biz?.businessType || '—',
        city: biz?.city || '—',
        subscriptionTier: u.subscriptionTier || 'Free',
        subscriptionExpiresAt: u.subscriptionExpiresAt || null,
        productCount: productCountMap.get(idStr) || 0,
        salesCount: saleInfo?.count || 0,
        role: u.role || 'user',
        lastActiveAt,
        createdAt: u.createdAt,
      };
    });

    if (search) {
      rows = rows.filter(
        (r) =>
          r.name.toLowerCase().includes(search) ||
          r.email.toLowerCase().includes(search) ||
          r.storeName.toLowerCase().includes(search) ||
          r.city.toLowerCase().includes(search)
      );
    }

    if (tierFilter && tierFilter !== 'ALL') {
      rows = rows.filter((r) => r.subscriptionTier === tierFilter);
    }

    return res.json({
      total: rows.length,
      users: rows,
    });
  } catch (error) {
    console.error('[Admin Users Error]:', error);
    return res.status(500).json({ message: error.message || 'Failed to load admin users' });
  }
};
