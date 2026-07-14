import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/expense.dart';

class ExpensesService {
  static const String _expensesKey = 'businessos_expenses';

  final List<Expense> _expenses = [];

  List<Expense> get expenses {
    final sorted = [..._expenses];
    sorted.sort((a, b) => b.spentAt.compareTo(a.spentAt));
    return sorted;
  }

  double get totalExpenses {
    return _expenses.fold(0, (sum, expense) => sum + expense.amount);
  }

  Future<void> loadExpenses() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_expensesKey);

    if (saved == null) return;

    final List decoded = jsonDecode(saved);

    _expenses
      ..clear()
      ..addAll(
        decoded.map(
          (expense) => Expense(
            id: expense['id'] as String,
            title: expense['title'] as String,
            category: expense['category'] as String,
            amount: (expense['amount'] as num).toDouble(),
            spentAt: DateTime.parse(expense['spentAt'] as String),
            notes: expense['notes'] as String?,
          ),
        ),
      );
  }

  Future<void> _saveExpenses() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      _expensesKey,
      jsonEncode(
        _expenses
            .map(
              (expense) => {
                'id': expense.id,
                'title': expense.title,
                'category': expense.category,
                'amount': expense.amount,
                'spentAt': expense.spentAt.toIso8601String(),
                'notes': expense.notes,
              },
            )
            .toList(),
      ),
    );
  }

  Future<void> addExpense(Expense expense) async {
    _expenses.add(expense);
    await _saveExpenses();
  }

  Future<void> updateExpense(Expense updatedExpense) async {
    final index = _expenses.indexWhere(
      (expense) => expense.id == updatedExpense.id,
    );

    if (index == -1) return;

    _expenses[index] = updatedExpense;
    await _saveExpenses();
  }

  Future<void> deleteExpense(String expenseId) async {
    _expenses.removeWhere((expense) => expense.id == expenseId);
    await _saveExpenses();
  }

  Future<void> clearExpenses() async {
    _expenses.clear();
    await _saveExpenses();
  }
}
