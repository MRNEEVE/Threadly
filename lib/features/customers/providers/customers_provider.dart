import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../models/customer_crm_model.dart';

enum CustomerSegment { all, vip, repeat, newClients }

class CustomersState {
  const CustomersState({
    this.isLoading = false,
    this.customers = const [],
    this.searchQuery = '',
    this.segment = CustomerSegment.all,
    this.isGridView = true,
    this.error,
  });

  final bool isLoading;
  final List<CrmCustomer> customers;
  final String searchQuery;
  final CustomerSegment segment;
  final bool isGridView;
  final String? error;

  int get totalClients => customers.length;
  int get totalOrders => customers.fold(0, (s, c) => s + c.totalOrders);
  double get lifetimeRevenue => customers.fold(0.0, (s, c) => s + c.totalSpent);
  int get vipCount => customers.where((c) => c.isVip).length;

  List<CrmCustomer> get filteredCustomers {
    final q = searchQuery.trim().toLowerCase();
    return customers.where((c) {
      if (q.isNotEmpty) {
        final match = c.name.toLowerCase().contains(q) ||
            c.phone.toLowerCase().contains(q) ||
            c.email.toLowerCase().contains(q) ||
            c.address.toLowerCase().contains(q);
        if (!match) return false;
      }
      switch (segment) {
        case CustomerSegment.vip:
          return c.isVip;
        case CustomerSegment.repeat:
          return c.hasOrders;
        case CustomerSegment.newClients:
          return !c.hasOrders;
        case CustomerSegment.all:
          return true;
      }
    }).toList();
  }

  CustomersState copyWith({
    bool? isLoading,
    List<CrmCustomer>? customers,
    String? searchQuery,
    CustomerSegment? segment,
    bool? isGridView,
    String? error,
    bool clearError = false,
  }) {
    return CustomersState(
      isLoading: isLoading ?? this.isLoading,
      customers: customers ?? this.customers,
      searchQuery: searchQuery ?? this.searchQuery,
      segment: segment ?? this.segment,
      isGridView: isGridView ?? this.isGridView,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class CustomersNotifier extends StateNotifier<CustomersState> {
  CustomersNotifier() : super(const CustomersState());

  Future<void> loadCustomers() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final res = await ApiClient.get('/api/customers');
      final list = res is List
          ? res
              .whereType<Map<String, dynamic>>()
              .map(CrmCustomer.fromJson)
              .toList()
          : <CrmCustomer>[];
      state = state.copyWith(isLoading: false, customers: list);
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, error: e.message);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void setSearchQuery(String q) => state = state.copyWith(searchQuery: q);
  void setSegment(CustomerSegment seg) => state = state.copyWith(segment: seg);
  void toggleViewMode() => state = state.copyWith(isGridView: !state.isGridView);

  Future<String?> createCustomer({
    required String name,
    String phone = '',
    String email = '',
    String address = '',
  }) async {
    try {
      await ApiClient.post(
        '/api/customers',
        data: {
          'name': name.trim(),
          'phone': phone.trim(),
          'email': email.trim(),
          'address': address.trim(),
        },
      );
      await loadCustomers();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> updateCustomer({
    required String id,
    required String name,
    String phone = '',
    String email = '',
    String address = '',
  }) async {
    try {
      await ApiClient.put(
        '/api/customers/$id',
        data: {
          'name': name.trim(),
          'phone': phone.trim(),
          'email': email.trim(),
          'address': address.trim(),
        },
      );
      await loadCustomers();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> deleteCustomer(String id) async {
    try {
      await ApiClient.delete('/api/customers/$id');
      await loadCustomers();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  Future<List<Map<String, dynamic>>> fetchCustomerOrders(String customerId) async {
    try {
      final res = await ApiClient.get('/api/sales', queryParameters: {'customerId': customerId});
      if (res is List) {
        return res.whereType<Map<String, dynamic>>().toList();
      }
      return const [];
    } catch (_) {
      return const [];
    }
  }
}

final customersProvider =
    StateNotifierProvider<CustomersNotifier, CustomersState>((ref) {
  return CustomersNotifier();
});
