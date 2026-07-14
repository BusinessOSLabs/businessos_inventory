class InventoryItem {
  final String id;
  final String name;
  final String? category;
  final int quantity;
  final int minimumStock;
  final double costPrice;
  final double sellingPrice;
  final DateTime createdAt;
  final DateTime updatedAt;

  const InventoryItem({
    required this.id,
    required this.name,
    this.category,
    required this.quantity,
    required this.minimumStock,
    required this.costPrice,
    required this.sellingPrice,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isLowStock => quantity <= minimumStock;

  double get potentialProfitPerUnit => sellingPrice - costPrice;

  InventoryItem copyWith({
    String? id,
    String? name,
    String? category,
    int? quantity,
    int? minimumStock,
    double? costPrice,
    double? sellingPrice,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return InventoryItem(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      quantity: quantity ?? this.quantity,
      minimumStock: minimumStock ?? this.minimumStock,
      costPrice: costPrice ?? this.costPrice,
      sellingPrice: sellingPrice ?? this.sellingPrice,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
