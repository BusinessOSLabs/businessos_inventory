import '../models/activity_event.dart';
import '../models/expense.dart';
import '../models/inventory_item.dart';
import '../models/report_summary.dart';
import '../models/sale.dart';
import 'businessos_services.dart';

class BusinessOSEngine {
  BusinessOSEngine._();

  static List<ActivityEvent> get activity => BusinessOSServices.activity.events;

  static List<Expense> get expenses => BusinessOSServices.expenses.expenses;

  static double get totalExpenses => BusinessOSServices.expenses.totalExpenses;

  static ReportSummary buildReportSummary({
    required List<InventoryItem> items,
    required List<Sale> sales,
  }) {
    return BusinessOSServices.reports.buildSummary(items: items, sales: sales);
  }

  static Future<void> logInventoryAdded({
    required String itemName,
    required int quantity,
  }) async {
    await BusinessOSServices.activity.logStockAdded(
      itemName: itemName,
      quantity: quantity,
    );

    await BusinessOSServices.analytics.trackInventoryAdded();
  }

  static Future<void> logSaleRecorded({
    required String itemName,
    required int quantity,
    required double totalSale,
    required double profit,
    required String channel,
  }) async {
    await BusinessOSServices.activity.logSale(
      itemName: itemName,
      quantity: quantity,
      totalSale: totalSale,
      profit: profit,
      channel: channel,
    );

    await BusinessOSServices.analytics.trackSaleRecorded();
  }

  static Future<void> addExpense(Expense expense) async {
    await BusinessOSServices.expenses.addExpense(expense);

    await BusinessOSServices.activity.addEvent(
      ActivityEvent(
        id: expense.id,
        type: ActivityEventType.expense,
        title: 'Expense: ${expense.title}',
        description: '${expense.category} expense recorded.',
        createdAt: expense.spentAt,
        metadata: {
          'title': expense.title,
          'category': expense.category,
          'amount': expense.amount,
          'notes': expense.notes,
        },
      ),
    );

    await BusinessOSServices.analytics.trackExpenseRecorded();
  }

  static Future<void> updateExpense(
    Expense oldExpense,
    Expense updatedExpense,
  ) async {
    await BusinessOSServices.expenses.updateExpense(updatedExpense);

    await BusinessOSServices.activity.addEvent(
      ActivityEvent(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        type: ActivityEventType.expense,
        title: 'Expense edited: ${updatedExpense.title}',
        description: '${updatedExpense.category} expense updated.',
        createdAt: DateTime.now(),
        metadata: {
          'oldTitle': oldExpense.title,
          'newTitle': updatedExpense.title,
          'oldCategory': oldExpense.category,
          'newCategory': updatedExpense.category,
          'oldAmount': oldExpense.amount,
          'newAmount': updatedExpense.amount,
          'oldNotes': oldExpense.notes,
          'newNotes': updatedExpense.notes,
        },
      ),
    );

    await BusinessOSServices.analytics.trackExpenseEdited();
  }

  static Future<void> deleteExpense(String expenseId) async {
    await BusinessOSServices.expenses.deleteExpense(expenseId);
    await BusinessOSServices.analytics.trackExpenseDeleted();
  }

  static Future<void> logLowStock({
    required String itemName,
    required int quantityLeft,
  }) async {
    await BusinessOSServices.activity.logLowStock(
      itemName: itemName,
      quantityLeft: quantityLeft,
    );
  }
}
