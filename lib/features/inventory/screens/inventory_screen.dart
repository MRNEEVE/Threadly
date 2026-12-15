import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/constants/apparel_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/product_image_widget.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/product_model.dart';
import '../providers/inventory_provider.dart';
import 'product_form_screen.dart';

class InventoryScreen extends ConsumerStatefulWidget {
  const InventoryScreen({super.key});

  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen> {
  final _searchCtrl = TextEditingController();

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
    if (result == 'saved') {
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
    if (result == 'saved') {
      ref.read(inventoryProvider.notifier).loadProducts();
    }
  }

  void _showProductDetail(ProductModel product) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => _ProductDetailSheet(
        product: product,
        onEdit: () {
          Navigator.pop(sheetCtx);
          _openEditProduct(product);
        },
        onAdjustStock: (newStock) async {
          Navigator.pop(sheetCtx);
          final error = await ref
              .read(inventoryProvider.notifier)
              .updateStock(product.id, newStock);
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                error ?? 'Stock updated to $newStock units.',
              ),
              backgroundColor:
                  error == null ? AppColors.success : AppColors.danger,
            ),
          );
        },
        onDelete: () async {
          Navigator.pop(sheetCtx);
          final confirmed = await showDialog<bool>(
            context: context,
            builder: (_) => AlertDialog(
              title: const Text('Delete Product'),
              content: Text(
                  'Delete "${product.name}"? This cannot be undone.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Cancel')),
                TextButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Delete',
                        style: TextStyle(color: AppColors.danger))),
              ],
            ),
          );
          if (confirmed == true && mounted) {
            final error = await ref
                .read(inventoryProvider.notifier)
                .deleteProduct(product.id);
            if (error != null && mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(error)));
            }
          }
        },
      ),
    );
  }

  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _FilterSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(inventoryProvider);
    final user = ref.watch(authProvider).user;
    final isFreeTier = user == null || user.isFreeTier;
    final atFreeLimit =
        isFreeTier && state.products.length >= AppConfig.freeTierProductLimit;
    final filtered = state.filteredProducts;
    final width = MediaQuery.sizeOf(context).width;
    final crossAxisCount = width >= 1024 ? 4 : (width >= 600 ? 3 : 2);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => ref.read(inventoryProvider.notifier).loadProducts(),
        child: CustomScrollView(
          slivers: [
            // Offline banner
            if (state.isOfflineFallback)
              SliverToBoxAdapter(
                child: Container(
                  color: AppColors.warning.withValues(alpha: 0.1),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: const Row(
                    children: [
                      Icon(Icons.cloud_off_rounded,
                          color: AppColors.warning, size: 16),
                      SizedBox(width: 8),
                      Text('Showing cached inventory — offline.',
                          style: TextStyle(
                              color: AppColors.warning, fontSize: 12)),
                    ],
                  ),
                ),
              ),

            // Free tier limit banner
            if (atFreeLimit)
              SliverToBoxAdapter(
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.lock_outline,
                          color: AppColors.warning, size: 16),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Free tier limit reached (50 products). Upgrade to Premium (\$5/mo) for unlimited.',
                          style: TextStyle(
                              color: AppColors.warning, fontSize: 12),
                        ),
                      ),
                      TextButton(
                        onPressed: () =>
                            Navigator.pushNamed(context, '/subscription'),
                        child: const Text('Upgrade'),
                      ),
                    ],
                  ),
                ),
              ),

            // Search + filter row
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        decoration: InputDecoration(
                          hintText: 'Search products, SKU, category...',
                          prefixIcon: const Icon(Icons.search, size: 20),
                          suffixIcon: _searchCtrl.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear, size: 18),
                                  onPressed: () {
                                    _searchCtrl.clear();
                                    ref
                                        .read(inventoryProvider.notifier)
                                        .setSearchQuery('');
                                  },
                                )
                              : null,
                        ),
                        onChanged: (q) => ref
                            .read(inventoryProvider.notifier)
                            .setSearchQuery(q),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.outlined(
                      onPressed: _showFilterSheet,
                      icon: const Icon(Icons.tune_rounded),
                      tooltip: 'Filters',
                    ),
                  ],
                ),
              ),
            ),

            // Collection chips
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 0, 0),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: ['All', 'MEN', 'WOMEN', 'KIDS', 'UNISEX']
                        .map((c) {
                      final selected = state.selectedCollection == c;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(c),
                          selected: selected,
                          selectedColor: AppColors.forestDark,
                          labelStyle: TextStyle(
                            color: selected ? Colors.white : null,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                          onSelected: (_) => ref
                              .read(inventoryProvider.notifier)
                              .setCollection(c),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),

            // Stats row
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              sliver: SliverToBoxAdapter(
                child: Wrap(
                  spacing: 8,
                  children: [
                    _StatChip(
                        '${state.totalProducts} total', AppColors.textSecondaryLight),
                    if (state.lowStockCount > 0)
                      _StatChip(
                          '${state.lowStockCount} low stock', AppColors.warning),
                    if (state.outOfStockCount > 0)
                      _StatChip(
                          '${state.outOfStockCount} out of stock', AppColors.danger),
                  ],
                ),
              ),
            ),

            // Product grid
            if (state.isLoading && state.products.isEmpty)
              const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator()),
              )
            else if (filtered.isEmpty)
              SliverFillRemaining(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.inventory_2_outlined,
                          size: 56, color: AppColors.borderLight),
                      const SizedBox(height: 12),
                      const Text(
                        'No products found.',
                        style: TextStyle(
                            color: AppColors.textSecondaryLight,
                            fontSize: 15),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () => ref
                            .read(inventoryProvider.notifier)
                            .clearFilters(),
                        child: const Text('Clear filters'),
                      ),
                    ],
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.78,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (_, i) => _ProductCard(
                      product: filtered[i],
                      onTap: () => _showProductDetail(filtered[i]),
                    ),
                    childCount: filtered.length,
                  ),
                ),
              ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddProduct,
        backgroundColor: AppColors.forestDark,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Product'),
      ),
    );
  }
}

