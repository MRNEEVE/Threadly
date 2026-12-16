import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/constants/apparel_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/loading_skeleton.dart';
import '../../expenses/providers/expenses_provider.dart';
import '../../inventory/providers/inventory_provider.dart';
import '../../sales/providers/sales_provider.dart';

enum ReportCategory { sales, inventory, expenses, profitLoss }

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  ReportCategory _tab = ReportCategory.sales;
  int _periodDays = 30; // 0 = All Time

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshAll());
  }

  Future<void> _refreshAll() async {
    await Future.wait([
      ref.read(salesProvider.notifier).loadSales(),
      ref.read(expensesProvider.notifier).loadExpenses(),
      ref.read(inventoryProvider.notifier).loadProducts(),
    ]);
  }

  Future<void> _exportPdf({
    required double totalSales,
    required int totalOrders,
    required double totalExpenses,
    required double netProfit,
    required int productCount,
    required double inventoryValue,
  }) async {
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text('Threadly Store Business Report',
                style:
                    pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 6),
            pw.Text(
                'Generated: ${DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now())} | Period: ${_periodDays == 0 ? 'All Time' : 'Last $_periodDays Days'}'),
            pw.Divider(),
            pw.SizedBox(height: 12),
            pw.Text('Total Revenue: ${ApparelConstants.formatCurrency(totalSales)}'),
            pw.Text('Total Orders: $totalOrders'),
            pw.Text(
                'Total Expenses: ${ApparelConstants.formatCurrency(totalExpenses)}'),
            pw.Text('Net Profit: ${ApparelConstants.formatCurrency(netProfit)}'),
            pw.Text('Total Garment SKUs: $productCount'),
            pw.Text(
                'Inventory Retail Value: ${ApparelConstants.formatCurrency(inventoryValue)}'),
          ],
        ),
      ),
    );
    await Printing.layoutPdf(onLayout: (_) async => doc.save());
  }

  void _shareSummary({
    required double totalSales,
    required int totalOrders,
    required double totalExpenses,
    required double netProfit,
    required int productCount,
  }) {
    final periodLabel =
        _periodDays == 0 ? 'All Time' : 'Last $_periodDays Days';
    final msg = 'Threadly Report ($periodLabel)\n'
        '• Total Sales: ${ApparelConstants.formatCurrency(totalSales)} ($totalOrders orders)\n'
        '• Total Expenses: ${ApparelConstants.formatCurrency(totalExpenses)}\n'
        '• Net Profit: ${ApparelConstants.formatCurrency(netProfit)}\n'
        '• Active SKUs: $productCount';
    Share.share(msg, subject: 'Threadly Store Report');
  }

  @override
  Widget build(BuildContext context) {
    final salesState = ref.watch(salesProvider);
    final expState = ref.watch(expensesProvider);
    final invState = ref.watch(inventoryProvider);
    final width = MediaQuery.sizeOf(context).width;

    final now = DateTime.now();
    final cutoff =
        _periodDays > 0 ? now.subtract(Duration(days: _periodDays)) : null;

    final fSales = salesState.sales
        .where((s) => cutoff == null || !s.date.isBefore(cutoff))
        .toList();
    final fExpenses = expState.expenses
        .where((e) => cutoff == null || !e.date.isBefore(cutoff))
        .toList();

    final totalSales = fSales.fold(0.0, (s, x) => s + x.totalAmount);
    final totalExpenses = fExpenses.fold(0.0, (s, x) => s + x.amount);
    final netProfit = totalSales - totalExpenses;
    final avgOrder = fSales.isNotEmpty ? totalSales / fSales.length : 0.0;
    final invValue =
        invState.products.fold(0.0, (s, p) => s + (p.price * p.stock));

    final isLoading = (salesState.isLoading && salesState.sales.isEmpty) ||
        (expState.isLoading && expState.expenses.isEmpty);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _refreshAll,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Business Reports',
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const Text(
                        'Sales, Inventory, Expenses & Profit & Loss summaries',
                        style: TextStyle(
                            fontSize: 12, color: AppColors.textSecondaryLight),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  tooltip: 'Export PDF',
                  onPressed: () => _exportPdf(
                    totalSales: totalSales,
                    totalOrders: fSales.length,
                    totalExpenses: totalExpenses,
                    netProfit: netProfit,
                    productCount: invState.totalProducts,
                    inventoryValue: invValue,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.share_outlined),
                  tooltip: 'Share Report',
                  onPressed: () => _shareSummary(
                    totalSales: totalSales,
                    totalOrders: fSales.length,
                    totalExpenses: totalExpenses,
                    netProfit: netProfit,
                    productCount: invState.totalProducts,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Period Pills
            SizedBox(
              height: 36,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: const [
                  (7, '7 Days'),
                  (15, '15 Days'),
                  (30, '30 Days'),
                  (90, '90 Days'),
                  (365, 'This Year'),
                  (0, 'All Time'),
                ].map((p) {
                  final selected = _periodDays == p.$1;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(p.$2),
                      selected: selected,
                      selectedColor: AppColors.forestDark,
                      labelStyle: TextStyle(
                        color: (selected ? Colors.white : (Theme.of(context).brightness == Brightness.dark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight)),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) => setState(() => _periodDays = p.$1),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 12),

            // Report Category Tabs
            SegmentedButton<ReportCategory>(
              segments: const [
                ButtonSegment(value: ReportCategory.sales, label: Text('Sales')),
                ButtonSegment(
                    value: ReportCategory.inventory, label: Text('Inventory')),
                ButtonSegment(
                    value: ReportCategory.expenses, label: Text('Expenses')),
                ButtonSegment(
                    value: ReportCategory.profitLoss, label: Text('P&L')),
              ],
              selected: {_tab},
              onSelectionChanged: (s) => setState(() => _tab = s.first),
            ),
            const SizedBox(height: 16),

            // Summary KPI Grid
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: width >= 720 ? 4 : 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.65,
              children: [
                _ReportStatCard('Total Revenue',
                    ApparelConstants.formatCurrency(totalSales), AppColors.forestDark),
                _ReportStatCard('Total Expenses',
                    ApparelConstants.formatCurrency(totalExpenses), AppColors.danger),
                _ReportStatCard(
                    'Net Profit',
                    ApparelConstants.formatCurrency(netProfit),
                    netProfit >= 0 ? AppColors.success : AppColors.danger),
                _ReportStatCard(
                    'Avg Order',
                    ApparelConstants.formatCurrency(avgOrder),
                    AppColors.info),
              ],
            ),
            const SizedBox(height: 16),

            if (isLoading)
              const SkeletonBox(height: 200)
            else if (_tab == ReportCategory.sales) ...[
              Text('Sales Breakdown (${fSales.length} orders)',
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              if (fSales.isEmpty)
                const EmptyStateCard(
                  icon: Icons.receipt_long_outlined,
                  title: 'No sales in this range',
                  subtitle: 'Select a wider period to inspect sales history.',
                )
              else
                ...fSales.take(25).map((s) => Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        title: Text('${s.receiptNumber} • ${s.customerName}',
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 13)),
                        subtitle: Text(
                            DateFormat('dd MMM yyyy, hh:mm a').format(s.date)),
                        trailing: Text(
                          ApparelConstants.formatCurrency(s.totalAmount),
                          style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppColors.forestDark),
                        ),
                      ),
                    )),
            ] else if (_tab == ReportCategory.inventory) ...[
              Text(
                  'Inventory Valuation (${invState.totalProducts} SKUs • ${ApparelConstants.formatCurrency(invValue)})',
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              ...invState.products.take(30).map((p) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      title: Text(p.name,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 13)),
                      subtitle: Text('${p.category} • ${p.stock} pcs in stock'),
                      trailing: Text(
                        ApparelConstants.formatCurrency(p.price * p.stock),
                        style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.forestDark),
                      ),
                    ),
                  )),
            ] else if (_tab == ReportCategory.expenses) ...[
              Text('Expenses Breakdown (${fExpenses.length} entries)',
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              ...fExpenses.take(30).map((e) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      title: Text(e.name,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 13)),
                      subtitle: Text(
                          '${e.category} • ${DateFormat('dd MMM yyyy').format(e.date)}'),
                      trailing: Text(
                        ApparelConstants.formatCurrency(e.amount),
                        style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.danger),
                      ),
                    ),
                  )),
            ] else ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Profit & Loss Summary',
                          style: TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 16)),
                      const Divider(height: 20),
                      _PLRow('Gross Sales Revenue',
                          ApparelConstants.formatCurrency(totalSales)),
                      _PLRow('Operating Expenses',
                          '- ${ApparelConstants.formatCurrency(totalExpenses)}',
                          valueColor: AppColors.danger),
                      const Divider(height: 16),
                      _PLRow(
                        'Net Store Profit',
                        ApparelConstants.formatCurrency(netProfit),
                        bold: true,
                        valueColor: netProfit >= 0
                            ? AppColors.success
                            : AppColors.danger,
                      ),
                      const SizedBox(height: 8),
                      _PLRow(
                        'Profit Margin',
                        totalSales > 0
                            ? '${((netProfit / totalSales) * 100).toStringAsFixed(1)}%'
                            : '0%',
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _ReportStatCard extends StatelessWidget {
  const _ReportStatCard(this.title, this.value, this.color);
  final String title;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title,
                style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondaryLight)),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value,
                  style: TextStyle(
                      fontSize: 19, fontWeight: FontWeight.w800, color: color)),
            ),
          ],
        ),
      ),
    );
  }
}

class _PLRow extends StatelessWidget {
  const _PLRow(this.label, this.value, {this.bold = false, this.valueColor});
  final String label;
  final String value;
  final bool bold;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(
                  fontWeight: bold ? FontWeight.w800 : FontWeight.w500)),
          Text(value,
              style: TextStyle(
                fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
                color: valueColor,
                fontSize: bold ? 16 : 14,
              )),
        ],
      ),
    );
  }
}
