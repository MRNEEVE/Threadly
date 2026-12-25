import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../auth/providers/auth_provider.dart';

class BillingRecord {
  const BillingRecord({
    required this.planName,
    required this.amount,
    required this.currency,
    required this.paymentMethod,
    required this.date,
    required this.status,
    required this.invoiceId,
  });

  final String planName;
  final double amount;
  final String currency;
  final String paymentMethod;
  final DateTime date;
  final String status;
  final String invoiceId;

  factory BillingRecord.fromJson(Map<String, dynamic> json) {
    return BillingRecord(
      planName: (json['planName'] ?? '').toString(),
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      currency: (json['currency'] ?? 'PKR').toString(),
      paymentMethod: (json['paymentMethod'] ?? 'Kelviq').toString(),
      date: DateTime.tryParse((json['date'] ?? '').toString()) ?? DateTime.now(),
      status: (json['status'] ?? 'Paid').toString(),
      invoiceId: (json['invoiceId'] ?? '').toString(),
    );
  }
}

class SubscriptionState {
  const SubscriptionState({
    this.isLoading = false,
    this.isUpgrading = false,
    this.tier = 'Free',
    this.expiresAt,
    this.billingHistory = const [],
    this.error,
  });

  final bool isLoading;
  final bool isUpgrading;
  final String tier;
  final DateTime? expiresAt;
  final List<BillingRecord> billingHistory;
  final String? error;

  SubscriptionState copyWith({
    bool? isLoading,
    bool? isUpgrading,
    String? tier,
    DateTime? expiresAt,
    List<BillingRecord>? billingHistory,
    String? error,
    bool clearError = false,
  }) {
    return SubscriptionState(
      isLoading: isLoading ?? this.isLoading,
      isUpgrading: isUpgrading ?? this.isUpgrading,
      tier: tier ?? this.tier,
      expiresAt: expiresAt ?? this.expiresAt,
      billingHistory: billingHistory ?? this.billingHistory,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class SubscriptionNotifier extends StateNotifier<SubscriptionState> {
  SubscriptionNotifier(this._ref) : super(const SubscriptionState());

  final Ref _ref;

  Future<void> loadSubscription() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final data =
          await ApiClient.get('/api/subscription') as Map<String, dynamic>;
      final tier = (data['subscriptionTier'] ?? 'Free').toString();
      final history = (data['billingHistory'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(BillingRecord.fromJson)
          .toList();
      final expiresAt =
          DateTime.tryParse((data['subscriptionExpiresAt'] ?? '').toString());

      _ref.read(authProvider.notifier).updateSubscriptionTierLocally(tier);

      state = state.copyWith(
        isLoading: false,
        tier: tier,
        expiresAt: expiresAt,
        billingHistory: history,
      );
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, error: e.message);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<String?> createCheckoutSession(String chargePeriod) async {
    final userId = _ref.read(authProvider).user?.id;
    if (userId == null || userId.isEmpty) {
      state = state.copyWith(error: 'Please sign in before upgrading.');
      return null;
    }
    state = state.copyWith(isUpgrading: true, clearError: true);
    try {
      final data = await ApiClient.post(
        '/api/create-checkout',
        data: {
          'chargePeriod': chargePeriod,
          'userId': userId,
          'uiMode': 'hosted',
        },
      ) as Map<String, dynamic>;
      state = state.copyWith(isUpgrading: false);
      return data['checkoutUrl']?.toString();
    } on ApiException catch (e) {
      state = state.copyWith(isUpgrading: false, error: e.message);
      return null;
    } catch (e) {
      state = state.copyWith(isUpgrading: false, error: e.toString());
      return null;
    }
  }

  Future<String?> switchToFree() async {
    state = state.copyWith(isUpgrading: true, clearError: true);
    try {
      await ApiClient.post(
        '/api/subscription/upgrade',
        data: {'plan': 'Free'},
      );
      await loadSubscription();
      state = state.copyWith(isUpgrading: false);
      return null;
    } on ApiException catch (e) {
      state = state.copyWith(isUpgrading: false, error: e.message);
      return e.message;
    } catch (e) {
      final msg = e.toString();
      state = state.copyWith(isUpgrading: false, error: msg);
      return msg;
    }
  }
}

final subscriptionProvider =
    StateNotifierProvider<SubscriptionNotifier, SubscriptionState>((ref) {
  return SubscriptionNotifier(ref);
});
