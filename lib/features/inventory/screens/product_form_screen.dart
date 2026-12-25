import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/apparel_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../main.dart' show rootScaffoldMessengerKey;
import '../../../core/widgets/barcode_scanner_dialog.dart';
import '../../../core/widgets/product_image_widget.dart';
import '../models/product_model.dart';
import '../providers/inventory_provider.dart';

class ProductFormScreen extends ConsumerStatefulWidget {
  const ProductFormScreen({super.key, this.existingProduct});

  final ProductModel? existingProduct;

  @override
  ConsumerState<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends ConsumerState<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _productIdCtrl;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _costPriceCtrl;
  late final TextEditingController _stockCtrl;
  late final TextEditingController _urlCtrl;

  static const int _maxPhotos = 20;
  List<String> _images = [];
  String _selectedCollection = 'UNISEX';
  String _selectedCategory = 'T-Shirts';
  List<String> _selectedSizes = ['S', 'M', 'L', 'XL'];
  List<String> _selectedColors = ['Black', 'White'];
  bool _isLoading = false;

  bool get _isEditing => widget.existingProduct != null;

  @override
  void initState() {
    super.initState();
    final p = widget.existingProduct;
    _productIdCtrl = TextEditingController(text: p?.productId ?? '');
    _nameCtrl = TextEditingController(text: p?.name ?? '');
    _priceCtrl = TextEditingController(
        text: p != null && p.price > 0 ? p.price.toStringAsFixed(0) : '');
    _costPriceCtrl = TextEditingController(
        text: p != null && p.costPrice > 0
            ? p.costPrice.toStringAsFixed(0)
            : '');
    _stockCtrl = TextEditingController(
        text: p != null ? p.stock.toString() : '0');
    _urlCtrl = TextEditingController();
    _images = List<String>.from(p?.galleryImages ?? const []);

    if (p != null) {
      _selectedCollection = p.collection;
      _selectedCategory = p.category;
      _selectedSizes = List<String>.from(p.sizes);
      _selectedColors = p.colors.where((c) => c != 'Default').toList();
      if (_selectedColors.isEmpty) _selectedColors = ['Black'];
    }
  }

  @override
  void dispose() {
    _productIdCtrl.dispose();
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    _costPriceCtrl.dispose();
    _stockCtrl.dispose();
    _urlCtrl.dispose();
    super.dispose();
  }

  List<String> get _categoryOptions {
    final base = ApparelConstants.categoriesForCollection(_selectedCollection);
    if (_selectedCategory.isNotEmpty && !base.contains(_selectedCategory)) {
      return [_selectedCategory, ...base];
    }
    return base;
  }

  Future<String> _encodeXFile(XFile file) async {
    final bytes = await file.readAsBytes();
    final mime =
        file.name.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg';
    return 'data:$mime;base64,${base64Encode(bytes)}';
  }

