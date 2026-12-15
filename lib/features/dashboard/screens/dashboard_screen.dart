import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/apparel_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../models/dashboard_stats.dart';
import '../providers/dashboard_provider.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(dashboardProvider.notifier).loadStats();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(dashboardProvider);

    return RefreshIndicator(
      onRefresh: () =>
          ref.read(dashboardProvider.notifier).loadStats(period: state.periodDays),
      child: CustomScrollView(
        slivers: [
          if (state.isOfflineFallback)
            SliverToBoxAdapter(
              child: _OfflineBanner(),
            ),

          // Period selector
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Row(
                children: [7, 15, 30].map((days) {
                  final selected = state.periodDays == days;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text('$days Days'),
                      selected: selected,
                      selectedColor: AppColors.forestDark,
                      labelStyle: TextStyle(
                        color: selected ? Colors.white : null,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                      onSelected: (_) => ref
                          .read(dashboardProvider.notifier)
                          .loadStats(period: days),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          // KPI cards
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            sliver: SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount:
                    MediaQuery.sizeOf(context).width >= 720 ? 4 : 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.5,
              ),
              delegate: SliverChildListDelegate([
                _KpiCard(
                  title: "Today's Sales",
                  value: ApparelConstants.formatCurrency(
                      state.stats.todaySales),
                  subtitle: '${state.stats.todayOrdersCount} orders',
                  icon: Icons.today_rounded,
                  iconColor: AppColors.success,
                  badge: state.stats.todayGrowth != 0
                      ? _GrowthBadge(growth: state.stats.todayGrowth)
                      : null,
                  isLoading: state.isLoading,
                ),
                _KpiCard(
                  title: 'Total Revenue',
                  value: ApparelConstants.formatCurrency(
                      state.stats.totalRevenue),
                  subtitle: '${state.stats.totalSalesCount} sales total',
                  icon: Icons.bar_chart_rounded,
                  iconColor: AppColors.info,
                  isLoading: state.isLoading,
                ),
                _KpiCard(
                  title: 'Inventory',
                  value: state.stats.totalProducts.toString(),
                  subtitle: 'products',
                  icon: Icons.inventory_2_rounded,
                  iconColor: AppColors.warning,
                  badge: state.stats.lowStockCount > 0
                      ? _AlertBadge('${state.stats.lowStockCount} low')
                      : null,
                  isLoading: state.isLoading,
                ),
                _KpiCard(
                  title: 'AI Predicted',
                  value: ApparelConstants.formatCurrency(
                      state.stats.predictedSales),
                  subtitle: 'next ${state.stats.periodDays} days',
                  icon: Icons.auto_awesome_rounded,
                  iconColor: const Color(0xFF8B5CF6),
                  isLoading: state.isLoading,
                ),
              ]),
            ),
          ),

          // Sales chart
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
              child: _SalesChart(
                chartData: state.stats.chartData,
                isLoading: state.isLoading,
                periodDays: state.periodDays,
              ),
            ),
          ),

          // Top products
          if (state.stats.topProducts.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                child: _TopProductsRow(
                    products: state.stats.topProducts,
                    isLoading: state.isLoading),
              ),
            ),

          // Recent sales
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
              child: _RecentSalesList(
                  sales: state.stats.recentSales, isLoading: state.isLoading),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }
}

// ── Offline Banner ──────────────────────────────────────────────────────────

class _OfflineBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.warning.withValues(alpha: 0.1),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_rounded,
              color: AppColors.warning, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Showing cached data — you are offline.',
              style: TextStyle(
                  color: AppColors.warning.withValues(alpha: 0.9),
                  fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

// ── KPI Card ─────────────────────────────────────────────────────────────────

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    this.badge,
    this.isLoading = false,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final Widget? badge;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: iconColor, size: 18),
                ),
                const Spacer(),
                ?badge,
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                isLoading
                    ? _shimmerBox(80, 20)
                    : Text(
                        value,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                const SizedBox(height: 2),
                Text(
                  title,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondaryLight,
                        fontSize: 11,
                      ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

Widget _shimmerBox(double w, double h) {
  return Container(
    width: w,
    height: h,
    decoration: BoxDecoration(
      color: AppColors.borderLight,
      borderRadius: BorderRadius.circular(6),
    ),
  );
}

// ── Growth / Alert badges ─────────────────────────────────────────────────

class _GrowthBadge extends StatelessWidget {
  const _GrowthBadge({required this.growth});
  final int growth;

  @override
  Widget build(BuildContext context) {
    final positive = growth >= 0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: (positive ? AppColors.success : AppColors.danger)
            .withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            positive
                ? Icons.arrow_upward_rounded
                : Icons.arrow_downward_rounded,
            size: 10,
            color: positive ? AppColors.success : AppColors.danger,
          ),
          Text(
            '${growth.abs()}%',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: positive ? AppColors.success : AppColors.danger,
            ),
          ),
        ],
      ),
    );
  }
}

class _AlertBadge extends StatelessWidget {
  const _AlertBadge(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: AppColors.warning),
      ),
    );
  }
}

// ── Sales Chart ───────────────────────────────────────────────────────────

class _SalesChart extends StatelessWidget {
  const _SalesChart({
    required this.chartData,
    required this.isLoading,
    required this.periodDays,
  });

