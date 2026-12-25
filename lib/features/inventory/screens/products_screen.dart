import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/constants/apparel_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/loading_skeleton.dart';
import '../../../core/widgets/product_gallery_carousel.dart';
import '../../../core/widgets/product_image_widget.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/product_model.dart';
import '../providers/inventory_provider.dart';
import 'product_form_screen.dart';

class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key});

  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen> {
  final _searchCtrl = TextEditingController();
  bool _isGridView = true;
  String _genderFilter = 'All';
  String _categoryFilter = 'All';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(inventoryProvider.notifier).loadProducts();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openAddProduct() async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => const ProductFormScreen(),
        fullscreenDialog: true,
      ),
    );
    if (result == 'saved' && mounted) {
      ref.read(inventoryProvider.notifier).loadProducts();
    }
  }

  void _openEditProduct(ProductModel product) async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => ProductFormScreen(existingProduct: product),
        fullscreenDialog: true,
      ),
    );
    if (result == 'saved' && mounted) {
      ref.read(inventoryProvider.notifier).loadProducts();
    }
  }

  void _showGalleryPreview(ProductModel product) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      product.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 15),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ProductGalleryCarousel(
                images: product.galleryImages,
                category: product.category,
                height: 260,
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    _openEditProduct(product);
                  },
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit Product & Photos'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(ProductModel product) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Product'),
        content: Text('Delete "${product.name}"? This cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete',
                style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      final err =
          await ref.read(inventoryProvider.notifier).deleteProduct(product.id);
      if (mounted && err != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(err), backgroundColor: AppColors.danger),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(inventoryProvider);
    final user = ref.watch(authProvider).user;
    final isFreeTier = user == null || user.isFreeTier;
    final atFreeLimit =
        isFreeTier && state.products.length >= AppConfig.freeTierProductLimit;
    final width = MediaQuery.sizeOf(context).width;
    final crossAxisCount = width >= 1024 ? 4 : (width >= 600 ? 3 : 2);

    // Build dynamic category pills from catalog + standard categories
    final dynamicCats = state.products
        .map((p) => p.category.trim())
        .where((c) => c.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    final categories = ['All', ...dynamicCats];

    final q = _searchCtrl.text.trim().toLowerCase();
    final filtered = state.products.where((p) {
      if (_genderFilter != 'All' &&
          p.collection.toUpperCase() != _genderFilter.toUpperCase()) {
        return false;
      }
      if (_categoryFilter != 'All' &&
          p.category.toLowerCase() != _categoryFilter.toLowerCase()) {
        return false;
      }
      if (q.isNotEmpty) {
        return p.name.toLowerCase().contains(q) ||
            p.productId.toLowerCase().contains(q) ||
            p.category.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => ref.read(inventoryProvider.notifier).loadProducts(),
        child: CustomScrollView(
          slivers: [
            // Header row
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Products Catalog',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            '${state.totalProducts} garment SKUs • ${state.lowStockCount} low stock',
                            style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(context).brightness ==
                                      Brightness.dark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.textSecondaryLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(_isGridView
                          ? Icons.view_list_rounded
                          : Icons.grid_view_rounded),
                      tooltip: _isGridView ? 'List View' : 'Grid View',
                      onPressed: () =>
                          setState(() => _isGridView = !_isGridView),
                    ),
                    const SizedBox(width: 4),
                    ElevatedButton.icon(
                      onPressed: atFreeLimit
                          ? () => Navigator.pushNamed(context, '/subscription')
                          : _openAddProduct,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: Text(atFreeLimit ? 'Upgrade' : 'Add Product'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Search bar
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: TextField(
                  controller: _searchCtrl,
                  decoration: InputDecoration(
                    hintText: 'Search by name, SKU or category...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _searchCtrl.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() {});
                            },
                          )
                        : null,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ),

            // Gender / Collection chips
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 0, 0),
                child: SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      ('All', 'All'),
                      ('MEN', 'Men'),
                      ('WOMEN', 'Women'),
                      ('KIDS', 'Kids'),
                      ('UNISEX', 'Unisex'),
                    ].map((g) {
                      final selected = _genderFilter == g.$1;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(g.$2),
                          selected: selected,
                          selectedColor: AppColors.forestDark,
                          labelStyle: TextStyle(
                            color: (selected ? Colors.white : (Theme.of(context).brightness == Brightness.dark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight)),
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                          onSelected: (_) =>
                              setState(() => _genderFilter = g.$1),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),

            // Category chips
            if (categories.length > 1)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 0, 6),
                  child: SizedBox(
                    height: 34,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: categories.map((cat) {
                        final selected = _categoryFilter == cat;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: Text(cat),
                            selected: selected,
                            selectedColor: AppColors.mintSoft,
                            labelStyle: TextStyle(
                              color: selected ? AppColors.forestDark : null,
                              fontWeight: FontWeight.w600,
                              fontSize: 11,
                            ),
                            onSelected: (_) =>
                                setState(() => _categoryFilter = cat),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ),

            if (state.isLoading && state.products.isEmpty)
              const SliverFillRemaining(child: ModuleLoadingView(cardCount: 4))
            else if (state.error != null && state.products.isEmpty)
              SliverFillRemaining(
                child: ErrorRetryCard(
                  message: state.error!,
                  onRetry: () =>
                      ref.read(inventoryProvider.notifier).loadProducts(),
                ),
              )
            else if (filtered.isEmpty)
              SliverFillRemaining(
                child: EmptyStateCard(
                  icon: Icons.shopping_bag_outlined,
                  title: 'No garments found',
                  subtitle: _searchCtrl.text.isNotEmpty ||
                          _genderFilter != 'All' ||
                          _categoryFilter != 'All'
                      ? 'Try clearing your search or category filter.'
                      : 'Add your boutique products with SKU, sizes, cost and retail PKR prices.',
                  actionLabel: 'Add Product',
                  onAction: _openAddProduct,
                ),
              )
            else if (_isGridView)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.72,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (_, i) => _ProductGridCard(
                      product: filtered[i],
                      onEdit: () => _openEditProduct(filtered[i]),
                      onPreviewGallery: () => _showGalleryPreview(filtered[i]),
                      onDelete: () => _confirmDelete(filtered[i]),
                    ),
                    childCount: filtered.length,
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                sliver: SliverList.separated(
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final p = filtered[i];
                    return Card(
                      child: ListTile(
                        leading: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: SizedBox(
                                width: 48,
                                height: 48,
                                child: ProductImageWidget(
                                  image: p.coverImage,
                                  category: p.category,
                                  showCategoryLabel: false,
                                ),
                              ),
                            ),
                            if (p.galleryImages.length > 1)
                              Positioned(
                                right: -4,
                                bottom: -4,
                                child: PhotoCountBadge(
                                    count: p.galleryImages.length),
                              ),
                          ],
                        ),
                        title: Text(p.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 14)),
                        subtitle: Text(
                          '${p.productId} • ${p.category} • Stock: ${p.stock}',
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              ApparelConstants.formatCurrency(p.price),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppColors.forestDark,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              onPressed: () => _openEditProduct(p),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline,
                                  size: 18, color: AppColors.danger),
                              onPressed: () => _confirmDelete(p),
                            ),
                          ],
                        ),
                        onTap: () => _openEditProduct(p),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ProductGridCard extends StatelessWidget {
  const _ProductGridCard({
    required this.product,
    required this.onEdit,
    required this.onPreviewGallery,
    required this.onDelete,
  });

  final ProductModel product;
  final VoidCallback onEdit;
  final VoidCallback onPreviewGallery;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final stockColor = product.stock <= 0
        ? AppColors.danger
        : (product.stock <= 10 ? AppColors.warning : AppColors.success);
    final photoCount = product.galleryImages.length;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onEdit,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ProductImageWidget(
                    image: product.coverImage,
                    category: product.category,
                  ),
                  if (photoCount > 1)
                    Positioned(
                      bottom: 8,
                      left: 8,
                      child: InkWell(
                        onTap: onPreviewGallery,
                        child: PhotoCountBadge(count: photoCount),
                      ),
                    ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        product.collection,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: InkWell(
                      onTap: onDelete,
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.9),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.delete_outline,
                            size: 15, color: AppColors.danger),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${product.category} • ${product.productId}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.textSecondaryLight,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        ApparelConstants.formatCurrency(product.price),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                          color: AppColors.forestDark,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: stockColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${product.stock} left',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: stockColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