  void _showLimitSnackBar([String? customMsg]) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
            customMsg ?? 'Maximum $_maxPhotos photos allowed per product.'),
        backgroundColor: AppColors.warning,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _pickFromCamera() async {
    if (_images.length >= _maxPhotos) {
      _showLimitSnackBar();
      return;
    }
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 78,
      );
      if (picked == null) return;
      final dataUri = await _encodeXFile(picked);
      if (mounted) {
        setState(() => _images.add(dataUri));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not pick image: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  Future<void> _pickMultiFromGallery() async {
    final remaining = _maxPhotos - _images.length;
    if (remaining <= 0) {
      _showLimitSnackBar();
      return;
    }
    try {
      final picker = ImagePicker();
      final pickedList = await picker.pickMultiImage(
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 78,
      );
      if (pickedList.isEmpty) return;

      final accepted = pickedList.take(remaining).toList();
      final encoded = <String>[];
      for (final file in accepted) {
        encoded.add(await _encodeXFile(file));
      }
      if (!mounted) return;
      setState(() => _images.addAll(encoded));
      if (pickedList.length > remaining) {
        _showLimitSnackBar(
          'Maximum $_maxPhotos photos allowed per product. ${pickedList.length - remaining} extra photo(s) skipped.',
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not pick images: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  void _addImageUrl() {
    final url = _urlCtrl.text.trim();
    if (url.isEmpty) return;
    if (_images.length >= _maxPhotos) {
      _showLimitSnackBar();
      return;
    }
    setState(() {
      _images.add(url);
      _urlCtrl.clear();
    });
  }

  void _setAsCover(int index) {
    if (index <= 0 || index >= _images.length) return;
    setState(() {
      final chosen = _images.removeAt(index);
      _images.insert(0, chosen);
    });
  }

  void _removePhoto(int index) {
    if (index < 0 || index >= _images.length) return;
    setState(() => _images.removeAt(index));
  }

  Future<void> _scanSku() async {
    final code = await BarcodeScannerScreen.scan(
      context,
      title: 'Scan Product SKU / Barcode',
    );
    if (code != null && code.isNotEmpty && mounted) {
      setState(() => _productIdCtrl.text = code);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    final sizes = _selectedSizes.isNotEmpty ? _selectedSizes : ['M'];
    final colors = _selectedColors.isNotEmpty ? _selectedColors : ['Default'];

    final variants = [
      ProductVariant(name: 'Size', values: sizes.join(', ')),
      ProductVariant(name: 'Color', values: colors.join(', ')),
      ProductVariant(name: 'Collection', values: _selectedCollection),
    ];

    String? error;
    if (_isEditing) {
      error = await ref.read(inventoryProvider.notifier).updateProduct(
            id: widget.existingProduct!.id,
            productId: _productIdCtrl.text.trim(),
            name: _nameCtrl.text.trim(),
            category: _selectedCategory,
            price: double.tryParse(_priceCtrl.text) ?? 0,
            costPrice: double.tryParse(_costPriceCtrl.text) ?? 0,
            stock: int.tryParse(_stockCtrl.text) ?? 0,
            image: _images.isNotEmpty ? _images.first : '',
            images: _images,
            variants: variants,
          );
    } else {
      error = await ref.read(inventoryProvider.notifier).createProduct(
            productId: _productIdCtrl.text.trim(),
            name: _nameCtrl.text.trim(),
            category: _selectedCategory,
            price: double.tryParse(_priceCtrl.text) ?? 0,
            costPrice: double.tryParse(_costPriceCtrl.text) ?? 0,
            stock: int.tryParse(_stockCtrl.text) ?? 0,
            image: _images.isNotEmpty ? _images.first : null,
            images: _images,
            variants: variants,
          );
    }

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: AppColors.danger),
      );
    } else {
      final warning = ref.read(inventoryProvider).lastWarning;
      Navigator.pop(context, 'saved');
      if (warning != null && warning.isNotEmpty) {
        rootScaffoldMessengerKey.currentState?.showSnackBar(
          SnackBar(
            content: Text('Warning: $warning'),
            backgroundColor: AppColors.warning,
            duration: const Duration(seconds: 7),
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        rootScaffoldMessengerKey.currentState?.showSnackBar(
          SnackBar(
            content: Text(_isEditing
                ? 'Product updated successfully.'
                : 'Product added successfully.'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Product' : 'New Product'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton(
              onPressed: _isLoading ? null : _save,
              child: _isLoading
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Save',
                      style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Product ID / SKU
              TextFormField(
                controller: _productIdCtrl,
                decoration: InputDecoration(
                  labelText: 'Product ID / SKU (optional)',
                  hintText: 'Auto-generated if empty',
                  prefixIcon: const Icon(Icons.qr_code_rounded),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.qr_code_scanner_rounded),
                    tooltip: 'Scan Barcode',
                    onPressed: _scanSku,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Product Name
              TextFormField(
                controller: _nameCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Product Name *',
                  prefixIcon: Icon(Icons.checkroom_outlined),
                ),
                validator: (v) {
                  if (v == null || v.trim().length < 2) {
                    return 'Product name must be at least 2 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Collection selector
              _SectionLabel('Collection'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: ['MEN', 'WOMEN', 'KIDS', 'UNISEX'].map((c) {
                  final sel = _selectedCollection == c;
                  return ChoiceChip(
                    label: Text(c),
                    selected: sel,
                    selectedColor: AppColors.forestDark,
                    labelStyle: TextStyle(
                        color: sel ? Colors.white : null,
                        fontSize: 12,
                        fontWeight: FontWeight.w600),
                    onSelected: (_) {
                      setState(() {
                        _selectedCollection = c;
                        final cats = ApparelConstants.categoriesForCollection(c);
                        if (!cats.contains(_selectedCategory)) {
                          _selectedCategory = cats.first;
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // Category
              DropdownButtonFormField<String>(
                initialValue: _categoryOptions.contains(_selectedCategory)
                    ? _selectedCategory
                    : _categoryOptions.first,
                decoration: const InputDecoration(
                  labelText: 'Category *',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                items: _categoryOptions
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) => setState(() => _selectedCategory = v!),
              ),
              const SizedBox(height: 16),

              // Price row
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _priceCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Selling Price *',
                        prefixText: 'Rs. ',
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Enter a price';
                        }
                        final n = double.tryParse(v);
                        if (n == null || n <= 0) return 'Enter valid price';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _costPriceCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Cost Price',
                        prefixText: 'Rs. ',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Stock
              TextFormField(
                controller: _stockCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Stock Quantity *',
                  prefixIcon: Icon(Icons.layers_outlined),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Enter stock quantity';
                  }
                  final n = int.tryParse(v);
                  if (n == null || n < 0) return 'Enter valid quantity';
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // Size selector
              _SectionLabel('Sizes'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ApparelConstants.standardSizes.map((s) {
                  final sel = _selectedSizes.contains(s);
                  return FilterChip(
                    label: Text(s),
                    selected: sel,
                    selectedColor: AppColors.forestDark,
                    labelStyle: TextStyle(
                        color: sel ? Colors.white : null,
                        fontSize: 12,
                        fontWeight: FontWeight.w600),
                    onSelected: (v) {
                      setState(() {
                        if (v) {
                          _selectedSizes.add(s);
                        } else {
                          _selectedSizes.remove(s);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              // Color selector
              _SectionLabel('Colors'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ApparelConstants.commonColors.map((c) {
                  final sel = _selectedColors.contains(c);
                  return FilterChip(
                    label: Text(c),
                    selected: sel,
                    selectedColor: AppColors.forestDark,
                    labelStyle: TextStyle(
                        color: sel ? Colors.white : null,
                        fontSize: 12,
                        fontWeight: FontWeight.w600),
                    onSelected: (v) {
                      setState(() {
                        if (v) {
                          _selectedColors.add(c);
                        } else {
                          _selectedColors.remove(c);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              // OLX-Style Product Photos Gallery (up to 20)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _SectionLabel(
                      'Product Photos (${_images.length} / $_maxPhotos photos)'),
                  if (_images.isNotEmpty)
                    TextButton(
                      onPressed: () => setState(() => _images.clear()),
                      child: const Text('Clear All',
                          style: TextStyle(fontSize: 12)),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed:
                          _images.length >= _maxPhotos ? null : _pickFromCamera,
                      icon: const Icon(Icons.camera_alt_outlined, size: 18),
                      label: const Text('Camera'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _images.length >= _maxPhotos
                          ? null
                          : _pickMultiFromGallery,
                      icon: const Icon(Icons.photo_library_outlined, size: 18),
                      label: Text(_images.length >= _maxPhotos
                          ? 'Max 20 Reached'
                          : 'Pick Photos'),
                    ),
                  ),
                ],
              ),
              if (_images.length >= _maxPhotos)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Maximum $_maxPhotos photos reached. Remove one to add another.',
                    style: const TextStyle(
                      color: AppColors.warning,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _urlCtrl,
                      enabled: _images.length < _maxPhotos,
                      keyboardType: TextInputType.url,
                      decoration: const InputDecoration(
                        labelText: 'Or add Image URL (optional)',
                        prefixIcon: Icon(Icons.link_rounded),
                        hintText: 'https://...',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _images.length >= _maxPhotos
                        ? null
                        : _addImageUrl,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 14),
                    ),
                    child: const Text('Add'),
                  ),
                ],
              ),
              if (_images.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text(
                  'Tap any photo to set it as Cover. First photo shows on cards.',
                  style: TextStyle(
                      fontSize: 11, color: AppColors.textSecondaryLight),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 122,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _images.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (_, idx) {
                      final isCover = idx == 0;
                      return GestureDetector(
                        onTap: isCover ? null : () => _setAsCover(idx),
                        child: Container(
                          width: 112,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isCover
                                  ? AppColors.emeraldAccent
                                  : AppColors.borderLight,
                              width: isCover ? 2.2 : 1,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              ProductImageWidget(
                                image: _images[idx],
                                category: _selectedCategory,
                              ),
                              Positioned(
                                top: 6,
                                left: 6,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: isCover
                                        ? AppColors.emeraldAccent
                                        : Colors.black.withValues(alpha: 0.65),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    isCover ? 'Cover' : 'Set Cover',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 4,
                                right: 4,
                                child: InkWell(
                                  onTap: () => _removePhoto(idx),
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.white.withValues(alpha: 0.92),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.close_rounded,
                                        size: 14, color: AppColors.danger),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
              const SizedBox(height: 32),

              // Save button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _save,
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : Text(_isEditing ? 'Update Product' : 'Add Product'),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context)
          .textTheme
          .bodySmall
          ?.copyWith(fontWeight: FontWeight.w700, letterSpacing: 0.5),
    );
  }
}
