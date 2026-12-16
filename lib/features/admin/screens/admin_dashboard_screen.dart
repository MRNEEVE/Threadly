import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/loading_skeleton.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/admin_provider.dart';

enum _AdminTab { dashboard, users, transactions, reports }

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
                              child: ListTile(
                                leading: CircleAvatar(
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
                                title: Text(
                                  '${u.storeName} (${u.name})',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13),
                                ),
                                subtitle: Text(
                                  '${u.email} • ${u.city}\n${u.productCount} products • ${u.salesCount} sales',
                                  style: const TextStyle(fontSize: 11),
                                ),
                                isThreeLine: true,
                                trailing: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: u.subscriptionTier == 'Free'
                                        ? AppColors.borderLight
                                        : AppColors.mintSoft,
                                    borderRadius: BorderRadius.circular(8),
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
