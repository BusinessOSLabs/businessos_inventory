import 'package:flutter/material.dart';

import '../../core/app_constants.dart';
import '../../engine/business_event_engine.dart';
import '../../engine/inventory_engine.dart';
import '../../engine/stock_item_engine.dart';
import '../../models/activity_event.dart';
import '../../models/business_event.dart';
import '../../models/expense.dart';
import '../../models/inventory_record.dart';
import '../../models/inventory_transaction.dart';
import '../../models/sale_record.dart';
import '../../models/stock_item.dart';
import '../../screens/expenses/expenses_screen.dart';
import '../../screens/inventory_lab/inventory_lab_screen.dart';
import '../inventory/inventory_item_inspector_screen.dart';
import '../../screens/products/products_screen.dart';
import '../../screens/register/register_screen.dart';
import '../../screens/receiving/purchases_receiving_screen.dart';
import '../../services/businessos_engine.dart';
import '../../services/businessos_services.dart';
import '../../services/legacy_inventory_migration_service.dart';
import 'widgets/dashboard_header.dart';

class _SaleOption {
  final InventoryItem? legacyItem;
  final StockItem? stockItem;

  const _SaleOption.legacy(this.legacyItem) : stockItem = null;

  const _SaleOption.ledger(this.stockItem) : legacyItem = null;

  bool get isLedger => stockItem != null;

  String get name => stockItem?.name ?? legacyItem!.name;

  double get costPrice => stockItem?.costBasis ?? legacyItem!.costPrice;

  double get sellingPrice =>
      stockItem?.defaultSellingPrice ?? legacyItem!.sellingPrice;

  int get availableQuantity {
    final item = stockItem;

    if (item != null) {
      return InventoryEngine.availableQuantityFor(item.id);
    }

    return legacyItem!.quantity;
  }
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

typedef InventoryItem = InventoryRecord;
typedef Sale = SaleRecord;

class _DashboardScreenState extends State<DashboardScreen> {
  final List<InventoryItem> inventory = [...BusinessOSServices.inventory.items];

  final List<Sale> sales = [...BusinessOSServices.sales.sales];

  final List<String> channels = [
    'Flea Market',
    'Facebook Marketplace',
    'Vinted',
    'eBay',
    'Other',
  ];

  final List<String> conditions = ['New', 'Like New', 'Good', 'Fair', 'Poor'];

  Future<void> saveData() async {
    await BusinessOSServices.inventory.replaceAll(inventory);
    await BusinessOSServices.sales.replaceAll(sales);
  }

  dynamic get reportSummary => BusinessOSEngine.buildReportSummary(
    items: inventory.map((item) => item.toModel()).toList(),
    sales: sales.map((sale) => sale.toModel()).toList(),
  );

  double get totalSales => reportSummary.totalRevenue;
  double get totalProfit => reportSummary.totalProfit;
  int get itemsSold => reportSummary.totalItemsSold;
  int get inventoryRemaining =>
      inventory.fold(0, (sum, item) => sum + item.quantity);
  double get inventoryValue => reportSummary.inventoryValue;
  double get totalExpenses => BusinessOSEngine.totalExpenses;
  double get netProfit => totalProfit - totalExpenses;

  List<InventoryItem> get lowStockItems =>
      inventory.where((item) => item.quantity <= 3).toList();

  List<StockItem> get engineLowStockItems {
    return StockItemEngine.items.where((item) {
      final quantity = InventoryEngine.availableQuantityFor(item.id);
      return quantity <= item.minimumStockLevel;
    }).toList();
  }

  int get lowStockCount => lowStockItems.length + engineLowStockItems.length;

  String get currencySymbol => BusinessOSServices.settings.currencySymbol;

  int get engineInventoryRemaining {
    return StockItemEngine.items.fold(
      0,
      (total, item) => total + InventoryEngine.availableQuantityFor(item.id),
    );
  }

  double get engineInventoryValue {
    return StockItemEngine.items.fold(0, (total, item) {
      final quantity = InventoryEngine.availableQuantityFor(item.id);
      return total + (quantity * item.costBasis);
    });
  }

  List get activeInventoryItems {
    return StockItemEngine.items.where((item) {
      return InventoryEngine.availableQuantityFor(item.id) > 0;
    }).toList();
  }

