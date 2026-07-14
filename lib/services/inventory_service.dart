import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/inventory_record.dart';

class InventoryService {
  static const String _inventoryKey = 'businessos_inventory_items';

  final List<InventoryRecord> _items = [];

  List<InventoryRecord> get items => [..._items];

  Future<void> loadItems() async {
    final prefs = await SharedPreferences.getInstance();
    final savedInventory = prefs.getString(_inventoryKey);

    if (savedInventory == null || savedInventory.isEmpty) {
      return;
    }

    final List<dynamic> decoded = jsonDecode(savedInventory);

    _items
      ..clear()
      ..addAll(
        decoded.map(
          (item) => InventoryRecord.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        ),
      );
  }

  Future<void> saveItems() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      _inventoryKey,
      jsonEncode(
        _items.map((item) => item.toJson()).toList(),
      ),
    );
  }

  Future<void> addItem(InventoryRecord item) async {
    _items.add(item);
    await saveItems();
  }

  Future<void> replaceAll(List<InventoryRecord> items) async {
    _items
      ..clear()
      ..addAll(items);

    await saveItems();
  }

  Future<void> clearItems() async {
    _items.clear();
    await saveItems();
  }

  InventoryRecord? findByName(String name) {
    try {
      return _items.firstWhere(
        (item) => item.name.toLowerCase() == name.toLowerCase(),
      );
    } catch (_) {
      return null;
    }
  }

  List<InventoryRecord> searchItems(String query) {
    final cleanQuery = query.toLowerCase().trim();

    if (cleanQuery.isEmpty) {
      return items;
    }

    return _items.where((item) {
      return item.name.toLowerCase().contains(cleanQuery) ||
          item.category.toLowerCase().contains(cleanQuery);
    }).toList();
  }
}
