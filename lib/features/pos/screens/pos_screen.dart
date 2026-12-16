import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/apparel_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/barcode_scanner_dialog.dart';
import '../../../core/widgets/product_image_widget.dart';
import '../models/pos_models.dart';
import '../providers/pos_provider.dart';
import 'receipt_screen.dart';

class POSScreen extends ConsumerStatefulWidget {
  const POSScreen({super.key});

  @override
  ConsumerState<POSScreen> createState() => _POSScreenState();
}

class _POSScreenState extends ConsumerState<POSScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(posProvider.notifier).loadPOSData();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _showProductAddSheet(POSProduct product) {
    if (product.stock <= 0) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _ProductAddSheet(product: product),
    );
  }

  void _showCartSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => const _CartPanel(),
    );
  }

  void _showHeldSalesSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => const _HeldSalesSheet(),
    );
  }

  void _showManualGarmentSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const _ManualGarmentSheet(),
    );
  }

  void _showPosAiSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const _PosAiAssistantSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(posProvider);
    final size = MediaQuery.sizeOf(context);
    final isWide = size.width >= 720;

    // Listen for errors
    ref.listen<POSState>(posProvider, (prev, next) {
      if (next.error != null && next.error != prev?.error) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(next.error!),
              backgroundColor: AppColors.danger),
        );
      }
    });

    if (isWide) {
      return Scaffold(
        body: Row(
          children: [
            Expanded(
              flex: 6,
              child: _ProductsPanel(
                onProductTap: _showProductAddSheet,
                onHeldTap: _showHeldSalesSheet,
                onManualTap: _showManualGarmentSheet,
                onAiTap: _showPosAiSheet,
              ),
            ),
            const VerticalDivider(width: 1),
            SizedBox(
              width: (size.width * 0.36).clamp(320.0, 440.0),
              child: const _CartPanel(isModal: false),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: _ProductsPanel(
        onProductTap: _showProductAddSheet,
        onHeldTap: _showHeldSalesSheet,
        onManualTap: _showManualGarmentSheet,
        onAiTap: _showPosAiSheet,
      ),
      floatingActionButton: state.cart.isNotEmpty
          ? FloatingActionButton.extended(
              onPressed: _showCartSheet,
              backgroundColor: AppColors.forestDark,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.shopping_cart_rounded),
              label: Text(
                'Cart (${state.totalItemsCount})  •  ${ApparelConstants.formatCurrency(state.grandTotal)}',
              ),
            )
          : null,
      bottomNavigationBar: state.heldSales.isNotEmpty
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: OutlinedButton.icon(
                  onPressed: _showHeldSalesSheet,
                  icon: const Icon(Icons.pause_circle_outline_rounded),
                  label: Text('${state.heldSales.length} Held Sale(s)'),
                ),
              ),
            )
          : null,
    );
  }
}

// ── Products Panel ────────────────────────────────────────────────────────

class _ProductsPanel extends ConsumerStatefulWidget {
  const _ProductsPanel({
    required this.onProductTap,
    required this.onHeldTap,
    required this.onManualTap,
    required this.onAiTap,
  });
  final void Function(POSProduct) onProductTap;
  final VoidCallback onHeldTap;
  final VoidCallback onManualTap;
  final VoidCallback onAiTap;

  @override
  ConsumerState<_ProductsPanel> createState() => _ProductsPanelState();
}

class _ProductsPanelState extends ConsumerState<_ProductsPanel> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _scanBarcode() async {
    final code = await BarcodeScannerScreen.scan(
      context,
      title: 'Scan Product Barcode / SKU',
    );
    if (!mounted || code == null || code.isEmpty) return;

