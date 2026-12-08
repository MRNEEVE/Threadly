import Sale from '../models/Sale.js';
import Product from '../models/Product.js';
import Customer from '../models/Customer.js';
import Expense from '../models/Expense.js';
import {
  generateResponse,
  generateProductDescription,
  explainForecast,
  generateInsights,
} from '../services/geminiService.js';

const ML_REQUEST_TIMEOUT_MS = 20000;

function getMlBaseUrl() {
  return (process.env.ML_SERVICE_URL || 'http://127.0.0.1:8000').replace(/\/+$/, '');
}

function buildMlPayload(payload) {
  if (process.env.NODE_ENV !== 'production' && process.env.MONGO_URI) {
    return { ...payload, mongoUri: process.env.MONGO_URI };
  }
  return payload;
}

// ────────────────────────────────────────────────────────
// Helper: Build business context from MongoDB data
// ────────────────────────────────────────────────────────

/**
 * Detect what type of data the user's question needs, and fetch only relevant data.
 */
async function buildBusinessContext(userId, message) {
  const prompt = message.toLowerCase().trim();

  // Determine which data to fetch based on keywords
  const needsSales =
    /sales?|revenue|order|sell|sold|income|trend|perform|earning|transaction|receipt|growth|decline|decrease|increase|best.*sell|worst|monthly|daily|weekly/i.test(prompt);
  const needsProducts =
    /product|item|stock|inventory|restock|low.stock|out.of.stock|categor|restocking|fast.moving|slow.moving|overstock/i.test(prompt);
  const needsCustomers =
    /customer|client|buyer|loyal|repeat|top.customer/i.test(prompt);
  const needsExpenses =
    /expense|cost|spend|budget|rent|salary|marketing|transport|electric|reduce|save|saving|profit/i.test(prompt);
  const needsSummary =
    /summary|overview|report|business|everything|all|overall|how.*doing|status|dashboard/i.test(prompt);
  const needsDescription =
    /description|describe|write.*product|product.*description|copy|marketing/i.test(prompt);

  // If no specific category detected or user wants summary, fetch everything
  const fetchAll = needsSummary || (!needsSales && !needsProducts && !needsCustomers && !needsExpenses && !needsDescription);

  const fetchSales = needsSales || fetchAll;
  const fetchProducts = needsProducts || fetchAll || needsSales; // sales analysis often needs products too
  const fetchCustomers = needsCustomers || fetchAll;
  const fetchExpenses = needsExpenses || fetchAll;

  // Parallel data fetching — only what's needed
  const [products, sales, customers, expenses] = await Promise.all([
    fetchProducts ? Product.find({ user: userId }).lean() : Promise.resolve([]),
    fetchSales ? Sale.find({ user: userId }).sort({ date: -1 }).lean() : Promise.resolve([]),
    fetchCustomers ? Customer.find({ user: userId }).lean() : Promise.resolve([]),
    fetchExpenses ? Expense.find({ user: userId }).lean() : Promise.resolve([]),
  ]);

  // Build a compact text context
  let context = '';

  // ── Sales Context ──
  if (fetchSales) {
    const totalSales = sales.length;
    const totalRevenue = sales.reduce((sum, s) => sum + (s.totalAmount || 0), 0);
    const avgOrderValue = totalSales > 0 ? Math.round(totalRevenue / totalSales) : 0;

    // Monthly breakdown
    const monthlyMap = {};
    sales.forEach((s) => {
      const d = new Date(s.date || s.createdAt);
      const key = `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}`;
      if (!monthlyMap[key]) monthlyMap[key] = { count: 0, revenue: 0 };
      monthlyMap[key].count++;
      monthlyMap[key].revenue += s.totalAmount || 0;
    });

    // Product sales ranking
    const productSalesMap = {};
    sales.forEach((sale) => {
      (sale.items || []).forEach((item) => {
        const name = item.productName || 'Unknown';
        if (!productSalesMap[name]) productSalesMap[name] = { qty: 0, revenue: 0 };
        productSalesMap[name].qty += item.qty || 0;
        productSalesMap[name].revenue += (item.price || 0) * (item.qty || 0);
      });
    });

    const topProducts = Object.entries(productSalesMap)
      .sort((a, b) => b[1].revenue - a[1].revenue)
      .slice(0, 10);

    // Recent sales (last 10)
    const recentSales = sales.slice(0, 10);

    context += `\n## SALES DATA\n`;
    context += `Total Orders: ${totalSales}\n`;
    context += `Total Revenue: PKR ${totalRevenue.toLocaleString()}\n`;
    context += `Average Order Value: PKR ${avgOrderValue.toLocaleString()}\n\n`;

    if (Object.keys(monthlyMap).length > 0) {
      context += `Monthly Breakdown:\n`;
      Object.entries(monthlyMap)
        .sort((a, b) => a[0].localeCompare(b[0]))
        .forEach(([month, data]) => {
          context += `  ${month}: ${data.count} orders, PKR ${data.revenue.toLocaleString()}\n`;
        });
      context += '\n';
    }

    if (topProducts.length > 0) {
      context += `Top Products by Revenue:\n`;
      topProducts.forEach(([name, data], i) => {
        context += `  ${i + 1}. ${name}: ${data.qty} units sold, PKR ${data.revenue.toLocaleString()}\n`;
      });
      context += '\n';
    }

    if (recentSales.length > 0) {
      context += `Recent Sales (latest ${recentSales.length}):\n`;
      recentSales.forEach((s) => {
        const date = new Date(s.date || s.createdAt).toLocaleDateString();
        context += `  ${date}: PKR ${(s.totalAmount || 0).toLocaleString()} - ${s.customerName || 'Walk-in'} (${s.paymentMethod || 'Easypaisa'})\n`;
      });
      context += '\n';
    }
  }

  // ── Products / Inventory Context ──
  if (fetchProducts) {
    const totalProducts = products.length;
    const totalStock = products.reduce((sum, p) => sum + (p.stock || 0), 0);
    const lowStock = products.filter((p) => p.stock > 0 && p.stock <= 10);
    const outOfStock = products.filter((p) => p.stock === 0);

    // Category breakdown
    const categoryMap = {};
    products.forEach((p) => {
      const cat = p.category || 'Uncategorized';
      if (!categoryMap[cat]) categoryMap[cat] = { count: 0, totalStock: 0, totalValue: 0 };
      categoryMap[cat].count++;
      categoryMap[cat].totalStock += p.stock || 0;
      categoryMap[cat].totalValue += (p.price || 0) * (p.stock || 0);
    });

    context += `\n## INVENTORY DATA\n`;
    context += `Total Products: ${totalProducts}\n`;
    context += `Total Stock Units: ${totalStock}\n`;
    context += `Low Stock Products (≤10 units): ${lowStock.length}\n`;
    context += `Out of Stock Products: ${outOfStock.length}\n\n`;

    if (Object.keys(categoryMap).length > 0) {
      context += `Category Breakdown:\n`;
      Object.entries(categoryMap)
        .sort((a, b) => b[1].count - a[1].count)
        .forEach(([cat, data]) => {
          context += `  ${cat}: ${data.count} products, ${data.totalStock} units, inventory value PKR ${data.totalValue.toLocaleString()}\n`;
        });
      context += '\n';
    }

    if (products.length > 0) {
      context += `Available In-Stock Products Catalog (Name, Category, Price, Stock):\n`;
      products
        .filter((p) => (p.stock || 0) > 0)
        .slice(0, 50)
        .forEach((p, idx) => {
          context += `  ${idx + 1}. "${p.name}" | Category: ${p.category || 'General'} | Price: PKR ${(p.price || 0).toLocaleString()} | Stock: ${p.stock} pcs\n`;
        });
      context += '\n';
    }

    if (lowStock.length > 0) {
      context += `Low Stock Items (need restocking):\n`;
      lowStock.forEach((p) => {
        context += `  ${p.name}: ${p.stock} units left (Price: PKR ${(p.price || 0).toLocaleString()}, Category: ${p.category || 'N/A'})\n`;
      });
      context += '\n';
    }

    if (outOfStock.length > 0) {
      context += `Out of Stock Items:\n`;
      outOfStock.forEach((p) => {
        context += `  ${p.name} (Category: ${p.category || 'N/A'}, Price: PKR ${(p.price || 0).toLocaleString()})\n`;
      });
      context += '\n';
    }
  }

  // ── Customer Context ──
  if (fetchCustomers) {
    const totalCustomers = customers.length;
    const topCustomers = [...customers]
      .sort((a, b) => (b.totalSpent || 0) - (a.totalSpent || 0))
      .slice(0, 5);

    context += `\n## CUSTOMER DATA\n`;
    context += `Total Customers: ${totalCustomers}\n`;

    if (topCustomers.length > 0) {
      context += `Top Customers:\n`;
      topCustomers.forEach((c, i) => {
        context += `  ${i + 1}. ${c.name}: ${c.totalOrders || 0} orders, PKR ${(c.totalSpent || 0).toLocaleString()} spent\n`;
      });
      context += '\n';
    }
  }

  // ── Expense Context ──
  if (fetchExpenses) {
    const totalExpenses = expenses.reduce((sum, e) => sum + (e.amount || 0), 0);

    // Category breakdown
    const expenseCategoryMap = {};
    expenses.forEach((e) => {
      const cat = e.category || 'Other';
      if (!expenseCategoryMap[cat]) expenseCategoryMap[cat] = 0;
      expenseCategoryMap[cat] += e.amount || 0;
    });

    // Monthly expenses
    const monthlyExpenses = {};
    expenses.forEach((e) => {
      const d = new Date(e.date || e.createdAt);
      const key = `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}`;
      if (!monthlyExpenses[key]) monthlyExpenses[key] = 0;
      monthlyExpenses[key] += e.amount || 0;
    });

    context += `\n## EXPENSE DATA\n`;
    context += `Total Expenses: PKR ${totalExpenses.toLocaleString()}\n`;

    if (Object.keys(expenseCategoryMap).length > 0) {
      context += `Expense Categories:\n`;
      Object.entries(expenseCategoryMap)
        .sort((a, b) => b[1] - a[1])
        .forEach(([cat, amount]) => {
          const pct = totalExpenses > 0 ? Math.round((amount / totalExpenses) * 100) : 0;
          context += `  ${cat}: PKR ${amount.toLocaleString()} (${pct}%)\n`;
        });
      context += '\n';
    }

    if (Object.keys(monthlyExpenses).length > 0) {
      context += `Monthly Expenses:\n`;
      Object.entries(monthlyExpenses)
        .sort((a, b) => a[0].localeCompare(b[0]))
        .forEach(([month, amount]) => {
          context += `  ${month}: PKR ${amount.toLocaleString()}\n`;
        });
      context += '\n';
    }

    // Profit calculation if we have sales data too
    if (fetchSales) {
      const totalRevenue = sales.reduce((sum, s) => sum + (s.totalAmount || 0), 0);
      const netProfit = totalRevenue - totalExpenses;
      const profitMargin = totalRevenue > 0 ? Math.round((netProfit / totalRevenue) * 100) : 0;

      context += `\n## PROFIT OVERVIEW\n`;
      context += `Total Revenue: PKR ${totalRevenue.toLocaleString()}\n`;
      context += `Total Expenses: PKR ${totalExpenses.toLocaleString()}\n`;
      context += `Net Profit: PKR ${netProfit.toLocaleString()}\n`;
      context += `Profit Margin: ${profitMargin}%\n`;
    }
  }

  if (!context.trim()) {
    context = 'No business data is available yet. The user has not added any products, sales, customers, or expenses.';
  }

  return context;
}

