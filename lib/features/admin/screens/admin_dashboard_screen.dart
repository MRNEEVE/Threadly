import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/loading_skeleton.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/admin_provider.dart';

enum _AdminTab { dashboard, alerts, users, transactions, reports }

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  _AdminTab _tab = _AdminTab.dashboard;
  String _chartRange = '7d';
  final _userSearchCtrl = TextEditingController();
  final _txSearchCtrl = TextEditingController();
  String _tierFilter = 'ALL';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (ref.read(authProvider).user?.hasAdminAccess == true) {
        ref.read(adminProvider.notifier).loadOverview();
      }
    });
  }

  @override
  void dispose() {
    _userSearchCtrl.dispose();
    _txSearchCtrl.dispose();
    super.dispose();
  }

  void _shareTransactionsCsv(List<AdminTransactionRow> txs) {
    final buf = StringBuffer()
      ..writeln('Invoice ID,Store Name,Owner,Email,Plan,Status,Currency,Amount,Date');
    for (final tx in txs) {
      buf.writeln(
          '"${tx.invoiceId}","${tx.storeName}","${tx.userName}","${tx.email}","${tx.plan}","${tx.status}","${tx.currency}",${tx.amount},"${tx.date.toIso8601String()}"');
    }
    Share.share(buf.toString(), subject: 'threadly-transactions.csv');
  }

  Future<void> _handleUpdateAlertStatus(String alertId, String nextStatus) async {
    final err = await ref
        .read(adminProvider.notifier)
        .updateAlertStatus(alertId, nextStatus);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(err ?? 'Alert marked as $nextStatus.'),
        backgroundColor: err != null ? AppColors.danger : AppColors.success,
      ),
    );
  }

  Future<void> _showSuspendDialog({
    required String userId,
    required String name,
    required String email,
    required bool currentlySuspended,
    String initialReason = '',
  }) async {
    final reasonCtrl = TextEditingController(
      text: currentlySuspended ? '' : initialReason,
    );
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          currentlySuspended ? 'Unsuspend Account' : 'Suspend Account',
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$name ($email)',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            if (!currentlySuspended)
              TextField(
                controller: reasonCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Suspension Reason',
                  hintText: 'Suspicious pricing spike or repeated unauthorized logins...',
                ),
              )
            else
              const Text(
                'Reinstating this account will restore store login and API access immediately.',
                style: TextStyle(fontSize: 13),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  currentlySuspended ? AppColors.success : AppColors.danger,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              currentlySuspended ? 'Confirm Unsuspend' : 'Confirm Suspend',
            ),
          ),
        ],
      ),
    );

    final reason = reasonCtrl.text.trim();
    reasonCtrl.dispose();
    if (confirmed != true || !mounted) return;

    final (err, msg) = await ref.read(adminProvider.notifier).toggleUserSuspension(
          userId: userId,
          isSuspended: !currentlySuspended,
          reason: reason,
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(err ?? msg ?? 'Account status updated.'),
        backgroundColor: err != null ? AppColors.danger : AppColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    if (user == null || !user.hasAdminAccess) {
      return Scaffold(
        appBar: AppBar(title: const Text('Super Admin')),
        body: EmptyStateCard(
          icon: Icons.lock_outline_rounded,
          title: 'Super Admin Access Required',
          subtitle:
              'Your account does not have Super Admin privileges to view platform-wide metrics.',
          actionLabel: 'Back to Store App',
          onAction: () => Navigator.pop(context),
        ),
      );
    }

    final st = ref.watch(adminProvider);
    final kpis = st.kpis;
    final width = MediaQuery.sizeOf(context).width;
    final chartPoints =
        _chartRange == '7d' ? st.weeklyRecap : st.eightWeekRecap;

    final uq = _userSearchCtrl.text.trim().toLowerCase();
    final filteredUsers = st.users.where((u) {
      if (_tierFilter != 'ALL' && u.subscriptionTier != _tierFilter) {
        return false;
      }
      if (uq.isNotEmpty) {
        return u.name.toLowerCase().contains(uq) ||
            u.email.toLowerCase().contains(uq) ||
            u.storeName.toLowerCase().contains(uq) ||
            u.city.toLowerCase().contains(uq);
      }
      return true;
    }).toList();

    final tq = _txSearchCtrl.text.trim().toLowerCase();
    final filteredTx = st.transactions.where((tx) {
      if (tq.isEmpty) return true;
      return tx.invoiceId.toLowerCase().contains(tq) ||
          tx.storeName.toLowerCase().contains(tq) ||
          tx.email.toLowerCase().contains(tq) ||
          tx.plan.toLowerCase().contains(tq);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.shield_outlined, size: 20, color: AppColors.forestDark),
            SizedBox(width: 8),
            Text('Threadly Super Admin'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh Metrics',
            onPressed: () => ref.read(adminProvider.notifier).loadOverview(),
          ),
          TextButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.storefront_outlined, size: 18),
            label: const Text('Store App'),
          ),
        ],
      ),
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                color: AppColors.forestDark,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.shield_rounded, color: Colors.white),
                        SizedBox(width: 8),
                        Text('Super Admin',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w800)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      user.email,
                      style: const TextStyle(
                          color: Color(0xCCFFFFFF), fontSize: 12),
                    ),
                  ],
                ),
              ),
              ListTile(
                leading: const Icon(Icons.dashboard_outlined),
                title: const Text('Dashboard'),
                selected: _tab == _AdminTab.dashboard,
                onTap: () {
                  setState(() => _tab = _AdminTab.dashboard);
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.security_rounded),
                title: const Text('Security Alerts'),
                trailing: st.openAlertCount > 0
                    ? Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.danger,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${st.openAlertCount}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      )
                    : null,
                selected: _tab == _AdminTab.alerts,
                onTap: () {
                  setState(() => _tab = _AdminTab.alerts);
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.people_outline_rounded),
                title: const Text('Users'),
                selected: _tab == _AdminTab.users,
                onTap: () {
                  setState(() => _tab = _AdminTab.users);
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.receipt_long_outlined),
                title: const Text('Transactions'),
                selected: _tab == _AdminTab.transactions,
                onTap: () {
                  setState(() => _tab = _AdminTab.transactions);
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.bar_chart_rounded),
                title: const Text('Revenue & Reports'),
                selected: _tab == _AdminTab.reports,
                onTap: () {
                  setState(() => _tab = _AdminTab.reports);
                  Navigator.pop(context);
                },
              ),
              const Spacer(),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.arrow_back_rounded,
                    color: AppColors.forestDark),
                title: const Text('Back to Store App',
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.forestDark)),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(adminProvider.notifier).loadOverview(),
        child: st.isLoading && st.users.isEmpty
            ? const ModuleLoadingView(cardCount: 4)
            : st.error != null && st.users.isEmpty
                ? ErrorRetryCard(
                    message: st.error!,
                    onRetry: () =>
                        ref.read(adminProvider.notifier).loadOverview(),
                  )
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      // Quick Tab Bar
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            (_AdminTab.dashboard, 'Dashboard'),
                            (
                              _AdminTab.alerts,
                              st.openAlertCount > 0
                                  ? 'Security Alerts (${st.openAlertCount})'
                                  : 'Security Alerts'
                            ),
                            (_AdminTab.users, 'Users (${st.users.length})'),
                            (
                              _AdminTab.transactions,
                              'Transactions (${st.transactions.length})'
                            ),
                            (_AdminTab.reports, 'Revenue & Reports'),
                          ].map((t) {
                            final selected = _tab == t.$1;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(t.$2),
                                selected: selected,
                                selectedColor: AppColors.forestDark,
                                labelStyle: TextStyle(
                                  color: (selected ? Colors.white : (Theme.of(context).brightness == Brightness.dark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight)),
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                ),
                                onSelected: (_) => setState(() => _tab = t.$1),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // 4 KPI Cards on Dashboard & Reports
                      if (_tab == _AdminTab.dashboard ||
                          _tab == _AdminTab.reports) ...[
                        GridView.count(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisCount: width >= 720 ? 4 : 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 1.45,
                          children: [
                            _AdminKpiCard(
                              title: 'Total Registered Users',
                              value: '${kpis.totalUsers}',
                              sub: '+${kpis.usersLast7d} in last 7d',
                              trend: kpis.userGrowthPercent,
                              icon: Icons.people_outline_rounded,
                            ),
                            _AdminKpiCard(
                              title: 'Active Users (7D)',
                              value: '${kpis.activeUsers7d}',
                              sub: '${kpis.activeUsers30d} active in 30d',
                              trend: kpis.activeGrowthPercent,
                              icon: Icons.bolt_rounded,
                            ),
                            _AdminKpiCard(
                              title: 'Premium Users',
                              value: '${kpis.premiumUsers}',
                              sub:
                                  '${kpis.premiumMonthlyCount} Mo • ${kpis.annualCount} Yr (${kpis.premiumConversionRate}%)',
                              trend: kpis.premiumGrowthPercent,
                              icon: Icons.workspace_premium_outlined,
                            ),
                            _AdminKpiCard(
                              title: 'Total Revenue',
                              value:
                                  '\$${kpis.totalRevenueUsd.toStringAsFixed(2)}',
                              sub:
                                  'MRR \$${kpis.estimatedMrrUsd.toStringAsFixed(2)}${kpis.totalRevenuePkr > 0 ? ' • Rs. ${kpis.totalRevenuePkr.round()}' : ''}',
                              trend: kpis.revenueGrowthPercent,
                              icon: Icons.attach_money_rounded,
                              darkHero: true,
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),

                        // Weekly Recap Chart
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      'Weekly Recap',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                              fontWeight: FontWeight.w700),
                                    ),
                                    const Spacer(),
                                    ChoiceChip(
                                      label: const Text('7 Days'),
                                      selected: _chartRange == '7d',
                                      onSelected: (_) =>
                                          setState(() => _chartRange = '7d'),
                                    ),
                                    const SizedBox(width: 6),
                                    ChoiceChip(
                                      label: const Text('8 Weeks'),
                                      selected: _chartRange == '8w',
                                      onSelected: (_) =>
                                          setState(() => _chartRange = '8w'),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                SizedBox(
                                  height: 190,
                                  child: chartPoints.isEmpty
                                      ? const Center(
                                          child: Text('No recap data yet.'),
                                        )
                                      : _AdminRecapChart(points: chartPoints),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                      ],

                      // Security Alerts Tab (or Open Alerts Banner on Dashboard)
                      if (_tab == _AdminTab.dashboard && st.openAlertCount > 0) ...[
                        Card(
                          color: AppColors.warning.withValues(alpha: 0.12),
                          child: ListTile(
                            leading: const Icon(Icons.warning_amber_rounded,
                                color: AppColors.warning),
                            title: Text(
                              '${st.openAlertCount} Open Security Alert${st.openAlertCount == 1 ? '' : 's'}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800, fontSize: 13),
                            ),
                            subtitle: const Text(
                              'Review suspicious pricing, duplicate spam, or failed login spikes.',
                              style: TextStyle(fontSize: 11),
                            ),
                            trailing: TextButton(
                              onPressed: () =>
                                  setState(() => _tab = _AdminTab.alerts),
                              child: const Text('Review'),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      if (_tab == _AdminTab.alerts) ...[
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: st.severityFilter,
                                decoration: const InputDecoration(
                                  labelText: 'Severity',
                                  contentPadding: EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 8),
                                ),
                                items: const [
                                  DropdownMenuItem(
                                      value: 'all', child: Text('All Severities')),
                                  DropdownMenuItem(
                                      value: 'high', child: Text('High')),
                                  DropdownMenuItem(
                                      value: 'medium', child: Text('Medium')),
                                  DropdownMenuItem(
                                      value: 'low', child: Text('Low')),
                                ],
                                onChanged: (v) => ref
                                    .read(adminProvider.notifier)
                                    .setSeverityFilter(v ?? 'all'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: st.statusFilter,
                                decoration: const InputDecoration(
                                  labelText: 'Status',
                                  contentPadding: EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 8),
                                ),
                                items: const [
                                  DropdownMenuItem(
                                      value: 'all', child: Text('All Statuses')),
                                  DropdownMenuItem(
                                      value: 'open', child: Text('Open')),
                                  DropdownMenuItem(
                                      value: 'reviewed', child: Text('Reviewed')),
                                  DropdownMenuItem(
                                      value: 'dismissed',
                                      child: Text('Dismissed')),
                                ],
                                onChanged: (v) => ref
                                    .read(adminProvider.notifier)
                                    .setStatusFilter(v ?? 'all'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (st.isAlertsLoading)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 20),
                            child: Center(child: CircularProgressIndicator()),
                          )
                        else if (st.alerts.isEmpty)
                          const EmptyStateCard(
                            icon: Icons.verified_user_outlined,
                            title: 'No security alerts found',
                            subtitle:
                                'Suspicious price spikes, bulk product spam, and repeated failed logins appear here.',
                          )
                        else
                          ...st.alerts.map((alert) {
                            final sevColor = alert.severity == 'high'
                                ? AppColors.danger
                                : (alert.severity == 'medium'
                                    ? AppColors.warning
                                    : AppColors.textSecondaryLight);
                            final isBusy = st.busyItemId == alert.id ||
                                (alert.userId.isNotEmpty &&
                                    st.busyItemId == alert.userId);
                            return Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: sevColor.withValues(alpha: 0.14),
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            alert.severity.toUpperCase(),
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                              color: sevColor,
                                            ),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 7, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: AppColors.borderLight
                                                .withValues(alpha: 0.6),
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            alert.type,
                                            style: const TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 7, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: alert.status == 'open'
                                                ? AppColors.warning
                                                    .withValues(alpha: 0.14)
                                                : AppColors.success
                                                    .withValues(alpha: 0.14),
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            alert.status.toUpperCase(),
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w700,
                                              color: alert.status == 'open'
                                                  ? AppColors.warning
                                                  : AppColors.success,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          DateFormat('dd MMM yyyy, hh:mm a')
                                              .format(alert.createdAt.toLocal()),
                                          style: const TextStyle(
                                              fontSize: 10,
                                              color:
                                                  AppColors.textSecondaryLight),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      alert.title,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 14),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Store: ${alert.storeName} • User: ${alert.userEmail}${alert.isUserSuspended ? ' (SUSPENDED)' : ''}',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    if (alert.detailsText.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        alert.detailsText,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.textSecondaryLight,
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 10),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        if (alert.status != 'reviewed')
                                          OutlinedButton.icon(
                                            onPressed: isBusy
                                                ? null
                                                : () =>
                                                    _handleUpdateAlertStatus(
                                                        alert.id, 'reviewed'),
                                            icon: const Icon(
                                                Icons.check_circle_outline,
                                                size: 16),
                                            label: const Text('Mark Reviewed'),
                                          ),
                                        if (alert.status != 'dismissed')
                                          OutlinedButton.icon(
                                            onPressed: isBusy
                                                ? null
                                                : () =>
                                                    _handleUpdateAlertStatus(
                                                        alert.id, 'dismissed'),
                                            icon: const Icon(
                                                Icons.cancel_outlined,
                                                size: 16),
                                            label: const Text('Dismiss'),
                                          ),
                                        if (alert.userId.isNotEmpty &&
                                            !alert.isTargetAdmin)
                                          ElevatedButton.icon(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor:
                                                  alert.isUserSuspended
                                                      ? AppColors.success
                                                      : AppColors.danger,
                                            ),
                                            onPressed: isBusy
                                                ? null
                                                : () => _showSuspendDialog(
                                                      userId: alert.userId,
                                                      name: alert.userName.isEmpty
                                                          ? alert.storeName
                                                          : alert.userName,
                                                      email: alert.userEmail,
                                                      currentlySuspended:
                                                          alert.isUserSuspended,
                                                      initialReason:
                                                          '${alert.title} (${alert.type})',
                                                    ),
                                            icon: Icon(
                                              alert.isUserSuspended
                                                  ? Icons.lock_open_rounded
                                                  : Icons.block_rounded,
                                              size: 16,
                                            ),
                                            label: Text(alert.isUserSuspended
                                                ? 'Unsuspend User'
                                                : 'Suspend User'),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                        const SizedBox(height: 18),
                      ],

                      // Users Tab (or preview)
                      if (_tab == _AdminTab.users) ...[
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _userSearchCtrl,
                                decoration: const InputDecoration(
                                  hintText: 'Search store, owner, email, city...',
                                  prefixIcon: Icon(Icons.search_rounded),
                                ),
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                            const SizedBox(width: 8),
                            DropdownButton<String>(
                              value: _tierFilter,
                              items: const [
                                DropdownMenuItem(
                                    value: 'ALL', child: Text('All Plans')),
                                DropdownMenuItem(
                                    value: 'Free', child: Text('Free')),
                                DropdownMenuItem(
                                    value: 'Premium', child: Text('Premium')),
                                DropdownMenuItem(
                                    value: 'Annual', child: Text('Annual')),
                              ],
                              onChanged: (v) =>
                                  setState(() => _tierFilter = v ?? 'ALL'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ...filteredUsers.map((u) => Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        CircleAvatar(
                                          backgroundColor: AppColors.mintSoft,
                                          child: Text(
                                            u.name.isNotEmpty
                                                ? u.name[0].toUpperCase()
                                                : 'U',
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.forestDark),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                '${u.storeName} (${u.name})',
                                                style: const TextStyle(
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 13),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                '${u.email} • ${u.city}',
                                                style: const TextStyle(
                                                    fontSize: 11,
                                                    color: AppColors
                                                        .textSecondaryLight),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                '${u.productCount} products • ${u.salesCount} sales',
                                                style: const TextStyle(
                                                    fontSize: 11),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: u.subscriptionTier == 'Free'
                                                ? AppColors.borderLight
                                                : AppColors.mintSoft,
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            u.subscriptionTier,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.forestDark,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: u.isSuspended
                                                ? AppColors.danger
                                                    .withValues(alpha: 0.14)
                                                : AppColors.success
                                                    .withValues(alpha: 0.14),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            u.isSuspended
                                                ? 'Suspended'
                                                : 'Active',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: u.isSuspended
                                                  ? AppColors.danger
                                                  : AppColors.success,
                                            ),
                                          ),
                                        ),
                                        if (u.alertCount > 0 ||
                                            u.warningCount > 0) ...[
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 7, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: AppColors.warning
                                                  .withValues(alpha: 0.14),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(
                                                    Icons.warning_amber_rounded,
                                                    size: 12,
                                                    color: AppColors.warning),
                                                const SizedBox(width: 3),
                                                Text(
                                                  '${u.alertCount > 0 ? u.alertCount : u.warningCount} alerts',
                                                  style: const TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w700,
                                                    color: AppColors.warning,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                        const Spacer(),
                                        if (u.hasAdminFlag)
                                          const Text(
                                            'Protected Admin',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color:
                                                  AppColors.textSecondaryLight,
                                            ),
                                          )
                                        else
                                          OutlinedButton.icon(
                                            style: OutlinedButton.styleFrom(
                                              foregroundColor: u.isSuspended
                                                  ? AppColors.success
                                                  : AppColors.danger,
                                              side: BorderSide(
                                                color: u.isSuspended
                                                    ? AppColors.success
                                                    : AppColors.danger,
                                              ),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                      vertical: 6),
                                            ),
                                            onPressed: st.busyItemId == u.id
                                                ? null
                                                : () => _showSuspendDialog(
                                                      userId: u.id,
                                                      name: u.name,
                                                      email: u.email,
                                                      currentlySuspended:
                                                          u.isSuspended,
                                                    ),
                                            icon: Icon(
                                              u.isSuspended
                                                  ? Icons.lock_open_rounded
                                                  : Icons.block_rounded,
                                              size: 15,
                                            ),
                                            label: Text(
                                              u.isSuspended
                                                  ? 'Unsuspend'
                                                  : 'Suspend',
                                              style: const TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            )),
                      ],

                      // Transactions Tab (or Dashboard Latest)
                      if (_tab == _AdminTab.dashboard ||
                          _tab == _AdminTab.transactions) ...[
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Real Platform Transactions (${filteredTx.length})',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: filteredTx.isEmpty
                                  ? null
                                  : () => _shareTransactionsCsv(filteredTx),
                              icon: const Icon(Icons.download_rounded, size: 16),
                              label: const Text('Export CSV'),
                            ),
                          ],
                        ),
                        if (_tab == _AdminTab.transactions) ...[
                          const SizedBox(height: 10),
                          TextField(
                            controller: _txSearchCtrl,
                            decoration: const InputDecoration(
                              hintText: 'Search invoice, store, email, plan...',
                              prefixIcon: Icon(Icons.search_rounded),
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ],
                        const SizedBox(height: 10),
                        if (filteredTx.isEmpty)
                          const EmptyStateCard(
                            icon: Icons.receipt_long_outlined,
                            title: 'No subscription transactions yet',
                            subtitle:
                                'Paid Kelviq and Easypaisa subscription invoices appear here automatically.',
                          )
                        else
                          ...(_tab == _AdminTab.dashboard
                                  ? filteredTx.take(8)
                                  : filteredTx)
                              .map((tx) => Card(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    child: ListTile(
                                      title: Text(
                                        '${tx.storeName} • ${tx.plan}',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13),
                                      ),
                                      subtitle: Text(
                                        '${tx.invoiceId} • ${tx.email} • ${DateFormat('dd MMM yyyy').format(tx.date)}',
                                        style: const TextStyle(fontSize: 11),
                                      ),
                                      trailing: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          Text(
                                            tx.currency == 'USD'
                                                ? '\$${tx.amount.toStringAsFixed(2)}'
                                                : 'Rs. ${tx.amount.round()}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.forestDark,
                                            ),
                                          ),
                                          Text(
                                            tx.status,
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w700,
                                              color: tx.status == 'Completed'
                                                  ? AppColors.success
                                                  : AppColors.warning,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  )),
                      ],
                    ],
                  ),
      ),
    );
  }
}

