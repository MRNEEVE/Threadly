import '../../../core/constants/apparel_constants.dart';

class ProductVariant {
  const ProductVariant({required this.name, required this.values});

  final String name;
  final String values;

  factory ProductVariant.fromJson(Map<String, dynamic> json) {
    return ProductVariant(
      name: (json['name'] ?? '').toString(),
      values: (json['values'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'values': values,
      };
}

class ProductModel {
  const ProductModel({
    required this.id,
    required this.productId,
    required this.name,
    required this.category,
    required this.price,
    this.costPrice = 0,
    required this.stock,
    this.image = '',
    this.images = const [],
    this.variants = const [],
    this.updatedAt,
  });

  final String id;
  final String productId;
  final String name;
  final String category;
  final double price;
  final double costPrice;
  final int stock;
  final String image;
  final List<String> images;
  final List<ProductVariant> variants;
  final DateTime? updatedAt;

  List<String> get galleryImages {
    final cleaned = images
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty && !e.contains('1595777457583'))
        .toList();
    if (cleaned.isNotEmpty) return cleaned.take(20).toList();
    if (image.trim().isNotEmpty && !image.contains('1595777457583')) {
      return [image.trim()];
    }
    return const [];
  }

  String get coverImage => galleryImages.isNotEmpty ? galleryImages.first : '';

  String get stockStatus {
    if (stock <= 0) return 'Out of Stock';
    if (stock <= 10) return 'Low Stock';
    return 'In Stock';
  }

  List<String> get sizes {
    for (final v in variants) {
      if (v.name.toLowerCase().contains('size') && v.values.trim().isNotEmpty) {
        return v.values
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();
      }
    }
    return const ['S', 'M', 'L', 'XL'];
  }

  List<String> get colors {
    for (final v in variants) {
      if (v.name.toLowerCase().contains('color') && v.values.trim().isNotEmpty) {
        return v.values
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();
      }
    }
    return const ['Default'];
  }

  String get collection {
    for (final v in variants) {
      if (v.name.toLowerCase().contains('collection') &&
          v.values.trim().isNotEmpty) {
        return v.values.trim().toUpperCase();
      }
    }
    return ApparelConstants.inferCollectionFromCategory(category);
  }

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    final rawVariants = (json['variants'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(ProductVariant.fromJson)
        .toList();

    final rawImages = (json['images'] as List<dynamic>? ?? [])
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty && !e.contains('1595777457583'))
        .take(20)
        .toList();
    final rawImage = (json['image'] ?? '').toString().trim();
    final safeImage = rawImage.contains('1595777457583') ? '' : rawImage;
    final resolvedImages = rawImages.isNotEmpty
        ? rawImages
        : (safeImage.isNotEmpty ? [safeImage] : const <String>[]);
    final resolvedCover =
        resolvedImages.isNotEmpty ? resolvedImages.first : safeImage;

    return ProductModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      productId: (json['productId'] ?? json['sku'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      category: (json['category'] ?? 'Apparel').toString(),
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      costPrice: (json['costPrice'] as num?)?.toDouble() ?? 0.0,
      stock: (json['stock'] as num?)?.toInt() ?? 0,
      image: resolvedCover,
      images: resolvedImages,
      variants: rawVariants,
      updatedAt: DateTime.tryParse((json['updatedAt'] ?? '').toString()),
    );
  }

  Map<String, dynamic> toJson() => {
        '_id': id,
        'productId': productId,
        'name': name,
        'category': category,
        'price': price,
        'costPrice': costPrice,
        'stock': stock,
        'image': coverImage,
        'images': galleryImages,
        'variants': variants.map((e) => e.toJson()).toList(),
        if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
      };
}
