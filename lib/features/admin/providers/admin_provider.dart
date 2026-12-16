import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';

class AdminKpis {
  const AdminKpis({
    this.totalUsers = 0,
    this.usersLast7d = 0,
    this.userGrowthPercent = 0,
    this.activeUsers7d = 0,
    this.activeUsers30d = 0,
    this.activeGrowthPercent = 0,
    this.premiumUsers = 0,
    this.premiumMonthlyCount = 0,
    this.annualCount = 0,
    this.freeCount = 0,
    this.premiumConversionRate = 0,
    this.premiumGrowthPercent = 0,
    this.totalRevenueUsd = 0,
    this.totalRevenuePkr = 0,
    this.estimatedMrrUsd = 0,
    this.revenueGrowthPercent = 0,
    this.totalTransactions = 0,
  });

  final int totalUsers;
  final int usersLast7d;
  final double userGrowthPercent;
  final int activeUsers7d;
  final int activeUsers30d;
  final double activeGrowthPercent;
  final int premiumUsers;
  final int premiumMonthlyCount;
  final int annualCount;
  final int freeCount;
  final double premiumConversionRate;
  final double premiumGrowthPercent;
  final double totalRevenueUsd;
  final double totalRevenuePkr;
  final double estimatedMrrUsd;
  final double revenueGrowthPercent;
  final int totalTransactions;

  factory AdminKpis.fromJson(Map<String, dynamic> json) {
    return AdminKpis(
      totalUsers: (json['totalUsers'] as num?)?.toInt() ?? 0,
      usersLast7d: (json['usersLast7d'] as num?)?.toInt() ?? 0,
      userGrowthPercent: (json['userGrowthPercent'] as num?)?.toDouble() ?? 0.0,
      activeUsers7d: (json['activeUsers7d'] as num?)?.toInt() ?? 0,
      activeUsers30d: (json['activeUsers30d'] as num?)?.toInt() ?? 0,
      activeGrowthPercent:
          (json['activeGrowthPercent'] as num?)?.toDouble() ?? 0.0,
      premiumUsers: (json['premiumUsers'] as num?)?.toInt() ?? 0,
      premiumMonthlyCount:
          (json['premiumMonthlyCount'] as num?)?.toInt() ?? 0,
      annualCount: (json['annualCount'] as num?)?.toInt() ?? 0,
      freeCount: (json['freeCount'] as num?)?.toInt() ?? 0,
      premiumConversionRate:
          (json['premiumConversionRate'] as num?)?.toDouble() ?? 0.0,
      premiumGrowthPercent:
          (json['premiumGrowthPercent'] as num?)?.toDouble() ?? 0.0,
      totalRevenueUsd: (json['totalRevenueUsd'] as num?)?.toDouble() ?? 0.0,
      totalRevenuePkr: (json['totalRevenuePkr'] as num?)?.toDouble() ?? 0.0,
      estimatedMrrUsd: (json['estimatedMrrUsd'] as num?)?.toDouble() ?? 0.0,
      revenueGrowthPercent:
          (json['revenueGrowthPercent'] as num?)?.toDouble() ?? 0.0,
      totalTransactions: (json['totalTransactions'] as num?)?.toInt() ?? 0,
    );
  }
}

class AdminRecapPoint {
  const AdminRecapPoint({
    required this.label,
    required this.revenue,
    required this.transactions,
    required this.signups,
  });

  final String label;
  final double revenue;
  final int transactions;
  final int signups;

  factory AdminRecapPoint.fromJson(Map<String, dynamic> json) {
    return AdminRecapPoint(
      label: (json['label'] ?? '').toString(),
      revenue: (json['revenue'] as num?)?.toDouble() ?? 0.0,
      transactions: (json['transactions'] as num?)?.toInt() ?? 0,
      signups: (json['signups'] as num?)?.toInt() ?? 0,
    );
  }
}

class AdminUserRow {
  const AdminUserRow({
    required this.id,
    required this.name,
    required this.email,
    required this.storeName,
    required this.city,
    required this.subscriptionTier,
    required this.productCount,
    required this.salesCount,
    required this.role,
    this.createdAt,
  });

  final String id;
  final String name;
  final String email;
  final String storeName;
  final String city;
  final String subscriptionTier;
  final int productCount;
  final int salesCount;
  final String role;
  final DateTime? createdAt;

