import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/apparel_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/pakistani_phone_validator.dart';
import '../../../core/widgets/loading_skeleton.dart';
import '../models/customer_crm_model.dart';
import '../providers/customers_provider.dart';

class CustomersScreen extends ConsumerStatefulWidget {
  const CustomersScreen({super.key});

  @override
  ConsumerState<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends ConsumerState<CustomersScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(customersProvider.notifier).loadCustomers();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openCustomerForm({CrmCustomer? existing}) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final emailCtrl = TextEditingController(text: existing?.email ?? '');
    final addressCtrl = TextEditingController(text: existing?.address ?? '');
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
                        existing == null ? 'Add New Client' : 'Edit Client',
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
                      labelText: 'Full Name *',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                    textCapitalization: TextCapitalization.words,
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Customer name is required'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: phoneCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Phone Number (e.g. 03001234567)',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                    keyboardType: TextInputType.phone,
                    validator: (v) =>
                        PakistaniPhoneValidator.validateOptional(v),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: emailCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Email Address',
                      prefixIcon: Icon(Icons.mail_outline_rounded),
                    ),
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: addressCtrl,
                    decoration: const InputDecoration(
                      labelText: 'City / Address',
                      prefixIcon: Icon(Icons.location_on_outlined),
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
                                  ref.read(customersProvider.notifier);
                              final err = existing == null
                                  ? await notifier.createCustomer(
                                      name: nameCtrl.text,
                                      phone: phoneCtrl.text,
                                      email: emailCtrl.text,
                                      address: addressCtrl.text,
                                    )
                                  : await notifier.updateCustomer(
                                      id: existing.id,
                                      name: nameCtrl.text,
                                      phone: phoneCtrl.text,
                                      email: emailCtrl.text,
                                      address: addressCtrl.text,
                                    );
                              if (!ctx.mounted || !mounted) return;
                              final messenger = ScaffoldMessenger.of(context);
                              setMState(() => saving = false);
                              if (err == null) {
                                Navigator.pop(ctx);
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(existing == null
                                        ? 'Client added successfully.'
                                        : 'Client updated.'),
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
                      icon: saving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.check_rounded),
                      label: Text(
                          existing == null ? 'Save Client' : 'Update Client'),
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

  void _openCustomerProfile(CrmCustomer customer) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _CustomerProfileSheet(
        customer: customer,
        onEdit: () {
          Navigator.pop(context);
          _openCustomerForm(existing: customer);
        },
        onDelete: () async {
          Navigator.pop(context);
          final confirmed = await showDialog<bool>(
            context: context,
            builder: (dCtx) => AlertDialog(
              title: const Text('Delete Client'),
              content:
                  Text('Remove "${customer.name}" from your client directory?'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(dCtx, false),
                    child: const Text('Cancel')),
                TextButton(
                  onPressed: () => Navigator.pop(dCtx, true),
                  child: const Text('Delete',
                      style: TextStyle(color: AppColors.danger)),
                ),
              ],
            ),
          );
          if (confirmed == true && mounted) {
            final err = await ref
                .read(customersProvider.notifier)
                .deleteCustomer(customer.id);
            if (mounted && err != null) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                    content: Text(err), backgroundColor: AppColors.danger),
              );
            }
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(customersProvider);
    final filtered = state.filteredCustomers;
    final width = MediaQuery.sizeOf(context).width;
    final crossAxisCount = width >= 1024 ? 3 : (width >= 600 ? 2 : 1);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => ref.read(customersProvider.notifier).loadCustomers(),
        child: CustomScrollView(
          slivers: [
            // Header Actions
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
                            'Customers CRM',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            'Manage boutique buyers, loyalty & order history',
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
                      tooltip: state.isGridView ? 'List View' : 'Grid View',
                      onPressed: () =>
                          ref.read(customersProvider.notifier).toggleViewMode(),
                    ),
                    IconButton(
                      icon: const Icon(Icons.refresh_rounded),
                      tooltip: 'Refresh',
                      onPressed: () =>
                          ref.read(customersProvider.notifier).loadCustomers(),
                    ),
                    const SizedBox(width: 4),
                    ElevatedButton.icon(
                      onPressed: () => _openCustomerForm(),
                      icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                      label: const Text('Add Client'),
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
                  _KpiStatCard(
                    label: 'Total Clients',
                    value: '${state.totalClients}',
                    icon: Icons.people_outline_rounded,
                    accent: AppColors.forestDark,
                  ),
                  _KpiStatCard(
                    label: 'Total Orders',
                    value: '${state.totalOrders}',
                    icon: Icons.shopping_bag_outlined,
                    accent: AppColors.info,
                  ),
                  _KpiStatCard(
                    label: 'Lifetime Revenue',
                    value:
                        ApparelConstants.formatCurrency(state.lifetimeRevenue),
                    icon: Icons.trending_up_rounded,
                    accent: AppColors.success,
                  ),
                  _KpiStatCard(
                    label: 'VIP Buyers',
                    value: '${state.vipCount}',
                    icon: Icons.workspace_premium_rounded,
                    accent: AppColors.warning,
                  ),
                ]),
              ),
            ),

            // Search & Segment Pills
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Column(
                  children: [
                    TextField(
                      controller: _searchCtrl,
                      decoration: InputDecoration(
                        hintText: 'Search by name, phone or email...',
                        prefixIcon: const Icon(Icons.search_rounded, size: 20),
                        suffixIcon: state.searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  ref
                                      .read(customersProvider.notifier)
                                      .setSearchQuery('');
                                },
                              )
                            : null,
                      ),
                      onChanged: (v) => ref
                          .read(customersProvider.notifier)
                          .setSearchQuery(v),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 36,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          _SegmentChip(
                            label: 'All Clients',
                            selected: state.segment == CustomerSegment.all,
                            onTap: () => ref
                                .read(customersProvider.notifier)
                                .setSegment(CustomerSegment.all),
                          ),
                          _SegmentChip(
                            label: 'VIP Buyers',
                            selected: state.segment == CustomerSegment.vip,
                            onTap: () => ref
                                .read(customersProvider.notifier)
                                .setSegment(CustomerSegment.vip),
                          ),
                          _SegmentChip(
                            label: 'With Orders',
                            selected: state.segment == CustomerSegment.repeat,
                            onTap: () => ref
                                .read(customersProvider.notifier)
                                .setSegment(CustomerSegment.repeat),
                          ),
                          _SegmentChip(
                            label: 'New Clients',
                            selected:
                                state.segment == CustomerSegment.newClients,
                            onTap: () => ref
                                .read(customersProvider.notifier)
                                .setSegment(CustomerSegment.newClients),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            if (state.isLoading && state.customers.isEmpty)
              const SliverFillRemaining(child: ModuleLoadingView(cardCount: 4))
            else if (state.error != null && state.customers.isEmpty)
              SliverFillRemaining(
                child: ErrorRetryCard(
                  message: state.error!,
                  onRetry: () =>
                      ref.read(customersProvider.notifier).loadCustomers(),
                ),
              )
            else if (filtered.isEmpty)
              SliverFillRemaining(
                child: EmptyStateCard(
                  icon: Icons.people_outline_rounded,
                  title: 'No clients found',
                  subtitle: state.searchQuery.isNotEmpty
                      ? 'Try clearing your search or segment filter.'
                      : 'Add boutique clients to track repeat purchases and VIP loyalty.',
                  actionLabel: 'Add First Client',
                  onAction: () => _openCustomerForm(),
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
                    mainAxisExtent: 158,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (_, i) => _CustomerCard(
                      customer: filtered[i],
                      onTap: () => _openCustomerProfile(filtered[i]),
                    ),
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
                    final c = filtered[i];
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppColors.mintSoft,
                          child: Text(
                            c.name.isNotEmpty ? c.name[0].toUpperCase() : 'C',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.forestDark,
                            ),
                          ),
                        ),
                        title: Row(
                          children: [
                            Flexible(
                              child: Text(
                                c.name,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700, fontSize: 14),
                              ),
                            ),
                            if (c.isVip) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.warning
                                      .withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text(
                                  'VIP',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.warning,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        subtitle: Text(
                          '${c.phone.isNotEmpty ? c.phone : 'No phone'} • ${c.totalOrders} orders',
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: Text(
                          ApparelConstants.formatCurrency(c.totalSpent),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.forestDark,
                          ),
                        ),
                        onTap: () => _openCustomerProfile(c),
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

class _KpiStatCard extends StatelessWidget {
  const _KpiStatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color accent;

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
                Icon(icon, size: 17, color: accent),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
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
              child: Text(
                value,
                style: const TextStyle(
                    fontSize: 20, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SegmentChip extends StatelessWidget {
  const _SegmentChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        selectedColor: AppColors.forestDark,
        labelStyle: TextStyle(
          color: (selected ? Colors.white : (Theme.of(context).brightness == Brightness.dark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight)),
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        onSelected: (_) => onTap(),
      ),
    );
  }
}

class _CustomerCard extends StatelessWidget {
  const _CustomerCard({required this.customer, required this.onTap});

  final CrmCustomer customer;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: AppColors.mintSoft,
                    child: Text(
                      customer.name.isNotEmpty
                          ? customer.name[0].toUpperCase()
                          : 'C',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.forestDark,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          customer.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 14),
                        ),
                        Text(
                          customer.phone.isNotEmpty
                              ? customer.phone
                              : (customer.email.isNotEmpty
                                  ? customer.email
                                  : 'No contact info'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondaryLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (customer.isVip)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        'VIP',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: AppColors.warning,
                        ),
                      ),
                    ),
                ],
              ),
              const Spacer(),
              const Divider(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${customer.totalOrders} order${customer.totalOrders == 1 ? '' : 's'}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondaryLight,
                    ),
                  ),
                  Text(
                    ApparelConstants.formatCurrency(customer.totalSpent),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      color: AppColors.forestDark,
                    ),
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

class _CustomerProfileSheet extends ConsumerStatefulWidget {
  const _CustomerProfileSheet({
    required this.customer,
    required this.onEdit,
    required this.onDelete,
  });

  final CrmCustomer customer;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  ConsumerState<_CustomerProfileSheet> createState() =>
      _CustomerProfileSheetState();
}

class _CustomerProfileSheetState extends ConsumerState<_CustomerProfileSheet> {
  bool _loadingOrders = true;
  List<Map<String, dynamic>> _orders = [];

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    final orders = await ref
        .read(customersProvider.notifier)
        .fetchCustomerOrders(widget.customer.id);
    if (mounted) {
      setState(() {
        _orders = orders;
        _loadingOrders = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.customer;
    return SafeArea(
      child: DraggableScrollableSheet(
        initialChildSize: 0.65,
        maxChildSize: 0.9,
        minChildSize: 0.45,
        expand: false,
        builder: (_, scrollCtrl) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: AppColors.forestDark,
                    child: Text(
                      c.name.isNotEmpty ? c.name[0].toUpperCase() : 'C',
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 18),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(c.name,
                            style: const TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 17)),
                        if (c.phone.isNotEmpty)
                          Text(c.phone,
                              style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondaryLight)),
                        if (c.email.isNotEmpty)
                          Text(c.email,
                              style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondaryLight)),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: widget.onEdit,
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline,
                        color: AppColors.danger),
                    onPressed: widget.onDelete,
                  ),
                ],
              ),
              if (c.address.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(c.address,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textSecondaryLight)),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _MiniInfoTile(
                        label: 'Orders', value: '${c.totalOrders}'),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MiniInfoTile(
                      label: 'Total Spent',
                      value: ApparelConstants.formatCurrency(c.totalSpent),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text('Order History',
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Expanded(
                child: _loadingOrders
                    ? const Center(child: CircularProgressIndicator())
                    : _orders.isEmpty
                        ? const Center(
                            child: Text('No recorded orders yet.',
                                style: TextStyle(
                                    color: AppColors.textSecondaryLight)),
                          )
                        : ListView.separated(
                            controller: scrollCtrl,
                            itemCount: _orders.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (_, i) {
                              final o = _orders[i];
                              final date = DateTime.tryParse(
                                      (o['date'] ?? o['createdAt'] ?? '')
                                          .toString()) ??
                                  DateTime.now();
                              final amount =
                                  (o['totalAmount'] as num?)?.toDouble() ?? 0.0;
                              return ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  (o['receiptNumber'] ?? 'Sale').toString(),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600),
                                ),
                                subtitle: Text(
                                  DateFormat('dd MMM yyyy, hh:mm a')
                                      .format(date),
                                  style: const TextStyle(fontSize: 11),
                                ),
                                trailing: Text(
                                  ApparelConstants.formatCurrency(amount),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.forestDark),
                                ),
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniInfoTile extends StatelessWidget {
  const _MiniInfoTile({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.mintSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.mintBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  fontSize: 11, color: AppColors.textSecondaryLight)),
          const SizedBox(height: 2),
          Text(value,
              style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: AppColors.forestDark)),
        ],
      ),
    );
  }
}
