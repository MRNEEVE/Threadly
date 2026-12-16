import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/apparel_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/loading_skeleton.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/providers/navigation_provider.dart';
import '../../pos/screens/receipt_screen.dart';
import '../models/sale_model.dart';
import '../providers/sales_provider.dart';

class SalesScreen extends ConsumerStatefulWidget {
  const SalesScreen({super.key});

  @override
  ConsumerState<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends ConsumerState<SalesScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(salesProvider.notifier).loadSales();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openSaleReceipt(SaleModel sale) {
    final auth = ref.read(authProvider);
    final biz = auth.business;
    final receipt = sale.toReceipt(
      storeName: biz?.businessName ?? 'Threadly Boutique',
      storeAddress: biz?.address ?? '',
      storePhone: biz?.phone ?? '',
      taxNumber: biz?.taxNumber ?? '',
      currency: biz?.currency ?? 'PKR',
      cashierName: auth.user?.name ?? 'Store Counter',
    );
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ReceiptScreen(receipt: receipt)),
    );
  }

  void _openAddManualSale() {
    final custCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final itemCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '1');
    final priceCtrl = TextEditingController();
    final discountCtrl = TextEditingController(text: '0');
    final formKey = GlobalKey<FormState>();
    bool saving = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setMState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.viewInsetsOf(ctx).bottom + 20,
          ),
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('Record New Sale',
                          style: Theme.of(ctx)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700)),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          ref.read(activeModuleProvider.notifier).state =
                              AppModule.pos;
                        },
                        icon: const Icon(Icons.point_of_sale_rounded, size: 16),
                        label: const Text('Open POS'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: custCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Customer Name (optional)',
                      hintText: 'Walk-in Customer',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: phoneCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Customer Phone (optional)',
                    ),
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: itemCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Garment / Item Name *',
                      hintText: 'e.g. Lawn 3-Piece Embroidered Suit',
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: qtyCtrl,
                          decoration: const InputDecoration(labelText: 'Qty *'),
                          keyboardType: TextInputType.number,
                          validator: (v) =>
                              (int.tryParse(v ?? '') ?? 0) <= 0 ? 'Invalid' : null,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: TextFormField(
                          controller: priceCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Unit Price *',
                            prefixText: 'Rs. ',
                          ),
                          keyboardType: TextInputType.number,
                          validator: (v) =>
                              (double.tryParse(v ?? '') ?? 0) <= 0
                                  ? 'Invalid'
                                  : null,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: discountCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Discount',
                            prefixText: 'Rs. ',
                          ),
                          keyboardType: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: saving
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) return;
                              setMState(() => saving = true);
                              final err = await ref
                                  .read(salesProvider.notifier)
                                  .createManualSale(
                                    customerName: custCtrl.text,
                                    customerPhone: phoneCtrl.text,
                                    itemName: itemCtrl.text,
                                    qty: int.parse(qtyCtrl.text.trim()),
                                    price: double.parse(priceCtrl.text.trim()),
                                    discount:
                                        double.tryParse(discountCtrl.text) ?? 0,
                                  );
                              if (!ctx.mounted || !mounted) return;
                              final messenger = ScaffoldMessenger.of(context);
                              setMState(() => saving = false);
                              if (err == null) {
                                Navigator.pop(ctx);
                                messenger.showSnackBar(
                                  const SnackBar(
                                    content: Text('Sale recorded!'),
                                    backgroundColor: AppColors.success,
                                  ),
                                );
                              } else {
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(err),
                                    backgroundColor: AppColors.danger,
                                  ),
                                );
                              }
                            },
                      icon: const Icon(Icons.check_rounded),
                      label: const Text('Save Sale'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(salesProvider);
    final filtered = state.filteredSales;
    final width = MediaQuery.sizeOf(context).width;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => ref.read(salesProvider.notifier).loadSales(),
        child: CustomScrollView(
          slivers: [
            // Header
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Sales History',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            'Tap any transaction to view, print or share receipt',
                            style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(context).brightness ==
                                      Brightness.dark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.textSecondaryLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(state.isTableView
                          ? Icons.view_agenda_outlined
                          : Icons.table_rows_outlined),
                      tooltip:
                          state.isTableView ? 'Cards View' : 'Table View',
                      onPressed: () =>
                          ref.read(salesProvider.notifier).toggleViewMode(),
                    ),
                    const SizedBox(width: 4),
                    ElevatedButton.icon(
                      onPressed: _openAddManualSale,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('New Sale'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 4 KPI Cards
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              sliver: SliverGrid(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: width >= 720 ? 4 : 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.65,
                ),
                delegate: SliverChildListDelegate([
                  _SaleKpiCard(
                    title: 'Total Revenue',
                    value: ApparelConstants.formatCurrency(state.totalRevenue),
                    icon: Icons.payments_outlined,
                    color: AppColors.forestDark,
                  ),
                  _SaleKpiCard(
                    title: 'Total Sales',
                    value: '${state.totalSalesCount}',
                    icon: Icons.receipt_long_outlined,
                    color: AppColors.info,
                  ),
                  _SaleKpiCard(
                    title: 'Items Sold',
                    value: '${state.totalItemsSold}',
                    icon: Icons.checkroom_outlined,
                    color: AppColors.success,
                  ),
                  _SaleKpiCard(
                    title: 'Avg Order Value',
                    value: ApparelConstants.formatCurrency(state.avgOrderValue),
                    icon: Icons.trending_up_rounded,
                    color: AppColors.warning,
                  ),
                ]),
              ),
            ),

            // Search + Date Filter + Period Pills
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _searchCtrl,
                            decoration: InputDecoration(
                              hintText: 'Search customer, item, time...',
                              prefixIcon:
                                  const Icon(Icons.search_rounded, size: 20),
                              suffixIcon: state.searchQuery.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.close_rounded,
                                          size: 18),
                                      onPressed: () {
                                        _searchCtrl.clear();
                                        ref
                                            .read(salesProvider.notifier)
                                            .setSearchQuery('');
                                      },
                                    )
                                  : null,
                            ),
                            onChanged: (v) => ref
                                .read(salesProvider.notifier)
                                .setSearchQuery(v),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: () async {
                            if (state.selectedDate != null) {
                              ref
                                  .read(salesProvider.notifier)
                                  .setSelectedDate(null);
                              return;
                            }
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: DateTime.now(),
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2030),
                            );
                            if (picked != null) {
                              ref
                                  .read(salesProvider.notifier)
                                  .setSelectedDate(picked);
                            }
                          },
                          icon: Icon(
                            state.selectedDate != null
                                ? Icons.close_rounded
                                : Icons.calendar_today_outlined,
                            size: 16,
                          ),
                          label: Text(
                            state.selectedDate != null
                                ? DateFormat('dd MMM')
                                    .format(state.selectedDate!)
                                : 'Date',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 36,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          (0, 'All Time'),
                          (7, 'Last 7 Days'),
                          (15, 'Last 15 Days'),
                          (30, 'Last 30 Days'),
                        ].map((entry) {
                          final selected = state.periodDays == entry.$1;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(entry.$2),
                              selected: selected,
                              selectedColor: AppColors.forestDark,
                              labelStyle: TextStyle(
                                color: (selected ? Colors.white : (Theme.of(context).brightness == Brightness.dark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight)),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                              onSelected: (_) => ref
                                  .read(salesProvider.notifier)
                                  .setPeriodDays(entry.$1),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            if (state.isLoading && state.sales.isEmpty)
              const SliverFillRemaining(child: ModuleLoadingView(cardCount: 4))
            else if (state.error != null && state.sales.isEmpty)
              SliverFillRemaining(
                child: ErrorRetryCard(
                  message: state.error!,
                  onRetry: () => ref.read(salesProvider.notifier).loadSales(),
                ),
              )
            else if (filtered.isEmpty)
              SliverFillRemaining(
                child: EmptyStateCard(
                  icon: Icons.receipt_long_outlined,
                  title: 'No sales match this filter',
                  subtitle:
                      'Complete a sale on POS Counter or add a manual sale to view receipts and revenue here.',
                  actionLabel: 'Go to POS Counter',
                  onAction: () => ref
                      .read(activeModuleProvider.notifier)
                      .state = AppModule.pos,
                ),
              )
            else if (state.isTableView)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
                  child: Card(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        columns: const [
                          DataColumn(label: Text('Receipt')),
                          DataColumn(label: Text('Customer')),
                          DataColumn(label: Text('Items')),
                          DataColumn(label: Text('Method')),
                          DataColumn(label: Text('Total')),
                          DataColumn(label: Text('Date')),
                        ],
                        rows: filtered.map((s) {
                          return DataRow(
                            onSelectChanged: (_) => _openSaleReceipt(s),
                            cells: [
                              DataCell(Text(s.receiptNumber,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700))),
                              DataCell(Text(s.customerName)),
                              DataCell(Text('${s.totalUnits} pcs')),
                              DataCell(Text(s.paymentMethod)),
                              DataCell(Text(
                                ApparelConstants.formatCurrency(s.totalAmount),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.forestDark),
                              )),
                              DataCell(Text(
                                  DateFormat('dd MMM, hh:mm a').format(s.date))),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
                sliver: SliverList.separated(
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final s = filtered[i];
                    return Card(
                      child: ListTile(
                        leading: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: AppColors.mintSoft,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.receipt_outlined,
                              color: AppColors.forestDark),
                        ),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                s.customerName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700, fontSize: 14),
                              ),
                            ),
                            Text(
                              ApparelConstants.formatCurrency(s.totalAmount),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                                color: AppColors.forestDark,
                              ),
                            ),
                          ],
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            '${s.receiptNumber} • ${s.itemsPreview} (${s.totalUnits} pcs) • ${DateFormat('dd MMM, hh:mm a').format(s.date)}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => _openSaleReceipt(s),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SaleKpiCard extends StatelessWidget {
  const _SaleKpiCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String title;
  final String value;
  final IconData icon;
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
            Row(
              children: [
                Icon(icon, size: 17, color: color),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondaryLight,
                    ),
                  ),
                ),
              ],
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value,
                  style: const TextStyle(
                      fontSize: 19, fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );
  }
}
