import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/apparel_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/loading_skeleton.dart';
import '../../inventory/providers/inventory_provider.dart';
import '../../sales/providers/sales_provider.dart';
import '../providers/analytics_provider.dart';

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  int _timeRange = 30;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadAll();
    });
  }

  Future<void> _loadAll() async {
    await Future.wait([
      ref.read(inventoryProvider.notifier).loadProducts(),
      ref.read(salesProvider.notifier).loadSales(),
      ref.read(predictionsProvider.notifier).loadPredictions(horizon: _timeRange),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final predState = ref.watch(predictionsProvider);
    final invState = ref.watch(inventoryProvider);
    final salesState = ref.watch(salesProvider);
    final width = MediaQuery.sizeOf(context).width;

    // Category breakdown from inventory
    final catMap = <String, int>{};
    for (final p in invState.products) {
      final c = p.category.isNotEmpty ? p.category : 'Other';
      catMap[c] = (catMap[c] ?? 0) + 1;
    }
    final totalProds = invState.products.isEmpty ? 1 : invState.products.length;
    final catEntries = catMap.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _loadAll,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Store Analytics & Forecast',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 2),
            const Text(
              'Historical vs Forecasted sales performance & category demand',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondaryLight),
            ),
            const SizedBox(height: 14),

            // Horizon chips: Next 7, 15, 30 Days
            Wrap(
              spacing: 8,
              children: [7, 15, 30].map((days) {
                final selected = _timeRange == days;
                return ChoiceChip(
                  label: Text('Next $days Days'),
                  selected: selected,
                  selectedColor: AppColors.forestDark,
                  labelStyle: TextStyle(
                    color: (selected ? Colors.white : (Theme.of(context).brightness == Brightness.dark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight)),
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                  onSelected: (_) {
                    setState(() => _timeRange = days);
                    ref
                        .read(predictionsProvider.notifier)
                        .loadPredictions(horizon: days);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // Summary KPI Row
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: width >= 720 ? 3 : 1,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: width >= 720 ? 2.1 : 3.2,
              children: [
                _AnalyticsKpi(
                  title: 'Expected Sales ($_timeRange d)',
                  value: ApparelConstants.formatCurrency(
                      predState.kpis.expectedRevenue),
                  badge: '+${predState.kpis.growthRate.toStringAsFixed(0)}%',
                  color: AppColors.forestDark,
                ),
                _AnalyticsKpi(
                  title: 'Historical Total Revenue',
                  value:
                      ApparelConstants.formatCurrency(salesState.totalRevenue),
                  badge: '${salesState.totalSalesCount} orders',
                  color: AppColors.info,
                ),
                _AnalyticsKpi(
                  title: 'Forecast Confidence',
                  value: '${predState.kpis.confidenceScore.toStringAsFixed(0)}%',
                  badge: predState.kpis.highestDemandCategory,
                  color: AppColors.success,
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Historical vs Forecasted Chart
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Sales Forecast (PKR)',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const Spacer(),
                        const _LegendDot(
                            color: AppColors.info, label: 'Historical'),
                        const SizedBox(width: 12),
                        const _LegendDot(
                            color: AppColors.emeraldAccent,
                            label: 'Forecasted'),
                      ],
                    ),
                    const SizedBox(height: 18),
                    if (predState.isLoading && predState.demandData.isEmpty)
                      const SkeletonBox(height: 200)
                    else if (predState.demandData.isEmpty)
                      const SizedBox(
                        height: 180,
                        child: Center(
                          child: Text(
                            'Record sales to generate historical vs forecast trends.',
                            style: TextStyle(
                                color: AppColors.textSecondaryLight,
                                fontSize: 13),
                          ),
                        ),
                      )
                    else
                      SizedBox(
                        height: 220,
                        child: _ForecastLineChart(points: predState.demandData),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            // Category-wise Forecast Breakdown
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Category-wise Forecast',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),
                    if (predState.categoryData.isNotEmpty)
                      ...predState.categoryData.map((cat) {
                        final share = predState.kpis.expectedRevenue > 0
                            ? (cat.projectedRevenue /
                                    predState.kpis.expectedRevenue)
                                .clamp(0.0, 1.0)
                            : 0.0;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(cat.name,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13)),
                                  Text(
                                    '${cat.predictedUnits} units • ${ApparelConstants.formatCurrency(cat.projectedRevenue)}',
                                    style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.forestDark),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: share == 0 ? 0.12 : share,
                                  minHeight: 8,
                                  backgroundColor: AppColors.mintSoft,
                                  color: AppColors.forestDark,
                                ),
                              ),
                            ],
                          ),
                        );
                      })
                    else if (catEntries.isNotEmpty)
                      ...catEntries.map((e) {
                        final pct = (e.value / totalProds).clamp(0.0, 1.0);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(e.key,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600)),
                                  Text('${(pct * 100).round()}% catalog'),
                                ],
                              ),
                              const SizedBox(height: 4),
                              LinearProgressIndicator(
                                value: pct,
                                minHeight: 7,
                                backgroundColor: AppColors.mintSoft,
                                color: AppColors.forestDark,
                              ),
                            ],
                          ),
                        );
                      })
                    else
                      const Text(
                        'Add products & sales to view category forecasts.',
                        style: TextStyle(
                            color: AppColors.textSecondaryLight, fontSize: 12),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _AnalyticsKpi extends StatelessWidget {
  const _AnalyticsKpi({
    required this.title,
    required this.value,
    required this.badge,
    required this.color,
  });

  final String title;
  final String value;
  final String badge;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondaryLight)),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(value,
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                badge,
                style: TextStyle(
                    fontSize: 11, fontWeight: FontWeight.w700, color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(fontSize: 11)),
      ],
    );
  }
}

