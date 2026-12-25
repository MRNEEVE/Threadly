import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../main.dart' show rootScaffoldMessengerKey;
import '../../../core/network/api_client.dart';
import '../../../core/storage/offline_cache_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../../customers/providers/customers_provider.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../../inventory/providers/inventory_provider.dart';
import '../../sales/providers/sales_provider.dart';
import '../models/pos_models.dart';

class POSState {
  const POSState({
    this.isLoading = false,
    this.isProcessing = false,
    this.products = const [],
    this.cart = const [],
    this.customers = const [],
    this.heldSales = const [],
    this.recentSales = const [],
    this.selectedCustomer,
    this.searchQuery = '',
    this.selectedCategory = 'All',
    this.discountType = 'flat',
    this.discountValue = 0,
    this.taxRate = 0,
    this.paymentMethod = 'Easypaisa',
    this.cashTendered = 0,
    this.cardReference = '',
    this.easypaisaMobile = '',
    this.easypaisaTrxId = '',
    this.note = '',
    this.queuedDrafts = const [],
    this.lastReceipt,
    this.error,
  });

  final bool isLoading;
  final bool isProcessing;
  final List<POSProduct> products;
  final List<CartItem> cart;
  final List<CustomerModel> customers;
  final List<HeldSaleModel> heldSales;
  final List<Map<String, dynamic>> recentSales;
  final CustomerModel? selectedCustomer;
  final String searchQuery;
  final String selectedCategory;
  final String discountType; // 'flat' | 'percentage'
  final double discountValue;
  final double taxRate; // 0, 5, 16, 18
  final String paymentMethod; // 'Cash' | 'Card/Raast' | 'Easypaisa'
  final double cashTendered;
  final String cardReference;
  final String easypaisaMobile;
  final String easypaisaTrxId;
  final String note;
  final List<Map<String, dynamic>> queuedDrafts;
  final ReceiptData? lastReceipt;
  final String? error;

  double get subtotal => cart.fold(0.0, (s, item) => s + item.lineTotal);

  double get discountAmount {
    if (discountValue <= 0) return 0;
    if (discountType == 'percentage') {
      return ((subtotal * discountValue.clamp(0, 100)) / 100).roundToDouble();
    }
    return discountValue.clamp(0, subtotal).roundToDouble();
  }

  double get taxableAmount => (subtotal - discountAmount).clamp(0, double.infinity);

  double get taxAmount => ((taxableAmount * taxRate) / 100).roundToDouble();

  double get grandTotal => (taxableAmount + taxAmount).clamp(0, double.infinity);

  double get changeDue =>
      paymentMethod == 'Cash' && cashTendered > grandTotal
          ? (cashTendered - grandTotal)
          : 0.0;

  int get totalItemsCount => cart.fold(0, (s, item) => s + item.qty);

  List<POSProduct> get filteredProducts {
    final q = searchQuery.trim().toLowerCase();
    return products.where((p) {
      if (selectedCategory != 'All' &&
          p.category.toLowerCase() != selectedCategory.toLowerCase()) {
        return false;
      }
      if (q.isNotEmpty) {
        return p.name.toLowerCase().contains(q) ||
            p.sku.toLowerCase().contains(q) ||
            p.category.toLowerCase().contains(q);
      }
      return true;
    }).toList();
  }