    final product = ref.read(posProvider.notifier).findByBarcodeOrSku(code);
    if (product == null) {
      _searchCtrl.text = code;
      ref.read(posProvider.notifier).setSearchQuery(code);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No exact SKU match for "$code". Filtered list.'),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    if (product.stock <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('"${product.name}" is out of stock.'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    widget.onProductTap(product);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(posProvider);
    final categories = ['All', ...{...state.products.map((p) => p.category)}];
    final width = MediaQuery.sizeOf(context).width;
    final crossCount = width >= 1100 ? 3 : (width >= 600 ? 2 : 2);

    return RefreshIndicator(
      onRefresh: () => ref.read(posProvider.notifier).loadPOSData(),
      child: CustomScrollView(
        slivers: [
          // Boutique Retail Terminal Header
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.forestDark,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.storefront_rounded,
                            size: 13, color: Color(0xFF6EE7B7)),
                        SizedBox(width: 5),
                        Text(
                          'COUNTER 1',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.auto_awesome_rounded,
                        size: 15, color: AppColors.forestDark),
                    label: const Text('AI Assistant',
                        style: TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w700)),
                    onPressed: widget.onAiTap,
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.add_box_outlined,
                        size: 15, color: AppColors.forestDark),
                    label: const Text('Manual Garment',
                        style: TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w700)),
                    onPressed: widget.onManualTap,
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
            sliver: SliverToBoxAdapter(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      decoration: InputDecoration(
                        hintText: 'Search products or SKU...',
                        prefixIcon: const Icon(Icons.search, size: 20),
                        suffixIcon: _searchCtrl.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 18),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  ref
                                      .read(posProvider.notifier)
                                      .setSearchQuery('');
                                },
                              )
                            : null,
                      ),
                      onChanged: (q) =>
                          ref.read(posProvider.notifier).setSearchQuery(q),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    onPressed: _scanBarcode,
                    icon: const Icon(Icons.qr_code_scanner_rounded),
                    tooltip: 'Scan Barcode / SKU',
                  ),
                  if (width >= 720 && state.heldSales.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    ActionChip(
                      avatar: const Icon(Icons.pause_circle_outline_rounded,
                          size: 16),
                      label: Text('Held (${state.heldSales.length})'),
                      onPressed: widget.onHeldTap,
                    ),
                  ],
                  if (state.queuedDrafts.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    ActionChip(
                      label: Text('Sync ${state.queuedDrafts.length} Offline'),
                      backgroundColor: AppColors.warning.withValues(alpha: 0.12),
                      labelStyle: const TextStyle(
                          color: AppColors.warning,
                          fontSize: 11,
                          fontWeight: FontWeight.w700),
                      avatar: const Icon(Icons.sync_rounded,
                          size: 14, color: AppColors.warning),
                      onPressed: () async {
                        final synced = await ref
                            .read(posProvider.notifier)
                            .syncQueuedDrafts();
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(synced > 0
                                ? 'Synced $synced offline sale(s).'
                                : 'Still offline — drafts stay safely queued.'),
                            backgroundColor: synced > 0
                                ? AppColors.success
                                : AppColors.warning,
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),

          // Category chips
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 0, 0),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: categories.map((c) {
                    final sel = state.selectedCategory == c;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(c),
                        selected: sel,
                        selectedColor: AppColors.forestDark,
                        labelStyle: TextStyle(
                            color: sel ? Colors.white : null,
                            fontSize: 12,
                            fontWeight: FontWeight.w600),
                        onSelected: (_) =>
                            ref.read(posProvider.notifier).setCategory(c),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ),

          if (state.isLoading && state.products.isEmpty)
            const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator()))
          else if (state.filteredProducts.isEmpty)
            const SliverFillRemaining(
              child: Center(
                child: Text('No products found.',
                    style: TextStyle(color: AppColors.textSecondaryLight)),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 100),
              sliver: SliverGrid(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossCount,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 0.82,
                ),
                delegate: SliverChildBuilderDelegate(
                  (_, i) {
                    final p = state.filteredProducts[i];
                    return _POSProductCard(
                      product: p,
                      onTap: () => widget.onProductTap(p),
                    );
                  },
                  childCount: state.filteredProducts.length,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ── POS Product Card ──────────────────────────────────────────────────────

class _POSProductCard extends StatelessWidget {
  const _POSProductCard({required this.product, required this.onTap});
  final POSProduct product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isOut = product.stock <= 0;
    return GestureDetector(
      onTap: isOut ? null : onTap,
      child: Opacity(
        opacity: isOut ? 0.55 : 1.0,
        child: Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
                        showCategoryLabel: false,
                      ),
                      if (isOut)
                        Container(
                          color: Colors.black38,
                          alignment: Alignment.center,
                          child: const Text('Out of Stock',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11)),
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
                    Text(product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 11)),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            ApparelConstants.formatCurrency(product.price),
                            style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                                color: AppColors.forestDark),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5, vertical: 2),
                          decoration: BoxDecoration(
                            color: isOut
                                ? AppColors.danger.withValues(alpha: 0.1)
                                : AppColors.success.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            isOut ? 'Out' : '${product.stock}',
                            style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: isOut
                                    ? AppColors.danger
                                    : AppColors.success),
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

// ── Product Add Sheet ─────────────────────────────────────────────────────

class _ProductAddSheet extends ConsumerStatefulWidget {
  const _ProductAddSheet({required this.product});
  final POSProduct product;

  @override
  ConsumerState<_ProductAddSheet> createState() => _ProductAddSheetState();
}

class _ProductAddSheetState extends ConsumerState<_ProductAddSheet> {
  late String _selectedSize;
  late String _selectedColor;
  int _qty = 1;

  @override
  void initState() {
    super.initState();
    _selectedSize = widget.product.sizes.isNotEmpty
        ? widget.product.sizes.first
        : 'M';
    _selectedColor = widget.product.colors.isNotEmpty
        ? widget.product.colors.first
        : 'Default';
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.name,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    Text(
                      ApparelConstants.formatCurrency(p.price),
                      style: const TextStyle(
                          color: AppColors.forestDark,
                          fontWeight: FontWeight.w700,
                          fontSize: 16),
                    ),
                  ],
                ),
              ),
              Text('${p.stock} in stock',
                  style: const TextStyle(
                      color: AppColors.textSecondaryLight, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 16),

          if (p.sizes.isNotEmpty) ...[
            const Text('Size',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: p.sizes.map((s) {
                final sel = _selectedSize == s;
                return ChoiceChip(
                  label: Text(s),
                  selected: sel,
                  selectedColor: AppColors.forestDark,
                  labelStyle: TextStyle(
                      color: sel ? Colors.white : null, fontWeight: FontWeight.w600),
                  onSelected: (_) => setState(() => _selectedSize = s),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
          ],

          if (p.colors.isNotEmpty && p.colors.first != 'Default') ...[
            const Text('Color',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: p.colors.map((c) {
                final sel = _selectedColor == c;
                return ChoiceChip(
                  label: Text(c),
                  selected: sel,
                  selectedColor: AppColors.forestDark,
                  labelStyle: TextStyle(
                      color: sel ? Colors.white : null, fontWeight: FontWeight.w600),
                  onSelected: (_) => setState(() => _selectedColor = c),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
          ],

          const Text('Quantity',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
          const SizedBox(height: 8),
          Row(
            children: [
              IconButton.outlined(
                onPressed: _qty > 1 ? () => setState(() => _qty--) : null,
                icon: const Icon(Icons.remove_rounded),
              ),
              const SizedBox(width: 16),
              Text('$_qty',
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(width: 16),
              IconButton.outlined(
                onPressed: _qty < p.stock
                    ? () => setState(() => _qty++)
                    : null,
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          const SizedBox(height: 20),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                final error = ref.read(posProvider.notifier).addToCart(
                      p,
                      size: _selectedSize,
                      color: _selectedColor,
                      qty: _qty,
                    );
                Navigator.pop(context);
                if (error != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        content: Text(error),
                        backgroundColor: AppColors.danger),
                  );
                }
              },
              icon: const Icon(Icons.add_shopping_cart_rounded),
              label: Text(
                  'Add to Cart — ${ApparelConstants.formatCurrency(p.price * _qty)}'),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Cart Panel ────────────────────────────────────────────────────────────

class _CartPanel extends ConsumerWidget {
  const _CartPanel({this.isModal = true});

  final bool isModal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(posProvider);
    final notifier = ref.read(posProvider.notifier);

    Widget buildBody(ScrollController? scrollCtrl) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          children: [
            if (isModal) ...[
              const SizedBox(height: 8),
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                      color: AppColors.borderLight,
                      borderRadius: BorderRadius.circular(2)),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Text('Cart',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(width: 8),
                if (state.cart.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                        color: AppColors.forestDark,
                        borderRadius: BorderRadius.circular(10)),
                    child: Text('${state.totalItemsCount}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 12)),
                  ),
                const Spacer(),
                if (state.cart.isNotEmpty)
                  TextButton(
                    onPressed: () {
                      notifier.clearCart();
                      if (isModal && Navigator.canPop(context)) {
                        Navigator.pop(context);
                      }
                    },
                    child: const Text('Clear',
                        style: TextStyle(color: AppColors.danger)),
                  ),
              ],
            ),
            if (state.cart.isEmpty)
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.shopping_cart_outlined,
                          size: 56, color: AppColors.borderLight),
                      const SizedBox(height: 12),
                      const Text('Cart is empty',
                          style: TextStyle(
                              color: AppColors.textSecondaryLight)),
                    ],
                  ),
                ),
              )
            else ...[
              Expanded(
                child: ListView.separated(
                  controller: scrollCtrl,
                  itemCount: state.cart.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final item = state.cart[i];
                    return _CartItemRow(item: item);
                  },
                ),
              ),
              const Divider(height: 1),
              _CustomerRow(),
              _DiscountTaxRow(),
              _PaymentMethodSection(),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  children: [
                    _TotalRow('Subtotal',
                        ApparelConstants.formatCurrency(state.subtotal)),
                    if (state.discountAmount > 0)
                      _TotalRow(
                        'Discount',
                        '- ${ApparelConstants.formatCurrency(state.discountAmount)}',
                        valueColor: AppColors.success,
                      ),
                    if (state.taxAmount > 0)
                      _TotalRow(
                        'Tax (${state.taxRate.toInt()}%)',
                        '+ ${ApparelConstants.formatCurrency(state.taxAmount)}',
                      ),
                    const Divider(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total',
                            style: TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 16)),
                        Text(
                          ApparelConstants.formatCurrency(state.grandTotal),
                          style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 18,
                              color: AppColors.forestDark),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: state.isProcessing
                          ? null
                          : () async {
                              final err = await ref
                                  .read(posProvider.notifier)
                                  .holdCurrentSale();
                              if (!context.mounted) return;
                              if (err != null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(err)));
                              } else if (isModal &&
                                  Navigator.canPop(context)) {
                                Navigator.pop(context);
                              }
                            },
                      icon: const Icon(Icons.pause_rounded, size: 18),
                      label: const Text('Hold'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: state.isProcessing
                          ? null
                          : () async {
                              final receipt = await ref
                                  .read(posProvider.notifier)
                                  .checkout();
                              if (!context.mounted || receipt == null) return;
                              if (isModal && Navigator.canPop(context)) {
                                Navigator.pop(context);
                              }
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      ReceiptScreen(receipt: receipt),
                                ),
                              );
                            },
                      icon: state.isProcessing
                          ? const SizedBox(
                              height: 16,
                              width: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.check_circle_rounded, size: 18),
                      label: Text(
                          'Complete Sale (${ApparelConstants.formatCurrency(state.grandTotal)})'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ],
        ),
      );
    }

    if (!isModal) {
      return buildBody(null);
    }

    return DraggableScrollableSheet(
      initialChildSize: 0.92,
      maxChildSize: 1.0,
      minChildSize: 0.5,
      expand: false,
      builder: (_, scrollCtrl) => buildBody(scrollCtrl),
    );
  }
}