  bool _hasPurchaseReceipt(String stockItemId) {
    return InventoryEngine.transactionsForStockItem(stockItemId).any(
      (transaction) =>
          transaction.affectsStockBalance &&
          transaction.quantityChange > 0 &&
          transaction.type.name == 'purchaseReceipt',
    );
  }

  List get receivedGoodsItems {
    return StockItemEngine.items.where((item) {
      return _hasPurchaseReceipt(item.id);
    }).toList();
  }

  int _receivedGoodsQuantity(String stockItemId) {
    return InventoryEngine.transactionsForStockItem(stockItemId)
        .where(
          (transaction) =>
              transaction.affectsStockBalance &&
              transaction.quantityChange > 0 &&
              transaction.type.name == 'purchaseReceipt',
        )
        .fold<int>(
          0,
          (total, transaction) => total + transaction.quantityChange,
        );
  }

  int get engineLowStockCount {
    return engineLowStockItems.length;
  }

  String formatDateTime(DateTime date) {
    final hour = date.hour == 0
        ? 12
        : date.hour > 12
        ? date.hour - 12
        : date.hour;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour >= 12 ? 'PM' : 'AM';

    return '${date.month}/${date.day}/${date.year} at $hour:$minute $period';
  }

  String get bestSellerName {
    if (sales.isEmpty) return 'No sales yet';

    final Map<String, int> totals = {};

    for (final sale in sales) {
      totals[sale.itemName] = (totals[sale.itemName] ?? 0) + sale.quantity;
    }

    final best = totals.entries.reduce(
      (current, next) => next.value > current.value ? next : current,
    );

    return best.key;
  }

  int get bestSellerQuantity {
    if (sales.isEmpty) return 0;

    final Map<String, int> totals = {};

    for (final sale in sales) {
      totals[sale.itemName] = (totals[sale.itemName] ?? 0) + sale.quantity;
    }

    final best = totals.entries.reduce(
      (current, next) => next.value > current.value ? next : current,
    );

    return best.value;
  }

  double salesByChannel(String channel) {
    return sales
        .where((sale) => sale.channel == channel)
        .fold(0, (sum, sale) => sum + sale.totalSale);
  }

  void showSummaryDetails(String title, List<Widget> children) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: children,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void showSalesDetails() {
    showSummaryDetails(
      'Sales Today',
      sales.isEmpty
          ? [const Text('No sales recorded yet.')]
          : sales
                .map(
                  (sale) => detailRow(
                    sale.itemName,
                    '${sale.quantity} sold • ${sale.channel} • $currencySymbol${sale.totalSale.toStringAsFixed(2)}',
                  ),
                )
                .toList(),
    );
  }

  void showProfitDetails() {
    final totalCost = totalSales - totalProfit;

    showSummaryDetails('Profit Breakdown', [
      detailRow('Revenue', '$currencySymbol${totalSales.toStringAsFixed(2)}'),
      detailRow(
        'Cost of Goods',
        '$currencySymbol${totalCost.toStringAsFixed(2)}',
      ),
      detailRow(
        'Gross Profit',
        '$currencySymbol${totalProfit.toStringAsFixed(2)}',
      ),
    ]);
  }

