import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../models/expense_model.dart';

class ExpensesState {
  const ExpensesState({
    this.isLoading = false,
    this.expenses = const [],
    this.totalAmount = 0,
    this.totalCount = 0,
    this.categoryBreakdown = const {},
    this.selectedCategory = 'All',
    this.periodDays = 0, // 0 = All, 7, 15, 30
    this.searchQuery = '',
    this.isGridView = false,
    this.error,
  });

  final bool isLoading;
  final List<ExpenseModel> expenses;
  final double totalAmount;
  final int totalCount;
  final Map<String, double> categoryBreakdown;
  final String selectedCategory;
  final int periodDays;
  final String searchQuery;
  final bool isGridView;
  final String? error;

  List<ExpenseModel> get filteredExpenses {
    final q = searchQuery.trim().toLowerCase();
    final now = DateTime.now();
    final cutoff = periodDays > 0
        ? now.subtract(Duration(days: periodDays))
        : null;

    return expenses.where((e) {
      if (selectedCategory != 'All' &&
          e.category.toLowerCase() != selectedCategory.toLowerCase()) {
        return false;
      }
      if (cutoff != null && e.date.isBefore(cutoff)) {
        return false;
      }
      if (q.isNotEmpty) {
        return e.name.toLowerCase().contains(q) ||
            e.category.toLowerCase().contains(q) ||
            e.note.toLowerCase().contains(q);
      }
      return true;
    }).toList();
  }

  double get filteredTotal =>
      filteredExpenses.fold(0.0, (sum, e) => sum + e.amount);

  ExpensesState copyWith({
    bool? isLoading,
    List<ExpenseModel>? expenses,
    double? totalAmount,
    int? totalCount,
    Map<String, double>? categoryBreakdown,
    String? selectedCategory,
    int? periodDays,
    String? searchQuery,
    bool? isGridView,
    String? error,
    bool clearError = false,
  }) {
    return ExpensesState(
      isLoading: isLoading ?? this.isLoading,
      expenses: expenses ?? this.expenses,
      totalAmount: totalAmount ?? this.totalAmount,
      totalCount: totalCount ?? this.totalCount,
      categoryBreakdown: categoryBreakdown ?? this.categoryBreakdown,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      periodDays: periodDays ?? this.periodDays,
      searchQuery: searchQuery ?? this.searchQuery,
      isGridView: isGridView ?? this.isGridView,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class ExpensesNotifier extends StateNotifier<ExpensesState> {
  ExpensesNotifier() : super(const ExpensesState());

  Future<void> loadExpenses() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final res = await ApiClient.get('/api/expenses');
      if (res is Map<String, dynamic>) {
        final rawList = (res['expenses'] as List<dynamic>? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(ExpenseModel.fromJson)
            .toList();
        final summary =
            (res['summary'] as Map<String, dynamic>? ?? const {});
        final breakdownRaw =
            (summary['categoryBreakdown'] as Map<String, dynamic>? ?? const {});
        final breakdown = <String, double>{};
        breakdownRaw.forEach((k, v) {
          breakdown[k] = (v as num?)?.toDouble() ?? 0.0;
        });

        state = state.copyWith(
          isLoading: false,
          expenses: rawList,
          totalAmount: (summary['totalAmount'] as num?)?.toDouble() ??
              rawList.fold<double>(0.0, (s, e) => s + e.amount),
          totalCount:
              (summary['totalCount'] as num?)?.toInt() ?? rawList.length,
          categoryBreakdown: breakdown,
        );
      } else {
        state = state.copyWith(isLoading: false);
      }
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, error: e.message);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void setCategory(String category) =>
      state = state.copyWith(selectedCategory: category);
  void setPeriodDays(int days) => state = state.copyWith(periodDays: days);
  void setSearchQuery(String q) => state = state.copyWith(searchQuery: q);
  void toggleViewMode() =>
      state = state.copyWith(isGridView: !state.isGridView);

  Future<String?> createExpense({
    required String name,
    required String category,
    required double amount,
    DateTime? date,
    String note = '',
  }) async {
    try {
      await ApiClient.post(
        '/api/expenses',
        data: {
          'name': name.trim(),
          'category': category,
          'amount': amount,
          'date': (date ?? DateTime.now()).toIso8601String(),
          'note': note.trim(),
        },
      );
      await loadExpenses();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> updateExpense({
    required String id,
    required String name,
    required String category,
    required double amount,
    DateTime? date,
    String note = '',
  }) async {
    try {
      await ApiClient.put(
        '/api/expenses/$id',
        data: {
          'name': name.trim(),
          'category': category,
          'amount': amount,
          'date': (date ?? DateTime.now()).toIso8601String(),
          'note': note.trim(),
        },
      );
      await loadExpenses();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> deleteExpense(String id) async {
    try {
      await ApiClient.delete('/api/expenses/$id');
      await loadExpenses();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }
}

final expensesProvider =
    StateNotifierProvider<ExpensesNotifier, ExpensesState>((ref) {
  return ExpensesNotifier();
});