class _CartItemRow extends ConsumerWidget {
  const _CartItemRow({required this.item});
  final CartItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(posProvider.notifier);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 13),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                Text(
                  '${item.size} · ${item.color}',
                  style: const TextStyle(
                      fontSize: 11, color: AppColors.textSecondaryLight),
                ),
                Text(
                  ApparelConstants.formatCurrency(item.lineTotal),
                  style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: AppColors.forestDark),
                ),
              ],
            ),
          ),
          Row(
            children: [
              IconButton(
                onPressed: () =>
                    notifier.updateCartQty(item.cartId, -1),
                icon: const Icon(Icons.remove_circle_outline, size: 20),
                visualDensity: VisualDensity.compact,
              ),
              Text('${item.qty}',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              IconButton(
                onPressed: () =>
                    notifier.updateCartQty(item.cartId, 1),
                icon: const Icon(Icons.add_circle_outline, size: 20),
                visualDensity: VisualDensity.compact,
              ),
              IconButton(
                onPressed: () => notifier.removeFromCart(item.cartId),
                icon: const Icon(Icons.close_rounded,
                    size: 18, color: AppColors.danger),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CustomerRow extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final customer = ref.watch(posProvider).selectedCustomer;
    final notifier = ref.read(posProvider.notifier);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          const Icon(Icons.person_outline,
              size: 18, color: AppColors.textSecondaryLight),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              customer?.name ?? 'Walk-in Customer',
              style: TextStyle(
                fontWeight:
                    customer != null ? FontWeight.w600 : FontWeight.normal,
                fontSize: 13,
                color: customer != null
                    ? null
                    : AppColors.textSecondaryLight,
              ),
            ),
          ),
          TextButton(
            onPressed: () => _showCustomerSearch(context, notifier),
            child: Text(customer != null ? 'Change' : 'Add Customer',
                style: const TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }

  void _showCustomerSearch(BuildContext context, POSNotifier notifier) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _CustomerSearchSheet(notifier: notifier),
    );
  }
}

