class ExpenseModel {
  const ExpenseModel({
    required this.id,
    required this.name,
    required this.category,
    required this.amount,
    required this.date,
    this.note = '',
  });

  final String id;
  final String name;
  final String category;
  final double amount;
  final DateTime date;
  final String note;

  factory ExpenseModel.fromJson(Map<String, dynamic> json) {
    return ExpenseModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      category: (json['category'] ?? 'Other').toString(),
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      date: DateTime.tryParse((json['date'] ?? json['createdAt'] ?? '').toString()) ??
          DateTime.now(),
      note: (json['note'] ?? '').toString(),
    );
  }
}
