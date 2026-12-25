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
    this.openAlertsCount = 0,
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
  final int openAlertsCount;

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
      openAlertsCount: (json['openAlertsCount'] as num?)?.toInt() ?? 0,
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
    this.isAdmin = false,
    this.isSuspended = false,
    this.suspendedReason = '',
    this.warningCount = 0,
    this.alertCount = 0,
    this.openAlertCount = 0,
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
  final bool isAdmin;
  final bool isSuspended;
  final String suspendedReason;
  final int warningCount;
  final int alertCount;
  final int openAlertCount;
  final DateTime? createdAt;

  bool get hasAdminFlag => isAdmin || role.toLowerCase() == 'admin';

  AdminUserRow copyWith({
    bool? isSuspended,
    String? suspendedReason,
  }) {
    return AdminUserRow(
      id: id,
      name: name,
      email: email,
      storeName: storeName,
      city: city,
      subscriptionTier: subscriptionTier,
      productCount: productCount,
      salesCount: salesCount,
      role: role,
      isAdmin: isAdmin,
      isSuspended: isSuspended ?? this.isSuspended,
      suspendedReason: suspendedReason ?? this.suspendedReason,
      warningCount: warningCount,
      alertCount: alertCount,
      openAlertCount: openAlertCount,
      createdAt: createdAt,
    );
  }

  factory AdminUserRow.fromJson(Map<String, dynamic> json) {
    final roleStr = (json['role'] ?? 'user').toString();
    final adminBool = json['isAdmin'] == true || roleStr.toLowerCase() == 'admin';
    return AdminUserRow(
      id: (json['_id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      storeName: (json['storeName'] ?? 'Not Configured').toString(),
      city: (json['city'] ?? '—').toString(),
      subscriptionTier: (json['subscriptionTier'] ?? 'Free').toString(),
      productCount: (json['productCount'] as num?)?.toInt() ?? 0,
      salesCount: (json['salesCount'] as num?)?.toInt() ?? 0,
      role: roleStr,
      isAdmin: adminBool,
      isSuspended: json['isSuspended'] == true && !adminBool,
      suspendedReason: (json['suspendedReason'] ?? '').toString(),
      warningCount: (json['warningCount'] as num?)?.toInt() ?? 0,
      alertCount: (json['alertCount'] as num?)?.toInt() ?? 0,
      openAlertCount: (json['openAlertCount'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()),
    );
  }
}

class AdminAlertRow {
  const AdminAlertRow({
    required this.id,
    required this.type,
    required this.severity,
    required this.title,
    required this.detailsText,
    required this.status,
    required this.createdAt,
    this.userId = '',
    this.userName = '',
    this.userEmail = '',
    this.userRole = 'user',
    this.isUserSuspended = false,
    this.storeName = 'Not Configured',
  });

  final String id;
  final String type;
  final String severity;
  final String title;
  final String detailsText;
  final String status;
  final DateTime createdAt;
  final String userId;
  final String userName;
  final String userEmail;
  final String userRole;
  final bool isUserSuspended;
  final String storeName;

  bool get isTargetAdmin => userRole.toLowerCase() == 'admin';

  AdminAlertRow copyWith({
    String? status,
    bool? isUserSuspended,
  }) {
    return AdminAlertRow(
      id: id,
      type: type,
      severity: severity,
      title: title,
      detailsText: detailsText,
      status: status ?? this.status,
      createdAt: createdAt,
      userId: userId,
      userName: userName,
      userEmail: userEmail,
      userRole: userRole,
      isUserSuspended: isUserSuspended ?? this.isUserSuspended,
      storeName: storeName,
    );
  }

  factory AdminAlertRow.fromJson(Map<String, dynamic> json) {
    final rawUser = json['user'];
    final userMap = rawUser is Map<String, dynamic> ? rawUser : const <String, dynamic>{};
    final rawBiz = json['business'];
    final bizMap = rawBiz is Map<String, dynamic> ? rawBiz : const <String, dynamic>{};

    final rawDetails = json['details'];
    String formattedDetails = '';
    if (rawDetails is String) {
      formattedDetails = rawDetails;
    } else if (rawDetails is Map) {
      formattedDetails = rawDetails.entries.map((e) {
        final v = e.value is List ? (e.value as List).join(', ') : e.value.toString();
        return '${e.key}: $v';
      }).join(' • ');
    }

    return AdminAlertRow(
      id: (json['_id'] ?? '').toString(),
      type: (json['type'] ?? '').toString(),
      severity: (json['severity'] ?? 'medium').toString().toLowerCase(),
      title: (json['title'] ?? 'Security Alert').toString(),
      detailsText: formattedDetails,
      status: (json['status'] ?? 'open').toString().toLowerCase(),
      createdAt:
          DateTime.tryParse((json['createdAt'] ?? '').toString()) ?? DateTime.now(),
      userId: (userMap['_id'] ?? (rawUser is String ? rawUser : '')).toString(),
      userName: (userMap['name'] ?? '').toString(),
      userEmail: (userMap['email'] ?? 'Unknown user').toString(),
      userRole: (userMap['role'] ?? 'user').toString(),
      isUserSuspended: userMap['isSuspended'] == true,
      storeName: (bizMap['businessName'] ?? 'Not Configured').toString(),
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
    this.isAlertsLoading = false,
    this.busyItemId,
    this.kpis = const AdminKpis(),
    this.weeklyRecap = const [],
    this.eightWeekRecap = const [],
    this.users = const [],
    this.alerts = const [],
    this.openAlertCount = 0,
    this.severityFilter = 'all',
    this.statusFilter = 'all',
    this.transactions = const [],
    this.error,
  });

  final bool isLoading;
  final bool isAlertsLoading;
  final String? busyItemId;
  final AdminKpis kpis;
  final List<AdminRecapPoint> weeklyRecap;
  final List<AdminRecapPoint> eightWeekRecap;
  final List<AdminUserRow> users;
  final List<AdminAlertRow> alerts;
  final int openAlertCount;
  final String severityFilter;
  final String statusFilter;
  final List<AdminTransactionRow> transactions;
  final String? error;

  AdminState copyWith({
    bool? isLoading,
    bool? isAlertsLoading,
    String? busyItemId,
    bool clearBusyItem = false,
    AdminKpis? kpis,
    List<AdminRecapPoint>? weeklyRecap,
    List<AdminRecapPoint>? eightWeekRecap,
    List<AdminUserRow>? users,
    List<AdminAlertRow>? alerts,
    int? openAlertCount,
    String? severityFilter,
    String? statusFilter,
    List<AdminTransactionRow>? transactions,
    String? error,
    bool clearError = false,
  }) {
    return AdminState(
      isLoading: isLoading ?? this.isLoading,
      isAlertsLoading: isAlertsLoading ?? this.isAlertsLoading,
      busyItemId: clearBusyItem ? null : (busyItemId ?? this.busyItemId),
      kpis: kpis ?? this.kpis,
      weeklyRecap: weeklyRecap ?? this.weeklyRecap,
      eightWeekRecap: eightWeekRecap ?? this.eightWeekRecap,
      users: users ?? this.users,
      alerts: alerts ?? this.alerts,
      openAlertCount: openAlertCount ?? this.openAlertCount,
      severityFilter: severityFilter ?? this.severityFilter,
      statusFilter: statusFilter ?? this.statusFilter,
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
      final alertQuery = <String, dynamic>{'limit': 50};
      if (state.severityFilter != 'all') {
        alertQuery['severity'] = state.severityFilter;
      }
      if (state.statusFilter != 'all') {
        alertQuery['status'] = state.statusFilter;
      }

      final results = await Future.wait([
        ApiClient.get('/api/admin/overview'),
        ApiClient.get('/api/admin/users').catchError((_) => null),
        ApiClient.get('/api/admin/alerts', queryParameters: alertQuery)
            .catchError((_) => null),
      ]);

      final overview = results[0] as Map<String, dynamic>;
      final usersRes = results[1] as Map<String, dynamic>?;
      final alertsRes = results[2] as Map<String, dynamic>?;

      final rawUsers =
          (usersRes?['users'] ?? overview['users']) as List<dynamic>? ?? [];
      final users = rawUsers
          .whereType<Map<String, dynamic>>()
          .map(AdminUserRow.fromJson)
          .toList();

      final rawAlerts = (alertsRes?['alerts'] as List<dynamic>? ?? []);
      final alerts = rawAlerts
          .whereType<Map<String, dynamic>>()
          .map(AdminAlertRow.fromJson)
          .toList();

      final kpisObj = AdminKpis.fromJson(
          (overview['kpis'] as Map<String, dynamic>? ?? const {}));
      final resolvedOpenCount = (alertsRes?['openAlertCount'] as num?)?.toInt() ??
          kpisObj.openAlertsCount;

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
        kpis: kpisObj,
        weeklyRecap: weekly,
        eightWeekRecap: eightWeek,
        users: users,
        alerts: alerts,
        openAlertCount: resolvedOpenCount,
        transactions: txs,
      );
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, error: e.message);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> loadAlerts() async {
    state = state.copyWith(isAlertsLoading: true);
    try {
      final query = <String, dynamic>{'limit': 50};
      if (state.severityFilter != 'all') {
        query['severity'] = state.severityFilter;
      }
      if (state.statusFilter != 'all') {
        query['status'] = state.statusFilter;
      }
      final res =
          await ApiClient.get('/api/admin/alerts', queryParameters: query)
              as Map<String, dynamic>;
      final alerts = (res['alerts'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(AdminAlertRow.fromJson)
          .toList();
      final openCount =
          (res['openAlertCount'] as num?)?.toInt() ?? state.openAlertCount;
      state = state.copyWith(
        isAlertsLoading: false,
        alerts: alerts,
        openAlertCount: openCount,
      );
    } catch (_) {
      state = state.copyWith(isAlertsLoading: false);
    }
  }

  Future<void> setSeverityFilter(String severity) async {
    state = state.copyWith(severityFilter: severity);
    await loadAlerts();
  }

  Future<void> setStatusFilter(String status) async {
    state = state.copyWith(statusFilter: status);
    await loadAlerts();
  }

  Future<String?> updateAlertStatus(String alertId, String nextStatus) async {
    state = state.copyWith(busyItemId: alertId);
    try {
      final res = await ApiClient.patch(
        '/api/admin/alerts/$alertId',
        data: {'status': nextStatus},
      ) as Map<String, dynamic>;
      final updatedList = state.alerts
          .map((a) => a.id == alertId ? a.copyWith(status: nextStatus) : a)
          .toList();
      final openCount =
          (res['openAlertCount'] as num?)?.toInt() ?? state.openAlertCount;
      state = state.copyWith(
        clearBusyItem: true,
        alerts: updatedList,
        openAlertCount: openCount,
      );
      await loadAlerts();
      return null;
    } on ApiException catch (e) {
      state = state.copyWith(clearBusyItem: true);
      return e.message;
    } catch (e) {
      state = state.copyWith(clearBusyItem: true);
      return e.toString();
    }
  }

  Future<(String? error, String? message)> toggleUserSuspension({
    required String userId,
    required bool isSuspended,
    String reason = '',
  }) async {
    state = state.copyWith(busyItemId: userId);
    try {
      final res = await ApiClient.patch(
        '/api/admin/users/$userId/suspend',
        data: {
          'isSuspended': isSuspended,
          'reason': reason.trim(),
        },
      ) as Map<String, dynamic>;
      final userObj = res['user'] as Map<String, dynamic>?;
      final nextSuspended = userObj?['isSuspended'] == true;
      final nextReason = (userObj?['suspendedReason'] ?? '').toString();

      final updatedUsers = state.users
          .map((u) => u.id == userId
              ? u.copyWith(
                  isSuspended: nextSuspended,
                  suspendedReason: nextReason,
                )
              : u)
          .toList();
      final updatedAlerts = state.alerts
          .map((a) => a.userId == userId
              ? a.copyWith(isUserSuspended: nextSuspended)
              : a)
          .toList();

      state = state.copyWith(
        clearBusyItem: true,
        users: updatedUsers,
        alerts: updatedAlerts,
      );
      return (null, res['message']?.toString() ?? 'User status updated.');
    } on ApiException catch (e) {
      state = state.copyWith(clearBusyItem: true);
      return (e.message, null);
    } catch (e) {
      state = state.copyWith(clearBusyItem: true);
      return (e.toString(), null);
    }
  }
}

final adminProvider = StateNotifierProvider<AdminNotifier, AdminState>((ref) {
  return AdminNotifier();
});
