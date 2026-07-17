import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../engine/barcode_engine.dart';
import '../engine/business_event_engine.dart';
import '../engine/checkout_engine.dart';
import '../engine/inventory_engine.dart';
import '../engine/product_catalog_engine.dart';
import '../engine/purchase_order_engine.dart';
import '../engine/receiving_session_engine.dart';
import '../engine/stock_item_engine.dart';
import '../models/barcode_mapping.dart';
import '../models/business_event.dart';
import '../models/catalog_product.dart';
import '../models/checkout_session.dart';
import '../models/inventory_transaction.dart';
import '../models/purchase_order.dart';
import '../models/receiving_session.dart';
import '../models/stock_item.dart';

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

  static const String _stockItemsKey = 'businessos_engine_stock_items_v1';

  static const String _barcodeMappingsKey =
      'businessos_engine_barcode_mappings_v1';

  static const String _businessEventsKey =
      'businessos_engine_business_events_v1';

  static const String _inventoryTransactionsKey =
      'businessos_engine_inventory_transactions_v1';

  static const String _checkoutSessionsKey =
      'businessos_engine_checkout_sessions_v1';

  static const String _purchaseOrdersKey =
      'businessos_engine_purchase_orders_v1';

  static const String _receivingSessionsKey =
      'businessos_engine_receiving_sessions_v1';

  Future<void> initialize() async {
    await loadCatalogProducts();
    await loadStockItems();
    await loadBarcodeMappings();
    await loadBusinessEvents();
    await loadInventoryTransactions();
    await loadPurchaseOrders();
    await loadReceivingSessions();
    await loadCheckoutSessions();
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

  Future<void> loadStockItems() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_stockItemsKey);

    if (saved == null || saved.trim().isEmpty) {
      StockItemEngine.restoreItems(const []);
      return;
    }

    try {
      final decoded = jsonDecode(saved);

      if (decoded is! List) {
        throw const FormatException('Saved stock items must be a JSON list.');
      }

      final items = decoded
          .map(
            (item) =>
                StockItem.fromJson(Map<String, dynamic>.from(item as Map)),
          )
          .toList(growable: false);

      StockItemEngine.restoreItems(items);
    } catch (error) {
      throw EngineStorageException('Unable to restore stock items.', error);
    }
  }

  Future<void> saveStockItems() async {
    final prefs = await SharedPreferences.getInstance();

    final encoded = jsonEncode(
      StockItemEngine.items
          .map((item) => item.toJson())
          .toList(growable: false),
    );

    final saved = await prefs.setString(_stockItemsKey, encoded);

    if (!saved) {
      throw const EngineStorageException('Stock items could not be saved.');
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

  Future<void> loadBusinessEvents() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_businessEventsKey);

    if (saved == null || saved.trim().isEmpty) {
      BusinessEventEngine.restoreEvents(const []);
      return;
    }

    try {
      final decoded = jsonDecode(saved);

      if (decoded is! List) {
        throw const FormatException(
          'Saved business events must be a JSON list.',
        );
      }

      final events = decoded
          .map(
            (item) =>
                BusinessEvent.fromJson(Map<String, dynamic>.from(item as Map)),
          )
          .toList(growable: false);

      BusinessEventEngine.restoreEvents(events);
    } catch (error) {
      throw EngineStorageException('Unable to restore business events.', error);
    }
  }

  Future<void> saveBusinessEvents() async {
    final prefs = await SharedPreferences.getInstance();

    final encoded = jsonEncode(
      BusinessEventEngine.events
          .map((event) => event.toJson())
          .toList(growable: false),
    );

    final saved = await prefs.setString(_businessEventsKey, encoded);

    if (!saved) {
      throw const EngineStorageException('Business events could not be saved.');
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

  Future<void> loadPurchaseOrders() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_purchaseOrdersKey);

    if (saved == null || saved.trim().isEmpty) {
      PurchaseOrderEngine.restoreOrders(const []);
      return;
    }

    try {
      final decoded = jsonDecode(saved);

      if (decoded is! List) {
        throw const FormatException(
          'Saved purchase orders must be a JSON list.',
        );
      }

      final orders = decoded
          .map(
            (item) =>
                PurchaseOrder.fromJson(Map<String, dynamic>.from(item as Map)),
          )
          .toList(growable: false);

      PurchaseOrderEngine.restoreOrders(orders);
    } catch (error) {
      throw EngineStorageException('Unable to restore purchase orders.', error);
    }
  }

  Future<void> savePurchaseOrders() async {
    final prefs = await SharedPreferences.getInstance();

    final encoded = jsonEncode(
      PurchaseOrderEngine.orders
          .map((order) => order.toJson())
          .toList(growable: false),
    );

    final saved = await prefs.setString(_purchaseOrdersKey, encoded);

    if (!saved) {
      throw const EngineStorageException('Purchase orders could not be saved.');
    }
  }

  Future<void> loadReceivingSessions() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_receivingSessionsKey);

    if (saved == null || saved.trim().isEmpty) {
      ReceivingSessionEngine.restoreSessions(const []);
      return;
    }

    try {
      final decoded = jsonDecode(saved);

      if (decoded is! List) {
        throw const FormatException(
          'Saved receiving sessions must be a JSON list.',
        );
      }

      final sessions = decoded
          .map(
            (item) => ReceivingSession.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(growable: false);

      ReceivingSessionEngine.restoreSessions(sessions);
    } catch (error) {
      throw EngineStorageException(
        'Unable to restore receiving sessions.',
        error,
      );
    }
  }

  Future<void> saveReceivingSessions() async {
    final prefs = await SharedPreferences.getInstance();

    final encoded = jsonEncode(
      ReceivingSessionEngine.sessions
          .map((session) => session.toJson())
          .toList(growable: false),
    );

    final saved = await prefs.setString(_receivingSessionsKey, encoded);

    if (!saved) {
      throw const EngineStorageException(
        'Receiving sessions could not be saved.',
      );
    }
  }

  Future<void> loadCheckoutSessions() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_checkoutSessionsKey);

    if (saved == null || saved.trim().isEmpty) {
      CheckoutEngine.restoreSessions(const []);
      return;
    }

    try {
      final decoded = jsonDecode(saved);

      if (decoded is! List) {
        throw const FormatException(
          'Saved checkout sessions must be a JSON list.',
        );
      }

      final sessions = decoded
          .map(
            (item) => CheckoutSession.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(growable: false);

      CheckoutEngine.restoreSessions(sessions);
    } catch (error) {
      throw EngineStorageException(
        'Unable to restore checkout sessions.',
        error,
      );
    }
  }

  Future<void> saveCheckoutSessions() async {
    final prefs = await SharedPreferences.getInstance();

    final encoded = jsonEncode(
      CheckoutEngine.sessions
          .map((session) => session.toJson())
          .toList(growable: false),
    );

    final saved = await prefs.setString(_checkoutSessionsKey, encoded);

    if (!saved) {
      throw const EngineStorageException(
        'Checkout sessions could not be saved.',
      );
    }
  }

  Future<void> saveAll() async {
    await saveCatalogProducts();
    await saveStockItems();
    await saveBarcodeMappings();
    await saveBusinessEvents();
    await saveInventoryTransactions();
    await savePurchaseOrders();
    await saveReceivingSessions();
    await saveCheckoutSessions();
  }

  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();

    await Future.wait([
      prefs.remove(_catalogProductsKey),
      prefs.remove(_stockItemsKey),
      prefs.remove(_barcodeMappingsKey),
      prefs.remove(_businessEventsKey),
      prefs.remove(_inventoryTransactionsKey),
      prefs.remove(_purchaseOrdersKey),
      prefs.remove(_receivingSessionsKey),
      prefs.remove(_checkoutSessionsKey),
    ]);

    ProductCatalogEngine.restoreProducts(const []);
    StockItemEngine.restoreItems(const []);
    BarcodeEngine.restoreMappings(const []);
    BusinessEventEngine.restoreEvents(const []);
    InventoryEngine.restoreTransactions(const []);
    CheckoutEngine.restoreSessions(const []);
  }
}