class _CustomerSearchSheet extends ConsumerStatefulWidget {
  const _CustomerSearchSheet({required this.notifier});
  final POSNotifier notifier;

  @override
  ConsumerState<_CustomerSearchSheet> createState() =>
      _CustomerSearchSheetState();
}

class _CustomerSearchSheetState
    extends ConsumerState<_CustomerSearchSheet> {
  final _searchCtrl = TextEditingController();
  final _newNameCtrl = TextEditingController();
  final _newPhoneCtrl = TextEditingController();
  bool _showNewForm = false;
  bool _isCreating = false;
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    _newNameCtrl.dispose();
    _newPhoneCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final customers = ref.watch(posProvider).customers;
    final filtered = customers
        .where((c) =>
            _query.isEmpty ||
            c.name.toLowerCase().contains(_query.toLowerCase()) ||
            c.phone.contains(_query))
        .toList();

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Select Customer',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          TextField(
            controller: _searchCtrl,
            decoration: const InputDecoration(
              hintText: 'Search by name or phone...',
              prefixIcon: Icon(Icons.search, size: 20),
            ),
            onChanged: (q) => setState(() => _query = q),
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 200),
            child: filtered.isEmpty
                ? const Center(
                    child: Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('No customers found.',
                        style: TextStyle(
                            color: AppColors.textSecondaryLight)),
                  ))
                : ListView.builder(
                    shrinkWrap: true,
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final c = filtered[i];
                      return ListTile(
                        leading: CircleAvatar(
                          radius: 16,
                          backgroundColor:
                              AppColors.forestMuted.withValues(alpha: 0.15),
                          child: Text(c.name[0].toUpperCase(),
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.forestMuted)),
                        ),
                        title: Text(c.name,
                            style: const TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 13)),
                        subtitle: c.phone.isNotEmpty ? Text(c.phone) : null,
                        onTap: () {
                          widget.notifier.setCustomer(c);
                          Navigator.pop(context);
                        },
                      );
                    },
                  ),
          ),
          const Divider(),
          if (!_showNewForm)
            TextButton.icon(
              onPressed: () => setState(() => _showNewForm = true),
              icon: const Icon(Icons.add_rounded),
              label: const Text('New Customer'),
            )
          else ...[
            TextField(
              controller: _newNameCtrl,
              decoration: const InputDecoration(labelText: 'Name *'),
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _newPhoneCtrl,
              decoration: const InputDecoration(labelText: 'Phone'),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isCreating
                    ? null
                    : () async {
                        if (_newNameCtrl.text.trim().isEmpty) return;
                        setState(() => _isCreating = true);
                        final err =
                            await widget.notifier.createQuickCustomer(
                          name: _newNameCtrl.text.trim(),
                          phone: _newPhoneCtrl.text.trim(),
                        );
                        if (!mounted) return;
                        setState(() => _isCreating = false);
                        if (!context.mounted) return;
                        if (err == null) {
                          Navigator.pop(context);
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(err)));
                        }
                      },
                child: const Text('Create & Select'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DiscountTaxRow extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(posProvider);
    final notifier = ref.read(posProvider.notifier);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => _showDiscountSheet(context, notifier, state),
              icon: const Icon(Icons.discount_outlined, size: 16),
              label: Text(
                state.discountValue > 0
                    ? 'Discount: ${state.discountType == 'percentage' ? '${state.discountValue.toInt()}%' : ApparelConstants.formatCurrency(state.discountValue)}'
                    : 'Add Discount',
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: DropdownButtonFormField<double>(
              initialValue: state.taxRate,
              decoration: const InputDecoration(
                  labelText: 'Tax', contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
              items: [0.0, 5.0, 16.0, 18.0]
                  .map((t) => DropdownMenuItem(
                      value: t,
                      child: Text('${t.toInt()}%',
                          style: const TextStyle(fontSize: 12))))
                  .toList(),
              onChanged: (v) =>
                  notifier.setTaxRate(v ?? 0),
            ),
          ),
        ],
      ),
    );
  }

  void _showDiscountSheet(
      BuildContext context, POSNotifier notifier, POSState state) {
    final valueCtrl = TextEditingController(
        text: state.discountValue > 0
            ? state.discountValue.toStringAsFixed(0)
            : '');
    String type = state.discountType;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setMState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.viewInsetsOf(ctx).bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Add Discount',
                  style: Theme.of(ctx)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: const Text('Flat (Rs.)'),
                      selected: type == 'flat',
                      onSelected: (_) => setMState(() => type = 'flat'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ChoiceChip(
                      label: const Text('Percentage (%)'),
                      selected: type == 'percentage',
                      onSelected: (_) =>
                          setMState(() => type = 'percentage'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: valueCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: type == 'flat' ? 'Amount (Rs.)' : 'Percentage',
                  suffixText: type == 'flat' ? 'Rs.' : '%',
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        notifier.setDiscount('flat', 0);
                        Navigator.pop(ctx);
                      },
                      child: const Text('Remove'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        final val = double.tryParse(valueCtrl.text) ?? 0;
                        notifier.setDiscount(type, val);
                        Navigator.pop(ctx);
                      },
                      child: const Text('Apply'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow(this.label, this.value, {this.valueColor});
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(
                  color: AppColors.textSecondaryLight, fontSize: 13)),
          Text(value,
              style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: valueColor)),
        ],
      ),
    );
  }
}

