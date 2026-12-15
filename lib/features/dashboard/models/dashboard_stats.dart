class SalesChartPoint {
  const SalesChartPoint({required this.name, required this.sales});

  final String name;
  final double sales;

  factory SalesChartPoint.fromJson(Map<String, dynamic> json) {
    return SalesChartPoint(
      name: (json['name'] ?? '').toString(),
      sales: (json['sales'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class TopProductStat {
  const TopProductStat({
    required this.name,
    required this.qty,
    required this.revenue,
  });

  final String name;
  final int qty;
  final double revenue;

  factory TopProductStat.fromJson(Map<String, dynamic> json) {
    return TopProductStat(
      name: (json['name'] ?? '').toString(),
      qty: (json['qty'] as num?)?.toInt() ?? 0,
      revenue: (json['revenue'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class RecentSaleSummary {
  const RecentSaleSummary({
    required this.id,
    required this.receiptNumber,
    required this.customerName,
    required this.customerPhone,
    required this.totalAmount,
    required this.paymentMethod,
    required this.date,
    required this.itemsCount,
    required this.itemsPreview,
  });

  final String id;
  final String receiptNumber;
  final String customerName;
  final String customerPhone;
  final double totalAmount;
  final String paymentMethod;
  final DateTime? date;
  final int itemsCount;
  final String itemsPreview;

  factory RecentSaleSummary.fromJson(Map<String, dynamic> json) {
    return RecentSaleSummary(
      id: (json['_id'] ?? '').toString(),
      receiptNumber: (json['receiptNumber'] ?? '').toString(),
      customerName: (json['customerName'] ?? 'Walk-in Customer').toString(),
      customerPhone: (json['customerPhone'] ?? '').toString(),
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0.0,
      paymentMethod: (json['paymentMethod'] ?? 'Cash').toString(),
      date: DateTime.tryParse((json['date'] ?? '').toString()),
      itemsCount: (json['itemsCount'] as num?)?.toInt() ?? 0,
      itemsPreview: (json['itemsPreview'] ?? 'Clothing item').toString(),
    );
  }
}

class DashboardStats {
  const DashboardStats({
    this.todaySales = 0,
    this.todayOrdersCount = 0,
    this.yesterdaySales = 0,
    this.yesterdayOrdersCount = 0,
    this.todayGrowth = 0,
    this.totalRevenue = 0,
    this.totalSalesCount = 0,
    this.totalProducts = 0,
    this.lowStockCount = 0,
    this.outOfStockCount = 0,
    this.predictedSales = 0,
    this.periodDays = 7,
    this.chartData = const [],
    this.recentSales = const [],
    this.topProducts = const [],
  });

  final double todaySales;
  final int todayOrdersCount;
  final double yesterdaySales;
  final int yesterdayOrdersCount;
  final int todayGrowth;
  final double totalRevenue;
  final int totalSalesCount;
  final int totalProducts;
  final int lowStockCount;
  final int outOfStockCount;
  final double predictedSales;
  final int periodDays;
  final List<SalesChartPoint> chartData;
  final List<RecentSaleSummary> recentSales;
  final List<TopProductStat> topProducts;

  factory DashboardStats.fromJson(Map<String, dynamic> json) {
    final chartList = (json['chartData'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(SalesChartPoint.fromJson)
        .toList();
    final recentList = (json['recentSales'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(RecentSaleSummary.fromJson)
        .toList();
    final topList = (json['topProducts'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(TopProductStat.fromJson)
        .toList();

    return DashboardStats(
      todaySales: (json['todaySales'] as num?)?.toDouble() ?? 0.0,
      todayOrdersCount: (json['todayOrdersCount'] as num?)?.toInt() ?? 0,
      yesterdaySales: (json['yesterdaySales'] as num?)?.toDouble() ?? 0.0,
      yesterdayOrdersCount: (json['yesterdayOrdersCount'] as num?)?.toInt() ?? 0,
      todayGrowth: (json['todayGrowth'] as num?)?.toInt() ?? 0,
      totalRevenue: (json['totalRevenue'] as num?)?.toDouble() ?? 0.0,
      totalSalesCount: (json['totalSalesCount'] as num?)?.toInt() ?? 0,
      totalProducts: (json['totalProducts'] as num?)?.toInt() ?? 0,
      lowStockCount: (json['lowStockCount'] as num?)?.toInt() ?? 0,
      outOfStockCount: (json['outOfStockCount'] as num?)?.toInt() ?? 0,
      predictedSales: (json['predictedSales'] as num?)?.toDouble() ?? 0.0,
      periodDays: (json['periodDays'] as num?)?.toInt() ?? 7,
      chartData: chartList,
      recentSales: recentList,
      topProducts: topList,
    );
  }
}