// ────────────────────────────────────────────────────────
// Chat with AI Business Assistant — Gemini Powered
// ────────────────────────────────────────────────────────

// @desc    Chat with AI Business Assistant
// @route   POST /api/ai/chat
// @access  Private
export const chatWithAI = async (req, res) => {
  try {
    const { message, history } = req.body;
    const userId = req.user._id;

    if (!message || !message.trim()) {
      return res.status(400).json({ message: 'Message is required' });
    }

    // Build business context from MongoDB
    const businessContext = await buildBusinessContext(userId, message);

    // Limit chat history to prevent excessive token usage
    const chatHistory = Array.isArray(history) ? history.slice(-6) : [];

    // Generate response via Gemini
    const reply = await generateResponse(message.trim(), businessContext, chatHistory);

    res.json({ reply });
  } catch (error) {
    console.error('AI Assistant error:', error);
    res.status(500).json({
      message: error.message || 'AI service is currently unavailable. Please try again.',
      reply: error.message || 'Sorry, I encountered an error while processing your request. Please try again.',
    });
  }
};

// ────────────────────────────────────────────────────────
// AI Predictions — Real data + Gemini explanation
// ────────────────────────────────────────────────────────

// Global in-memory cache for model training state per user
const userModelCache = new Map();

// @desc    Get AI Demand & Revenue Predictions
// @route   GET /api/ai/predictions
// @access  Private
export const getPredictions = async (req, res) => {
  try {
    const userId = req.user._id;
    const horizon = parseInt(req.query.horizon || '30', 10);
    const category = req.query.category || 'all';
    const sensitivity = req.query.sensitivity || 'balanced';

    // Verify if the user actually has sales transactions recorded
    const salesCount = await Sale.countDocuments({ user: userId });
    if (salesCount === 0) {
      const timeline = [];
      const now = new Date();
      const step = horizon === 15 ? 3 : horizon > 15 ? 7 : 1;
      const count = horizon === 15 ? 5 : horizon > 15 ? 4 : 7;
      
      timeline.push({
        month: 'Today',
        actual: 0,
        predicted: 0,
        lowerBound: 0,
        upperBound: 0,
        revenuePredicted: 0,
        isForecast: false,
      });

      for (let i = 1; i <= count; i++) {
        const d = new Date(now);
        d.setDate(d.getDate() + i * step);
        timeline.push({
          month: d.toLocaleDateString('en-US', { month: 'short', day: 'numeric' }),
          actual: null,
          predicted: 0,
          lowerBound: 0,
          upperBound: 0,
          revenuePredicted: 0,
          isForecast: true,
        });
      }

      const productsCount = await Product.countDocuments({ user: userId });

      return res.json({
        success: true,
        mlSource: 'no-data',
        parameters: { horizon, category, sensitivity },
        dataQuality: {
          hasRealSalesData: false,
          totalSalesRecords: 0,
          totalProducts: productsCount,
          note: 'No sales transactions recorded yet. Record sales to begin AI demand forecasting.',
        },
        kpis: {
          expectedRevenue: 0,
          expectedRevenueFormatted: 'Rs. 0',
          growthRate: 0,
          highestDemandCategory: 'N/A',
          categoryGrowth: 0,
          confidenceScore: 0,
          modelAccuracy: 0,
          rSquared: 0.0,
          mae: 0.0,
          rmse: 0.0,
          totalPredictedUnits: 0,
          criticalStockoutsCount: 0,
        },
        demandData: timeline,
        categoryData: [],
        stockoutRisks: [],
        modelMeta: {
          version: 'Threadly-Forecast v3.0',
          algorithm: 'No Sales Data (Awaiting transactions)',
          lastTrained: new Date().toISOString(),
          confidenceScore: 0,
          accuracy: 0,
          mae: 0.0,
          rmse: 0.0,
          rSquared: 0.0,
          epochs: 0,
          dataPointsUsed: 0,
        },
        categoriesList: ['all'],
      });
    }

    // 1. Attempt calling the dedicated Python Machine Learning microservice
    const mlUrl = getMlBaseUrl();
    let mlFallbackReason = null;
    try {
      const mlResponse = await fetch(`${mlUrl}/predict`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(
          buildMlPayload({
            userId: userId.toString(),
            horizon,
            category,
            sensitivity,
          })
        ),
        signal: AbortSignal.timeout(ML_REQUEST_TIMEOUT_MS),
      });

      if (mlResponse.ok) {
        const mlData = await mlResponse.json();
        return res.json({ ...mlData, mlSource: 'python-ml' });
      } else {
        const errDetail = await mlResponse.text();
        mlFallbackReason = `Python ML service returned HTTP ${mlResponse.status}`;
        console.warn(`ML Service HTTP ${mlResponse.status}: ${errDetail}`);
      }
    } catch (mlErr) {
      mlFallbackReason = mlErr.name === 'TimeoutError'
        ? 'Python ML service timed out'
        : 'Python ML service unreachable';
      console.warn('ML Service unreachable, using internal baseline:', mlErr.message);
    }

    const [products, sales] = await Promise.all([
      Product.find({ user: userId }).lean(),
      Sale.find({ user: userId }).sort({ date: -1 }).lean(),
    ]);

    // Sensitivity multiplier for predictions
    const growthMultipliers = {
      conservative: 1.08,
      balanced: 1.22,
      aggressive: 1.38,
    };
    const multiplier = growthMultipliers[sensitivity] || 1.22;

    // Filter products if category is selected
    const filteredProducts =
      category === 'all'
        ? products
        : products.filter((p) => (p.category || '').toLowerCase() === category.toLowerCase());

    const totalStock = filteredProducts.reduce((sum, p) => sum + (p.stock || 0), 0);
    const avgPrice =
      filteredProducts.length > 0
        ? Math.round(filteredProducts.reduce((sum, p) => sum + (p.price || 0), 0) / filteredProducts.length)
        : 2500;

    // Build timeline based on horizon
    const now = new Date();
    const monthNames = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    const timeline = [];

    // ── Calculate actual daily sales from real data ──
    const salesByDate = {};
    sales.forEach((s) => {
      const d = new Date(s.date || s.createdAt);
      const key = d.toISOString().slice(0, 10);
      if (!salesByDate[key]) salesByDate[key] = { units: 0, revenue: 0 };
      (s.items || []).forEach((it) => {
        salesByDate[key].units += it.qty || 0;
      });
      salesByDate[key].revenue += s.totalAmount || 0;
    });

    const dailyEntries = Object.entries(salesByDate).sort((a, b) => a[0].localeCompare(b[0]));
    const hasRealData = dailyEntries.length > 0;

    // Calculate average daily velocity from real data
    let avgDailyUnits = 0;
    let avgDailyRevenue = 0;
    if (hasRealData) {
      const totalUnits = dailyEntries.reduce((sum, [, d]) => sum + d.units, 0);
      const totalRevenue = dailyEntries.reduce((sum, [, d]) => sum + d.revenue, 0);
      const daySpan = Math.max(1, dailyEntries.length);
      avgDailyUnits = Math.round(totalUnits / daySpan);
      avgDailyRevenue = Math.round(totalRevenue / daySpan);
    } else {
      // Zero baseline when no sales data yet
      avgDailyUnits = 0;
      avgDailyRevenue = 0;
    }

    if (horizon <= 15) {
      // Daily timeline
      const step = horizon === 15 ? 3 : 1;
      const daysPast = horizon === 15 ? 6 : 5;

      // Historical days
      for (let i = daysPast; i >= 1; i -= step) {
        const d = new Date(now);
        d.setDate(d.getDate() - i);
        const dayLabel = d.toLocaleDateString('en-US', { month: 'short', day: 'numeric' });
        const dateKey = d.toISOString().slice(0, 10);

        const actualData = salesByDate[dateKey];
        const units = actualData ? actualData.units : 0;
        const rev = actualData ? actualData.revenue : 0;

        timeline.push({
          month: dayLabel,
          actual: units,
          predicted: Math.round(units * (hasRealData ? 1.05 : 0)),
          lowerBound: Math.round(units * (hasRealData ? 0.92 : 0)),
          upperBound: Math.round(units * (hasRealData ? 1.15 : 0)),
          revenuePredicted: Math.round(rev * (hasRealData ? 1.05 : 0)),
          isForecast: false,
        });
      }

      // Today
      const todayKey = now.toISOString().slice(0, 10);
      const todayActual = salesByDate[todayKey];
      const todayUnits = todayActual ? todayActual.units : 0;
      const todayRev = todayActual ? todayActual.revenue : 0;
      timeline.push({
        month: 'Today',
        actual: todayUnits,
        predicted: todayUnits,
        lowerBound: Math.round(todayUnits * 0.95),
        upperBound: Math.round(todayUnits * 1.1),
        revenuePredicted: todayRev,
        isForecast: false,
      });

      // Forward projected days
      for (let i = 1; i <= horizon; i += step) {
        const d = new Date(now);
        d.setDate(d.getDate() + i);
        const dayLabel = d.toLocaleDateString('en-US', { month: 'short', day: 'numeric' });
        const variance = sensitivity === 'aggressive' ? 0.18 : sensitivity === 'conservative' ? 0.08 : 0.12;
        const growthFactor = 1 + (i / horizon) * (multiplier - 1);
        const projectedUnits = Math.round(avgDailyUnits * growthFactor);
        const projectedRev = Math.round(avgDailyRevenue * growthFactor);

        timeline.push({
          month: dayLabel,
          actual: null,
          predicted: projectedUnits,
          lowerBound: Math.round(projectedUnits * (1 - variance)),
          upperBound: Math.round(projectedUnits * (1 + variance)),
          revenuePredicted: projectedRev,
          isForecast: true,
        });
      }
    } else {
      // Monthly timeline (30+ days)
      const forecastMonthsCount = Math.max(2, Math.min(6, Math.ceil(horizon / 30)));

      // Historical months (last 3)
      for (let i = 2; i >= 0; i--) {
        const d = new Date(now.getFullYear(), now.getMonth() - i, 1);
        const mName = monthNames[d.getMonth()];

        // Get actual monthly data from sales
        const monthSales = sales.filter((s) => {
          const sDate = new Date(s.date || s.createdAt);
          return sDate.getFullYear() === d.getFullYear() && sDate.getMonth() === d.getMonth();
        });

        let actualUnits = 0;
        let actualRevenue = 0;
        monthSales.forEach((s) => {
          (s.items || []).forEach((it) => {
            actualUnits += it.qty || 0;
          });
          actualRevenue += s.totalAmount || 0;
        });

        // Use real data if available, otherwise 0
        const baseUnits = actualUnits;
        const baseRev = actualRevenue;

        timeline.push({
          month: mName,
          actual: baseUnits,
          predicted: Math.round(baseUnits * 1.04),
          lowerBound: Math.round(baseUnits * 0.95),
          upperBound: Math.round(baseUnits * 1.12),
          revenuePredicted: Math.round(baseRev * 1.04),
          isForecast: false,
        });
      }

      // Future forecasted months
      const lastHistorical = timeline[timeline.length - 1];
      let runningUnits = lastHistorical.predicted;

      for (let i = 1; i <= forecastMonthsCount; i++) {
        const d = new Date(now.getFullYear(), now.getMonth() + i, 1);
        const mName = monthNames[d.getMonth()];

        // Seasonal factor for clothing (winter/wedding season boost)
        const seasonalFactor = d.getMonth() === 11 || d.getMonth() === 2 || d.getMonth() === 3 ? 1.25 : 1.08;
        runningUnits = Math.round(runningUnits * (multiplier / 1.15) * seasonalFactor);
        const runningRevenue = Math.round(runningUnits * avgPrice * 1.05);
        const variance = sensitivity === 'aggressive' ? 0.18 : sensitivity === 'conservative' ? 0.08 : 0.12;

        timeline.push({
          month: mName,
          actual: null,
          predicted: runningUnits,
          lowerBound: Math.round(runningUnits * (1 - variance)),
          upperBound: Math.round(runningUnits * (1 + variance)),
          revenuePredicted: runningRevenue,
          isForecast: true,
        });
      }
    }

    // Category trends
    const allCategories = Array.from(new Set(products.map((p) => p.category).filter(Boolean)));
    const defaultCategories = allCategories;

    // Calculate actual sales per category
    const categorySales = {};
    sales.forEach((sale) => {
      (sale.items || []).forEach((item) => {
        // Find product to get category
        const product = products.find(
          (p) => p._id.toString() === (item.product || '').toString() || p.productId === item.productId
        );
        const cat = product?.category || 'Other';
        if (!categorySales[cat]) categorySales[cat] = { units: 0, revenue: 0 };
        categorySales[cat].units += item.qty || 0;
        categorySales[cat].revenue += (item.price || 0) * (item.qty || 0);
      });
    });

    const categoryTrends = hasRealData && defaultCategories.length > 0
      ? defaultCategories
          .map((cat) => {
            const catProducts = products.filter((p) => p.category === cat);
            const catStock = catProducts.reduce((s, p) => s + (p.stock || 0), 0);
            const catSales = categorySales[cat] || { units: 0, revenue: 0 };

            const demandScore = catSales.units > 0
              ? Math.min(98, Math.round(50 + catSales.units * 2))
              : 0;
            const growthPct = catSales.units > 0
              ? Math.round((catSales.units / Math.max(1, catStock)) * 100 * (multiplier - 0.2))
              : 0;
            const predictedUnits = Math.round(
              (catSales.units > 0 ? catSales.units : 0) * (horizon / 60) * (multiplier / 1.1)
            );
            const projectedRevenue = predictedUnits * (avgPrice || 0);

            return {
              name: cat,
              demand: demandScore,
              predictedUnits,
              projectedRevenue,
              trend: `+${growthPct}%`,
              growthPct,
              stockCount: catStock,
              productCount: catProducts.length,
            };
          })
          .sort((a, b) => b.growthPct - a.growthPct)
      : [];

    // Stockout Risks Analysis — use real product data only if sales exist
    const stockoutProducts = filteredProducts.length > 0 ? filteredProducts : products;
    const stockoutRisks = (hasRealData && stockoutProducts.length > 0)
      ? stockoutProducts
          .filter((p) => p.stock <= 20) // only products with stock ≤ 20
          .map((p) => {
            // Calculate daily velocity from actual sales
            const productSales = sales.flatMap((s) =>
              (s.items || []).filter(
                (it) => (it.product || '').toString() === p._id.toString() || it.productId === p.productId
              )
            );
            const totalUnitsSold = productSales.reduce((sum, it) => sum + (it.qty || 0), 0);
            const daySpan = hasRealData
              ? Math.max(7, Math.ceil((Date.now() - new Date(dailyEntries[0]?.[0] || Date.now()).getTime()) / 86400000))
              : 30;
            const dailyVelocity = Math.max(0.1, Number((totalUnitsSold / daySpan).toFixed(1)));
            const daysRemaining = Math.max(1, Math.round(p.stock / dailyVelocity));
            const riskLevel = daysRemaining <= 6 ? 'Critical' : daysRemaining <= 14 ? 'Warning' : 'Low';
            const recommendedReorder = Math.max(15, Math.round(dailyVelocity * (horizon / 2)));

            return {
              id: p._id,
              name: p.name,
              category: p.category || 'General',
              currentStock: p.stock,
              price: p.price,
              dailyVelocity,
              daysRemaining,
              riskLevel,
              recommendedReorder,
              suggestedBudget: Math.round(recommendedReorder * (p.costPrice || p.price * 0.6)),
            };
          })
          .sort((a, b) => a.daysRemaining - b.daysRemaining)
      : [];

    // Model metadata — clearly based on data quality
    const dataPointCount = hasRealData ? sales.length * 3 + products.length * 2 : 0;
    const confidenceScore = hasRealData
      ? Math.min(96, 70 + Math.min(25, sales.length * 0.5))
      : 0;
    const modelAccuracy = hasRealData
      ? Math.min(97, 72 + Math.min(23, sales.length * 0.4))
      : 0;

    const userCache = userModelCache.get(userId.toString()) || {
      version: 'Threadly-Fallback v2.6',
      algorithm: hasRealData
        ? 'Node.js Heuristic Fallback (Linear Trend + Seasonal Adjustment)'
        : 'No Sales Data (Awaiting transactions)',
      lastTrained: new Date().toISOString(),
      confidenceScore,
      accuracy: modelAccuracy,
      mae: hasRealData ? Number((100 / Math.max(1, sales.length)).toFixed(1)) : 0.0,
      rSquared: hasRealData ? Number((0.6 + Math.min(0.35, sales.length * 0.007)).toFixed(3)) : 0.0,
      epochs: hasRealData ? 1 : 0,
      dataPointsUsed: dataPointCount,
    };

    // Aggregate totals for KPI cards
    const forecastedRows = timeline.filter((t) => t.isForecast);
    const totalPredictedRevenue = hasRealData ? forecastedRows.reduce((sum, r) => sum + r.revenuePredicted, 0) : 0;
    const totalPredictedUnits = hasRealData ? forecastedRows.reduce((sum, r) => sum + r.predicted, 0) : 0;
    const topCategory = categoryTrends[0] || { name: 'N/A', growthPct: 0 };

    res.json({
      success: true,
      mlSource: 'node-fallback',
      mlFallbackReason: mlFallbackReason || 'Python ML service unavailable',
      parameters: { horizon, category, sensitivity },
      dataQuality: {
        hasRealSalesData: hasRealData,
        totalSalesRecords: sales.length,
        totalProducts: products.length,
        note: hasRealData
          ? `Forecast based on ${sales.length} actual sales records.`
          : 'No sales data available. Record sales to generate accurate AI demand forecasting.',
      },
      kpis: {
        expectedRevenue: totalPredictedRevenue,
        expectedRevenueFormatted:
          totalPredictedRevenue > 1000000
            ? `Rs. ${(totalPredictedRevenue / 1000000).toFixed(2)}M`
            : totalPredictedRevenue > 0
            ? `Rs. ${(totalPredictedRevenue / 1000).toFixed(0)}k`
            : 'Rs. 0',
        growthRate: hasRealData ? (Math.round((multiplier - 1) * 100) + 6) : 0,
        highestDemandCategory: topCategory.name,
        categoryGrowth: topCategory.growthPct,
        confidenceScore: userCache.confidenceScore,
        modelAccuracy: userCache.accuracy,
        totalPredictedUnits,
        criticalStockoutsCount: stockoutRisks.filter((r) => r.riskLevel === 'Critical').length,
      },
      demandData: timeline,
      categoryData: categoryTrends,
      stockoutRisks,
      modelMeta: userCache,
      categoriesList: ['all', ...allCategories],
    });
  } catch (error) {
    console.error('Predictions API error:', error);
    res.status(500).json({ message: error.message });
  }
};