// ── Held Sales Sheet ──────────────────────────────────────────────────────

class _HeldSalesSheet extends ConsumerWidget {
  const _HeldSalesSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final heldSales = ref.watch(posProvider).heldSales;
    final notifier = ref.read(posProvider.notifier);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Held Sales',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          if (heldSales.isEmpty)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text('No held sales.',
                  style:
                      TextStyle(color: AppColors.textSecondaryLight)),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 320),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: heldSales.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (_, i) {
                  final h = heldSales[i];
                  return ListTile(
                    title: Text(h.customerName,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(
                        '${h.items.length} items  •  ${ApparelConstants.formatCurrency(h.subtotal)}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton(
                          onPressed: () async {
                            await notifier.resumeHeldSale(h);
                            if (context.mounted) Navigator.pop(context);
                          },
                          child: const Text('Resume'),
                        ),
                        IconButton(
                          onPressed: () => notifier.deleteHeldSale(h.id),
                          icon: const Icon(Icons.delete_outline,
                              color: AppColors.danger, size: 18),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _PaymentMethodSection extends ConsumerStatefulWidget {
  @override
  ConsumerState<_PaymentMethodSection> createState() =>
      _PaymentMethodSectionState();
}

class _PaymentMethodSectionState extends ConsumerState<_PaymentMethodSection> {
  final _mobileCtrl = TextEditingController();
  final _trxCtrl = TextEditingController();
  final _cashCtrl = TextEditingController();
  final _cardRefCtrl = TextEditingController();

  @override
  void dispose() {
    _mobileCtrl.dispose();
    _trxCtrl.dispose();
    _cashCtrl.dispose();
    _cardRefCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(posProvider);
    final notifier = ref.read(posProvider.notifier);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['Cash', 'Card/Raast', 'Easypaisa'].map((method) {
                final selected = state.paymentMethod == method;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(method),
                    selected: selected,
                    selectedColor: AppColors.forestDark,
                    labelStyle: TextStyle(
                      color: (selected ? Colors.white : (Theme.of(context).brightness == Brightness.dark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight)),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                    onSelected: (_) => notifier.setPaymentMethod(method),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 6),
          if (state.paymentMethod == 'Easypaisa')
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _mobileCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Sender Mobile #',
                      hintText: '0300...',
                      isDense: true,
                    ),
                    onChanged: (v) => notifier.setEasypaisaDetails(mobile: v),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _trxCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Easypaisa Trx ID',
                      isDense: true,
                    ),
                    onChanged: (v) => notifier.setEasypaisaDetails(trxId: v),
                  ),
                ),
              ],
            )
          else if (state.paymentMethod == 'Cash')
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _cashCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Cash Tendered (Rs.)',
                      isDense: true,
                    ),
                    onChanged: (v) =>
                        notifier.setCashTendered(double.tryParse(v) ?? 0),
                  ),
                ),
                if (state.changeDue > 0) ...[
                  const SizedBox(width: 10),
                  Text(
                    'Change: ${ApparelConstants.formatCurrency(state.changeDue)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                      color: AppColors.success,
                    ),
                  ),
                ],
              ],
            )
          else
            TextField(
              controller: _cardRefCtrl,
              decoration: const InputDecoration(
                labelText: 'Card / Raast Ref # (optional)',
                isDense: true,
              ),
              onChanged: notifier.setCardReference,
            ),
        ],
      ),
    );
  }
}

