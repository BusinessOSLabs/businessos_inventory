import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../engine/barcode_engine.dart';
import '../engine/inventory_engine.dart';
import '../engine/product_catalog_engine.dart';
import '../models/barcode_mapping.dart';
import '../models/catalog_product.dart';
import '../models/inventory_transaction.dart';

class EngineStorageException implements Exception {
  final String message;
  final Object? cause;

  const EngineStorageException(this.message, [this.cause]);

  @override
  String toString() {
    if (cause == null) {
      return 'EngineStorageException: $message';
    }

    return 'EngineStorageException: $message Cause: $cause';
  }
}

class EngineStorageService {
  static const String _catalogProductsKey =
      'businessos_engine_catalog_products_v1';

  static const String _barcodeMappingsKey =
      'businessos_engine_barcode_mappings_v1';

  static const String _inventoryTransactionsKey =
      'businessos_engine_inventory_transactions_v1';

  Future<void> initialize() async {
    await loadCatalogProducts();
    await loadBarcodeMappings();
    await loadInventoryTransactions();
  }

  Future<void> loadCatalogProducts() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_catalogProductsKey);

    if (saved == null || saved.trim().isEmpty) {
      ProductCatalogEngine.restoreProducts(const []);
      return;
    }

    try {
      final decoded = jsonDecode(saved);

      if (decoded is! List) {
        throw const FormatException(
          'Saved catalog products must be a JSON list.',
        );
      }

      final products = decoded
          .map(
            (item) =>
                CatalogProduct.fromJson(Map<String, dynamic>.from(item as Map)),
          )
          .toList(growable: false);

      ProductCatalogEngine.restoreProducts(products);
    } catch (error) {
      throw EngineStorageException(
        'Unable to restore catalog products.',
        error,
      );
    }
  }

  Future<void> saveCatalogProducts() async {
    final prefs = await SharedPreferences.getInstance();

    final encoded = jsonEncode(
      ProductCatalogEngine.products
          .map((product) => product.toJson())
          .toList(growable: false),
    );

    final saved = await prefs.setString(_catalogProductsKey, encoded);

    if (!saved) {
      throw const EngineStorageException(
        'Catalog products could not be saved.',
      );
    }
  }

  Future<void> loadBarcodeMappings() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_barcodeMappingsKey);

    if (saved == null || saved.trim().isEmpty) {
      BarcodeEngine.restoreMappings(const []);
      return;
    }

    try {
      final decoded = jsonDecode(saved);

      if (decoded is! List) {
        throw const FormatException(
          'Saved barcode mappings must be a JSON list.',
        );
      }

      final mappings = decoded
          .map(
            (item) =>
                BarcodeMapping.fromJson(Map<String, dynamic>.from(item as Map)),
          )
          .toList(growable: false);

      BarcodeEngine.restoreMappings(mappings);
    } catch (error) {
      throw EngineStorageException(
        'Unable to restore barcode mappings.',
        error,
      );
    }
  }

  Future<void> saveBarcodeMappings() async {
    final prefs = await SharedPreferences.getInstance();

    final encoded = jsonEncode(
      BarcodeEngine.mappings
          .map((mapping) => mapping.toJson())
          .toList(growable: false),
    );

    final saved = await prefs.setString(_barcodeMappingsKey, encoded);

    if (!saved) {
      throw const EngineStorageException(
        'Barcode mappings could not be saved.',
      );
    }
  }

  Future<void> loadInventoryTransactions() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_inventoryTransactionsKey);

    if (saved == null || saved.trim().isEmpty) {
      InventoryEngine.restoreTransactions(const []);
      return;
    }

    try {
      final decoded = jsonDecode(saved);

      if (decoded is! List) {
        throw const FormatException(
          'Saved inventory transactions must be a JSON list.',
        );
      }

      final transactions = decoded
          .map(
            (item) => InventoryTransaction.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(growable: false);

      InventoryEngine.restoreTransactions(transactions);
    } catch (error) {
      throw EngineStorageException(
        'Unable to restore inventory transactions.',
        error,
      );
    }
  }

  Future<void> saveInventoryTransactions() async {
    final prefs = await SharedPreferences.getInstance();

    final encoded = jsonEncode(
      InventoryEngine.transactions
          .map((transaction) => transaction.toJson())
          .toList(growable: false),
    );

    final saved = await prefs.setString(_inventoryTransactionsKey, encoded);

    if (!saved) {
      throw const EngineStorageException(
        'Inventory transactions could not be saved.',
      );
    }
  }

  Future<void> saveAll() async {
    await saveCatalogProducts();
    await saveBarcodeMappings();
    await saveInventoryTransactions();
  }

  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();

    await Future.wait([
      prefs.remove(_catalogProductsKey),
      prefs.remove(_barcodeMappingsKey),
      prefs.remove(_inventoryTransactionsKey),
    ]);

    ProductCatalogEngine.restoreProducts(const []);
    BarcodeEngine.restoreMappings(const []);
    InventoryEngine.restoreTransactions(const []);
  }
}