// ── Product Card ──────────────────────────────────────────────────────────

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.product, required this.onTap});
  final ProductModel product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isOut = product.stock <= 0;
    final isLow = product.stock > 0 && product.stock <= 10;

    return GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: isOut ? 0.72 : 1.0,
        child: Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image / Placeholder
              Expanded(
                child: ClipRRect(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(14)),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ProductImageWidget(
                        image: product.image,
                        category: product.category,
                      ),
                      if (isOut)
                        Container(
                          color: Colors.black38,
                          alignment: Alignment.center,
                          child: const Text(
                            'Out of Stock',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 11),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            ApparelConstants.formatCurrency(product.price),
                            style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                color: AppColors.forestDark),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: isOut
                                ? AppColors.danger.withValues(alpha: 0.1)
                                : isLow
                                    ? AppColors.warning.withValues(alpha: 0.1)
                                    : AppColors.success.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            isOut
                                ? 'Out'
                                : isLow
                                    ? 'Low: ${product.stock}'
                                    : '${product.stock}',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: isOut
                                  ? AppColors.danger
                                  : isLow
                                      ? AppColors.warning
                                      : AppColors.success,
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
      ),
    );
  }
}

// ── Stat Chip ─────────────────────────────────────────────────────────────

class _StatChip extends StatelessWidget {
  const _StatChip(this.label, this.color);
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text(label,
          style: TextStyle(
              fontSize: 11, color: color, fontWeight: FontWeight.w600)),
      backgroundColor: color.withValues(alpha: 0.08),
      side: BorderSide(color: color.withValues(alpha: 0.2)),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      visualDensity: VisualDensity.compact,
    );
  }
}

// ── Product Detail Sheet ──────────────────────────────────────────────────

class _ProductDetailSheet extends StatefulWidget {
  const _ProductDetailSheet({
    required this.product,
    required this.onEdit,
    required this.onAdjustStock,
    required this.onDelete,
  });

  final ProductModel product;
  final VoidCallback onEdit;
  final Future<void> Function(int newStock) onAdjustStock;
  final VoidCallback onDelete;

