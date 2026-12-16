import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AppModule {
  dashboard('Dashboard', Icons.dashboard_outlined, Icons.dashboard_rounded),
  products('Products', Icons.shopping_bag_outlined, Icons.shopping_bag_rounded),
  sales('Sales', Icons.receipt_long_outlined, Icons.receipt_long_rounded),
  pos('POS Counter', Icons.point_of_sale_outlined, Icons.point_of_sale_rounded),
  inventory('Inventory', Icons.inventory_2_outlined, Icons.inventory_2_rounded),
  customers('Customers', Icons.people_outline_rounded, Icons.people_rounded),
  expenses('Expenses', Icons.account_balance_wallet_outlined, Icons.account_balance_wallet_rounded),
  analytics('Analytics', Icons.bar_chart_outlined, Icons.bar_chart_rounded),
  predictions('Predictions', Icons.insights_outlined, Icons.insights_rounded),
  aiAssistant('AI Assistant', Icons.auto_awesome_outlined, Icons.auto_awesome_rounded),
  reports('Reports', Icons.assessment_outlined, Icons.assessment_rounded),
  settings('Settings', Icons.settings_outlined, Icons.settings_rounded);

  const AppModule(this.label, this.icon, this.selectedIcon);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

final activeModuleProvider = StateProvider<AppModule>((ref) {
  return AppModule.dashboard;
});

final globalSearchTriggerProvider = StateProvider<String>((ref) => '');
