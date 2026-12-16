import '../../pos/models/pos_models.dart';

class SaleLineItem {
  const SaleLineItem({
    this.productId = '',
    required this.name,
    this.size = '',
    this.color = '',
    required this.qty,
    required this.price,
    required this.subtotal,
    this.returnedQty = 0,
  });

  final String productId;
  final String name;
  final String size;
  final String color;
  final int qty;
  final double price;
  final double subtotal;
  final int returnedQty;

  factory SaleLineItem.fromJson(Map<String, dynamic> json) {
    final prod = json['product'];
    final prodName = prod is Map
        ? (prod['name'] ?? '').toString()
        : '';
    final qty = (json['qty'] as num?)?.toInt() ?? 1;
    final price = (json['price'] as num?)?.toDouble() ?? 0.0;
    return SaleLineItem(
      productId: (json['productId'] ??
              (prod is Map ? prod['_id'] : prod) ??
              '')
          .toString(),
      name: (json['productName'] ??
              json['name'] ??
              (prodName.isNotEmpty ? prodName : 'Garment Item'))
          .toString(),
      size: (json['size'] ?? '').toString(),
      color: (json['color'] ?? '').toString(),
      qty: qty,
      price: price,
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? (price * qty),
      returnedQty: (json['returnedQty'] as num?)?.toInt() ?? 0,
    );
  }
}

class SaleModel {
  const SaleModel({
    required this.id,
    required this.receiptNumber,
    required this.customerName,
    this.customerPhone = '',
    this.customerAddress = '',
    required this.date,
    required this.items,
    required this.subtotal,
    this.discount = 0,
    this.discountType = 'flat',
    this.discountValue = 0,
    this.tax = 0,
    this.taxRate = 0,
    required this.totalAmount,
    this.refundAmount = 0,
    this.returnStatus = 'None',
    this.paymentMethod = 'Cash',
    this.paymentStatus = 'Paid',
    this.orderType = 'POS',
    this.easypaisaMobile = '',
    this.easypaisaTrxId = '',
    this.note = '',
  });

  final String id;
  final String receiptNumber;
  final String customerName;
  final String customerPhone;
  final String customerAddress;
  final DateTime date;
  final List<SaleLineItem> items;
  final double subtotal;
  final double discount;
  final String discountType;
  final double discountValue;
  final double tax;
  final double taxRate;
  final double totalAmount;
  final double refundAmount;
  final String returnStatus;
  final String paymentMethod;
  final String paymentStatus;
  final String orderType;
  final String easypaisaMobile;
  final String easypaisaTrxId;
  final String note;

  int get totalUnits => items.fold(0, (s, it) => s + it.qty);

  String get itemsPreview {
    if (items.isEmpty) return 'Clothing item';
    final names = items.map((e) => e.name).take(2).join(', ');
    return items.length > 2 ? '$names +${items.length - 2} more' : names;
  }

  ReceiptData toReceipt({
    required String storeName,
    String storeAddress = '',
    String storePhone = '',
    String taxNumber = '',
    String currency = 'PKR',
    String cashierName = 'Store Counter',
  }) {
    return ReceiptData(
      saleId: id,
      receiptNumber: receiptNumber,
      date: date,
      storeName: storeName.isNotEmpty ? storeName : 'Threadly Boutique',
      storeAddress: storeAddress,
      storePhone: storePhone,
      taxNumber: taxNumber,
      currency: currency,
      cashierName: cashierName,
      customerName: customerName,
      customerPhone: customerPhone,
      items: items
          .map(
            (i) => ReceiptItem(
              productName: i.name,
              productId: i.productId,
              size: i.size,
              color: i.color,
              qty: i.qty,
              price: i.price,
              subtotal: i.subtotal,
            ),
          )
          .toList(),
      subtotal: subtotal,
      discount: discount,
      discountType: discountType,
      discountValue: discountValue,
      tax: tax,
      taxRate: taxRate,
      totalAmount: totalAmount,
      paymentMethod: paymentMethod,
      easypaisaMobile: easypaisaMobile,
      easypaisaTrxId: easypaisaTrxId,
      note: note,
    );
  }

  factory SaleModel.fromJson(Map<String, dynamic> json) {
    final id = (json['_id'] ?? json['id'] ?? '').toString();
    final ep =
        (json['easypaisaDetails'] as Map<String, dynamic>? ?? const {});
    final itemsList = (json['items'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(SaleLineItem.fromJson)
        .toList();
    final total = (json['totalAmount'] as num?)?.toDouble() ?? 0.0;
    final subtotal = (json['subtotal'] as num?)?.toDouble() ?? total;

    return SaleModel(
      id: id,
      receiptNumber: (json['receiptNumber'] ??
              (id.length >= 6
                  ? 'TH-${id.substring(id.length - 6).toUpperCase()}'
                  : 'TH-SALE'))
          .toString(),
      customerName:
          (json['customerName'] ?? 'Walk-in Customer').toString(),
      customerPhone: (json['customerPhone'] ?? '').toString(),
      customerAddress: (json['customerAddress'] ?? '').toString(),
      date: DateTime.tryParse(
              (json['date'] ?? json['createdAt'] ?? '').toString()) ??
          DateTime.now(),
      items: itemsList,
      subtotal: subtotal,
      discount: (json['discount'] as num?)?.toDouble() ?? 0.0,
      discountType: (json['discountType'] ?? 'flat').toString(),
      discountValue: (json['discountValue'] as num?)?.toDouble() ?? 0.0,
      tax: (json['tax'] as num?)?.toDouble() ?? 0.0,
      taxRate: (json['taxRate'] as num?)?.toDouble() ?? 0.0,
      totalAmount: total,
      refundAmount: (json['refundAmount'] as num?)?.toDouble() ?? 0.0,
      returnStatus: (json['returnStatus'] ?? 'None').toString(),
      paymentMethod: (json['paymentMethod'] ?? 'Cash').toString(),
      paymentStatus: (json['paymentStatus'] ?? 'Paid').toString(),
      orderType: (json['orderType'] ?? 'Sale').toString(),
      easypaisaMobile: (ep['mobileNumber'] ?? '').toString(),
      easypaisaTrxId: (ep['trxId'] ?? '').toString(),
      note: (json['note'] ?? '').toString(),
    );
  }
}
