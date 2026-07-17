import '../engine/business_event_engine.dart';
import '../engine/inventory_engine.dart';
import '../engine/product_catalog_engine.dart';
import '../engine/stock_item_engine.dart';
import '../models/business_event.dart';
import '../models/catalog_product.dart';
import '../models/inventory_record.dart';
import '../models/inventory_transaction.dart';
import '../models/stock_item.dart';
import 'engine_storage_service.dart';
import 'inventory_service.dart';

class LegacyInventoryMigrationException implements Exception {
  final String message;
  final Object? cause;

  const LegacyInventoryMigrationException(this.message, [this.cause]);

  @override
  String toString() {
    if (cause == null) {
      return 'LegacyInventoryMigrationException: $message';
    }

    return 'LegacyInventoryMigrationException: $message Cause: $cause';
  }
}

class LegacyInventoryMigrationResult {
  final int sourceRecords;
  final int productsCreated;
  final int stockItemsCreated;
  final int openingTransactionsCreated;
  final int recordsAlreadyMigrated;
  final bool legacyInventoryCleared;

  const LegacyInventoryMigrationResult({
    required this.sourceRecords,
    required this.productsCreated,
    required this.stockItemsCreated,
    required this.openingTransactionsCreated,
    required this.recordsAlreadyMigrated,
    required this.legacyInventoryCleared,
  });

  bool get hadAnythingToMigrate => sourceRecords > 0;
}

class LegacyInventoryMigrationService {
  LegacyInventoryMigrationService._();

  static Future<LegacyInventoryMigrationResult> migrateAll({
    required InventoryService inventoryService,
    required EngineStorageService engineStorage,
  }) async {
    final legacyRecords = inventoryService.items;

    if (legacyRecords.isEmpty) {
      return const LegacyInventoryMigrationResult(
        sourceRecords: 0,
        productsCreated: 0,
        stockItemsCreated: 0,
        openingTransactionsCreated: 0,
        recordsAlreadyMigrated: 0,
        legacyInventoryCleared: false,
      );
    }

    final productSnapshot = List<CatalogProduct>.from(
      ProductCatalogEngine.products,
    );
    final stockItemSnapshot = List<StockItem>.from(StockItemEngine.items);
    final eventSnapshot = List<BusinessEvent>.from(BusinessEventEngine.events);
    final transactionSnapshot = List<InventoryTransaction>.from(
      InventoryEngine.transactions,
    );

    var productsCreated = 0;
    var stockItemsCreated = 0;
    var openingTransactionsCreated = 0;
    var recordsAlreadyMigrated = 0;

    try {
      for (var index = 0; index < legacyRecords.length; index++) {
        final record = legacyRecords[index];
        final identity = _migrationIdentity(record, index);

        final productId = 'legacy-product-$identity';
        final stockItemId = 'legacy-stock-$identity';
        final eventId = 'legacy-event-$identity';
        final transactionId = 'legacy-opening-$identity';

        final productAlreadyExists = ProductCatalogEngine.containsProduct(
          productId,
        );
        final stockItemAlreadyExists = StockItemEngine.containsItem(
          stockItemId,
        );
        final eventAlreadyExists = BusinessEventEngine.containsEvent(eventId);
        final transactionAlreadyExists =
            InventoryEngine.findTransaction(transactionId) != null;

        if (productAlreadyExists &&
            stockItemAlreadyExists &&
            (record.quantity <= 0 ||
                (eventAlreadyExists && transactionAlreadyExists))) {
          recordsAlreadyMigrated++;
          continue;
        }

        if (!productAlreadyExists) {
          ProductCatalogEngine.commit(
            CatalogProduct(
              id: productId,
              name: record.name.trim().isEmpty
                  ? 'Unnamed legacy product'
                  : record.name.trim(),
              category: _optional(record.category),
              description: _buildCatalogDescription(record),
              matchStatus: CatalogMatchStatus.manuallyCreated,
              matchConfidence: CatalogMatchConfidence.manual,
              createdAt: record.createdAt,
              updatedAt: record.createdAt,
            ),
          );

          productsCreated++;
        }

        if (!stockItemAlreadyExists) {
          StockItemEngine.commit(
            StockItem(
              id: stockItemId,
              catalogProductId: productId,
              name: record.name.trim().isEmpty
                  ? 'Unnamed legacy product'
                  : record.name.trim(),
              category: _optional(record.category),
              internalSku: null,
              location: null,
              condition: _mapCondition(record.condition),
              status: StockItemStatus.active,
              tested: record.tested,
              notes: _buildStockNotes(record),
              costBasis: record.costPrice < 0 ? 0 : record.costPrice,
              defaultSellingPrice: record.sellingPrice < 0
                  ? 0
                  : record.sellingPrice,
              baseUnit: 'unit',
              minimumStockLevel: 3,
              reorderLevel: 3,
              sourceType: 'legacyInventoryMigration',
              createdAt: record.createdAt,
              updatedAt: record.createdAt,
            ),
          );

          stockItemsCreated++;
        }

        if (record.quantity > 0) {
          if (!eventAlreadyExists) {
            BusinessEventEngine.commit(
              BusinessEvent(
                id: eventId,
                type: BusinessEventType.system,
                status: BusinessEventStatus.completed,
                createdAt: record.createdAt,
                completedAt: record.createdAt,
                relatedProductIds: [stockItemId],
                relatedTransactionIds: [transactionId],
                reason: 'Legacy inventory migration',
                notes: 'Migrated from the original quantity-based inventory.',
                metadata: {
                  'migrationVersion': 1,
                  'legacyName': record.name,
                  'legacyCategory': record.category,
                  'legacyCondition': record.condition,
                  'legacyTested': record.tested,
                  'legacyListedOn': record.listedOn,
                  'legacyQuantity': record.quantity,
                },
              ),
            );
          }

          if (!transactionAlreadyExists) {
            InventoryEngine.commit(
              InventoryTransaction(
                id: transactionId,
                stockItemId: stockItemId,
                businessEventId: eventId,
                type: InventoryTransactionType.openingStock,
                status: InventoryTransactionStatus.completed,
                quantityChange: record.quantity,
                baseUnit: 'unit',
                unitCost: record.costPrice < 0 ? 0 : record.costPrice,
                unitSellingPrice: record.sellingPrice < 0
                    ? 0
                    : record.sellingPrice,
                reason: 'Legacy opening stock migration',
                notes: 'Created from the original BusinessOS inventory record.',
                createdAt: record.createdAt,
                completedAt: record.createdAt,
                metadata: {
                  'migrationVersion': 1,
                  'legacyName': record.name,
                  'legacyListedOn': record.listedOn,
                },
              ),
            );

            openingTransactionsCreated++;
          }
        }
      }

      await engineStorage.saveCatalogProducts();
      await engineStorage.saveStockItems();
      await engineStorage.saveBusinessEvents();
      await engineStorage.saveInventoryTransactions();

      await inventoryService.clearItems();

      return LegacyInventoryMigrationResult(
        sourceRecords: legacyRecords.length,
        productsCreated: productsCreated,
        stockItemsCreated: stockItemsCreated,
        openingTransactionsCreated: openingTransactionsCreated,
        recordsAlreadyMigrated: recordsAlreadyMigrated,
        legacyInventoryCleared: true,
      );
    } catch (error) {
      ProductCatalogEngine.restoreProducts(productSnapshot);
      StockItemEngine.restoreItems(stockItemSnapshot);
      BusinessEventEngine.restoreEvents(eventSnapshot);
      InventoryEngine.restoreTransactions(transactionSnapshot);

      throw LegacyInventoryMigrationException(
        'Legacy inventory migration failed. Existing legacy records were kept.',
        error,
      );
    }
  }

