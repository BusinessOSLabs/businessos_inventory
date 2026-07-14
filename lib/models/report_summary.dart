class ReportSummary {
  final double totalRevenue;
  final double totalCost;
  final double totalProfit;
  final int totalSales;
  final int totalItemsSold;
  final int lowStockItems;
  final double inventoryValue;

  const ReportSummary({
    required this.totalRevenue,
    required this.totalCost,
    required this.totalProfit,
    required this.totalSales,
    required this.totalItemsSold,
    required this.lowStockItems,
    required this.inventoryValue,
  });

  factory ReportSummary.empty() {
    return const ReportSummary(
      totalRevenue: 0,
      totalCost: 0,
      totalProfit: 0,
      totalSales: 0,
      totalItemsSold: 0,
      lowStockItems: 0,
      inventoryValue: 0,
    );
  }

  ReportSummary copyWith({
    double? totalRevenue,
    double? totalCost,
    double? totalProfit,
    int? totalSales,
    int? totalItemsSold,
    int? lowStockItems,
    double? inventoryValue,
  }) {
    return ReportSummary(
      totalRevenue: totalRevenue ?? this.totalRevenue,
      totalCost: totalCost ?? this.totalCost,
      totalProfit: totalProfit ?? this.totalProfit,
      totalSales: totalSales ?? this.totalSales,
      totalItemsSold: totalItemsSold ?? this.totalItemsSold,
      lowStockItems: lowStockItems ?? this.lowStockItems,
      inventoryValue: inventoryValue ?? this.inventoryValue,
    );
  }
}
