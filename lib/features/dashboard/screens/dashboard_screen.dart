import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/apparel_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/providers/navigation_provider.dart';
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

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(dashboardProvider);
    final authState = ref.watch(authProvider);
    final userName = authState.user?.name.isNotEmpty == true
        ? authState.user!.name
        : 'Store Owner';
    final storeName = authState.business?.businessName.isNotEmpty == true
        ? authState.business!.businessName
        : 'Threadly Boutique';

    return RefreshIndicator(
      onRefresh: () =>
          ref.read(dashboardProvider.notifier).loadStats(period: state.periodDays),
      child: CustomScrollView(
        slivers: [
          if (state.isOfflineFallback)
            SliverToBoxAdapter(
              child: _OfflineBanner(),
            ),

          // Dark Green Boutique Hero Banner
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      AppColors.forestDeep,
                      AppColors.forestDark,
                      AppColors.forestPrimary,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.forestDark.withValues(alpha: 0.22),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                                color: Colors.white.withValues(alpha: 0.16)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.storefront_rounded,
                                  size: 13, color: Color(0xFF6EE7B7)),
                              const SizedBox(width: 5),
                              Text(
                                storeName,
                                style: const TextStyle(
                                  color: Color(0xFFA7F3D0),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: AppColors.emeraldAccent.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                                color: AppColors.emeraldAccent
                                    .withValues(alpha: 0.35)),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.circle,
                                  size: 8, color: Color(0xFF34D399)),
                              SizedBox(width: 5),
                              Text(
                                'Store Live & Open',
                                style: TextStyle(
                                  color: Color(0xFFD1FAE5),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            DateFormat('EEE, dd MMM yyyy')
                                .format(DateTime.now()),
                            style: const TextStyle(
                              color: Color(0xFFD1D5DB),
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      '${_greeting()}, $userName',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Here is your live boutique performance, inventory health & AI outlook.',
                      style: TextStyle(
                        color: Color(0xCCFFFFFF),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ElevatedButton.icon(
                          onPressed: () => ref
                              .read(activeModuleProvider.notifier)
                              .state = AppModule.pos,
                          icon: const Icon(Icons.point_of_sale_rounded, size: 16),
                          label: const Text('Open POS Counter'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppColors.forestDark,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 10),
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => ref
                              .read(activeModuleProvider.notifier)
                              .state = AppModule.aiAssistant,
                          icon: const Icon(Icons.auto_awesome_rounded,
                              size: 16, color: Colors.white),
                          label: const Text('Ask AI Assistant',
                              style: TextStyle(color: Colors.white)),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(
                                color: Colors.white.withValues(alpha: 0.3)),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 10),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Period selector
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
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
                        color: (selected ? Colors.white : (Theme.of(context).brightness == Brightness.dark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight)),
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

          // 4 KPI cards with module shortcuts
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            sliver: SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount:
                    MediaQuery.sizeOf(context).width >= 720 ? 4 : 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.38,
              ),
              delegate: SliverChildListDelegate([
                _KpiCard(
                  title: "Today's Sales",
                  value: ApparelConstants.formatCurrency(
                      state.stats.todaySales),
                  subtitle: '${state.stats.todayOrdersCount} orders',
                  shortcutLabel: '+ Add',
                  onTap: () => ref
                      .read(activeModuleProvider.notifier)
                      .state = AppModule.pos,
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
                  subtitle: '${state.stats.totalSalesCount} orders',
                  shortcutLabel: 'History ›',
                  onTap: () => ref
                      .read(activeModuleProvider.notifier)
                      .state = AppModule.sales,
                  icon: Icons.bar_chart_rounded,
                  iconColor: AppColors.info,
                  isLoading: state.isLoading,
                ),
                _KpiCard(
                  title: 'Clothing Catalog',
                  value: state.stats.totalProducts.toString(),
                  subtitle: state.stats.lowStockCount > 0
                      ? '${state.stats.lowStockCount} low stock'
                      : 'All stocked',
                  shortcutLabel: 'Inventory ›',
                  onTap: () => ref
                      .read(activeModuleProvider.notifier)
                      .state = AppModule.inventory,
                  icon: Icons.inventory_2_rounded,
                  iconColor: AppColors.warning,
                  badge: state.stats.lowStockCount > 0
                      ? _AlertBadge('${state.stats.lowStockCount} low')
                      : null,
                  isLoading: state.isLoading,
                ),
                _KpiCard(
                  title: 'Predicted Sales',
                  value: ApparelConstants.formatCurrency(
                      state.stats.predictedSales),
                  subtitle: '${state.periodDays}-day AI forecast',
                  shortcutLabel: 'Insights ›',
                  onTap: () => ref
                      .read(activeModuleProvider.notifier)
                      .state = AppModule.predictions,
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
    this.shortcutLabel,
    this.onTap,
    this.badge,
    this.isLoading = false,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final String? shortcutLabel;
  final VoidCallback? onTap;
  final Widget? badge;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: iconColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(icon, color: iconColor, size: 17),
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
                                fontWeight: FontWeight.w800,
                              ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                  const SizedBox(height: 3),
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: AppColors.textSecondaryLight,
                                fontSize: 10,
                              ),
                        ),
                      ),
                      if (shortcutLabel != null)
                        Text(
                          shortcutLabel!,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.forestDark,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ],
          ),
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