class _ManualGarmentSheet extends ConsumerStatefulWidget {
  const _ManualGarmentSheet();

  @override
  ConsumerState<_ManualGarmentSheet> createState() =>
      _ManualGarmentSheetState();
}

class _ManualGarmentSheetState extends ConsumerState<_ManualGarmentSheet> {
  final _nameCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController(text: '1');
  String _category = 'Custom Garment';
  String _size = 'Standard';
  bool _saveToInventory = false;
  bool _submitting = false;

  static const _presets = [
    ('Suit Alteration / Fitting', 'Alteration & Tailoring', 350.0),
    ('Pico / Interlock', 'Alteration & Tailoring', 150.0),
    ('Unlisted Lawn Kurti', 'Kurtis', 1850.0),
    ('Unlisted Lawn 3-Piece', 'Unstitched', 3200.0),
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    _qtyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 18,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Add Manual Garment / Service',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _presets.map((p) {
                return ActionChip(
                  label: Text('${p.$1} (${p.$3.toInt()})',
                      style: const TextStyle(fontSize: 11)),
                  onPressed: () {
                    setState(() {
                      _nameCtrl.text = p.$1;
                      _category = p.$2;
                      _priceCtrl.text = p.$3.toStringAsFixed(0);
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Item Name *'),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _priceCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'Price (PKR) *', prefixText: 'Rs. '),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _qtyCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Qty'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _size,
              decoration: const InputDecoration(labelText: 'Size'),
              items: ['Standard', 'Free Size', 'S', 'M', 'L', 'XL']
                  .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                  .toList(),
              onChanged: (v) => setState(() => _size = v ?? 'Standard'),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Also save to Store Inventory',
                  style: TextStyle(fontSize: 13)),
              value: _saveToInventory,
              onChanged: (v) => setState(() => _saveToInventory = v ?? false),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _submitting
                    ? null
                    : () async {
                        final name = _nameCtrl.text.trim();
                        final price = double.tryParse(_priceCtrl.text) ?? 0;
                        final qty = int.tryParse(_qtyCtrl.text) ?? 1;
                        if (name.isEmpty || price <= 0) return;
                        setState(() => _submitting = true);
                        final err = await ref
                            .read(posProvider.notifier)
                            .addManualGarment(
                              name: name,
                              category: _category,
                              price: price,
                              qty: qty,
                              size: _size,
                              saveToInventory: _saveToInventory,
                            );
                        if (!context.mounted) return;
                        setState(() => _submitting = false);
                        if (err != null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(err)));
                        } else {
                          Navigator.pop(context);
                        }
                      },
                child: const Text('Add to Cart'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PosAiAssistantSheet extends ConsumerStatefulWidget {
  const _PosAiAssistantSheet();

  @override
  ConsumerState<_PosAiAssistantSheet> createState() =>
      _PosAiAssistantSheetState();
}

class _PosAiAssistantSheetState extends ConsumerState<_PosAiAssistantSheet> {
  final _cmdCtrl = TextEditingController();
  String _reply =
      'Ask me to suggest add-on items for the cart, find garments, or check stock.';
  List<POSProduct> _recs = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadRecs();
  }

  @override
  void dispose() {
    _cmdCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadRecs() async {
    final recs = await ref.read(posProvider.notifier).fetchAiRecommendations();
    if (mounted) setState(() => _recs = recs);
  }

  Future<void> _runCommand() async {
    final cmd = _cmdCtrl.text.trim();
    if (cmd.isEmpty) return;
    _cmdCtrl.clear();
    setState(() => _loading = true);
    try {
      final res = await ref.read(posProvider.notifier).runPosAiAction(cmd);
      if (mounted) {
        setState(() {
          _reply = (res['reply'] ?? res['message'] ?? 'Done.').toString();
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _reply = 'AI POS request failed: $e';
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 18,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome_rounded,
                  color: AppColors.forestDark),
              const SizedBox(width: 8),
              Text('AI POS Assistant',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.mintSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : Text(_reply, style: const TextStyle(fontSize: 13)),
          ),
          if (_recs.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text('Smart Upsell Suggestions',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
            const SizedBox(height: 6),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: _recs.map((p) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ActionChip(
                      label: Text(
                          '+ ${p.name} (${ApparelConstants.formatCurrency(p.price)})',
                          style: const TextStyle(fontSize: 11)),
                      onPressed: () {
                        ref.read(posProvider.notifier).addToCart(
                              p,
                              size: p.sizes.first,
                              color: p.colors.first,
                            );
                        Navigator.pop(context);
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _cmdCtrl,
                  decoration: const InputDecoration(
                    hintText: 'e.g. Find embroidered kurtis under 3000',
                    isDense: true,
                  ),
                  onSubmitted: (_) => _runCommand(),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: _runCommand,
                icon: const Icon(Icons.send_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