  static String _migrationIdentity(InventoryRecord record, int index) {
    final name = record.name
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');

    final safeName = name.isEmpty ? 'unnamed' : name;
    final timestamp = record.createdAt.microsecondsSinceEpoch;

    return '$timestamp-$index-$safeName';
  }

  static String? _optional(String value) {
    final clean = value.trim();
    return clean.isEmpty ? null : clean;
  }

  static String? _buildCatalogDescription(InventoryRecord record) {
    final parts = <String>[];

    if (record.notes.trim().isNotEmpty) {
      parts.add(record.notes.trim());
    }

    if (record.listedOn.isNotEmpty) {
      parts.add('Previously listed on: ${record.listedOn.join(', ')}.');
    }

    if (parts.isEmpty) return null;
    return parts.join(' ');
  }

  static String? _buildStockNotes(InventoryRecord record) {
    final parts = <String>[];

    if (record.notes.trim().isNotEmpty) {
      parts.add(record.notes.trim());
    }

    if (record.listedOn.isNotEmpty) {
      parts.add('Legacy sales channels: ${record.listedOn.join(', ')}.');
    }

    parts.add('Migrated from the original BusinessOS inventory system.');

    return parts.join(' ');
  }

  static StockItemCondition _mapCondition(String condition) {
    final normalized = condition.trim().toLowerCase();

    return switch (normalized) {
      'new' => StockItemCondition.newItem,
      'like new' || 'likenew' => StockItemCondition.likeNew,
      'good' => StockItemCondition.good,
      'fair' => StockItemCondition.fair,
      'poor' => StockItemCondition.poor,
      'damaged' => StockItemCondition.damaged,
      'refurbished' => StockItemCondition.refurbished,
      'sealed' => StockItemCondition.sealed,
      _ => StockItemCondition.unknown,
    };
  }
}
