import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/threadly_logo.dart';
import '../../admin/screens/admin_dashboard_screen.dart';
import '../../ai_assistant/screens/ai_assistant_screen.dart';
import '../../analytics/screens/analytics_screen.dart';
import '../../analytics/screens/predictions_screen.dart';
import '../../analytics/screens/reports_screen.dart';
import '../../customers/providers/customers_provider.dart';
import '../../customers/screens/customers_screen.dart';
import '../../dashboard/screens/dashboard_screen.dart';
import '../../expenses/screens/expenses_screen.dart';
import '../../inventory/providers/inventory_provider.dart';
import '../../inventory/screens/inventory_screen.dart';
import '../../inventory/screens/products_screen.dart';
import '../../pos/providers/pos_provider.dart';
import '../../pos/screens/pos_screen.dart';
import '../../sales/providers/sales_provider.dart';
import '../../sales/screens/sales_screen.dart';
import '../../settings/screens/settings_screen.dart';
import '../../settings/screens/subscription_screen.dart';
import '../providers/auth_provider.dart';
import '../providers/navigation_provider.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  int _unreadCount = 0;

  static const List<Widget> _moduleScreens = [
    DashboardScreen(),
    ProductsScreen(),
    SalesScreen(),
    POSScreen(),
    InventoryScreen(),
    CustomersScreen(),
    ExpensesScreen(),
    AnalyticsScreen(),
    PredictionsScreen(),
    AIAssistantScreen(),
    ReportsScreen(),
    SettingsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _loadUnreadNotifications();
    _connectivitySub = Connectivity().onConnectivityChanged.listen((results) {
      final online = results.any((r) => r != ConnectivityResult.none);
      if (online && mounted) {
        ref.read(posProvider.notifier).syncQueuedDrafts().then((synced) {
          if (synced > 0 && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Synced $synced offline POS sale(s) to server.'),
                backgroundColor: AppColors.success,
              ),
            );
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _connectivitySub?.cancel();
    super.dispose();
  }

  Future<void> _loadUnreadNotifications() async {
    try {
      final res = await ApiClient.get('/api/notifications');
      if (!mounted) return;
      if (res is Map<String, dynamic>) {
        final count = (res['unreadCount'] as num?)?.toInt();
        if (count != null) {
          setState(() => _unreadCount = count);
          return;
        }
        final list = (res['notifications'] as List<dynamic>? ?? []);
        final unread = list
            .whereType<Map<String, dynamic>>()
            .where((n) => n['isRead'] != true)
            .length;
        setState(() => _unreadCount = unread);
      } else if (res is List) {
        final unread = res
            .whereType<Map<String, dynamic>>()
            .where((n) => n['isRead'] != true)
            .length;
        setState(() => _unreadCount = unread);
      }
    } catch (_) {}
  }

  void _openNotifications() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _NotificationsSheet(onChanged: _loadUnreadNotifications),
    );
  }

  void _openGlobalSearch() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _GlobalSearchSheet(
        onSelectModule: (mod) {
          ref.read(activeModuleProvider.notifier).state = mod;
        },
      ),
    );
  }

  void _selectModule(AppModule module) {
    ref.read(activeModuleProvider.notifier).state = module;
  }

  void _openAdmin() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AdminDashboardScreen()),
    );
  }

  void _openSubscription() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SubscriptionScreen()),
    );
  }

  String _userInitial(String? name) {
    if (name == null || name.isEmpty) return 'U';
    return name[0].toUpperCase();
  }

  int _mobileQuickBarIndex(AppModule module) {
    switch (module) {
      case AppModule.dashboard:
        return 0;
      case AppModule.products:
        return 1;
      case AppModule.pos:
        return 2;
      case AppModule.sales:
        return 3;
      default:
        return 4;
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final activeModule = ref.watch(activeModuleProvider);
    final user = authState.user;
    final business = authState.business;
    final width = MediaQuery.sizeOf(context).width;
    final isDark = user?.themeMode == 'dark';

    final isDesktop = width > 1024;
    final isTablet = width >= 600 && width <= 1024;

    final appBar = AppBar(
      leading: isDesktop
          ? null
          : IconButton(
              icon: const Icon(Icons.menu_rounded),
              tooltip: 'Open Navigation',
              onPressed: () => _scaffoldKey.currentState?.openDrawer(),
            ),
      automaticallyImplyLeading: false,
      titleSpacing: isDesktop ? 16 : 4,
      title: width >= 540
          ? InkWell(
              onTap: _openGlobalSearch,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                height: 38,
                constraints: const BoxConstraints(maxWidth: 340),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? AppColors.surfaceElevatedDark
                      : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppColors.borderDark
                        : AppColors.borderLight,
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.search_rounded,
                        size: 18, color: AppColors.textSecondaryLight),
                    SizedBox(width: 8),
                    Text(
                      'Search anything...',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: AppColors.textSecondaryLight,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : Text(
              activeModule.label,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
            ),
      actions: [
        if (width < 540)
          IconButton(
            icon: const Icon(Icons.search_rounded),
            tooltip: 'Search anything...',
            onPressed: _openGlobalSearch,
          ),
        IconButton(
          icon: Icon(
            isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
          ),
          tooltip: isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
          onPressed: () => ref.read(authProvider.notifier).updateProfile(
                appearance: {'theme': isDark ? 'light' : 'dark'},
              ),
        ),
        if (authState.hasPinConfigured || authState.biometricEnabled)
          IconButton(
            icon: const Icon(Icons.lock_outline_rounded),
            tooltip: 'Quick Lock POS',
            onPressed: () => ref.read(authProvider.notifier).lockApp(),
          ),
        IconButton(
          icon: Badge(
            isLabelVisible: _unreadCount > 0,
            label: Text('$_unreadCount'),
            child: const Icon(Icons.notifications_outlined),
          ),
          tooltip: 'Notifications',
          onPressed: _openNotifications,
        ),
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => _selectModule(AppModule.settings),
            child: CircleAvatar(
              radius: 16,
              backgroundColor: AppColors.forestDark,
              child: Text(
                _userInitial(user?.name),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
          ),
        ),
      ],
    );

    final bodyContent = SafeArea(
      top: false,
      bottom: false,
      child: IndexedStack(
        index: activeModule.index,
        children: _moduleScreens,
      ),
    );

    final drawerContent = _StoreNavigationMenu(
      activeModule: activeModule,
      storeName: business?.businessName.isNotEmpty == true
          ? business!.businessName
          : 'Threadly Boutique',
      tier: user?.subscriptionTier ?? 'Free',
      userName: user?.name ?? 'Store Owner',
      hasAdminAccess: user?.hasAdminAccess ?? false,
      onSelectModule: (m) {
        _selectModule(m);
        if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
          Navigator.pop(context);
        }
      },
      onOpenAdmin: () {
        if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
          Navigator.pop(context);
        }
        _openAdmin();
      },
      onOpenSubscription: () {
        if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
          Navigator.pop(context);
        }
        _openSubscription();
      },
    );

    if (isDesktop) {
      return Scaffold(
        key: _scaffoldKey,
        body: SafeArea(
          child: Row(
            children: [
              SizedBox(width: 256, child: drawerContent),
              const VerticalDivider(thickness: 1, width: 1),
              Expanded(
                child: Column(
                  children: [
                    appBar,
                    const Divider(height: 1),
                    Expanded(child: bodyContent),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (isTablet) {
      return Scaffold(
        key: _scaffoldKey,
        appBar: appBar,
        drawer: Drawer(child: SafeArea(child: drawerContent)),
        body: SafeArea(
          top: false,
          child: Row(
            children: [
              NavigationRail(
                selectedIndex: _mobileQuickBarIndex(activeModule),
                onDestinationSelected: (i) {
                  switch (i) {
                    case 0:
                      _selectModule(AppModule.dashboard);
                    case 1:
                      _selectModule(AppModule.products);
                    case 2:
                      _selectModule(AppModule.pos);
                    case 3:
                      _selectModule(AppModule.sales);
                    case 4:
                      _scaffoldKey.currentState?.openDrawer();
                  }
                },
                labelType: NavigationRailLabelType.all,
                backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
                destinations: const [
                  NavigationRailDestination(
                    icon: Icon(Icons.dashboard_outlined),
                    selectedIcon: Icon(Icons.dashboard_rounded),
                    label: Text('Home'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.shopping_bag_outlined),
                    selectedIcon: Icon(Icons.shopping_bag_rounded),
                    label: Text('Products'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.point_of_sale_outlined),
                    selectedIcon: Icon(Icons.point_of_sale_rounded),
                    label: Text('POS'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.receipt_long_outlined),
                    selectedIcon: Icon(Icons.receipt_long_rounded),
                    label: Text('Sales'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.grid_view_outlined),
                    selectedIcon: Icon(Icons.grid_view_rounded),
                    label: Text('More'),
                  ),
                ],
              ),
              const VerticalDivider(thickness: 1, width: 1),
              Expanded(child: bodyContent),
            ],
          ),
        ),
      );
    }

    // Mobile (< 600px) with Full 12-Module Drawer + Bottom Quick Bar
    return Scaffold(
      key: _scaffoldKey,
      appBar: appBar,
      drawer: Drawer(child: SafeArea(child: drawerContent)),
      body: bodyContent,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _mobileQuickBarIndex(activeModule),
        onDestinationSelected: (i) {
          switch (i) {
            case 0:
              _selectModule(AppModule.dashboard);
            case 1:
              _selectModule(AppModule.products);
            case 2:
              _selectModule(AppModule.pos);
            case 3:
              _selectModule(AppModule.sales);
            case 4:
              _scaffoldKey.currentState?.openDrawer();
          }
        },
        height: 64,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.shopping_bag_outlined),
            selectedIcon: Icon(Icons.shopping_bag_rounded),
            label: 'Products',
          ),
          NavigationDestination(
            icon: Icon(Icons.point_of_sale_outlined),
            selectedIcon: Icon(Icons.point_of_sale_rounded),
            label: 'POS',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded),
            label: 'Sales',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_rounded),
            selectedIcon: Icon(Icons.menu_open_rounded),
            label: 'All (12)',
          ),
        ],
      ),
    );
  }
}

