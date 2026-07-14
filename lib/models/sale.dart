class Sale {
  final String id;
  final String itemId;
  final String itemName;
  final int quantity;
  final double unitCostPrice;
  final double unitSellingPrice;
  final DateTime soldAt;

  const Sale({
    required this.id,
    required this.itemId,
    required this.itemName,
    required this.quantity,
    required this.unitCostPrice,
    required this.unitSellingPrice,
    required this.soldAt,
  });

  double get totalRevenue => unitSellingPrice * quantity;

  double get totalCost => unitCostPrice * quantity;

  double get profit => totalRevenue - totalCost;

  Sale copyWith({
    String? id,
    String? itemId,
    String? itemName,
    int? quantity,
    double? unitCostPrice,
    double? unitSellingPrice,
    DateTime? soldAt,
  }) {
    return Sale(
      id: id ?? this.id,
      itemId: itemId ?? this.itemId,
      itemName: itemName ?? this.itemName,
      quantity: quantity ?? this.quantity,
      unitCostPrice: unitCostPrice ?? this.unitCostPrice,
      unitSellingPrice: unitSellingPrice ?? this.unitSellingPrice,
      soldAt: soldAt ?? this.soldAt,
    );
  }
}
