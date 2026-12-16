import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/constants/apparel_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/loading_skeleton.dart';
import '../providers/analytics_provider.dart';

class PredictionsScreen extends ConsumerStatefulWidget {
  const PredictionsScreen({super.key});

  @override
  ConsumerState<PredictionsScreen> createState() => _PredictionsScreenState();
}

class _PredictionsScreenState extends ConsumerState<PredictionsScreen> {
  static const List<(int, String)> _horizons = [
    (7, '7 Days'),
    (15, '15 Days'),
    (30, '30 Days'),
    (60, '60 Days'),
    (90, 'Quarter (90d)'),
    (180, '6 Months'),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(predictionsProvider.notifier).loadPredictions();
    });
  }

  Future<void> _showAiExplanation() async {
    showDialog<void>(
      context: context,
      builder: (_) => Consumer(
        builder: (ctx, ref, _) {
          final st = ref.watch(predictionsProvider);
          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.auto_awesome_rounded, color: AppColors.forestDark),
                SizedBox(width: 8),
                Text('AI Forecast Explanation'),
              ],
            ),
            content: SingleChildScrollView(
              child: st.isExplaining
                  ? const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  : Text(
                      st.explanation.isNotEmpty
                          ? st.explanation
                          : 'Generating insights...',
                      style: const TextStyle(fontSize: 13, height: 1.5),
                    ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
            ],
          );
        },
      ),
    );
    await ref.read(predictionsProvider.notifier).explainWithAI();
  }

  void _exportReport(PredictionsState st) {
    final buf = StringBuffer()
      ..writeln('THREADLY AI DEMAND & REVENUE FORECAST REPORT')
      ..writeln('Horizon: ${st.horizon} Days | Mode: ${st.sensitivity}')
      ..writeln('Projected Revenue: ${ApparelConstants.formatCurrency(st.kpis.expectedRevenue)}')
      ..writeln('Predicted Units: ${st.kpis.totalPredictedUnits}')
      ..writeln('Top Category: ${st.kpis.highestDemandCategory}')
      ..writeln('Confidence: ${st.kpis.confidenceScore.toStringAsFixed(0)}%')
      ..writeln('\nStockout Risks:');
    for (final r in st.stockoutRisks.take(10)) {
      buf.writeln(
          '- ${r.name} (${r.riskLevel}): ${r.currentStock} left, ~${r.daysRemaining}d remaining, reorder ${r.recommendedReorder}');
    }
    Share.share(buf.toString(), subject: 'Threadly Forecast Report');
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(predictionsProvider);
    final notifier = ref.read(predictionsProvider.notifier);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => notifier.loadPredictions(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Header + Live ML Engine Badge + Actions
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'AI Predictions',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.emeraldAccent
                                  .withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.bolt_rounded,
                                    size: 13, color: AppColors.emeraldAccent),
                                const SizedBox(width: 3),
                                Text(
                                  st.mlSource == 'python-ml'
                                      ? 'Live ML Engine'
                                      : 'Smart Forecast Engine',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.forestDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        st.algorithm.isNotEmpty
                            ? st.algorithm
                            : 'Garment demand & stockout forecasting',
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.textSecondaryLight),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Action Buttons Row
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ElevatedButton.icon(
                  onPressed: _showAiExplanation,
                  icon: const Icon(Icons.auto_awesome_rounded, size: 16),
                  label: const Text('Explain with AI'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _exportReport(st),
                  icon: const Icon(Icons.ios_share_rounded, size: 16),
                  label: const Text('Export Report'),
                ),
                OutlinedButton.icon(
                  onPressed: st.isUpdatingModel
                      ? null
                      : () async {
                          final err = await notifier.updateModel();
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(err ??
                                  'Forecast model updated with latest sales!'),
                              backgroundColor: err == null
                                  ? AppColors.success
                                  : AppColors.warning,
                            ),
                          );
                        },
                  icon: st.isUpdatingModel
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('Update Model'),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Dark Green Projected Revenue Hero Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    AppColors.forestDeep,
                    AppColors.forestDark,
                    AppColors.forestPrimary,
                  ],
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'PROJECTED REVENUE',
                        style: TextStyle(
                          color: Color(0xCCFFFFFF),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.emeraldAccent.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '+${st.kpis.growthRate.toStringAsFixed(0)}% vs historical baseline',
                          style: const TextStyle(
                            color: Color(0xFFA7F3D0),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    ApparelConstants.formatCurrency(st.kpis.expectedRevenue),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 16,
                    runSpacing: 6,
                    children: [
                      Text(
                        '${st.kpis.totalPredictedUnits} predicted units',
                        style: const TextStyle(
                            color: Color(0xDDFFFFFF), fontSize: 12),
                      ),
                      Text(
                        'Top: ${st.kpis.highestDemandCategory}',
                        style: const TextStyle(
                            color: Color(0xDDFFFFFF), fontSize: 12),
                      ),
                      Text(
                        'Confidence: ${st.kpis.confidenceScore.toStringAsFixed(0)}%',
                        style: const TextStyle(
                            color: Color(0xDDFFFFFF), fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Controls Card (Horizon, Category, Mode, Metric Toggle)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Horizon',
                        style: TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 12)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: _horizons.map((h) {
                        final selected = st.horizon == h.$1;
                        return ChoiceChip(
                          label: Text(h.$2),
                          selected: selected,
                          selectedColor: AppColors.forestDark,
                          labelStyle: TextStyle(
                            color: (selected ? Colors.white : (Theme.of(context).brightness == Brightness.dark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight)),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (_) =>
                              notifier.loadPredictions(horizon: h.$1),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: st.categoriesList.contains(st.category)
                                ? st.category
                                : 'all',
                            decoration:
                                const InputDecoration(labelText: 'Category'),
                            items: st.categoriesList
                                .map((c) => DropdownMenuItem(
                                      value: c,
                                      child: Text(c == 'all'
                                          ? 'All Garment Categories'
                                          : c),
                                    ))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) {
                                notifier.loadPredictions(category: v);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Mode',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12)),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                children: const [
                                  ('conservative', 'Conservative'),
                                  ('balanced', 'Balanced'),
                                  ('aggressive', 'Aggressive'),
                                ].map((m) {
                                  final selected = st.sensitivity == m.$1;
                                  return ChoiceChip(
                                    label: Text(m.$2),
                                    selected: selected,
                                    selectedColor: AppColors.forestDark,
                                    labelStyle: TextStyle(
                                      color: (selected ? Colors.white : (Theme.of(context).brightness == Brightness.dark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight)),
                                      fontSize: 11,
                                    ),
                                    onSelected: (_) => notifier.loadPredictions(
                                        sensitivity: m.$1),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(
                            value: 'units', label: Text('Units Demand')),
                        ButtonSegment(
                            value: 'revenue', label: Text('Revenue (PKR)')),
                      ],
                      selected: {st.metricView},
                      onSelectionChanged: (s) =>
                          notifier.setMetricView(s.first),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Demand Chart
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      st.metricView == 'units'
                          ? 'Demand Forecast (Units)'
                          : 'Revenue Forecast (PKR)',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 14),
                    if (st.isLoading && st.demandData.isEmpty)
                      const SkeletonBox(height: 180)
                    else if (st.demandData.isEmpty)
                      const SizedBox(
                        height: 140,
                        child: Center(
                          child: Text(
                            'No sales baseline yet to plot demand curves.',
                            style: TextStyle(color: AppColors.textSecondaryLight),
                          ),
                        ),
                      )
                    else
                      SizedBox(
                        height: 200,
                        child: _PredictionBarChart(
                          points: st.demandData,
                          showRevenue: st.metricView == 'revenue',
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Stockout Risk Cards
            Text(
              'Garment Stockout Risk Alerts',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            if (st.stockoutRisks.isEmpty)
              const EmptyStateCard(
                icon: Icons.check_circle_outline_rounded,
                title: 'No urgent stockout risks',
                subtitle:
                    'Once sufficient sales velocity is recorded, garment restock predictions appear here.',
              )
            else
              ...st.stockoutRisks.map((risk) {
                final color = risk.riskLevel == 'Critical'
                    ? AppColors.danger
                    : (risk.riskLevel == 'Warning'
                        ? AppColors.warning
                        : AppColors.success);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 7, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: color.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        risk.riskLevel,
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: color,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        risk.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 14),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '${risk.category} • ${risk.currentStock} left • ~${risk.daysRemaining}d remaining • Reorder +${risk.recommendedReorder}',
                                  style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondaryLight),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () async {
                              final nextStock =
                                  risk.currentStock + risk.recommendedReorder;
                              final err = await notifier.quickRestock(
                                  risk.id, nextStock);
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(err ??
                                      'Restocked ${risk.name} to $nextStock units'),
                                  backgroundColor: err == null
                                      ? AppColors.success
                                      : AppColors.danger,
                                ),
                              );
                            },
                            child: const Text('Restock'),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _PredictionBarChart extends StatelessWidget {
  const _PredictionBarChart({
    required this.points,
    required this.showRevenue,
  });

  final List<DemandPoint> points;
  final bool showRevenue;

  @override
  Widget build(BuildContext context) {
    double maxY = 10;
    for (final p in points) {
      final v = showRevenue ? p.revenuePredicted : p.predicted;
      if (v > maxY) maxY = v;
    }

    return BarChart(
      BarChartData(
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
              reservedSize: 44,
              getTitlesWidget: (v, _) => Text(
                v >= 1000 ? '${(v / 1000).toStringAsFixed(0)}k' : '${v.toInt()}',
                style: const TextStyle(fontSize: 10),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (v, _) {
                final idx = v.toInt();
                if (idx < 0 || idx >= points.length) return const SizedBox();
                return Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(points[idx].label,
                      style: const TextStyle(fontSize: 9)),
                );
              },
            ),
          ),
        ),
        barGroups: points.asMap().entries.map((entry) {
          final p = entry.value;
          final val = showRevenue ? p.revenuePredicted : p.predicted;
          return BarChartGroupData(
            x: entry.key,
            barRods: [
              BarChartRodData(
                toY: val,
                width: 14,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(6)),
                color: p.isForecast
                    ? AppColors.emeraldAccent
                    : AppColors.forestDark,
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}
