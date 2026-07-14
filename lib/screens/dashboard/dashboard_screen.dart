import 'package:flutter/material.dart';

import '../../core/app_constants.dart';
import '../../models/activity_event.dart';
import '../../models/expense.dart';
import '../../models/inventory_record.dart';
import '../../models/sale_record.dart';
import '../../screens/expenses/expenses_screen.dart';
import '../../services/businessos_engine.dart';
import '../../services/businessos_services.dart';
import 'widgets/dashboard_header.dart';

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

  int get lowStockCount => lowStockItems.length;

  String get currencySymbol => BusinessOSServices.settings.currencySymbol;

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
      inventory.isEmpty
          ? [const Text('No inventory recorded yet.')]
          : inventory
                .map(
                  (item) => detailRow(
                    item.name,
                    '${item.quantity} left × $currencySymbol${item.costPrice.toStringAsFixed(2)} cost = $currencySymbol${(item.quantity * item.costPrice).toStringAsFixed(2)}',
                  ),
                )
                .toList(),
    );
  }

  void addInventory() {
    final nameController = TextEditingController();
    final categoryController = TextEditingController();
    final costController = TextEditingController();
    final priceController = TextEditingController();
    final quantityController = TextEditingController();
    final notesController = TextEditingController();

    String selectedCondition = 'Good';
    bool tested = false;
    final List<String> selectedPlatforms = [];

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, dialogSetState) => AlertDialog(
          title: const Text('Add Inventory'),
          content: SingleChildScrollView(
            child: Column(
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Item name'),
                ),
                TextField(
                  controller: categoryController,
                  decoration: const InputDecoration(labelText: 'Category'),
                ),
                TextField(
                  controller: costController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Cost each'),
                ),
                TextField(
                  controller: priceController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Sell each'),
                ),
                TextField(
                  controller: quantityController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Quantity'),
                ),
                DropdownButtonFormField<String>(
                  initialValue: selectedCondition,
                  items: conditions
                      .map(
                        (condition) => DropdownMenuItem(
                          value: condition,
                          child: Text(condition),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      dialogSetState(() => selectedCondition = value);
                    }
                  },
                  decoration: const InputDecoration(labelText: 'Condition'),
                ),
                CheckboxListTile(
                  value: tested,
                  onChanged: (value) {
                    dialogSetState(() => tested = value ?? false);
                  },
                  title: const Text('Tested / Checked'),
                  contentPadding: EdgeInsets.zero,
                ),
                const SizedBox(height: 8),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Listed On',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                ...channels.map(
                  (channel) => CheckboxListTile(
                    value: selectedPlatforms.contains(channel),
                    onChanged: (value) {
                      dialogSetState(() {
                        if (value == true) {
                          selectedPlatforms.add(channel);
                        } else {
                          selectedPlatforms.remove(channel);
                        }
                      });
                    },
                    title: Text(channel),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                TextField(
                  controller: notesController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Notes',
                    hintText: 'Example: Disc tested, no skips, small scratch.',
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
                if (nameController.text.trim().isEmpty) return;

                final newItem = InventoryItem(
                  name: nameController.text.trim(),
                  category: categoryController.text.trim(),
                  costPrice: double.tryParse(costController.text) ?? 0,
                  sellingPrice: double.tryParse(priceController.text) ?? 0,
                  quantity: int.tryParse(quantityController.text) ?? 0,
                  condition: selectedCondition,
                  tested: tested,
                  notes: notesController.text.trim(),
                  listedOn: List.from(selectedPlatforms),
                  createdAt: DateTime.now(),
                );

                setState(() {
                  inventory.add(newItem);
                });

                BusinessOSEngine.logInventoryAdded(
                  itemName: newItem.name,
                  quantity: newItem.quantity,
                );

                await saveData();

                if (!context.mounted) return;
                Navigator.pop(context);
              },
              child: const Text('Save Inventory'),
            ),
          ],
        ),
      ),
    );
  }

  void recordSale() {
    final availableInventory = inventory
        .where((item) => item.quantity > 0)
        .toList();

    if (availableInventory.isEmpty) return;

    InventoryItem selectedItem = availableInventory.first;
    String selectedChannel = channels.first;
    final quantityController = TextEditingController(text: '1');
    final salePriceController = TextEditingController(
      text: selectedItem.sellingPrice.toStringAsFixed(2),
    );

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, dialogSetState) => AlertDialog(
          title: const Text('Record Sale'),
          content: SingleChildScrollView(
            child: Column(
              children: [
                DropdownButtonFormField<InventoryItem>(
                  initialValue: selectedItem,
                  items: availableInventory
                      .map(
                        (item) => DropdownMenuItem(
                          value: item,
                          child: Text('${item.name} (${item.quantity} left)'),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      dialogSetState(() {
                        selectedItem = value;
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
                        'Default: $currencySymbol${selectedItem.sellingPrice.toStringAsFixed(2)}',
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

                if (quantitySold <= 0 || quantitySold > selectedItem.quantity) {
                  return;
                }

                final salePriceEach =
                    double.tryParse(salePriceController.text) ??
                    selectedItem.sellingPrice;

                final totalSale = salePriceEach * quantitySold;
                final profit =
                    (salePriceEach - selectedItem.costPrice) * quantitySold;

                setState(() {
                  selectedItem.quantity -= quantitySold;

                  sales.insert(
                    0,
                    Sale(
                      itemName: selectedItem.name,
                      channel: selectedChannel,
                      quantity: quantitySold,
                      totalSale: totalSale,
                      profit: profit,
                      soldAt: DateTime.now(),
                    ),
                  );
                });

                await BusinessOSEngine.logSaleRecorded(
                  itemName: selectedItem.name,
                  quantity: quantitySold,
                  totalSale: totalSale,
                  profit: profit,
                  channel: selectedChannel,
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
                                  icon: const Icon(Icons.add_box, size: 20),
                                  label: const Text(
                                    'Inventory',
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
                                  onPressed: inventoryRemaining == 0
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
                              icon: const Icon(Icons.add_box),
                              label: const Text('Add Inventory'),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: SizedBox(
                            height: 64,
                            child: FilledButton.icon(
                              onPressed: inventoryRemaining == 0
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
                        '$currencySymbol${inventoryValue.toStringAsFixed(2)}',
                        'Based on cost',
                        onTap: showInventoryValueDetails,
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  sectionTitle('Low Stock'),
                  card(
                    lowStockItems.isEmpty
                        ? const Text('No low stock items right now.')
                        : Column(
                            children: lowStockItems
                                .map(
                                  (item) => Material(
                                    color: Colors.transparent,
                                    child: ListTile(
                                      leading: const Icon(
                                        Icons.warning_amber_rounded,
                                        color: Colors.orange,
                                      ),
                                      title: Text(item.name),
                                      subtitle: Text(
                                        item.quantity == 0
                                            ? 'Out of stock — restock needed'
                                            : 'Low stock — 3 or fewer remaining',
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
                                )
                                .toList(),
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
                    inventory.isEmpty
                        ? const Text('No inventory yet. Add goods first.')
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