  final List<SalesChartPoint> chartData;
  final bool isLoading;
  final int periodDays;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sales Trend — Last $periodDays Days',
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 160,
              child: isLoading || chartData.isEmpty
                  ? Center(
                      child: isLoading
                          ? const CircularProgressIndicator(strokeWidth: 2)
                          : Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.bar_chart_rounded,
                                    color: AppColors.borderLight, size: 40),
                                const SizedBox(height: 8),
                                Text('No sales data yet.',
                                    style: TextStyle(
                                        color: AppColors.textSecondaryLight,
                                        fontSize: 13)),
                              ],
                            ),
                    )
                  : LineChart(
                      LineChartData(
                        gridData: FlGridData(
                          show: true,
                          drawVerticalLine: false,
                          horizontalInterval: _yInterval(),
                          getDrawingHorizontalLine: (_) => FlLine(
                            color: AppColors.borderLight,
                            strokeWidth: 1,
                          ),
                        ),
                        titlesData: FlTitlesData(
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 48,
                              getTitlesWidget: (val, meta) => Text(
                                _formatAxisY(val),
                                style: const TextStyle(
                                    fontSize: 9,
                                    color: AppColors.textSecondaryLight),
                              ),
                            ),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 20,
                              interval: chartData.length <= 7 ? 1 : 2,
                              getTitlesWidget: (val, meta) {
                                final i = val.toInt();
                                if (i < 0 || i >= chartData.length) {
                                  return const SizedBox.shrink();
                                }
                                return Text(
                                  chartData[i].name,
                                  style: const TextStyle(
                                      fontSize: 9,
                                      color: AppColors.textSecondaryLight),
                                );
                              },
                            ),
                          ),
                          topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                        ),
                        borderData: FlBorderData(show: false),
                        lineBarsData: [
                          LineChartBarData(
                            spots: List.generate(
                              chartData.length,
                              (i) =>
                                  FlSpot(i.toDouble(), chartData[i].sales),
                            ),
                            isCurved: true,
                            curveSmoothness: 0.3,
                            color: AppColors.forestDark,
                            barWidth: 2.5,
                            isStrokeCapRound: true,
                            dotData: FlDotData(
                              show: chartData.length <= 10,
                              getDotPainter: (_, _, _, _) =>
                                  FlDotCirclePainter(
                                radius: 3,
                                color: Colors.white,
                                strokeWidth: 1.5,
                                strokeColor: AppColors.forestDark,
                              ),
                            ),
                            belowBarData: BarAreaData(
                              show: true,
                              gradient: LinearGradient(
                                colors: [
                                  AppColors.forestDark.withValues(alpha: 0.15),
                                  AppColors.forestDark.withValues(alpha: 0.0),
                                ],
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  double _yInterval() {
    if (chartData.isEmpty) return 1000;
    final maxVal = chartData.fold<double>(
        0, (m, p) => p.sales > m ? p.sales : m);
    if (maxVal <= 0) return 1000;
    return (maxVal / 4).ceilToDouble();
  }

  String _formatAxisY(double val) {
    if (val >= 1000000) return '${(val / 1000000).toStringAsFixed(1)}M';
    if (val >= 1000) return '${(val / 1000).toStringAsFixed(0)}k';
    return val.toInt().toString();
  }
}

// ── Top Products Row ──────────────────────────────────────────────────────

class _TopProductsRow extends StatelessWidget {
  const _TopProductsRow({
    required this.products,
    required this.isLoading,
  });

  final List<TopProductStat> products;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Top Selling Products',
          style: Theme.of(context)
              .textTheme
              .titleSmall
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 100,
          child: isLoading
              ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
              : ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: products.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (_, i) {
                    final p = products[i];
                    return Container(
                      width: 150,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardTheme.color,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.borderLight),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            p.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 12),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ApparelConstants.formatCurrency(p.revenue),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                    color: AppColors.forestDark),
                              ),
                              Text(
                                '${p.qty} units sold',
                                style: const TextStyle(
                                    fontSize: 10,
                                    color: AppColors.textSecondaryLight),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

// ── Recent Sales List ─────────────────────────────────────────────────────

class _RecentSalesList extends StatelessWidget {
  const _RecentSalesList({
    required this.sales,
    required this.isLoading,
  });

  final List<RecentSaleSummary> sales;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Recent Sales',
          style: Theme.of(context)
              .textTheme
              .titleSmall
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        if (isLoading)
          const Center(
              child: Padding(
            padding: EdgeInsets.all(16),
            child: CircularProgressIndicator(strokeWidth: 2),
          ))
        else if (sales.isEmpty)
          _EmptyState(
            icon: Icons.receipt_long_rounded,
            message: 'No sales recorded yet.\nStart your first sale from the POS.',
          )
        else
          Card(
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: sales.length,
              separatorBuilder: (_, _) =>
                  const Divider(height: 1, indent: 16, endIndent: 16),
              itemBuilder: (_, i) {
                final s = sales[i];
                final dateStr = s.date != null
                    ? DateFormat('dd MMM, hh:mm a').format(s.date!)
                    : '';
                return ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  leading: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.mintSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.receipt_rounded,
                        color: AppColors.forestMuted, size: 18),
                  ),
                  title: Text(
                    s.customerName,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  subtitle: Text(
                    '${s.receiptNumber} · $dateStr',
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.textSecondaryLight),
                  ),
                  trailing: Text(
                    ApparelConstants.formatCurrency(s.totalAmount),
                    style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: AppColors.forestDark),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.icon, required this.message});
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Center(
        child: Column(
          children: [
            Icon(icon, color: AppColors.borderLight, size: 48),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: AppColors.textSecondaryLight, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
