class Expense {
  final String id;
  final String title;
  final String category;
  final double amount;
  final DateTime spentAt;
  final String? notes;

  const Expense({
    required this.id,
    required this.title,
    required this.category,
    required this.amount,
    required this.spentAt,
    this.notes,
  });

  Expense copyWith({
    String? id,
    String? title,
    String? category,
    double? amount,
    DateTime? spentAt,
    String? notes,
  }) {
    return Expense(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      spentAt: spentAt ?? this.spentAt,
      notes: notes ?? this.notes,
    );
  }
}