class _AdminKpiCard extends StatelessWidget {
  const _AdminKpiCard({
    required this.title,
    required this.value,
    required this.sub,
    required this.trend,
    required this.icon,
    this.darkHero = false,
  });

  final String title;
  final String value;
  final String sub;
  final double trend;
  final IconData icon;
  final bool darkHero;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: darkHero ? AppColors.forestDark : Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: darkHero ? AppColors.forestDeep : AppColors.borderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon,
                  size: 16,
                  color: darkHero
                      ? AppColors.emeraldAccent
                      : AppColors.forestDark),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: darkHero
                        ? const Color(0xCCFFFFFF)
                        : AppColors.textSecondaryLight,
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
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: darkHero ? Colors.white : null,
              ),
            ),
          ),
          Text(
            '$sub (${trend >= 0 ? '+$trend%' : '$trend%'})',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              color: darkHero
                  ? const Color(0xB3FFFFFF)
                  : AppColors.textSecondaryLight,
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminRecapChart extends StatelessWidget {
  const _AdminRecapChart({required this.points});
  final List<AdminRecapPoint> points;

  @override
  Widget build(BuildContext context) {
    double maxY = 10;
    for (final p in points) {
      if (p.revenue > maxY) maxY = p.revenue;
      if (p.signups.toDouble() > maxY) maxY = p.signups.toDouble();
    }
    return BarChart(
      BarChartData(
        maxY: maxY * 1.25,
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
              reservedSize: 36,
              getTitlesWidget: (v, _) =>
                  Text('${v.toInt()}', style: const TextStyle(fontSize: 10)),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (v, _) {
                final i = v.toInt();
                if (i < 0 || i >= points.length) return const SizedBox();
                return Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(points[i].label,
                      style: const TextStyle(fontSize: 10)),
                );
              },
            ),
          ),
        ),
        barGroups: points.asMap().entries.map((entry) {
          final p = entry.value;
          return BarChartGroupData(
            x: entry.key,
            barRods: [
              BarChartRodData(
                toY: p.revenue > 0 ? p.revenue : p.signups.toDouble(),
                width: 14,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(6)),
                color: AppColors.forestDark,
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}