// @desc    Trigger AI Model Re-training & Fine-tuning
// @route   POST /api/ai/predictions/update-model
// @access  Private
export const updateModelPredictions = async (req, res) => {
  try {
    const userId = req.user._id;
    const mlUrl = getMlBaseUrl();

    try {
      const mlResponse = await fetch(`${mlUrl}/train`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(
          buildMlPayload({
            userId: userId.toString(),
          })
        ),
        signal: AbortSignal.timeout(ML_REQUEST_TIMEOUT_MS),
      });

      if (!mlResponse.ok) {
        const errDetail = await mlResponse.text();
        console.warn(`ML Training HTTP ${mlResponse.status}: ${errDetail}`);
        return res.status(502).json({
          success: false,
          mlSource: 'python-ml',
          message: `Python ML training service returned HTTP ${mlResponse.status}.`,
        });
      }

      const trainResult = await mlResponse.json();
      if (!trainResult.success) {
        return res.status(400).json({
          success: false,
          mlSource: 'python-ml',
          message: trainResult.message || 'Model training could not be completed.',
          dataQuality: trainResult.data_quality,
        });
      }

      return res.json({
        success: true,
        mlSource: 'python-ml',
        message: trainResult.message,
        modelMeta: trainResult.modelMeta,
        dataQuality: trainResult.data_quality,
      });
    } catch (mlErr) {
      console.warn('ML Training service unavailable:', mlErr.message);
      return res.status(503).json({
        success: false,
        mlSource: 'unavailable',
        message:
          mlErr.name === 'TimeoutError'
            ? 'Python ML training service timed out. Please try again.'
            : 'Python ML training service is unavailable. Verify ML_SERVICE_URL and ensure the ML service is running.',
      });
    }
  } catch (error) {
    console.error('Update model error:', error);
    res.status(500).json({ message: error.message });
  }
};

