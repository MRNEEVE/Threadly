import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class ProductImageWidget extends StatelessWidget {
  const ProductImageWidget({
    super.key,
    required this.image,
    required this.category,
    this.fit = BoxFit.cover,
    this.showCategoryLabel = true,
  });

  final String image;
  final String category;
  final BoxFit fit;
  final bool showCategoryLabel;

  @override
  Widget build(BuildContext context) {
    final trimmed = image.trim();
    if (trimmed.isEmpty) {
      return _Placeholder(
        category: category,
        showLabel: showCategoryLabel,
      );
    }

    if (trimmed.startsWith('data:image')) {
      final bytes = _decodeDataUri(trimmed);
      if (bytes != null && bytes.isNotEmpty) {
        return Image.memory(
          bytes,
          fit: fit,
          errorBuilder: (_, _, _) => _Placeholder(
            category: category,
            showLabel: showCategoryLabel,
          ),
        );
      }
      return _Placeholder(
        category: category,
        showLabel: showCategoryLabel,
      );
    }

    return Image.network(
      trimmed,
      fit: fit,
      errorBuilder: (_, _, _) => _Placeholder(
        category: category,
        showLabel: showCategoryLabel,
      ),
    );
  }

  static Uint8List? _decodeDataUri(String dataUri) {
    try {
      final commaIdx = dataUri.indexOf(',');
      if (commaIdx < 0) return null;
      return base64Decode(dataUri.substring(commaIdx + 1));
    } catch (_) {
      return null;
    }
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.category, required this.showLabel});

  final String category;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.mintSoft,
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.checkroom_outlined,
            size: 32,
            color: AppColors.forestMuted,
          ),
          if (showLabel && category.isNotEmpty) ...[
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                category,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 9,
                  color: AppColors.forestMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