  POSState copyWith({
    bool? isLoading,
    bool? isProcessing,
    List<POSProduct>? products,
    List<CartItem>? cart,
    List<CustomerModel>? customers,
    List<HeldSaleModel>? heldSales,
    List<Map<String, dynamic>>? recentSales,
    CustomerModel? selectedCustomer,
    bool clearCustomer = false,
    String? searchQuery,
    String? selectedCategory,
    String? discountType,
    double? discountValue,
    double? taxRate,
    String? paymentMethod,
    double? cashTendered,
    String? cardReference,
    String? easypaisaMobile,
    String? easypaisaTrxId,
    String? note,
    List<Map<String, dynamic>>? queuedDrafts,
    ReceiptData? lastReceipt,
    bool clearLastReceipt = false,
    String? error,
    bool clearError = false,
  }) {
    return POSState(
      isLoading: isLoading ?? this.isLoading,
      isProcessing: isProcessing ?? this.isProcessing,
      products: products ?? this.products,
      cart: cart ?? this.cart,
      customers: customers ?? this.customers,
      heldSales: heldSales ?? this.heldSales,
      recentSales: recentSales ?? this.recentSales,
      selectedCustomer:
          clearCustomer ? null : (selectedCustomer ?? this.selectedCustomer),
      searchQuery: searchQuery ?? this.searchQuery,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      discountType: discountType ?? this.discountType,
      discountValue: discountValue ?? this.discountValue,
      taxRate: taxRate ?? this.taxRate,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      cashTendered: cashTendered ?? this.cashTendered,
      cardReference: cardReference ?? this.cardReference,
      easypaisaMobile: easypaisaMobile ?? this.easypaisaMobile,
      easypaisaTrxId: easypaisaTrxId ?? this.easypaisaTrxId,
      note: note ?? this.note,
      queuedDrafts: queuedDrafts ?? this.queuedDrafts,
      lastReceipt:
          clearLastReceipt ? null : (lastReceipt ?? this.lastReceipt),
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class POSNotifier extends StateNotifier<POSState> {
  POSNotifier(this._ref) : super(const POSState());

  final Ref _ref;

  Future<void> loadPOSData() async {
    state = state.copyWith(
      isLoading: true,
      queuedDrafts: OfflineCacheService.getQueuedPosDrafts(),
      clearError: true,
    );

    try {
      final results = await Future.wait([
        ApiClient.get('/api/pos/products'),
        ApiClient.get('/api/customers').catchError((_) => <dynamic>[]),
        ApiClient.get('/api/pos/held').catchError((_) => <dynamic>[]),
        ApiClient.get('/api/pos/sales').catchError((_) => <dynamic>[]),
      ]);

      final prodsRaw = results[0] is List ? results[0] as List : <dynamic>[];
      final custRaw = results[1] is List ? results[1] as List : <dynamic>[];
      final heldRaw = results[2] is List ? results[2] as List : <dynamic>[];
      final salesRaw = results[3] is List ? results[3] as List : <dynamic>[];

      final products = prodsRaw
          .whereType<Map<String, dynamic>>()
          .map(POSProduct.fromJson)
          .toList();

      state = state.copyWith(
        isLoading: false,
        products: products,
        customers: custRaw
            .whereType<Map<String, dynamic>>()
            .map(CustomerModel.fromJson)
            .toList(),
        heldSales: heldRaw
            .whereType<Map<String, dynamic>>()
            .map(HeldSaleModel.fromJson)
            .toList(),
        recentSales: salesRaw.whereType<Map<String, dynamic>>().toList(),
      );
    } catch (e) {
      // Fallback to cached inventory
      final cached = OfflineCacheService.getCachedProducts();
      final fallback = cached
          .map((m) => POSProduct.fromJson({
                ...m,
                'sku': m['productId'] ?? '',
              }))
          .toList();
      state = state.copyWith(
        isLoading: false,
        products: fallback,
        error: fallback.isEmpty ? e.toString() : null,
      );
    }
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void setCategory(String category) {
    state = state.copyWith(selectedCategory: category);
  }

  void setDiscount(String type, double value) {
    state = state.copyWith(discountType: type, discountValue: value);
  }

  void setTaxRate(double rate) {
    state = state.copyWith(taxRate: rate);
  }

  void setCustomer(CustomerModel? customer) {
    if (customer == null) {
      state = state.copyWith(clearCustomer: true);
    } else {
      state = state.copyWith(selectedCustomer: customer);
    }
  }

  void setPaymentMethod(String method) {
    state = state.copyWith(paymentMethod: method);
  }

  void setCashTendered(double amount) {
    state = state.copyWith(cashTendered: amount);
  }

  void setCardReference(String ref) {
    state = state.copyWith(cardReference: ref);
  }

  void setEasypaisaDetails({String? mobile, String? trxId}) {
    state = state.copyWith(
      easypaisaMobile: mobile ?? state.easypaisaMobile,
      easypaisaTrxId: trxId ?? state.easypaisaTrxId,
    );
  }

  Future<String?> addManualGarment({
    required String name,
    required String category,
    required double price,
    int qty = 1,
    String size = 'Standard',
    String color = 'Default',
    bool saveToInventory = false,
  }) async {
    final sku = 'MANUAL-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}';
    String productId = sku;
    if (saveToInventory) {
      try {
        final created = await ApiClient.post(
          '/api/products',
          data: {
            'productId': sku,
            'name': name.trim(),
            'category': category,
            'price': price,
            'costPrice': (price * 0.65).round(),
            'stock': 20,
            'variants': [
              {'name': 'Size', 'values': size},
              {'name': 'Color', 'values': color},
            ],
          },
        ) as Map<String, dynamic>;
        productId = (created['_id'] ?? sku).toString();
        final manualWarn = created['warning']?.toString();
        if (manualWarn != null && manualWarn.trim().isNotEmpty) {
          rootScaffoldMessengerKey.currentState?.showSnackBar(
            SnackBar(
              content: Text('Warning: ${manualWarn.trim()}'),
              backgroundColor: AppColors.warning,
              duration: const Duration(seconds: 7),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        loadPOSData();
      } on ApiException catch (e) {
        return e.message;
      }
    }

    final cartId = '${productId}_${size}_$color';
    final updated = List<CartItem>.from(state.cart)
      ..add(
        CartItem(
          cartId: cartId,
          productId: productId,
          sku: sku,
          name: name.trim(),
          category: category,
          price: price,
          qty: qty,
          size: size,
          color: color,
          maxStock: 999,
        ),
      );
    state = state.copyWith(cart: updated, clearError: true);
    return null;
  }

  Future<Map<String, dynamic>> runPosAiAction(String command) async {
    final res = await ApiClient.post(
      '/api/pos/ai/action',
      data: {'command': command.trim()},
    );
    if (res is Map<String, dynamic>) return res;
    return {'reply': 'No response from POS AI.'};
  }

  Future<List<POSProduct>> fetchAiRecommendations() async {
    try {
      final res = await ApiClient.post(
        '/api/pos/ai/recommendations',
        data: {
          'cartItems': state.cart.map((c) => c.toCheckoutJson()).toList(),
          if (state.selectedCustomer != null)
            'customerId': state.selectedCustomer!.id,
        },
      );
      if (res is Map<String, dynamic> && res['recommendations'] is List) {
        return (res['recommendations'] as List)
            .whereType<Map<String, dynamic>>()
            .map(POSProduct.fromJson)
            .toList();
      }
    } catch (_) {}
    return const [];
  }

  void setNote(String note) {
    state = state.copyWith(note: note);
  }

  POSProduct? findByBarcodeOrSku(String code) {
    final normalized = code.trim().toLowerCase();
    for (final p in state.products) {
      if (p.sku.toLowerCase() == normalized ||
          p.productId.toLowerCase() == normalized ||
          p.id.toLowerCase() == normalized) {
        return p;
      }
    }
    return null;
  }

  String? addToCart(
    POSProduct product, {
    required String size,
    required String color,
    int qty = 1,
  }) {
    if (product.stock <= 0) {
      return '"${product.name}" is currently out of stock.';
    }
    final cartId = '${product.id}_${size}_$color';
    final existingIndex = state.cart.indexWhere((c) => c.cartId == cartId);
    final totalProductQtyInCart = state.cart
        .where((c) => c.productId == product.id)
        .fold(0, (s, c) => s + c.qty);

    if (totalProductQtyInCart + qty > product.stock) {
      return 'Only ${product.stock} units available for "${product.name}".';
    }

    final updated = List<CartItem>.from(state.cart);
    if (existingIndex >= 0) {
      final item = updated[existingIndex];
      updated[existingIndex] = item.copyWith(qty: item.qty + qty);
    } else {
      updated.add(
        CartItem(
          cartId: cartId,
          productId: product.id,
          sku: product.sku,
          name: product.name,
          category: product.category,
          price: product.price,
          qty: qty,
          size: size,
          color: color,
          maxStock: product.stock,
          image: product.image,
        ),
      );
    }
    state = state.copyWith(cart: updated, clearError: true);
    return null;
  }

  void updateCartQty(String cartId, int delta) {
    final idx = state.cart.indexWhere((c) => c.cartId == cartId);
    if (idx < 0) return;

    final item = state.cart[idx];
    final nextQty = item.qty + delta;
    if (nextQty <= 0) {
      removeFromCart(cartId);
      return;
    }

    final otherVariantsQty = state.cart
        .where((c) => c.productId == item.productId && c.cartId != cartId)
        .fold(0, (s, c) => s + c.qty);
    if (otherVariantsQty + nextQty > item.maxStock) {
      state = state.copyWith(
        error: 'Only ${item.maxStock} units available for "${item.name}".',
      );
      return;
    }

    final updated = List<CartItem>.from(state.cart);
    updated[idx] = item.copyWith(qty: nextQty);
    state = state.copyWith(cart: updated, clearError: true);
  }

  void removeFromCart(String cartId) {
    state = state.copyWith(
      cart: state.cart.where((c) => c.cartId != cartId).toList(),
      clearError: true,
    );
  }

  void clearCart() {
    state = state.copyWith(
      cart: const [],
      clearCustomer: true,
      discountValue: 0,
      taxRate: 0,
      cashTendered: 0,
      cardReference: '',
      easypaisaMobile: '',
      easypaisaTrxId: '',
      note: '',
      clearError: true,
    );
  }

  Future<ReceiptData?> checkout() async {
    if (state.cart.isEmpty) {
      state = state.copyWith(error: 'Cart is empty.');
      return null;
    }

    state = state.copyWith(isProcessing: true, clearError: true);
    final chosenMethod = state.paymentMethod;

    final payload = <String, dynamic>{
      if (state.selectedCustomer != null)
        'customerId': state.selectedCustomer!.id,
      'customerName': state.selectedCustomer?.name ?? 'Walk-in Customer',
      'customerPhone': state.selectedCustomer?.phone ?? '',
      'items': state.cart.map((c) => c.toCheckoutJson()).toList(),
      'discount': state.discountAmount,
      'discountType': state.discountType,
      'discountValue': state.discountValue,
      'taxRate': state.taxRate,
      'paymentMethod': chosenMethod,
      'cashTendered': chosenMethod == 'Cash'
          ? (state.cashTendered > 0 ? state.cashTendered : state.grandTotal)
          : state.grandTotal,
      'changeDue': state.changeDue,
      'cardDetails': {
        'reference': state.cardReference.trim(),
      },
      'easypaisaDetails': {
        'mobileNumber': state.easypaisaMobile.trim(),
        'trxId': state.easypaisaTrxId.trim(),
      },
      'note': state.note.trim(),
    };

    try {
      final response = await ApiClient.post(
        '/api/pos/checkout',
        data: payload,
      ) as Map<String, dynamic>;

      final parsed = ReceiptData.fromCheckoutResponse(response);
      final receipt = ReceiptData(
        saleId: parsed.saleId,
        receiptNumber: parsed.receiptNumber,
        date: parsed.date,
        storeName: parsed.storeName,
        storeAddress: parsed.storeAddress,
        storePhone: parsed.storePhone,
        taxNumber: parsed.taxNumber,
        currency: parsed.currency,
        cashierName: parsed.cashierName,
        customerName: parsed.customerName,
        customerPhone: parsed.customerPhone,
        items: parsed.items,
        subtotal: parsed.subtotal,
        discount: parsed.discount,
        discountType: parsed.discountType,
        discountValue: parsed.discountValue,
        tax: parsed.tax,
        taxRate: parsed.taxRate,
        totalAmount: parsed.totalAmount,
        paymentMethod: chosenMethod,
        easypaisaMobile: parsed.easypaisaMobile,
        easypaisaTrxId: parsed.easypaisaTrxId,
        note: parsed.note,
        warning: parsed.warning,
      );
      if (parsed.warning.trim().isNotEmpty) {
        rootScaffoldMessengerKey.currentState?.showSnackBar(
          SnackBar(
            content: Text('Warning: ${parsed.warning.trim()}'),
            backgroundColor: AppColors.warning,
            duration: const Duration(seconds: 7),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      clearCart();
      state = state.copyWith(isProcessing: false, lastReceipt: receipt);
      loadPOSData();
      _ref.read(inventoryProvider.notifier).loadProducts();
      _ref.read(salesProvider.notifier).loadSales();
      _ref.read(dashboardProvider.notifier).loadStats();
      _ref.read(customersProvider.notifier).loadCustomers();
      return receipt;
    } on ApiException catch (e) {
      // If network error (no status code), queue offline POS draft
      if (e.statusCode == null) {
        return _queueOfflineCheckout(payload);
      }
      state = state.copyWith(isProcessing: false, error: e.message);
      return null;
    } catch (_) {
      return _queueOfflineCheckout(payload);
    }
  }

  Future<ReceiptData> _queueOfflineCheckout(Map<String, dynamic> payload) async {
    final draftId = await OfflineCacheService.enqueuePosDraft(payload);
    final auth = _ref.read(authProvider);
    final biz = auth.business;

    final receipt = ReceiptData(
      saleId: draftId,
      receiptNumber: draftId,
      date: DateTime.now(),
      storeName: biz?.businessName.isNotEmpty == true
          ? biz!.businessName
          : 'THREADLY APPAREL',
      storeAddress: biz?.address ?? 'Offline POS Counter',
      storePhone: biz?.phone ?? '',
      taxNumber: biz?.taxNumber ?? '',
      currency: biz?.currency ?? 'PKR',
      cashierName: auth.user?.name ?? 'Counter Cashier',
      customerName: state.selectedCustomer?.name ?? 'Walk-in Customer',
      customerPhone: state.selectedCustomer?.phone ?? '',
      items: state.cart
          .map(
            (c) => ReceiptItem(
              productName: c.name,
              productId: c.sku,
              size: c.size,
              color: c.color,
              qty: c.qty,
              price: c.price,
              subtotal: c.lineTotal,
            ),
          )
          .toList(),
      subtotal: state.subtotal,
      discount: state.discountAmount,
      discountType: state.discountType,
      discountValue: state.discountValue,
      tax: state.taxAmount,
      taxRate: state.taxRate,
      totalAmount: state.grandTotal,
      paymentMethod:
          '${payload['paymentMethod'] ?? 'Easypaisa'} (Queued Offline)',
      easypaisaMobile: state.easypaisaMobile,
      easypaisaTrxId: state.easypaisaTrxId,
      note: state.note,
      isOfflineDraft: true,
    );

    clearCart();
    state = state.copyWith(
      isProcessing: false,
      queuedDrafts: OfflineCacheService.getQueuedPosDrafts(),
      lastReceipt: receipt,
    );
    return receipt;
  }

  Future<int> syncQueuedDrafts() async {
    final drafts = OfflineCacheService.getQueuedPosDrafts();
    var synced = 0;
    for (final draft in drafts) {
      final draftId = draft['draftId']?.toString() ?? '';
      final payload = draft['payload'] as Map<String, dynamic>?;
      if (draftId.isEmpty || payload == null) continue;
      try {
        await ApiClient.post('/api/pos/checkout', data: payload);
        await OfflineCacheService.removeQueuedPosDraft(draftId);
        synced++;
      } catch (_) {
        // Stop on network error; leave remaining in queue
        break;
      }
    }
    state = state.copyWith(
      queuedDrafts: OfflineCacheService.getQueuedPosDrafts(),
    );
    if (synced > 0) {
      await loadPOSData();
    }
    return synced;
  }

  Future<String?> holdCurrentSale() async {
    if (state.cart.isEmpty) return 'Cart is empty.';
    try {
      await ApiClient.post(
        '/api/pos/hold',
        data: {
          'items': state.cart.map((c) => c.toCheckoutJson()).toList(),
          if (state.selectedCustomer != null)
            'customerId': state.selectedCustomer!.id,
          'customerName': state.selectedCustomer?.name ?? 'Walk-in Customer',
          'customerPhone': state.selectedCustomer?.phone ?? '',
          'subtotal': state.subtotal,
          'discountType': state.discountType,
          'discountValue': state.discountValue,
          'taxRate': state.taxRate,
          'note': state.note,
        },
      );
      clearCart();
      await loadPOSData();
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  Future<void> resumeHeldSale(HeldSaleModel held) async {
    state = state.copyWith(
      cart: held.items,
      discountType: held.discountType,
      discountValue: held.discountValue,
      taxRate: held.taxRate,
      note: held.note,
    );
    await deleteHeldSale(held.id);
  }

  Future<void> deleteHeldSale(String heldId) async {
    try {
      await ApiClient.delete('/api/pos/held/$heldId');
      await loadPOSData();
    } catch (_) {}
  }

  Future<ReceiptData?> fetchReceiptById(String saleId) async {
    try {
      final data =
          await ApiClient.get('/api/pos/receipt/$saleId') as Map<String, dynamic>;
      return ReceiptData.fromCheckoutResponse(data);
    } catch (_) {
      return null;
    }
  }

  Future<String?> createQuickCustomer({
    required String name,
    String phone = '',
  }) async {
    try {
      final data = await ApiClient.post(
        '/api/customers',
        data: {'name': name.trim(), 'phone': phone.trim()},
      ) as Map<String, dynamic>;
      final created = CustomerModel.fromJson(data);
      state = state.copyWith(
        customers: [created, ...state.customers],
        selectedCustomer: created,
      );
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }
}

final posProvider = StateNotifierProvider<POSNotifier, POSState>((ref) {
  return POSNotifier(ref);
});
