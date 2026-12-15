import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/threadly_logo.dart';
import '../../ai_assistant/screens/ai_assistant_screen.dart';
import '../../dashboard/screens/dashboard_screen.dart';
import '../../inventory/screens/inventory_screen.dart';
import '../../pos/providers/pos_provider.dart';
import '../../pos/screens/pos_screen.dart';
import '../../settings/screens/settings_screen.dart';
import '../providers/auth_provider.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _selectedIndex = 0;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  int _unreadCount = 0;

  static const List<_NavDestination> _destinations = [
    _NavDestination(
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard_rounded,
      label: 'Dashboard',
    ),
    _NavDestination(
      icon: Icons.inventory_2_outlined,
      selectedIcon: Icons.inventory_2_rounded,
      label: 'Products',
    ),
    _NavDestination(
      icon: Icons.point_of_sale_outlined,
      selectedIcon: Icons.point_of_sale_rounded,
      label: 'POS',
    ),
    _NavDestination(
      icon: Icons.auto_awesome_outlined,
      selectedIcon: Icons.auto_awesome_rounded,
      label: 'AI',
    ),
    _NavDestination(
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings_rounded,
      label: 'Settings',
    ),
  ];

  static const List<Widget> _screens = [
    DashboardScreen(),
    InventoryScreen(),
    POSScreen(),
    AIAssistantScreen(),
    SettingsScreen(),
  ];

  static const List<String> _titles = [
    'Dashboard',
    'Products',
    'POS Counter',
    'AI Assistant',
    'Settings',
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
      if (res is List && mounted) {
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

  String _userInitial(String? name) {
    if (name == null || name.isEmpty) return 'U';
    return name[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final user = authState.user;
    final business = authState.business;
    final width = MediaQuery.sizeOf(context).width;

    // 3-tier responsive breakpoints:
    // < 600px: Mobile Bottom Navigation Bar
    // 600px–1024px: Tablet Navigation Rail
    // > 1024px: Desktop/PWA Persistent Sidebar
    final isDesktop = width > 1024;
    final isTablet = width >= 600 && width <= 1024;

    final appBar = AppBar(
      automaticallyImplyLeading: false,
      title: _selectedIndex == 0 && !isDesktop
          ? Row(
              children: [
                ThreadlyLogo(
                  size: 28,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    business?.businessName.isNotEmpty == true
                        ? business!.businessName
                        : 'Threadly',
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
              ],
            )
          : Text(_titles[_selectedIndex]),
      actions: [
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
            onTap: () => setState(() => _selectedIndex = 4),
            child: CircleAvatar(
              radius: 16,
              backgroundColor: AppColors.forestMuted,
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
        index: _selectedIndex,
        children: _screens,
      ),
    );

    if (isDesktop) {
      return Scaffold(
        body: SafeArea(
          child: Row(
            children: [
              _DesktopSidebar(
                selectedIndex: _selectedIndex,
                destinations: _destinations,
                storeName: business?.businessName.isNotEmpty == true
                    ? business!.businessName
                    : 'Threadly Store',
                tier: user?.subscriptionTier ?? 'Free',
                userName: user?.name ?? 'Store Owner',
                onSelected: (i) => setState(() => _selectedIndex = i),
              ),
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
        appBar: appBar,
        body: SafeArea(
          top: false,
          child: Row(
            children: [
              NavigationRail(
                selectedIndex: _selectedIndex,
                onDestinationSelected: (i) =>
                    setState(() => _selectedIndex = i),
                labelType: NavigationRailLabelType.all,
                backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
                selectedIconTheme: IconThemeData(
                  color: Theme.of(context).colorScheme.primary,
                ),
                selectedLabelTextStyle: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 11,
                ),
                unselectedLabelTextStyle: const TextStyle(fontSize: 11),
                destinations: _destinations
                    .map(
                      (d) => NavigationRailDestination(
                        icon: Icon(d.icon),
                        selectedIcon: Icon(d.selectedIcon),
                        label: Text(d.label),
                      ),
                    )
                    .toList(),
              ),
              const VerticalDivider(thickness: 1, width: 1),
              Expanded(child: bodyContent),
            ],
          ),
        ),
      );
    }

    // Mobile (< 600px)
    return Scaffold(
      appBar: appBar,
      body: bodyContent,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (i) => setState(() => _selectedIndex = i),
        height: 64,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: _destinations
            .map(
              (d) => NavigationDestination(
                icon: Icon(d.icon),
                selectedIcon: Icon(d.selectedIcon),
                label: d.label,
              ),
            )
            .toList(),
      ),
    );
  }
}

class _DesktopSidebar extends StatelessWidget {
  const _DesktopSidebar({
    required this.selectedIndex,
    required this.destinations,
    required this.storeName,
    required this.tier,
    required this.userName,
    required this.onSelected,
  });

  final int selectedIndex;
  final List<_NavDestination> destinations;
  final String storeName;
  final String tier;
  final String userName;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;

    return Container(
      width: 248,
      color: Theme.of(context).appBarTheme.backgroundColor,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ThreadlyLogo(size: 32, color: primary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Threadly',
                      style:
                          TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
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
          const SizedBox(height: 22),
          Expanded(
            child: ListView.separated(
              itemCount: destinations.length,
              separatorBuilder: (_, _) => const SizedBox(height: 4),
              itemBuilder: (_, i) {
                final d = destinations[i];
                final selected = i == selectedIndex;
                return Material(
                  color: selected
                      ? primary.withValues(alpha: isDark ? 0.18 : 0.1)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  child: ListTile(
                    dense: true,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    leading: Icon(
                      selected ? d.selectedIcon : d.icon,
                      color: selected ? primary : AppColors.textSecondaryLight,
                    ),
                    title: Text(
                      d.label,
                      style: TextStyle(
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                        color: selected ? primary : null,
                      ),
                    ),
                    onTap: () => onSelected(i),
                  ),
                );
              },
            ),
          ),
          const Divider(),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.workspace_premium_outlined, color: primary, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$tier Plan',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                          color: primary,
                        ),
                      ),
                      Text(
                        userName,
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
        ],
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
      if (data is List && mounted) {
        setState(() {
          _items = data.whereType<Map<String, dynamic>>().toList();
          _loading = false;
        });
      }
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

class _NavDestination {
  const _NavDestination({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}