  void openExpensesScreen() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const ExpensesScreen()));
  }

  void openInventoryLab() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const InventoryLabScreen()));
  }

  void openInventoryItem(StockItem item) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => InventoryItemInspectorScreen(item: item),
      ),
    );
  }

  void openProducts() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const ProductsScreen()));
  }

  void openRegister() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const RegisterScreen()));
  }

  void openPurchasesReceiving() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const PurchasesReceivingScreen()));
  }

  void showExpensesDetails() {
    final expenses = BusinessOSEngine.expenses;

    showSummaryDetails('Expenses', [
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: () {
            Navigator.pop(context);
            openExpensesScreen();
          },
          icon: const Icon(Icons.open_in_new),
          label: const Text('View full expense history'),
        ),
      ),
      const SizedBox(height: 8),
      if (expenses.isEmpty)
        const Text('No expenses recorded yet.')
      else
        ...expenses.map(
          (expense) => detailRow(
            expense.title,
            '${expense.category} • $currencySymbol${expense.amount.toStringAsFixed(2)} • ${formatDateTime(expense.spentAt)}',
          ),
        ),
    ]);
  }

  void showNetProfitDetails() {
    showSummaryDetails('Net Profit', [
      detailRow(
        'Gross Profit',
        '$currencySymbol${totalProfit.toStringAsFixed(2)}',
      ),
      detailRow(
        'Expenses',
        '$currencySymbol${totalExpenses.toStringAsFixed(2)}',
      ),
      detailRow('Net Profit', '$currencySymbol${netProfit.toStringAsFixed(2)}'),
    ]);
  }

  void showInventoryValueDetails() {
    showSummaryDetails(
      'Inventory Value',
      activeInventoryItems.isEmpty
          ? [const Text('No inventory currently in stock.')]
          : activeInventoryItems.map((item) {
              final quantity = InventoryEngine.availableQuantityFor(item.id);
              final value = quantity * item.costBasis;

              return detailRow(
                item.name,
                '$quantity ${item.baseUnit}'
                '${quantity == 1 ? "" : "s"} × '
                '$currencySymbol${item.costBasis.toStringAsFixed(2)} '
                '= $currencySymbol${value.toStringAsFixed(2)}',
              );
            }).toList(),
    );
  }

  Future<void> migrateLegacyInventory() async {
    final legacyCount = inventory.length;

    if (legacyCount == 0) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Migrate Legacy Inventory'),
        content: Text(
          'This will move $legacyCount legacy inventory '
          '${legacyCount == 1 ? "record" : "records"} into Products & Stock '
          'and create opening-balance ledger transactions. '
          'The old records will only be removed after everything saves '
          'successfully.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(dialogContext, true),
            icon: const Icon(Icons.sync_alt),
            label: const Text('Migrate Now'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) {
      return;
    }

    try {
      final result = await LegacyInventoryMigrationService.migrateAll(
        inventoryService: BusinessOSServices.inventory,
        engineStorage: BusinessOSServices.engineStorage,
      );

      if (!mounted) return;

      setState(() {
        inventory.clear();
      });

      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Migration Complete'),
          content: Text(
            'Migrated ${result.sourceRecords} legacy '
            '${result.sourceRecords == 1 ? "record" : "records"}.\n\n'
            'Products created: ${result.productsCreated}\n'
            'Stock items created: ${result.stockItemsCreated}\n'
            'Opening balances created: '
            '${result.openingTransactionsCreated}\n'
            'Already migrated: ${result.recordsAlreadyMigrated}',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Done'),
            ),
          ],
        ),
      );
    } catch (error) {
      if (!mounted) return;

      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Migration Failed'),
          content: Text('$error\n\nYour legacy inventory records were kept.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    }
  }

  void addInventory() {
    openProducts();
  }

  void recordSale() {
    final legacyOptions = inventory
        .where((item) => item.quantity > 0)
        .map(_SaleOption.legacy)
        .toList();

    final ledgerOptions = StockItemEngine.items
        .where((item) => InventoryEngine.availableQuantityFor(item.id) > 0)
        .map(_SaleOption.ledger)
        .toList();

    final availableOptions = [...ledgerOptions, ...legacyOptions];

    if (availableOptions.isEmpty) return;

    _SaleOption selectedOption = availableOptions.first;
    String selectedChannel = channels.first;

    final quantityController = TextEditingController(text: '1');
    final salePriceController = TextEditingController(
      text: selectedOption.sellingPrice.toStringAsFixed(2),
    );

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, dialogSetState) => AlertDialog(
          title: const Text('Record Sale'),
          content: SingleChildScrollView(
            child: Column(
              children: [
                DropdownButtonFormField<_SaleOption>(
                  initialValue: selectedOption,
                  items: availableOptions
                      .map(
                        (option) => DropdownMenuItem(
                          value: option,
                          child: Text(
                            '${option.name} '
                            '(${option.availableQuantity} available)'
                            '${option.isLedger ? " • Ledger" : ""}',
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      dialogSetState(() {
                        selectedOption = value;
                        salePriceController.text = value.sellingPrice
                            .toStringAsFixed(2);
                      });
                    }
                  },
                  decoration: const InputDecoration(labelText: 'Item sold'),
                ),
                DropdownButtonFormField<String>(
                  initialValue: selectedChannel,
                  items: channels
                      .map(
                        (channel) => DropdownMenuItem(
                          value: channel,
                          child: Text(channel),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      dialogSetState(() => selectedChannel = value);
                    }
                  },
                  decoration: const InputDecoration(
                    labelText: 'Where did it sell?',
                  ),
                ),
                TextField(
                  controller: quantityController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Quantity sold'),
                ),
                TextField(
                  controller: salePriceController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Sale price each',
                    helperText:
                        'Default: $currencySymbol${selectedOption.sellingPrice.toStringAsFixed(2)}',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final quantitySold = int.tryParse(quantityController.text) ?? 1;
                final availableQuantity = selectedOption.availableQuantity;

                if (quantitySold <= 0 || quantitySold > availableQuantity) {
                  return;
                }

                final soldAt = DateTime.now();
                final salePriceEach =
                    double.tryParse(salePriceController.text) ??
                    selectedOption.sellingPrice;

                if (salePriceEach < 0) return;

                final totalSale = salePriceEach * quantitySold;
                final profit =
                    (salePriceEach - selectedOption.costPrice) * quantitySold;

                if (selectedOption.isLedger) {
                  final stockItem = selectedOption.stockItem!;
                  final uniqueId = soldAt.microsecondsSinceEpoch.toString();
                  final saleId = 'sale-$uniqueId';
                  final eventId = 'sale-event-$uniqueId';
                  final transactionId = 'sale-transaction-$uniqueId';

                  final eventSnapshot = List<BusinessEvent>.from(
                    BusinessEventEngine.events,
                  );
                  final transactionSnapshot = List<InventoryTransaction>.from(
                    InventoryEngine.transactions,
                  );

                  try {
                    BusinessEventEngine.commit(
                      BusinessEvent(
                        id: eventId,
                        type: BusinessEventType.saleCompleted,
                        status: BusinessEventStatus.completed,
                        createdAt: soldAt,
                        completedAt: soldAt,
                        relatedSaleId: saleId,
                        relatedProductIds: [stockItem.id],
                        relatedTransactionIds: [transactionId],
                        reason: 'Sale recorded',
                        metadata: {
                          'stockItemId': stockItem.id,
                          'itemName': stockItem.name,
                          'channel': selectedChannel,
                          'quantity': quantitySold,
                          'unitCost': stockItem.costBasis,
                          'unitSellingPrice': salePriceEach,
                          'totalSale': totalSale,
                          'profit': profit,
                        },
                      ),
                    );

                    InventoryEngine.commit(
                      InventoryTransaction(
                        id: transactionId,
                        stockItemId: stockItem.id,
                        businessEventId: eventId,
                        type: InventoryTransactionType.sale,
                        status: InventoryTransactionStatus.completed,
                        quantityChange: -quantitySold,
                        baseUnit: stockItem.baseUnit,
                        sourceSaleId: saleId,
                        unitCost: stockItem.costBasis,
                        unitSellingPrice: salePriceEach,
                        reason: 'Sale completed',
                        createdAt: soldAt,
                        completedAt: soldAt,
                        metadata: {
                          'itemName': stockItem.name,
                          'channel': selectedChannel,
                        },
                      ),
                    );

                    await BusinessOSServices.engineStorage.saveBusinessEvents();
                    await BusinessOSServices.engineStorage
                        .saveInventoryTransactions();
                  } catch (_) {
                    BusinessEventEngine.restoreEvents(eventSnapshot);
                    InventoryEngine.restoreTransactions(transactionSnapshot);
                    rethrow;
                  }
                } else {
                  selectedOption.legacyItem!.quantity -= quantitySold;
                }

                final sale = Sale(
                  itemName: selectedOption.name,
                  channel: selectedChannel,
                  quantity: quantitySold,
                  totalSale: totalSale,
                  profit: profit,
                  soldAt: soldAt,
                );

                setState(() {
                  sales.insert(0, sale);
                });

                await BusinessOSEngine.logSaleRecorded(
                  itemName: sale.itemName,
                  quantity: sale.quantity,
                  totalSale: sale.totalSale,
                  profit: sale.profit,
                  channel: sale.channel,
                );

                await saveData();

                if (!context.mounted) return;
                Navigator.pop(context);
              },
              child: const Text('Save Sale'),
            ),
          ],
        ),
      ),
    );
  }

  void addExpense() {
    final titleController = TextEditingController();
    final amountController = TextEditingController();
    final notesController = TextEditingController();

    String selectedCategory = 'General';

    final categories = [
      'General',
      'Rent',
      'Fuel',
      'Utilities',
      'Transport',
      'Supplies',
      'Marketing',
      'Staff',
      'Maintenance',
      'Other',
    ];

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, dialogSetState) => AlertDialog(
          title: const Text('Add Expense'),
          content: SingleChildScrollView(
            child: Column(
              children: [
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(labelText: 'Expense title'),
                ),
                DropdownButtonFormField<String>(
                  initialValue: selectedCategory,
                  items: categories
                      .map(
                        (category) => DropdownMenuItem(
                          value: category,
                          child: Text(category),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      dialogSetState(() => selectedCategory = value);
                    }
                  },
                  decoration: const InputDecoration(labelText: 'Category'),
                ),
                TextField(
                  controller: amountController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Amount',
                    prefixText: currencySymbol,
                  ),
                ),
                TextField(
                  controller: notesController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Notes optional',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final title = titleController.text.trim();
                final amount = double.tryParse(amountController.text) ?? 0;

                if (title.isEmpty || amount <= 0) return;

                await BusinessOSEngine.addExpense(
                  Expense(
                    id: DateTime.now().microsecondsSinceEpoch.toString(),
                    title: title,
                    category: selectedCategory,
                    amount: amount,
                    spentAt: DateTime.now(),
                    notes: notesController.text.trim().isEmpty
                        ? null
                        : notesController.text.trim(),
                  ),
                );

                if (!context.mounted) return;

                setState(() {});

                Navigator.pop(context);
              },
              child: const Text('Save Expense'),
            ),
          ],
        ),
      ),
    );
  }

  void showItemDetails(InventoryItem item) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(item.name),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              detailRow('Category', item.category),
              detailRow('Condition', item.condition),
              detailRow('Tested', item.tested ? 'Yes' : 'No'),
              detailRow('Quantity Left', '${item.quantity}'),
              detailRow(
                'Cost Each',
                '$currencySymbol${item.costPrice.toStringAsFixed(2)}',
              ),
              detailRow(
                'Sell Each',
                '$currencySymbol${item.sellingPrice.toStringAsFixed(2)}',
              ),
              detailRow(
                'Profit Each',
                '$currencySymbol${(item.sellingPrice - item.costPrice).toStringAsFixed(2)}',
              ),
              detailRow('Added', formatDateTime(item.createdAt)),
              detailRow(
                'Listed On',
                item.listedOn.isEmpty
                    ? 'Not listed yet'
                    : item.listedOn.join(', '),
              ),
              const SizedBox(height: 12),
              const Text(
                'Notes',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(item.notes.isEmpty ? 'No notes added.' : item.notes),
              const SizedBox(height: 16),
              const Text(
                'Timeline',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Text('Created on ${formatDateTime(item.createdAt)}'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void showActivityDetails(ActivityEvent event) {
    final metadata = event.metadata;

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(event.title),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              detailRow('Type', event.type.name),
              detailRow('Time', formatDateTime(event.createdAt)),
              if (event.description != null)
                detailRow('Note', event.description!),
              if (metadata['itemName'] != null)
                detailRow('Item', metadata['itemName'].toString()),
              if (metadata['quantity'] != null)
                detailRow('Quantity', metadata['quantity'].toString()),
              if (metadata['channel'] != null)
                detailRow('Channel', metadata['channel'].toString()),
              if (metadata['totalSale'] != null)
                detailRow(
                  'Total Sale',
                  '$currencySymbol${(metadata['totalSale'] as num).toDouble().toStringAsFixed(2)}',
                ),
              if (metadata['profit'] != null)
                detailRow(
                  'Profit',
                  '$currencySymbol${(metadata['profit'] as num).toDouble().toStringAsFixed(2)}',
                ),
              if (metadata['amount'] != null)
                detailRow(
                  'Amount',
                  '$currencySymbol${(metadata['amount'] as num).toDouble().toStringAsFixed(2)}',
                ),
              if (metadata['category'] != null)
                detailRow('Category', metadata['category'].toString()),
              if (metadata['notes'] != null)
                detailRow('Notes', metadata['notes'].toString()),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isWide = screenWidth > 750;
    final isMobile = screenWidth < 520;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F7FA),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(isMobile ? 16 : 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DashboardHeader(
                    businessName:
                        BusinessOSServices.businessProfile.businessName,
                    lowStockCount: lowStockCount,
                    todaySalesCount: sales.length,
                  ),
                  const SizedBox(height: 24),
                  Container(
                    width: double.infinity,
                    constraints: BoxConstraints(minHeight: isMobile ? 88 : 112),
                    padding: EdgeInsets.symmetric(
                      horizontal: isMobile ? 18 : 24,
                      vertical: isMobile ? 16 : 24,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.deepPurple,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Text(
                      sales.isEmpty
                          ? 'Ready for today’s first sale?'
                          : 'Today: $itemsSold items sold • Profit $currencySymbol${totalProfit.toStringAsFixed(2)}',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: isMobile ? 20 : 28,
                        height: 1.2,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (isMobile)
                    Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: SizedBox(
                                height: 54,
                                child: FilledButton.icon(
                                  onPressed: addInventory,
                                  style: FilledButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.inventory_2_outlined,
                                    size: 20,
                                  ),
                                  label: const Text(
                                    'Products',
                                    maxLines: 1,
                                    softWrap: false,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: SizedBox(
                                height: 54,
                                child: FilledButton.icon(
                                  onPressed:
                                      inventoryRemaining == 0 &&
                                          engineInventoryRemaining == 0
                                      ? null
                                      : recordSale,
                                  style: FilledButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                  ),
                                  icon: const Icon(Icons.flash_on, size: 20),
                                  label: const Text(
                                    'Sale',
                                    maxLines: 1,
                                    softWrap: false,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          height: 54,
                          child: FilledButton.icon(
                            onPressed: addExpense,
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                            ),
                            icon: const Icon(
                              Icons.receipt_long_outlined,
                              size: 20,
                            ),
                            label: const Text(
                              'Expense',
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                    )
                  else
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 64,
                            child: FilledButton.icon(
                              onPressed: addInventory,
                              icon: const Icon(Icons.inventory_2_outlined),
                              label: const Text('Products & Stock'),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: SizedBox(
                            height: 64,
                            child: FilledButton.icon(
                              onPressed:
                                  inventoryRemaining == 0 &&
                                      engineInventoryRemaining == 0
                                  ? null
                                  : recordSale,
                              icon: const Icon(Icons.flash_on),
                              label: const Text('Record Sale'),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: SizedBox(
                            height: 64,
                            child: FilledButton.icon(
                              onPressed: addExpense,
                              icon: const Icon(Icons.receipt_long_outlined),
                              label: const Text('Add Expense'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: OutlinedButton.icon(
                      onPressed: openPurchasesReceiving,
                      icon: const Icon(Icons.local_shipping_outlined),
                      label: const Text(
                        'Purchases & Receiving',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (isMobile)
                    Column(
                      children: [
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: FilledButton.icon(
                            onPressed: engineInventoryRemaining > 0
                                ? openRegister
                                : null,
                            icon: const Icon(Icons.point_of_sale_outlined),
                            label: const Text(
                              'Open Register',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: OutlinedButton.icon(
                            onPressed: openProducts,
                            icon: const Icon(Icons.science_outlined),
                            label: const Text(
                              'Products & Stock',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ],
                    )
                  else
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 56,
                            child: FilledButton.icon(
                              onPressed: engineInventoryRemaining > 0
                                  ? openRegister
                                  : null,
                              icon: const Icon(Icons.point_of_sale_outlined),
                              label: const Text(
                                'Open Register',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: SizedBox(
                            height: 56,
                            child: OutlinedButton.icon(
                              onPressed: openProducts,
                              icon: const Icon(Icons.science_outlined),
                              label: const Text(
                                'Products & Stock',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 24),
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: isWide ? 4 : 2,
                    crossAxisSpacing: isMobile ? 12 : 16,
                    mainAxisSpacing: isMobile ? 12 : 16,
                    childAspectRatio: isWide ? 1.5 : 1.08,
                    children: [
                      statCard(
                        'Sales Today',
                        '$currencySymbol${totalSales.toStringAsFixed(2)}',
                        'All channels',
                        onTap: showSalesDetails,
                      ),
                      statCard(
                        'Profit Today',
                        '$currencySymbol${totalProfit.toStringAsFixed(2)}',
                        'After cost',
                        onTap: showProfitDetails,
                      ),
                      statCard(
                        'Items Sold',
                        '$itemsSold',
                        'Today',
                        onTap: showSalesDetails,
                      ),
                      statCard(
                        'Expenses',
                        '$currencySymbol${totalExpenses.toStringAsFixed(2)}',
                        'Business costs',
                        onTap: showExpensesDetails,
                      ),
                      statCard(
                        'Net Profit',
                        '$currencySymbol${netProfit.toStringAsFixed(2)}',
                        'After expenses',
                        onTap: showNetProfitDetails,
                      ),
                      statCard(
                        'Inventory Value',
                        '$currencySymbol${engineInventoryValue.toStringAsFixed(2)}',
                        'All available stock at cost',
                        onTap: showInventoryValueDetails,
                      ),
                      statCard(
                        'Available Stock',
                        '$engineInventoryRemaining',
                        'Ledger balance',
                        onTap: openInventoryLab,
                      ),
                      statCard(
                        'Products',
                        '${StockItemEngine.items.length}',
                        'Inventory product records',
                        onTap: openInventoryLab,
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  sectionTitle('Low Stock'),
                  card(
                    lowStockItems.isEmpty && engineLowStockItems.isEmpty
                        ? const Text('No low stock items right now.')
                        : Column(
                            children: [
                              ...engineLowStockItems.map((item) {
                                final quantity =
                                    InventoryEngine.availableQuantityFor(
                                      item.id,
                                    );

                                return Material(
                                  color: Colors.transparent,
                                  child: ListTile(
                                    onTap: () => openInventoryItem(item),
                                    leading: Icon(
                                      Icons.warning_amber_rounded,
                                      color: quantity == 0
                                          ? Colors.red
                                          : Colors.orange,
                                    ),
                                    title: Text(item.name),
                                    subtitle: Text(
                                      quantity == 0
                                          ? 'Out of stock — restock needed'
                                          : 'Low stock — minimum level '
                                                '${item.minimumStockLevel}',
                                    ),
                                    trailing: Text(
                                      quantity == 0
                                          ? 'Out of stock'
                                          : '$quantity left',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: quantity == 0
                                            ? Colors.red
                                            : Colors.orange.shade800,
                                      ),
                                    ),
                                  ),
                                );
                              }),
                              ...lowStockItems.map(
                                (item) => Material(
                                  color: Colors.transparent,
                                  child: ListTile(
                                    onTap: () => showItemDetails(item),
                                    leading: const Icon(
                                      Icons.warning_amber_rounded,
                                      color: Colors.orange,
                                    ),
                                    title: Text(item.name),
                                    subtitle: Text(
                                      item.quantity == 0
                                          ? 'Out of stock — restock needed'
                                          : 'Legacy inventory — 3 or fewer '
                                                'remaining',
                                    ),
                                    trailing: Text(
                                      item.quantity == 0
                                          ? 'Out of stock'
                                          : '${item.quantity} left',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: item.quantity == 0
                                            ? Colors.red
                                            : Colors.orange.shade800,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),
                  const SizedBox(height: 28),
                  sectionTitle('Sales by Channel'),
                  card(
                    Column(
                      children: channels
                          .map(
                            (channel) => sourceRow(
                              channel,
                              '$currencySymbol${salesByChannel(channel).toStringAsFixed(2)}',
                            ),
                          )
                          .toList(),
                    ),
                  ),
                  const SizedBox(height: 28),
                  sectionTitle('Inventory'),
                  card(
                    activeInventoryItems.isEmpty
                        ? const Text(
                            'No products are currently available in inventory.',
                          )
                        : Column(
                            children: activeInventoryItems.map((item) {
                              final quantity =
                                  InventoryEngine.availableQuantityFor(item.id);
                              final value = quantity * item.costBasis;
                              final isLow = quantity <= item.minimumStockLevel;

                              return Material(
                                color: Colors.transparent,
                                child: ListTile(
                                  onTap: () => openInventoryItem(item),
                                  leading: Icon(
                                    Icons.inventory_2_outlined,
                                    color: isLow
                                        ? Colors.orange
                                        : Colors.deepPurple,
                                  ),
                                  title: Text(item.name),
                                  subtitle: Text(
                                    '${item.internalSku ?? "No SKU"} • '
                                    '${item.location ?? "No location"} • '
                                    '$currencySymbol'
                                    '${value.toStringAsFixed(2)} value',
                                  ),
                                  trailing: Text(
                                    '$quantity ${item.baseUnit}'
                                    '${quantity == 1 ? "" : "s"}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: isLow
                                          ? Colors.orange.shade800
                                          : null,
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                  ),
                  if (activeInventoryItems.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Inventory contains every product currently owned and '
                      'available for sale, regardless of how it was acquired.',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 28),
                  sectionTitle('Received Goods'),
                  card(
                    receivedGoodsItems.isEmpty
                        ? const Text(
                            'No goods have been received through a purchase '
                            'order.',
                          )
                        : Column(
                            children: receivedGoodsItems.map((item) {
                              final received = _receivedGoodsQuantity(item.id);
                              final available =
                                  InventoryEngine.availableQuantityFor(item.id);

                              return Material(
                                color: Colors.transparent,
                                child: ListTile(
                                  onTap: () => openInventoryItem(item),
                                  leading: const Icon(
                                    Icons.local_shipping_outlined,
                                    color: Colors.blue,
                                  ),
                                  title: Text(item.name),
                                  subtitle: Text(
                                    '$received received through purchase '
                                    'orders • $available currently available',
                                  ),
                                  trailing: Text(
                                    '$received ${item.baseUnit}'
                                    '${received == 1 ? "" : "s"}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                  ),
                  if (receivedGoodsItems.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Received Goods is an arrival history. Accepted goods '
                      'also remain part of the main Inventory balance.',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  if (inventory.isNotEmpty) ...[
                    const SizedBox(height: 28),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: FilledButton.icon(
                        onPressed: migrateLegacyInventory,
                        icon: const Icon(Icons.sync_alt),
                        label: Text(
                          'Migrate ${inventory.length} Legacy '
                          '${inventory.length == 1 ? "Record" : "Records"}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Card(
                      color: Theme.of(context).colorScheme.secondaryContainer,
                      child: const Padding(
                        padding: EdgeInsets.all(16),
                        child: Text(
                          'These records were created with the earlier '
                          'inventory system. They remain available while we '
                          'prepare a safe migration into Products & Stock and '
                          'the inventory ledger.',
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 28),
                  sectionTitle('Legacy Inventory'),
                  card(
                    inventory.isEmpty
                        ? const Text('No legacy inventory records remain.')
                        : Column(
                            children: inventory
                                .map(
                                  (item) => Material(
                                    color: Colors.transparent,
                                    child: ListTile(
                                      onTap: () => showItemDetails(item),
                                      title: Text(item.name),
                                      subtitle: Text(
                                        '${item.condition} • ${item.tested ? "Tested" : "Not tested"} • Added ${formatDateTime(item.createdAt)}',
                                      ),
                                      trailing: Text(
                                        '${item.quantity} left',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                  ),
                  const SizedBox(height: 28),
                  sectionTitle('Recent Activity'),
                  card(
                    BusinessOSEngine.activity.isEmpty
                        ? const Text(
                            'No activity yet. Add inventory or record a sale to get started.',
                          )
                        : Column(
                            children: BusinessOSEngine.activity
                                .take(8)
                                .map(
                                  (event) => Material(
                                    color: Colors.transparent,
                                    child: ListTile(
                                      onTap: () => showActivityDetails(event),
                                      leading: const Icon(
                                        Icons.history_rounded,
                                        color: Colors.deepPurple,
                                      ),
                                      title: Text(event.title),
                                      subtitle: Text(
                                        event.description ??
                                            formatDateTime(event.createdAt),
                                      ),
                                      trailing: Text(
                                        formatDateTime(event.createdAt),
                                        style: TextStyle(
                                          color: Colors.grey.shade600,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                  ),
                  const SizedBox(height: 30),
                  const Center(
                    child: Text(
                      '${AppConstants.appName} • ${AppConstants.appEdition} v${AppConstants.appVersion}',
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text('$label: $value'),
    );
  }

  Widget statCard(
    String title,
    String value,
    String subtitle, {
    VoidCallback? onTap,
  }) {
    final isMobile = MediaQuery.of(context).size.width < 520;

    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(isMobile ? 14 : 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.analytics, color: Colors.deepPurple),
            const Spacer(),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: isMobile ? 12 : 14,
              ),
            ),
            Text(
              value,
              style: TextStyle(
                fontSize: MediaQuery.of(context).size.width < 520 ? 22 : 26,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.grey.shade500,
                fontSize: isMobile ? 10 : 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        text,
        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
      ),
    );
  }

  Widget card(Widget child) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: child,
      ),
    );
  }

  Widget sourceRow(String name, String amount) {
    return Material(
      color: Colors.transparent,
      child: ListTile(
        dense: true,
        contentPadding: EdgeInsets.zero,
        title: Text(name),
        trailing: Text(
          amount,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
