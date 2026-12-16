import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/apparel_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/loading_skeleton.dart';
import '../models/expense_model.dart';
import '../providers/expenses_provider.dart';

class ExpensesScreen extends ConsumerStatefulWidget {
  const ExpensesScreen({super.key});

  @override
  ConsumerState<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends ConsumerState<ExpensesScreen> {
  final _searchCtrl = TextEditingController();

  static const List<String> _categories = [
    'All',
    'Rent',
    'Salaries',
    'Electricity',
    'Transport',
    'Marketing',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(expensesProvider.notifier).loadExpenses();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  IconData _categoryIcon(String category) {
    switch (category) {
      case 'Rent':
        return Icons.home_work_outlined;
      case 'Salaries':
        return Icons.groups_outlined;
      case 'Electricity':
        return Icons.bolt_outlined;
      case 'Transport':
        return Icons.local_shipping_outlined;
      case 'Marketing':
        return Icons.campaign_outlined;
      default:
        return Icons.receipt_outlined;
    }
  }

  void _openExpenseModal({ExpenseModel? existing}) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final amountCtrl = TextEditingController(
      text: existing != null ? existing.amount.toStringAsFixed(0) : '',
    );
    final noteCtrl = TextEditingController(text: existing?.note ?? '');
    String selectedCat = existing?.category ?? 'Rent';
    DateTime selectedDate = existing?.date ?? DateTime.now();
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
                      Text(
                        existing == null ? 'Add Expense' : 'Edit Expense',
                        style: Theme.of(ctx)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Expense Title *',
                      hintText: 'e.g. Boutique Shop Rent',
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _categories.contains(selectedCat) &&
                            selectedCat != 'All'
                        ? selectedCat
                        : 'Other',
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: _categories
                        .where((c) => c != 'All')
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) =>
                        setMState(() => selectedCat = v ?? 'Other'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: amountCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Amount (PKR) *',
                      prefixText: 'Rs. ',
                    ),
                    keyboardType: TextInputType.number,
                    validator: (v) {
                      final n = double.tryParse(v ?? '');
                      if (n == null || n <= 0) return 'Enter valid amount';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: selectedDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2030),
                      );
                      if (picked != null) {
                        setMState(() => selectedDate = picked);
                      }
                    },
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Date',
                        suffixIcon: Icon(Icons.calendar_today_outlined, size: 18),
                      ),
                      child: Text(DateFormat('dd MMM yyyy').format(selectedDate)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: noteCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Note (optional)',
                    ),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: saving
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) return;
                              setMState(() => saving = true);
                              final notifier =
                                  ref.read(expensesProvider.notifier);
                              final amt = double.parse(amountCtrl.text.trim());
                              final err = existing == null
                                  ? await notifier.createExpense(
                                      name: nameCtrl.text,
                                      category: selectedCat,
                                      amount: amt,
                                      date: selectedDate,
                                      note: noteCtrl.text,
                                    )
                                  : await notifier.updateExpense(
                                      id: existing.id,
                                      name: nameCtrl.text,
                                      category: selectedCat,
                                      amount: amt,
                                      date: selectedDate,
                                      note: noteCtrl.text,
                                    );
                              if (!ctx.mounted || !mounted) return;
                              final messenger = ScaffoldMessenger.of(context);
                              setMState(() => saving = false);
                              if (err == null) {
                                Navigator.pop(ctx);
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(existing == null
                                        ? 'Expense added.'
                                        : 'Expense updated.'),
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
                      label: Text(
                          existing == null ? 'Save Expense' : 'Update Expense'),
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
    final state = ref.watch(expensesProvider);
    final filtered = state.filteredExpenses;
    final width = MediaQuery.sizeOf(context).width;
    final crossAxisCount = width >= 1024 ? 3 : (width >= 600 ? 2 : 1);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => ref.read(expensesProvider.notifier).loadExpenses(),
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
                            'Store Expenses',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            'Track rent, salaries, electricity & marketing',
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
                      icon: Icon(state.isGridView
                          ? Icons.view_list_rounded
                          : Icons.grid_view_rounded),
                      onPressed: () =>
                          ref.read(expensesProvider.notifier).toggleViewMode(),
                    ),
                    const SizedBox(width: 4),
                    ElevatedButton.icon(
                      onPressed: () => _openExpenseModal(),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Add Expense'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Summary Banner Card
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.forestDeep, AppColors.forestDark],
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Total Recorded Expenses',
                              style: TextStyle(
                                color: Color(0xCCFFFFFF),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              ApparelConstants.formatCurrency(
                                state.searchQuery.isEmpty &&
                                        state.selectedCategory == 'All' &&
                                        state.periodDays == 0
                                    ? state.totalAmount
                                    : state.filteredTotal,
                              ),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          children: [
                            Text(
                              '${filtered.length}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 18,
                              ),
                            ),
                            const Text(
                              'Entries',
                              style: TextStyle(
                                  color: Color(0xCCFFFFFF), fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Search + Category + Period Pills
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: Column(
                  children: [
                    TextField(
                      controller: _searchCtrl,
                      decoration: InputDecoration(
                        hintText: 'Search expenses...',
                        prefixIcon: const Icon(Icons.search_rounded, size: 20),
                        suffixIcon: state.searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  ref
                                      .read(expensesProvider.notifier)
                                      .setSearchQuery('');
                                },
                              )
                            : null,
                      ),
                      onChanged: (v) => ref
                          .read(expensesProvider.notifier)
                          .setSearchQuery(v),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 36,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: _categories.map((cat) {
                          final selected = state.selectedCategory == cat;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(cat),
                              selected: selected,
                              selectedColor: AppColors.forestDark,
                              labelStyle: TextStyle(
                                color: (selected ? Colors.white : (Theme.of(context).brightness == Brightness.dark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight)),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                              onSelected: (_) => ref
                                  .read(expensesProvider.notifier)
                                  .setCategory(cat),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 34,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: const [0, 7, 15, 30].map((days) {
                          final label =
                              days == 0 ? 'All Time' : '$days Days';
                          final selected = state.periodDays == days;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: FilterChip(
                              label: Text(label),
                              selected: selected,
                              selectedColor: AppColors.mintSoft,
                              labelStyle: TextStyle(
                                color: selected ? AppColors.forestDark : null,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                              onSelected: (_) => ref
                                  .read(expensesProvider.notifier)
                                  .setPeriodDays(days),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            if (state.isLoading && state.expenses.isEmpty)
              const SliverFillRemaining(child: ModuleLoadingView(cardCount: 2))
            else if (state.error != null && state.expenses.isEmpty)
              SliverFillRemaining(
                child: ErrorRetryCard(
                  message: state.error!,
                  onRetry: () =>
                      ref.read(expensesProvider.notifier).loadExpenses(),
                ),
              )
            else if (filtered.isEmpty)
              SliverFillRemaining(
                child: EmptyStateCard(
                  icon: Icons.account_balance_wallet_outlined,
                  title: 'No expenses recorded',
                  subtitle:
                      'Log rent, utility bills, staff salaries, and marketing costs to calculate net store profit.',
                  actionLabel: 'Add Expense',
                  onAction: () => _openExpenseModal(),
                ),
              )
            else if (state.isGridView)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    mainAxisExtent: 148,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (_, i) {
                      final e = filtered[i];
                      return Card(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => _openExpenseModal(existing: e),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: AppColors.mintSoft,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Icon(_categoryIcon(e.category),
                                          size: 18,
                                          color: AppColors.forestDark),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        e.category,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.forestMuted,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline,
                                          size: 18, color: AppColors.danger),
                                      onPressed: () => _confirmDelete(e),
                                      visualDensity: VisualDensity.compact,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  e.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14),
                                ),
                                const Spacer(),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      DateFormat('dd MMM yyyy').format(e.date),
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textSecondaryLight,
                                      ),
                                    ),
                                    Text(
                                      ApparelConstants.formatCurrency(e.amount),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14,
                                        color: AppColors.danger,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                    childCount: filtered.length,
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
                    final e = filtered[i];
                    return Card(
                      child: ListTile(
                        leading: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.mintSoft,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(_categoryIcon(e.category),
                              color: AppColors.forestDark, size: 20),
                        ),
                        title: Text(e.name,
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 14)),
                        subtitle: Text(
                          '${e.category} • ${DateFormat('dd MMM yyyy').format(e.date)}${e.note.isNotEmpty ? ' • ${e.note}' : ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              ApparelConstants.formatCurrency(e.amount),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppColors.danger,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline,
                                  size: 18, color: AppColors.danger),
                              onPressed: () => _confirmDelete(e),
                            ),
                          ],
                        ),
                        onTap: () => _openExpenseModal(existing: e),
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

  Future<void> _confirmDelete(ExpenseModel e) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Expense'),
        content: Text('Delete "${e.name}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete',
                style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      await ref.read(expensesProvider.notifier).deleteExpense(e.id);
    }
  }
}