class _ForecastLineChart extends StatelessWidget {
  const _ForecastLineChart({required this.points});
  final List<DemandPoint> points;

  @override
  Widget build(BuildContext context) {
    final histSpots = <FlSpot>[];
    final foreSpots = <FlSpot>[];
    double maxY = 1000;

    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      final yVal = p.revenuePredicted;
      if (yVal > maxY) maxY = yVal;
      if (!p.isForecast) {
        histSpots.add(FlSpot(i.toDouble(), yVal));
      }
      if (p.isForecast ||
          (i + 1 < points.length && points[i + 1].isForecast)) {
        foreSpots.add(FlSpot(i.toDouble(), yVal));
      }
    }

    return LineChart(
      LineChartData(
        minY: 0,
        maxY: maxY * 1.2,
        gridData: FlGridData(show: true, drawVerticalLine: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 48,
              getTitlesWidget: (v, _) => Text(
                v >= 1000 ? '${(v / 1000).toStringAsFixed(0)}k' : '${v.toInt()}',
                style: const TextStyle(fontSize: 10),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: (points.length / 4).ceilToDouble().clamp(1, 10),
              getTitlesWidget: (v, _) {
                final idx = v.toInt();
                if (idx < 0 || idx >= points.length) return const SizedBox();
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(points[idx].label,
                      style: const TextStyle(fontSize: 10)),
                );
              },
            ),
          ),
        ),
        lineBarsData: [
          if (histSpots.isNotEmpty)
            LineChartBarData(
              spots: histSpots,
              isCurved: true,
              color: AppColors.info,
              barWidth: 3,
              dotData: const FlDotData(show: true),
              belowBarData: BarAreaData(
                show: true,
                color: AppColors.info.withValues(alpha: 0.12),
              ),
            ),
          if (foreSpots.isNotEmpty)
            LineChartBarData(
              spots: foreSpots,
              isCurved: true,
              color: AppColors.emeraldAccent,
              barWidth: 3,
              dashArray: [6, 4],
              dotData: const FlDotData(show: true),
              belowBarData: BarAreaData(
                show: true,
                color: AppColors.emeraldAccent.withValues(alpha: 0.12),
              ),
            ),
        ],
      ),
    );
  }
}