  factory AdminUserRow.fromJson(Map<String, dynamic> json) {
    return AdminUserRow(
      id: (json['_id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      storeName: (json['storeName'] ?? 'Not Configured').toString(),
      city: (json['city'] ?? '—').toString(),
      subscriptionTier: (json['subscriptionTier'] ?? 'Free').toString(),
      productCount: (json['productCount'] as num?)?.toInt() ?? 0,
      salesCount: (json['salesCount'] as num?)?.toInt() ?? 0,
      role: (json['role'] ?? 'user').toString(),
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()),
    );
  }
}

class AdminTransactionRow {
  const AdminTransactionRow({
    required this.id,
    required this.invoiceId,
    required this.userName,
    required this.storeName,
    required this.email,
    required this.plan,
    required this.paymentMethod,
    required this.status,
    required this.currency,
    required this.amount,
    required this.date,
  });

  final String id;
  final String invoiceId;
  final String userName;
  final String storeName;
  final String email;
  final String plan;
  final String paymentMethod;
  final String status;
  final String currency;
  final double amount;
  final DateTime date;

  factory AdminTransactionRow.fromJson(Map<String, dynamic> json) {
    return AdminTransactionRow(
      id: (json['id'] ?? '').toString(),
      invoiceId: (json['invoiceId'] ?? 'N/A').toString(),
      userName: (json['userName'] ?? '').toString(),
      storeName: (json['storeName'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      plan: (json['plan'] ?? '').toString(),
      paymentMethod: (json['paymentMethod'] ?? 'Kelviq').toString(),
      status: (json['status'] ?? 'Completed').toString(),
      currency: (json['currency'] ?? 'USD').toString(),
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      date: DateTime.tryParse((json['date'] ?? '').toString()) ?? DateTime.now(),
    );
  }
}

class AdminState {
  const AdminState({
    this.isLoading = false,
    this.kpis = const AdminKpis(),
    this.weeklyRecap = const [],
    this.eightWeekRecap = const [],
    this.users = const [],
    this.transactions = const [],
    this.error,
  });

  final bool isLoading;
  final AdminKpis kpis;
  final List<AdminRecapPoint> weeklyRecap;
  final List<AdminRecapPoint> eightWeekRecap;
  final List<AdminUserRow> users;
  final List<AdminTransactionRow> transactions;
  final String? error;

  AdminState copyWith({
    bool? isLoading,
    AdminKpis? kpis,
    List<AdminRecapPoint>? weeklyRecap,
    List<AdminRecapPoint>? eightWeekRecap,
    List<AdminUserRow>? users,
    List<AdminTransactionRow>? transactions,
    String? error,
    bool clearError = false,
  }) {
    return AdminState(
      isLoading: isLoading ?? this.isLoading,
      kpis: kpis ?? this.kpis,
      weeklyRecap: weeklyRecap ?? this.weeklyRecap,
      eightWeekRecap: eightWeekRecap ?? this.eightWeekRecap,
      users: users ?? this.users,
      transactions: transactions ?? this.transactions,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class AdminNotifier extends StateNotifier<AdminState> {
  AdminNotifier() : super(const AdminState());

  Future<void> loadOverview() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final results = await Future.wait([
        ApiClient.get('/api/admin/overview'),
        ApiClient.get('/api/admin/users').catchError((_) => null),
      ]);

      final overview = results[0] as Map<String, dynamic>;
      final usersRes = results[1] as Map<String, dynamic>?;

      final rawUsers = (usersRes?['users'] ?? overview['users']) as List<dynamic>? ?? [];
      final users = rawUsers
          .whereType<Map<String, dynamic>>()
          .map(AdminUserRow.fromJson)
          .toList();

      final txs = (overview['recentTransactions'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(AdminTransactionRow.fromJson)
          .toList();

      final weekly = (overview['weeklyRecap'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(AdminRecapPoint.fromJson)
          .toList();

      final eightWeek = (overview['eightWeekRecap'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(AdminRecapPoint.fromJson)
          .toList();

      state = state.copyWith(
        isLoading: false,
        kpis: AdminKpis.fromJson(
            (overview['kpis'] as Map<String, dynamic>? ?? const {})),
        weeklyRecap: weekly,
        eightWeekRecap: eightWeek,
        users: users,
        transactions: txs,
      );
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, error: e.message);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }
}

final adminProvider = StateNotifierProvider<AdminNotifier, AdminState>((ref) {
  return AdminNotifier();
});