class _StoreNavigationMenu extends StatelessWidget {
  const _StoreNavigationMenu({
    required this.activeModule,
    required this.storeName,
    required this.tier,
    required this.userName,
    required this.hasAdminAccess,
    required this.onSelectModule,
    required this.onOpenAdmin,
    required this.onOpenSubscription,
  });

  final AppModule activeModule;
  final String storeName;
  final String tier;
  final String userName;
  final bool hasAdminAccess;
  final ValueChanged<AppModule> onSelectModule;
  final VoidCallback onOpenAdmin;
  final VoidCallback onOpenSubscription;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final isFree = tier.toLowerCase() == 'free';

    return Container(
      color: Theme.of(context).appBarTheme.backgroundColor,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              children: [
                ThreadlyLogo(size: 32, color: primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Threadly',
                        style: TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 18),
                      ),
                      Text(
                        storeName,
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
              ],
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: ListView(
              children: [
                ...AppModule.values.map((m) {
                  final selected = m == activeModule;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Material(
                      color: selected
                          ? primary.withValues(alpha: isDark ? 0.18 : 0.1)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      child: ListTile(
                        dense: true,
                        visualDensity: const VisualDensity(vertical: -1),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        leading: Icon(
                          selected ? m.selectedIcon : m.icon,
                          size: 20,
                          color:
                              selected ? primary : AppColors.textSecondaryLight,
                        ),
                        title: Text(
                          m.label,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                            color: selected ? primary : null,
                          ),
                        ),
                        onTap: () => onSelectModule(m),
                      ),
                    ),
                  );
                }),
                if (hasAdminAccess) ...[
                  const Divider(height: 16),
                  Material(
                    color: AppColors.forestDark.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    child: ListTile(
                      dense: true,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      leading: Icon(Icons.shield_outlined,
                          size: 20, color: primary),
                      title: Text(
                        'Super Admin',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: primary,
                        ),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                      onTap: onOpenAdmin,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const Divider(height: 16),
          InkWell(
            onTap: onOpenSubscription,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isFree
                      ? [AppColors.forestDeep, AppColors.forestDark]
                      : [
                          primary.withValues(alpha: 0.12),
                          primary.withValues(alpha: 0.06),
                        ],
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.workspace_premium_outlined,
                    color: isFree ? const Color(0xFFFCD34D) : primary,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isFree ? 'Upgrade to Premium' : '$tier Plan Active',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                            color: isFree ? Colors.white : primary,
                          ),
                        ),
                        Text(
                          isFree ? 'Unlock AI & Unlimited SKUs' : userName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: isFree
                                ? const Color(0xCCFFFFFF)
                                : AppColors.textSecondaryLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: isFree ? Colors.white : primary,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GlobalSearchSheet extends ConsumerStatefulWidget {
  const _GlobalSearchSheet({required this.onSelectModule});
  final ValueChanged<AppModule> onSelectModule;

  @override
  ConsumerState<_GlobalSearchSheet> createState() => _GlobalSearchSheetState();
}

class _GlobalSearchSheetState extends ConsumerState<_GlobalSearchSheet> {
  final _ctrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(inventoryProvider).products;
    final customers = ref.watch(customersProvider).customers;
    final sales = ref.watch(salesProvider).sales;

    final q = _query.trim().toLowerCase();
    final matchedModules = AppModule.values
        .where((m) => q.isEmpty || m.label.toLowerCase().contains(q))
        .toList();
    final matchedProducts = q.isEmpty
        ? const []
        : products
            .where((p) =>
                p.name.toLowerCase().contains(q) ||
                p.productId.toLowerCase().contains(q))
            .take(4)
            .toList();
    final matchedCustomers = q.isEmpty
        ? const []
        : customers
            .where((c) =>
                c.name.toLowerCase().contains(q) || c.phone.contains(q))
            .take(4)
            .toList();
    final matchedSales = q.isEmpty
        ? const []
        : sales
            .where((s) =>
                s.customerName.toLowerCase().contains(q) ||
                s.receiptNumber.toLowerCase().contains(q))
            .take(4)
            .toList();

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 18,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 480),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _ctrl,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'Search modules, garments, clients, receipts...',
                prefixIcon: Icon(Icons.search_rounded),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView(
                children: [
                  if (matchedProducts.isNotEmpty) ...[
                    const Text('Products',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textSecondaryLight)),
                    ...matchedProducts.map((p) => ListTile(
                          dense: true,
                          leading: const Icon(Icons.shopping_bag_outlined,
                              size: 18),
                          title: Text(p.name),
                          subtitle: Text('${p.productId} • ${p.stock} left'),
                          onTap: () {
                            Navigator.pop(context);
                            widget.onSelectModule(AppModule.products);
                          },
                        )),
                  ],
                  if (matchedCustomers.isNotEmpty) ...[
                    const Text('Customers',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textSecondaryLight)),
                    ...matchedCustomers.map((c) => ListTile(
                          dense: true,
                          leading:
                              const Icon(Icons.person_outline_rounded, size: 18),
                          title: Text(c.name),
                          subtitle: Text(c.phone),
                          onTap: () {
                            Navigator.pop(context);
                            widget.onSelectModule(AppModule.customers);
                          },
                        )),
                  ],
                  if (matchedSales.isNotEmpty) ...[
                    const Text('Sales',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textSecondaryLight)),
                    ...matchedSales.map((s) => ListTile(
                          dense: true,
                          leading:
                              const Icon(Icons.receipt_long_outlined, size: 18),
                          title: Text('${s.receiptNumber} • ${s.customerName}'),
                          onTap: () {
                            Navigator.pop(context);
                            widget.onSelectModule(AppModule.sales);
                          },
                        )),
                  ],
                  const Text('Modules',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSecondaryLight)),
                  ...matchedModules.map((m) => ListTile(
                        dense: true,
                        leading: Icon(m.icon, size: 18),
                        title: Text(m.label),
                        onTap: () {
                          Navigator.pop(context);
                          widget.onSelectModule(m);
                        },
                      )),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationsSheet extends StatefulWidget {
  const _NotificationsSheet({required this.onChanged});

  final VoidCallback onChanged;

  @override
  State<_NotificationsSheet> createState() => _NotificationsSheetState();
}

class _NotificationsSheetState extends State<_NotificationsSheet> {
  bool _loading = true;
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() => _loading = true);
    try {
      final data = await ApiClient.get('/api/notifications');
      if (!mounted) return;
      List<dynamic> rawList = const [];
      if (data is Map<String, dynamic> && data['notifications'] is List) {
        rawList = data['notifications'] as List<dynamic>;
      } else if (data is List) {
        rawList = data;
      }
      setState(() {
        _items = rawList.whereType<Map<String, dynamic>>().toList();
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _markAllRead() async {
    try {
      await ApiClient.put('/api/notifications/read-all');
      await _fetch();
      widget.onChanged();
    } catch (_) {}
  }

  Future<void> _clearAll() async {
    try {
      await ApiClient.delete('/api/notifications');
      await _fetch();
      widget.onChanged();
    } catch (_) {}
  }

  Future<void> _markRead(String id) async {
    try {
      await ApiClient.put('/api/notifications/$id/read');
      await _fetch();
      widget.onChanged();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: DraggableScrollableSheet(
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        minChildSize: 0.4,
        expand: false,
        builder: (_, scrollCtrl) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
              child: Row(
                children: [
                  Text(
                    'Notifications',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  if (_items.any((n) => n['isRead'] != true))
                    TextButton(
                      onPressed: _markAllRead,
                      child: const Text('Mark all read'),
                    ),
                  if (_items.isNotEmpty)
                    TextButton(
                      onPressed: _clearAll,
                      child: const Text('Clear',
                          style: TextStyle(color: AppColors.danger)),
                    ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _items.isEmpty
                      ? const Center(
                          child: Text(
                            'No notifications yet.',
                            style: TextStyle(
                              color: AppColors.textSecondaryLight,
                            ),
                          ),
                        )
                      : ListView.separated(
                          controller: scrollCtrl,
                          itemCount: _items.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (_, i) {
                            final item = _items[i];
                            final isRead = item['isRead'] == true;
                            return ListTile(
                              leading: Icon(
                                isRead
                                    ? Icons.notifications_none_rounded
                                    : Icons.notifications_active_rounded,
                                color: isRead
                                    ? AppColors.textSecondaryLight
                                    : AppColors.forestDark,
                              ),
                              title: Text(
                                (item['title'] ?? 'Alert').toString(),
                                style: TextStyle(
                                  fontWeight: isRead
                                      ? FontWeight.w500
                                      : FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                              subtitle: Text(
                                (item['message'] ?? '').toString(),
                                style: const TextStyle(fontSize: 12),
                              ),
                              onTap: () {
                                final id = (item['_id'] ?? '').toString();
                                if (!isRead && id.isNotEmpty) {
                                  _markRead(id);
                                }
                              },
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
