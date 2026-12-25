import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/offline_cache_service.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/product_model.dart';

class InventoryState {
  const InventoryState({
    this.isLoading = false,
    this.isOfflineFallback = false,
    this.products = const [],
    this.selectedCollection = 'All',
    this.selectedCategory = 'All',
    this.selectedStockFilter = 'All',
    this.selectedSizeFilter = 'All',
    this.searchQuery = '',
    this.lastWarning,
    this.error,
  });

  final bool isLoading;
  final bool isOfflineFallback;
  final List<ProductModel> products;
  final String selectedCollection; // All, MEN, WOMEN, KIDS, UNISEX
  final String selectedCategory;
  final String selectedStockFilter; // All, In Stock, Low Stock, Out of Stock
  final String selectedSizeFilter; // All, XS, S, M, L, XL, XXL
  final String searchQuery;
  final String? lastWarning;
  final String? error;

  int get totalProducts => products.length;
  int get inStockCount => products.where((p) => p.stock > 10).length;
  int get lowStockCount =>
      products.where((p) => p.stock > 0 && p.stock <= 10).length;
  int get outOfStockCount => products.where((p) => p.stock <= 0).length;

  List<ProductModel> get filteredProducts {
    final q = searchQuery.trim().toLowerCase();
    return products.where((p) {
      if (q.isNotEmpty) {
        final matchesName = p.name.toLowerCase().contains(q);
        final matchesSku = p.productId.toLowerCase().contains(q);
        final matchesCat = p.category.toLowerCase().contains(q);
        final matchesColor =
            p.colors.any((c) => c.toLowerCase().contains(q));
        if (!matchesName && !matchesSku && !matchesCat && !matchesColor) {
          return false;
        }
      }

      if (selectedCollection != 'All' &&
          p.collection.toUpperCase() != selectedCollection.toUpperCase()) {
        return false;
      }

      if (selectedCategory != 'All' &&
          p.category.toLowerCase() != selectedCategory.toLowerCase()) {
        return false;
      }

      if (selectedStockFilter != 'All' &&
          p.stockStatus != selectedStockFilter) {
        return false;
      }

      if (selectedSizeFilter != 'All' &&
          !p.sizes
              .map((s) => s.toUpperCase())
              .contains(selectedSizeFilter.toUpperCase())) {
        return false;
      }

      return true;
    }).toList();
  }

