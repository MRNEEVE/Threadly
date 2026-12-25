import 'package:intl/intl.dart';

enum ApparelCollection {
  all('All', 'All Collections'),
  men('MEN', "Men's"),
  women('WOMEN', "Women's"),
  kids('KIDS', "Kids'"),
  unisex('UNISEX', 'Unisex');

  const ApparelCollection(this.code, this.label);
  final String code;
  final String label;
}

class ApparelConstants {
  ApparelConstants._();

  static const List<String> standardSizes = ['XS', 'S', 'M', 'L', 'XL', 'XXL'];

  static const List<String> commonColors = [
    'Black',
    'White',
    'Navy',
    'Beige',
    'Olive',
    'Maroon',
    'Grey',
    'Emerald',
    'Blue',
    'Pink',
  ];

  static const List<String> mensCategories = [
    'Shirts',
    'T-Shirts',
    'Trousers/Jeans',
    'Shalwar Kameez',
    'Kurta',
    'Jackets/Hoodies',
    'Suits/Blazers',
    'Footwear',
    "Men's Accessories",
  ];

  static const List<String> womensCategories = [
    'Unstitched',
    'Pret/Ready-to-Wear',
    'Kurtis',
    'Abayas',
    'Shawls/Dupattas',
    'Dresses',
    'Trousers/Palazzo',
    'Footwear',
    "Women's Accessories",
  ];

  static const List<String> kidsCategories = [
    'Kids T-Shirts',
    'Kids Shirts',
    'Kids Kurtas & Shalwar',
    'Kids Dresses',
    'Kids Hoodies & Jackets',
    'Kids Trousers & Jeans',
    'Kids Footwear',
    'Kids Accessories',
  ];

  static final List<String> unisexCategories = [
    ...mensCategories,
    ...womensCategories.where((c) => !mensCategories.contains(c)),
    ...kidsCategories,
  ];

  static const List<String> allCategories = [
    'T-Shirts',
    'Shirts',
    'Kurtas',
    'Kurta',
    'Kurtis',
    'Shalwar Kameez',
    'Unstitched',
    'Pret/Ready-to-Wear',
    'Jeans',
    'Trousers/Jeans',
    'Trousers/Palazzo',
    'Dresses',
    'Jackets/Hoodies',
    'Suits/Blazers',
    'Abayas',
    'Shawls/Dupattas',
    'Kids T-Shirts',
    'Kids Dresses',
    'Kids Kurtas & Shalwar',
    'Footwear',
    "Men's Accessories",
    "Women's Accessories",
    'Accessories',
  ];

  static List<String> categoriesForCollection(String collectionCode) {
    switch (collectionCode.toUpperCase()) {
      case 'MEN':
        return mensCategories;
      case 'WOMEN':
        return womensCategories;
      case 'KIDS':
        return kidsCategories;
      case 'UNISEX':
      default:
        return unisexCategories;
    }
  }

  static String inferCollectionFromCategory(String category) {
    final c = category.toLowerCase();
    if (c.contains('kid') || c.contains('child')) return 'KIDS';
    if (womensCategories.any((w) => w.toLowerCase() == c) &&
        !mensCategories.any((m) => m.toLowerCase() == c)) {
      return 'WOMEN';
    }
    if (mensCategories.any((m) => m.toLowerCase() == c) &&
        !womensCategories.any((w) => w.toLowerCase() == c)) {
      return 'MEN';
    }
    return 'UNISEX';
  }

  static String formatCurrency(num amount, {String currency = 'PKR'}) {
    final formatter = NumberFormat('#,##0');
    final prefix = switch (currency.toUpperCase()) {
      'USD' => '\$',
      'EUR' => '€',
      'GBP' => '£',
      'AED' => 'AED ',
      'SAR' => 'SAR ',
      _ => 'Rs. ',
    };
    return '$prefix${formatter.format(amount.round())}';
  }
}
