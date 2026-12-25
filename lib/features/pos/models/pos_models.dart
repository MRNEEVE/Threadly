import '../../inventory/models/product_model.dart';

class POSProduct {
  const POSProduct({
    required this.id,
    required this.productId,
    required this.sku,
    required this.name,
    required this.category,
    required this.price,
    required this.stock,
    this.image = '',
    this.sizes = const ['S', 'M', 'L', 'XL'],
    this.colors = const ['Default'],
  });

  final String id;
  final String productId;
  final String sku;
  final String name;
  final String category;
  final double price;
  final int stock;
  final String image;
  final List<String> sizes;
  final List<String> colors;

  factory POSProduct.fromJson(Map<String, dynamic> json) {
    final sizesRaw = (json['sizes'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .where((e) => e.isNotEmpty)
        .toList();
    final colorsRaw = (json['colors'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .where((e) => e.isNotEmpty)
        .toList();
    final rawImages = (json['images'] as List<dynamic>? ?? [])
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty && !e.contains('1595777457583'))
        .toList();
    final rawImg = (json['image'] ?? '').toString().trim();
    final safeImg = rawImg.contains('1595777457583') ? '' : rawImg;
    final coverImg = rawImages.isNotEmpty ? rawImages.first : safeImg;

    return POSProduct(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      productId: (json['productId'] ?? json['sku'] ?? '').toString(),
      sku: (json['sku'] ?? json['productId'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      category: (json['category'] ?? 'Apparel').toString(),
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      stock: (json['stock'] as num?)?.toInt() ?? 0,
      image: coverImg,
      sizes: sizesRaw.isEmpty ? const ['S', 'M', 'L', 'XL'] : sizesRaw,
      colors: colorsRaw.isEmpty ? const ['Default'] : colorsRaw,
    );
  }

  factory POSProduct.fromProductModel(ProductModel p) {
    return POSProduct(
      id: p.id,
      productId: p.productId,
      sku: p.productId,
      name: p.name,
      category: p.category,
      price: p.price,
      stock: p.stock,
      image: p.image,
      sizes: p.sizes,
      colors: p.colors,
    );
  }
}

class CartItem {
  const CartItem({
    required this.cartId,
    required this.productId,
    required this.sku,
    required this.name,
    required this.category,
    required this.price,
    required this.qty,
    this.size = 'M',
    this.color = 'Default',
    required this.maxStock,
    this.image = '',
  });

  final String cartId;
  final String productId;
  final String sku;
  final String name;
  final String category;
  final double price;
  final int qty;
  final String size;
  final String color;
  final int maxStock;
  final String image;

  double get lineTotal => price * qty;

  CartItem copyWith({int? qty, String? size, String? color}) {
    return CartItem(
      cartId: cartId,
      productId: productId,
      sku: sku,
      name: name,
      category: category,
      price: price,
      qty: qty ?? this.qty,
      size: size ?? this.size,
      color: color ?? this.color,
      maxStock: maxStock,
      image: image,
    );
  }

  Map<String, dynamic> toCheckoutJson() => {
        'cartId': cartId,
        'productId': productId,
        'sku': sku,
        'name': name,
        'category': category,
        'price': price,
        'qty': qty,
        'size': size,
        'color': color,
        'maxStock': maxStock,
        'image': image,
      };

  factory CartItem.fromJson(Map<String, dynamic> json) {
    return CartItem(
      cartId: (json['cartId'] ?? json['productId'] ?? '').toString(),
      productId: (json['productId'] ?? '').toString(),
      sku: (json['sku'] ?? json['productId'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      qty: (json['qty'] as num?)?.toInt() ?? 1,
      size: (json['size'] ?? '').toString(),
      color: (json['color'] ?? '').toString(),
      maxStock: (json['maxStock'] as num?)?.toInt() ?? 99,
      image: (json['image'] ?? '').toString(),
    );
  }
}

class CustomerModel {
  const CustomerModel({
    required this.id,
    required this.name,
    this.phone = '',
    this.email = '',
    this.totalSpent = 0,
    this.totalOrders = 0,
  });

  final String id;
  final String name;
  final String phone;
  final String email;
  final double totalSpent;
  final int totalOrders;

  factory CustomerModel.fromJson(Map<String, dynamic> json) {
    return CustomerModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      totalSpent: (json['totalSpent'] as num?)?.toDouble() ?? 0.0,
      totalOrders: (json['totalOrders'] as num?)?.toInt() ?? 0,
    );
  }
}

class ReceiptItem {
  const ReceiptItem({
    required this.productName,
    this.productId = '',
    this.size = '',
    this.color = '',
    required this.qty,
    required this.price,
    required this.subtotal,
  });

  final String productName;
  final String productId;
  final String size;
  final String color;
  final int qty;
  final double price;
  final double subtotal;

  factory ReceiptItem.fromJson(Map<String, dynamic> json) {
    final qty = (json['qty'] as num?)?.toInt() ?? 1;
    final price = (json['price'] as num?)?.toDouble() ?? 0.0;
    return ReceiptItem(
      productName: (json['productName'] ?? json['name'] ?? 'Garment').toString(),
      productId: (json['productId'] ?? '').toString(),
      size: (json['size'] ?? '').toString(),
      color: (json['color'] ?? '').toString(),
      qty: qty,
      price: price,
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? (price * qty),
    );
  }
}

class ReceiptData {
  const ReceiptData({
    required this.saleId,
    required this.receiptNumber,
    required this.date,
    required this.storeName,
    required this.storeAddress,
    required this.storePhone,
    this.taxNumber = '',
    this.currency = 'PKR',
    this.cashierName = 'Counter Cashier',
    this.customerName = 'Walk-in Customer',
    this.customerPhone = '',
    required this.items,
    required this.subtotal,
    required this.discount,
    this.discountType = 'flat',
    this.discountValue = 0,
    required this.tax,
    this.taxRate = 0,
    required this.totalAmount,
    this.paymentMethod = 'Easypaisa',
    this.easypaisaMobile = '',
    this.easypaisaTrxId = '',
    this.note = '',
    this.warning = '',
    this.isOfflineDraft = false,
  });

  final String saleId;
  final String receiptNumber;
  final DateTime date;
  final String storeName;
  final String storeAddress;
  final String storePhone;
  final String taxNumber;
  final String currency;
  final String cashierName;
  final String customerName;
  final String customerPhone;
  final List<ReceiptItem> items;
  final double subtotal;
  final double discount;
  final String discountType;
  final double discountValue;
  final double tax;
  final double taxRate;
  final double totalAmount;
  final String paymentMethod;
  final String easypaisaMobile;
  final String easypaisaTrxId;
  final String note;
  final String warning;
  final bool isOfflineDraft;

  factory ReceiptData.fromCheckoutResponse(Map<String, dynamic> json) {
    final sale = (json['sale'] as Map<String, dynamic>? ?? json);
    final biz = (json['business'] as Map<String, dynamic>? ?? const {});
    final ep = (sale['easypaisaDetails'] as Map<String, dynamic>? ?? const {});
    final itemsList = (sale['items'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(ReceiptItem.fromJson)
        .toList();

    return ReceiptData(
      saleId: (sale['_id'] ?? '').toString(),
      receiptNumber: (sale['receiptNumber'] ??
              json['receiptNumber'] ??
              'TH-${DateTime.now().millisecondsSinceEpoch}')
          .toString(),
      date: DateTime.tryParse((sale['date'] ?? '').toString()) ?? DateTime.now(),
      storeName: (biz['businessName'] ?? 'THREADLY APPAREL').toString(),
      storeAddress: (biz['address'] ?? 'Retail Counter Store 1').toString(),
      storePhone: (biz['phone'] ?? '').toString(),
      taxNumber: (biz['taxNumber'] ?? '').toString(),
      currency: (biz['currency'] ?? 'PKR').toString(),
      cashierName: (sale['cashierName'] ?? 'Counter Cashier').toString(),
      customerName: (sale['customerName'] ?? 'Walk-in Customer').toString(),
      customerPhone: (sale['customerPhone'] ?? '').toString(),
      items: itemsList,
      subtotal: (sale['subtotal'] as num?)?.toDouble() ?? 0.0,
      discount: (sale['discount'] as num?)?.toDouble() ?? 0.0,
      discountType: (sale['discountType'] ?? 'flat').toString(),
      discountValue: (sale['discountValue'] as num?)?.toDouble() ?? 0.0,
      tax: (sale['tax'] as num?)?.toDouble() ?? 0.0,
      taxRate: (sale['taxRate'] as num?)?.toDouble() ?? 0.0,
      totalAmount: (sale['totalAmount'] as num?)?.toDouble() ?? 0.0,
      paymentMethod: (sale['paymentMethod'] ?? 'Easypaisa').toString(),
      easypaisaMobile: (ep['mobileNumber'] ?? '').toString(),
      easypaisaTrxId: (ep['trxId'] ?? '').toString(),
      note: (sale['note'] ?? '').toString(),
      warning: (json['warning'] ?? '').toString(),
    );
  }
}

class HeldSaleModel {
  const HeldSaleModel({
    required this.id,
    required this.holdReference,
    required this.customerName,
    this.customerPhone = '',
    required this.items,
    required this.subtotal,
    this.discountType = 'flat',
    this.discountValue = 0,
    this.taxRate = 0,
    this.note = '',
    this.createdAt,
  });

  final String id;
  final String holdReference;
  final String customerName;
  final String customerPhone;
  final List<CartItem> items;
  final double subtotal;
  final String discountType;
  final double discountValue;
  final double taxRate;
  final String note;
  final DateTime? createdAt;

  factory HeldSaleModel.fromJson(Map<String, dynamic> json) {
    final itemsList = (json['items'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(CartItem.fromJson)
        .toList();

    return HeldSaleModel(
      id: (json['_id'] ?? '').toString(),
      holdReference: (json['holdReference'] ?? '').toString(),
      customerName: (json['customerName'] ?? 'Walk-in Customer').toString(),
      customerPhone: (json['customerPhone'] ?? '').toString(),
      items: itemsList,
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0.0,
      discountType: (json['discountType'] ?? 'flat').toString(),
      discountValue: (json['discountValue'] as num?)?.toDouble() ?? 0.0,
      taxRate: (json['taxRate'] as num?)?.toDouble() ?? 0.0,
      note: (json['note'] ?? '').toString(),
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()),
    );
  }
}
