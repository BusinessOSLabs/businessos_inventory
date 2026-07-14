import '../models/inventory_item.dart';
import '../models/report_summary.dart';
import '../models/sale.dart';

class ReportsService {
  ReportSummary buildSummary({
    required List<InventoryItem> items,
    required List<Sale> sales,
  }) {
    if (items.isEmpty && sales.isEmpty) {
      return ReportSummary.empty();
    }

    final totalRevenue = sales.fold<double>(
      0,
      (sum, sale) => sum + sale.totalRevenue,
    );

    final totalCost = sales.fold<double>(
      0,
      (sum, sale) => sum + sale.totalCost,
    );

    final totalProfit = sales.fold<double>(
      0,
      (sum, sale) => sum + sale.profit,
    );

    final totalItemsSold = sales.fold<int>(
      0,
      (sum, sale) => sum + sale.quantity,
    );

    final lowStockItems = items.where((item) => item.isLowStock).length;

    final inventoryValue = items.fold<double>(
      0,
      (sum, item) => sum + (item.costPrice * item.quantity),
    );

    return ReportSummary(
      totalRevenue: totalRevenue,
      totalCost: totalCost,
      totalProfit: totalProfit,
      totalSales: sales.length,
      totalItemsSold: totalItemsSold,
      lowStockItems: lowStockItems,
      inventoryValue: inventoryValue,
    );
  }

  List<Sale> salesForDate({
    required List<Sale> sales,
    required DateTime date,
  }) {
    return sales.where((sale) {
      return sale.soldAt.year == date.year &&
          sale.soldAt.month == date.month &&
          sale.soldAt.day == date.day;
    }).toList();
  }

  ReportSummary buildTodaySummary({
    required List<InventoryItem> items,
    required List<Sale> sales,
  }) {
    final todaySales = salesForDate(
      sales: sales,
      date: DateTime.now(),
    );

    return buildSummary(
      items: items,
      sales: todaySales,
    );
  }
}
