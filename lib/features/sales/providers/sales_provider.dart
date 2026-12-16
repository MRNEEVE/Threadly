import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/network/api_client.dart';
import '../models/sale_model.dart';

class SalesState {
  const SalesState({
    this.isLoading = false,
    this.sales = const [],
    this.searchQuery = '',
    this.periodDays = 0, // 0 = All Time, 7, 15, 30
    this.selectedDate,
    this.isTableView = false,
    this.error,
  });

  final bool isLoading;
  final List<SaleModel> sales;
  final String searchQuery;
  final int periodDays;
  final DateTime? selectedDate;
  final bool isTableView;
  final String? error;

  List<SaleModel> get filteredSales {
    final q = searchQuery.trim().toLowerCase();
    final now = DateTime.now();
    final cutoff = periodDays > 0
        ? now.subtract(Duration(days: periodDays))
        : null;

    return sales.where((s) {
      if (cutoff != null && s.date.isBefore(cutoff)) return false;
      if (selectedDate != null) {
        final sameDay = s.date.year == selectedDate!.year &&
            s.date.month == selectedDate!.month &&
            s.date.day == selectedDate!.day;
        if (!sameDay) return false;
      }
      if (q.isNotEmpty) {
        final dateStr = DateFormat('dd MMM yyyy hh:mm a').format(s.date).toLowerCase();
        final matchesItem =
            s.items.any((it) => it.name.toLowerCase().contains(q));
        final matches = s.customerName.toLowerCase().contains(q) ||
            s.receiptNumber.toLowerCase().contains(q) ||
            s.paymentMethod.toLowerCase().contains(q) ||
            dateStr.contains(q) ||
            matchesItem;
        if (!matches) return false;
      }
      return true;
    }).toList();
  }

  double get totalRevenue =>
      filteredSales.fold(0.0, (sum, s) => sum + s.totalAmount);
  int get totalSalesCount => filteredSales.length;
  int get totalItemsSold =>
      filteredSales.fold(0, (sum, s) => sum + s.totalUnits);
  double get avgOrderValue =>
      totalSalesCount > 0 ? totalRevenue / totalSalesCount : 0.0;

  SalesState copyWith({
    bool? isLoading,
    List<SaleModel>? sales,
    String? searchQuery,
    int? periodDays,
    DateTime? selectedDate,
    bool clearSelectedDate = false,
    bool? isTableView,
    String? error,
    bool clearError = false,
  }) {
    return SalesState(
      isLoading: isLoading ?? this.isLoading,
      sales: sales ?? this.sales,
      searchQuery: searchQuery ?? this.searchQuery,
      periodDays: periodDays ?? this.periodDays,
      selectedDate:
          clearSelectedDate ? null : (selectedDate ?? this.selectedDate),
      isTableView: isTableView ?? this.isTableView,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class SalesNotifier extends StateNotifier<SalesState> {
  SalesNotifier() : super(const SalesState());

  Future<void> loadSales() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final res = await ApiClient.get('/api/sales');
      final list = res is List
          ? res
              .whereType<Map<String, dynamic>>()
              .map(SaleModel.fromJson)
              .toList()
          : <SaleModel>[];
      list.sort((a, b) => b.date.compareTo(a.date));
      state = state.copyWith(isLoading: false, sales: list);
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, error: e.message);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void setSearchQuery(String q) => state = state.copyWith(searchQuery: q);
  void setPeriodDays(int days) => state = state.copyWith(periodDays: days);
  void setSelectedDate(DateTime? d) => d == null
      ? state = state.copyWith(clearSelectedDate: true)
      : state = state.copyWith(selectedDate: d);
  void toggleViewMode() =>
      state = state.copyWith(isTableView: !state.isTableView);

  Future<String?> createManualSale({
    required String customerName,
    String customerPhone = '',
    required String itemName,
    String category = 'Clothing',
    required int qty,
    required double price,
    double discount = 0,
    String paymentStatus = 'Paid',
  }) async {
    try {
      final subtotal = price * qty;
      final totalAmount = (subtotal - discount).clamp(0.0, double.infinity);
      await ApiClient.post(
        '/api/sales',
        data: {
          'customerName':
              customerName.trim().isEmpty ? 'Walk-in Customer' : customerName.trim(),
          'customerPhone': customerPhone.trim(),
          'date': DateTime.now().toIso8601String(),
          'items': [
            {
              'productName': itemName.trim(),
              'category': category,
              'qty': qty,
              'price': price,
              'saveToInventory': true,
            }
          ],
          'subtotal': subtotal,
          'discount': discount,
          'totalAmount': totalAmount,
          'paymentStatus': paymentStatus,
        },
      );
      await loadSales();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> deleteSale(String id) async {
    try {
      await ApiClient.delete('/api/sales/$id');
      await loadSales();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }
}

final salesProvider = StateNotifierProvider<SalesNotifier, SalesState>((ref) {
  return SalesNotifier();
});