  @override
  State<_ProductDetailSheet> createState() => _ProductDetailSheetState();
}

class _ProductDetailSheetState extends State<_ProductDetailSheet> {
  late int _draftStock;

  @override
  void initState() {
    super.initState();
    _draftStock = widget.product.stock;
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    return DraggableScrollableSheet(
      initialChildSize: 0.65,
      maxChildSize: 0.9,
      minChildSize: 0.4,
      expand: false,
      builder: (_, scrollCtrl) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: ListView(
            controller: scrollCtrl,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                      color: AppColors.borderLight,
                      borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      product.name,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  IconButton(
                    onPressed: widget.onEdit,
                    icon: const Icon(Icons.edit_outlined),
                    tooltip: 'Edit',
                  ),
                  IconButton(
                    onPressed: widget.onDelete,
                    icon: const Icon(Icons.delete_outline,
                        color: AppColors.danger),
                    tooltip: 'Delete',
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text('SKU: ${product.productId}  •  Collection: ${product.collection}',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondaryLight)),
              const Divider(height: 24),
              _DetailRow('Category', product.category),
              _DetailRow(
                  'Price', ApparelConstants.formatCurrency(product.price)),
              if (product.costPrice > 0)
                _DetailRow('Cost Price',
                    ApparelConstants.formatCurrency(product.costPrice)),
              _DetailRow('Stock', '${product.stock} units'),
              _DetailRow('Status', product.stockStatus),
              if (product.sizes.isNotEmpty)
                _DetailRow('Sizes', product.sizes.join(', ')),
              if (product.colors.length > 1 ||
                  (product.colors.isNotEmpty && product.colors[0] != 'Default'))
                _DetailRow('Colors', product.colors.join(', ')),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.mintSoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.mintBorder),
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Quick Stock Adjust',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: AppColors.forestDark,
                        ),
                      ),
                    ),
                    IconButton.outlined(
                      onPressed: _draftStock > 0
                          ? () => setState(() => _draftStock--)
                          : null,
                      icon: const Icon(Icons.remove_rounded, size: 18),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text(
                        '$_draftStock',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                          color: AppColors.forestDark,
                        ),
                      ),
                    ),
                    IconButton.outlined(
                      onPressed: () => setState(() => _draftStock++),
                      icon: const Icon(Icons.add_rounded, size: 18),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: _draftStock == product.stock
                          ? null
                          : () => widget.onAdjustStock(_draftStock),
                      child: const Text('Save'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: widget.onEdit,
                icon: const Icon(Icons.edit_rounded),
                label: const Text('Edit Full Product'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(
                  fontSize: 13, color: AppColors.textSecondaryLight),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Filter Sheet ──────────────────────────────────────────────────────────

class _FilterSheet extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(inventoryProvider);
    final notifier = ref.read(inventoryProvider.notifier);

    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 20,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Filter Products',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700)),
              const Spacer(),
              TextButton(
                onPressed: () {
                  notifier.clearFilters();
                  Navigator.pop(context);
                },
                child: const Text('Clear All'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('Stock Status',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: ['All', 'In Stock', 'Low Stock', 'Out of Stock']
                .map((f) {
              final sel = state.selectedStockFilter == f;
              return ChoiceChip(
                label: Text(f),
                selected: sel,
                selectedColor: AppColors.forestDark,
                labelStyle: TextStyle(
                    color: sel ? Colors.white : null,
                    fontSize: 12,
                    fontWeight: FontWeight.w600),
                onSelected: (_) => notifier.setStockFilter(f),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          Text('Size',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: ['All', ...ApparelConstants.standardSizes].map((s) {
              final sel = state.selectedSizeFilter == s;
              return ChoiceChip(
                label: Text(s),
                selected: sel,
                selectedColor: AppColors.forestDark,
                labelStyle: TextStyle(
                    color: sel ? Colors.white : null,
                    fontSize: 12,
                    fontWeight: FontWeight.w600),
                onSelected: (_) => notifier.setSizeFilter(s),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Apply Filters'),
            ),
          ),
        ],
      ),
    );
  }
}