// @desc    Explain ML Forecast with Gemini AI
// @route   POST /api/ai/predictions/explain
// @access  Private
export const explainPredictions = async (req, res) => {
  try {
    const { forecastData } = req.body;
    if (!forecastData) {
      return res.status(400).json({ message: 'forecastData object is required' });
    }
    const explanation = await explainForecast(forecastData);
    res.json({ success: true, explanation });
  } catch (error) {
    console.error('Forecast explanation error:', error);
    res.status(500).json({ message: error.message || 'Failed to explain forecast' });
  }
};

// ────────────────────────────────────────────────────────
// AI Insights — Gemini-powered insights from real data
// ────────────────────────────────────────────────────────

// @desc    Get AI-generated business insights
// @route   GET /api/ai/insights
// @access  Private
export const getInsights = async (req, res) => {
  try {
    const userId = req.user._id;

    // Gather business data
    const [products, sales, customers, expenses] = await Promise.all([
      Product.find({ user: userId }).lean(),
      Sale.find({ user: userId }).lean(),
      Customer.find({ user: userId }).lean(),
      Expense.find({ user: userId }).lean(),
    ]);

    const totalRevenue = sales.reduce((sum, s) => sum + (s.totalAmount || 0), 0);
    const totalExpenses = expenses.reduce((sum, e) => sum + (e.amount || 0), 0);
    const lowStock = products.filter((p) => p.stock <= 10);
    const outOfStock = products.filter((p) => p.stock === 0);

    // Build compact data summary for Gemini
    const businessData = {
      totalProducts: products.length,
      totalSales: sales.length,
      totalCustomers: customers.length,
      totalRevenue,
      totalExpenses,
      netProfit: totalRevenue - totalExpenses,
      lowStockCount: lowStock.length,
      outOfStockCount: outOfStock.length,
      lowStockItems: lowStock.map((p) => ({ name: p.name, stock: p.stock, category: p.category })),
      categories: [...new Set(products.map((p) => p.category).filter(Boolean))],
      avgOrderValue: sales.length > 0 ? Math.round(totalRevenue / sales.length) : 0,
      topCustomer: customers.sort((a, b) => (b.totalSpent || 0) - (a.totalSpent || 0))[0]?.name || 'N/A',
    };

    // Generate insights via Gemini
    const rawInsights = await generateInsights(businessData);

    // Parse JSON response from Gemini
    let insights = [];
    try {
      // Clean up potential markdown code blocks
      const cleaned = rawInsights.replace(/```json\n?/g, '').replace(/```\n?/g, '').trim();
      insights = JSON.parse(cleaned);
    } catch {
      // Fallback: generate basic insights from data
      insights = [];
      if (lowStock.length > 0) {
        insights.push({
          title: 'Low Stock Alert',
          description: `${lowStock.length} products have low stock (≤10 units). Restock soon to avoid missed sales.`,
          type: 'warning',
          severity: 'high',
          action: 'Review and reorder low-stock items immediately.',
        });
      }
      if (sales.length === 0) {
        insights.push({
          title: 'No Sales Recorded',
          description: 'Start recording sales to unlock AI-powered analytics and forecasting.',
          type: 'info',
          severity: 'medium',
          action: 'Add your first sale from the POS or Sales page.',
        });
      }
      if (totalExpenses > totalRevenue && totalRevenue > 0) {
        insights.push({
          title: 'Expenses Exceed Revenue',
          description: `Your expenses (PKR ${totalExpenses.toLocaleString()}) are higher than revenue (PKR ${totalRevenue.toLocaleString()}).`,
          type: 'risk',
          severity: 'high',
          action: 'Review expense categories and identify areas to reduce costs.',
        });
      }
    }

    res.json({ success: true, insights });
  } catch (error) {
    console.error('AI Insights error:', error);
    res.status(500).json({ message: error.message || 'Failed to generate insights.' });
  }
};
