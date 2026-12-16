class CrmCustomer {
  const CrmCustomer({
    required this.id,
    required this.name,
    this.phone = '',
    this.email = '',
    this.address = '',
    this.totalSpent = 0,
    this.totalOrders = 0,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String name;
  final String phone;
  final String email;
  final String address;
  final double totalSpent;
  final int totalOrders;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isVip => totalOrders >= 3 || totalSpent >= 15000;
  bool get hasOrders => totalOrders > 0;

  factory CrmCustomer.fromJson(Map<String, dynamic> json) {
    return CrmCustomer(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      address: (json['address'] ?? '').toString(),
      totalSpent: (json['totalSpent'] as num?)?.toDouble() ?? 0.0,
      totalOrders: (json['totalOrders'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()),
      updatedAt: DateTime.tryParse((json['updatedAt'] ?? '').toString()),
    );
  }
}
