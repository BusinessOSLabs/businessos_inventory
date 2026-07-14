import 'inventory_item.dart' as models;

class InventoryRecord {
  final String name;
  final String category;
  final double costPrice;
  final double sellingPrice;
  int quantity;
  final String condition;
  final bool tested;
  final String notes;
  final List<String> listedOn;
  final DateTime createdAt;

  InventoryRecord({
    required this.name,
    required this.category,
    required this.costPrice,
    required this.sellingPrice,
    required this.quantity,
    required this.condition,
    required this.tested,
    required this.notes,
    required this.listedOn,
    required this.createdAt,
  });

  models.InventoryItem toModel() {
    return models.InventoryItem(
      id: name,
      name: name,
      category: category,
      quantity: quantity,
      minimumStock: 3,
      costPrice: costPrice,
      sellingPrice: sellingPrice,
      createdAt: createdAt,
      updatedAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'category': category,
      'costPrice': costPrice,
      'sellingPrice': sellingPrice,
      'quantity': quantity,
      'condition': condition,
      'tested': tested,
      'notes': notes,
      'listedOn': listedOn,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory InventoryRecord.fromJson(Map<String, dynamic> json) {
    return InventoryRecord(
      name: json['name'] ?? '',
      category: json['category'] ?? '',
      costPrice: (json['costPrice'] ?? 0).toDouble(),
      sellingPrice: (json['sellingPrice'] ?? 0).toDouble(),
      quantity: json['quantity'] ?? 0,
      condition: json['condition'] ?? 'Good',
      tested: json['tested'] ?? false,
      notes: json['notes'] ?? '',
      listedOn: List<String>.from(json['listedOn'] ?? []),
      createdAt: DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now(),
    );
  }
}
