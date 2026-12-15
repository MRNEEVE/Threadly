import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/offline_cache_service.dart';
import '../models/dashboard_stats.dart';

class DashboardState {
  const DashboardState({
    this.isLoading = false,
    this.isOfflineFallback = false,
    this.periodDays = 7,
    this.stats = const DashboardStats(),
    this.error,
  });

  final bool isLoading;
  final bool isOfflineFallback;
  final int periodDays;
  final DashboardStats stats;
  final String? error;

  DashboardState copyWith({
    bool? isLoading,
    bool? isOfflineFallback,
    int? periodDays,
    DashboardStats? stats,
    String? error,
    bool clearError = false,
  }) {
    return DashboardState(
      isLoading: isLoading ?? this.isLoading,
      isOfflineFallback: isOfflineFallback ?? this.isOfflineFallback,
      periodDays: periodDays ?? this.periodDays,
      stats: stats ?? this.stats,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class DashboardNotifier extends StateNotifier<DashboardState> {
  DashboardNotifier() : super(const DashboardState());

  Future<void> loadStats({int? period}) async {
    final targetPeriod = period ?? state.periodDays;
    state = state.copyWith(
      isLoading: true,
      periodDays: targetPeriod,
      clearError: true,
    );

    try {
      final data = await ApiClient.get(
        '/api/dashboard/stats',
        queryParameters: {'period': targetPeriod},
      ) as Map<String, dynamic>;

      await OfflineCacheService.saveDashboardStats(data);
      state = state.copyWith(
        isLoading: false,
        isOfflineFallback: false,
        stats: DashboardStats.fromJson(data),
      );
    } catch (e) {
      final cached = OfflineCacheService.getCachedDashboardStats();
      if (cached != null) {
        state = state.copyWith(
          isLoading: false,
          isOfflineFallback: true,
          stats: DashboardStats.fromJson(cached),
          error: e.toString(),
        );
      } else {
        state = state.copyWith(
          isLoading: false,
          error: e.toString(),
        );
      }
    }
  }
}

final dashboardProvider =
    StateNotifierProvider<DashboardNotifier, DashboardState>((ref) {
  return DashboardNotifier();
});
