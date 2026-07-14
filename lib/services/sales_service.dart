import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/sale_record.dart';

class SalesService {
  static const String _salesKey = 'businessos_sales';

  final List<SaleRecord> _sales = [];

  List<SaleRecord> get sales => [..._sales];

  Future<void> loadSales() async {
    final prefs = await SharedPreferences.getInstance();
    final savedSales = prefs.getString(_salesKey);

    if (savedSales == null || savedSales.isEmpty) {
      return;
    }

    final List<dynamic> decoded = jsonDecode(savedSales);

    _sales
      ..clear()
      ..addAll(
        decoded.map(
          (sale) => SaleRecord.fromJson(
            Map<String, dynamic>.from(sale as Map),
          ),
        ),
      );
  }

  Future<void> saveSales() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      _salesKey,
      jsonEncode(
        _sales.map((sale) => sale.toJson()).toList(),
      ),
    );
  }

  Future<void> addSale(SaleRecord sale) async {
    _sales.insert(0, sale);
    await saveSales();
  }

  Future<void> replaceAll(List<SaleRecord> sales) async {
    _sales
      ..clear()
      ..addAll(sales);

    await saveSales();
  }

  Future<void> clearSales() async {
    _sales.clear();
    await saveSales();
  }
}