  InventoryState copyWith({
    bool? isLoading,
    bool? isOfflineFallback,
    List<ProductModel>? products,
    String? selectedCollection,
    String? selectedCategory,
    String? selectedStockFilter,
    String? selectedSizeFilter,
    String? searchQuery,
    String? lastWarning,
    bool clearLastWarning = false,
    String? error,
    bool clearError = false,
  }) {
    return InventoryState(
      isLoading: isLoading ?? this.isLoading,
      isOfflineFallback: isOfflineFallback ?? this.isOfflineFallback,
      products: products ?? this.products,
      selectedCollection: selectedCollection ?? this.selectedCollection,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      selectedStockFilter: selectedStockFilter ?? this.selectedStockFilter,
      selectedSizeFilter: selectedSizeFilter ?? this.selectedSizeFilter,
      searchQuery: searchQuery ?? this.searchQuery,
      lastWarning:
          clearLastWarning ? null : (lastWarning ?? this.lastWarning),
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class InventoryNotifier extends StateNotifier<InventoryState> {
  InventoryNotifier(this._ref) : super(const InventoryState());

  final Ref _ref;

  bool get isAtFreeTierLimit {
    final user = _ref.read(authProvider).user;
    final isFree = user == null || user.isFreeTier;
    return isFree && state.products.length >= AppConfig.freeTierProductLimit;
  }

  Future<void> loadProducts() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      List<dynamic> rawList;
      try {
        final data = await ApiClient.get('/api/inventory') as Map<String, dynamic>;
        rawList = (data['items'] as List<dynamic>? ?? []);
      } catch (_) {
        final data = await ApiClient.get('/api/products');
        rawList = data is List ? data : [];
      }

      final maps = rawList.whereType<Map<String, dynamic>>().toList();
      final items = maps.map(ProductModel.fromJson).toList();
      await OfflineCacheService.saveProducts(maps);

      state = state.copyWith(
        isLoading: false,
        isOfflineFallback: false,
        products: items,
      );
    } catch (e) {
      final cached = OfflineCacheService.getCachedProducts();
      if (cached.isNotEmpty) {
        state = state.copyWith(
          isLoading: false,
          isOfflineFallback: true,
          products: cached.map(ProductModel.fromJson).toList(),
          error: e.toString(),
        );
      } else {
        state = state.copyWith(isLoading: false, error: e.toString());
      }
    }
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void setCollection(String collection) {
    state = state.copyWith(selectedCollection: collection);
  }

  void setCategory(String category) {
    state = state.copyWith(selectedCategory: category);
  }

  void setStockFilter(String filter) {
    state = state.copyWith(selectedStockFilter: filter);
  }

  void setSizeFilter(String size) {
    state = state.copyWith(selectedSizeFilter: size);
  }

  void clearFilters() {
    state = state.copyWith(
      selectedCollection: 'All',
      selectedCategory: 'All',
      selectedStockFilter: 'All',
      selectedSizeFilter: 'All',
      searchQuery: '',
    );
  }

  Future<String?> createProduct({
    required String productId,
    required String name,
    required String category,
    required double price,
    required double costPrice,
    required int stock,
    String? image,
    List<String>? images,
    required List<ProductVariant> variants,
  }) async {
    if (isAtFreeTierLimit) {
      return 'Free tier limit reached (50 products). Upgrade to Premium (\$5/mo) for unlimited products.';
    }
    final gallery = (images ?? (image != null && image.isNotEmpty ? [image] : const <String>[]))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (gallery.length > 20) {
      return 'Maximum 20 photos allowed per product.';
    }
    state = state.copyWith(clearLastWarning: true);
    try {
      final response = await ApiClient.post(
        '/api/products',
        data: {
          'productId': productId.trim(),
          'name': name.trim(),
          'category': category,
          'price': price,
          'costPrice': costPrice,
          'stock': stock,
          'image': gallery.isNotEmpty ? gallery.first : '',
          'images': gallery,
          'variants': variants.map((v) => v.toJson()).toList(),
        },
      );
      final warningMsg =
          response is Map ? response['warning']?.toString() : null;
      await loadProducts();
      if (warningMsg != null && warningMsg.trim().isNotEmpty) {
        state = state.copyWith(lastWarning: warningMsg.trim());
      }
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> updateProduct({
    required String id,
    required String productId,
    required String name,
    required String category,
    required double price,
    required double costPrice,
    required int stock,
    String? image,
    List<String>? images,
    required List<ProductVariant> variants,
  }) async {
    final gallery = (images ?? (image != null && image.isNotEmpty ? [image] : const <String>[]))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (gallery.length > 20) {
      return 'Maximum 20 photos allowed per product.';
    }
    try {
      await ApiClient.put(
        '/api/products/$id',
        data: {
          'productId': productId.trim(),
          'name': name.trim(),
          'category': category,
          'price': price,
          'costPrice': costPrice,
          'stock': stock,
          'image': gallery.isNotEmpty ? gallery.first : '',
          'images': gallery,
          'variants': variants.map((v) => v.toJson()).toList(),
        },
      );
      await loadProducts();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> updateStock(String productId, int newStock) async {
    try {
      await ApiClient.put(
        '/api/inventory/update-stock',
        data: {'productId': productId, 'stock': newStock},
      );
      final updated = state.products.map((p) {
        if (p.id != productId) return p;
        return ProductModel(
          id: p.id,
          productId: p.productId,
          name: p.name,
          category: p.category,
          price: p.price,
          costPrice: p.costPrice,
          stock: newStock,
          image: p.image,
          images: p.images,
          variants: p.variants,
          updatedAt: DateTime.now(),
        );
      }).toList();
      state = state.copyWith(products: updated);
      await OfflineCacheService.saveProducts(
          updated.map((e) => e.toJson()).toList());
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> deleteProduct(String id) async {
    try {
      await ApiClient.delete('/api/products/$id');
      final updated = state.products.where((p) => p.id != id).toList();
      state = state.copyWith(products: updated);
      await OfflineCacheService.saveProducts(
          updated.map((e) => e.toJson()).toList());
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }
}

final inventoryProvider =
    StateNotifierProvider<InventoryNotifier, InventoryState>((ref) {
  return InventoryNotifier(ref);
});
