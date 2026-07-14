import 'package:flutter/material.dart';

import '../../models/expense.dart';
import '../../services/businessos_engine.dart';
import '../../services/businessos_services.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'All';

  @override
  void initState() {
    super.initState();
    BusinessOSServices.analytics.trackExpensesOpened();
  }

  final List<String> expenseCategories = const [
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

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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

  List<String> get categories {
    final values = BusinessOSEngine.expenses
        .map((e) => e.category)
        .toSet()
        .toList();
    values.sort();
    return ['All', ...values];
  }

  List<Expense> get filteredExpenses {
    final query = _searchController.text.trim().toLowerCase();

    return BusinessOSEngine.expenses.where((expense) {
      final matchesCategory =
          _selectedCategory == 'All' || expense.category == _selectedCategory;

      final matchesSearch =
          query.isEmpty ||
          expense.title.toLowerCase().contains(query) ||
          expense.category.toLowerCase().contains(query) ||
          (expense.notes ?? '').toLowerCase().contains(query);

      return matchesCategory && matchesSearch;
    }).toList();
  }

  Future<void> editExpense(Expense expense) async {
    final titleController = TextEditingController(text: expense.title);
    final amountController = TextEditingController(
      text: expense.amount.toStringAsFixed(2),
    );
    final notesController = TextEditingController(text: expense.notes ?? '');

    String selectedCategory = expense.category;

    if (!expenseCategories.contains(selectedCategory)) {
      selectedCategory = 'Other';
    }

    final updatedExpense = await showDialog<Expense>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, dialogSetState) => AlertDialog(
          title: const Text('Edit Expense'),
          content: SingleChildScrollView(
            child: Column(
              children: [
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(labelText: 'Expense title'),
                ),
                DropdownButtonFormField<String>(
                  initialValue: selectedCategory,
                  items: expenseCategories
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
                    prefixText: BusinessOSServices.settings.currencySymbol,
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
              onPressed: () {
                final title = titleController.text.trim();
                final amount = double.tryParse(amountController.text) ?? 0;

                if (title.isEmpty || amount <= 0) return;

                Navigator.pop(
                  context,
                  expense.copyWith(
                    title: title,
                    category: selectedCategory,
                    amount: amount,
                    notes: notesController.text.trim().isEmpty
                        ? null
                        : notesController.text.trim(),
                  ),
                );
              },
              child: const Text('Save Changes'),
            ),
          ],
        ),
      ),
    );

    titleController.dispose();
    amountController.dispose();
    notesController.dispose();

    if (updatedExpense == null) return;

    await BusinessOSEngine.updateExpense(expense, updatedExpense);

    if (!mounted) return;

    setState(() {});

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Expense updated.')));
  }

  Future<void> confirmDeleteExpense(Expense expense) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Expense?'),
        content: Text(
          'Are you sure you want to delete "${expense.title}"? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (shouldDelete != true) return;

    await BusinessOSEngine.deleteExpense(expense.id);

    if (!mounted) return;

    setState(() {});

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Expense deleted.')));
  }

  void showExpenseDetails(BuildContext context, Expense expense) {
    final currencySymbol = BusinessOSServices.settings.currencySymbol;

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(expense.title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Category: ${expense.category}'),
            Text('Amount: $currencySymbol${expense.amount.toStringAsFixed(2)}'),
            Text('Time: ${formatDateTime(expense.spentAt)}'),
            if (expense.notes != null && expense.notes!.isNotEmpty)
              Text('Notes: ${expense.notes}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              editExpense(expense);
            },
            child: const Text('Edit'),
          ),
          TextButton(
            onPressed: () => confirmDeleteExpense(expense),
            child: const Text('Delete'),
          ),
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
    final expenses = filteredExpenses;
    final settings = BusinessOSServices.settings;
    final currencySymbol = settings.currencySymbol;
    final filteredTotal = expenses.fold<double>(
      0,
      (sum, expense) => sum + expense.amount,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Expenses')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Expense History',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 6),
          Text(
            '${settings.currencyName} (${settings.currencyCode})',
            style: TextStyle(color: Colors.grey.shade700),
          ),
          const SizedBox(height: 18),
          Card(
            child: ListTile(
              leading: const Icon(Icons.payments_outlined),
              title: const Text('Filtered Expenses'),
              subtitle: Text('${expenses.length} records'),
              trailing: Text(
                '$currencySymbol${filteredTotal.toStringAsFixed(2)}',
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Search expenses',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _selectedCategory,
            items: categories
                .map(
                  (category) =>
                      DropdownMenuItem(value: category, child: Text(category)),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() => _selectedCategory = value);
              }
            },
            decoration: const InputDecoration(
              labelText: 'Filter by category',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          if (BusinessOSEngine.expenses.isEmpty)
            const Text('No expenses recorded yet.')
          else if (expenses.isEmpty)
            const Text('No expenses match your search.')
          else
            ...expenses.map(
              (expense) => Card(
                child: ListTile(
                  onTap: () => showExpenseDetails(context, expense),
                  leading: const Icon(Icons.receipt_long_outlined),
                  title: Text(expense.title),
                  subtitle: Text(
                    '${expense.category} • ${formatDateTime(expense.spentAt)}',
                  ),
                  trailing: Text(
                    '$currencySymbol${expense.amount.toStringAsFixed(2)}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
