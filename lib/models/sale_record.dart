import 'sale.dart' as models;

class SaleRecord {
  final String itemName;
  final String channel;
  final int quantity;
  final double totalSale;
  final double profit;
  final DateTime soldAt;

  const SaleRecord({
    required this.itemName,
    required this.channel,
    required this.quantity,
    required this.totalSale,
    required this.profit,
    required this.soldAt,
  });

  models.Sale toModel() {
    return models.Sale(
      id: soldAt.microsecondsSinceEpoch.toString(),
      itemId: itemName,
      itemName: itemName,
      quantity: quantity,
      unitCostPrice: quantity == 0 ? 0 : (totalSale - profit) / quantity,
      unitSellingPrice: quantity == 0 ? 0 : totalSale / quantity,
      soldAt: soldAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'itemName': itemName,
      'channel': channel,
      'quantity': quantity,
      'totalSale': totalSale,
      'profit': profit,
      'soldAt': soldAt.toIso8601String(),
    };
  }

  factory SaleRecord.fromJson(Map<String, dynamic> json) {
    return SaleRecord(
      itemName: json['itemName'] ?? '',
      channel: json['channel'] ?? 'Other',
      quantity: json['quantity'] ?? 0,
      totalSale: (json['totalSale'] ?? 0).toDouble(),
      profit: (json['profit'] ?? 0).toDouble(),
      soldAt: DateTime.tryParse(json['soldAt'] ?? '') ?? DateTime.now(),
    );
  }
}
