import '../models/stock_item.dart';

class StockItemEngineException implements Exception {
  final String message;

  const StockItemEngineException(this.message);

  @override
  String toString() => 'StockItemEngineException: $message';
}

class StockItemEngine {
  StockItemEngine._();

  static final Map<String, StockItem> _itemsById = {};

  static List<StockItem> get items {
    final result = _itemsById.values.toList()
      ..sort(
        (first, second) =>
            first.name.toLowerCase().compareTo(second.name.toLowerCase()),
      );

    return List.unmodifiable(result);
  }

  static StockItem? findById(String stockItemId) {
    return _itemsById[stockItemId];
  }

  static bool containsItem(String stockItemId) {
    return _itemsById.containsKey(stockItemId);
  }

  static StockItem commit(StockItem item) {
    _validateItem(item);

    final existing = _itemsById[item.id];

    if (existing != null) {
      if (_itemsAreEquivalent(existing, item)) {
        return existing;
      }

      throw StockItemEngineException(
        'Stock Item ID "${item.id}" already exists with different data.',
      );
    }

    _ensureUniqueSku(item);

    _itemsById[item.id] = item;
    return item;
  }

  static StockItem update(StockItem item) {
    _validateItem(item);

    if (!_itemsById.containsKey(item.id)) {
      throw StockItemEngineException('Stock Item "${item.id}" was not found.');
    }

    _ensureUniqueSku(item, ignoredStockItemId: item.id);

    _itemsById[item.id] = item;
    return item;
  }

  static List<StockItem> search(String query) {
    final cleanQuery = query.trim().toLowerCase();

    if (cleanQuery.isEmpty) {
      return items;
    }

    return items
        .where((item) {
          final searchableValues = <String?>[
            item.name,
            item.category,
            item.internalSku,
            item.location,
            item.notes,
            item.sourceType,
          ];

          return searchableValues.any(
            (value) => value?.toLowerCase().contains(cleanQuery) ?? false,
          );
        })
        .toList(growable: false);
  }

  static List<StockItem> forCatalogProduct(String catalogProductId) {
    final cleanId = catalogProductId.trim();

    if (cleanId.isEmpty) {
      return const [];
    }

    return items
        .where((item) => item.catalogProductId == cleanId)
        .toList(growable: false);
  }

  static StockItem? findBySku(String sku) {
    final normalized = _normalizeSku(sku);

    if (normalized.isEmpty) {
      return null;
    }

    for (final item in _itemsById.values) {
      final currentSku = item.internalSku;

      if (currentSku != null && _normalizeSku(currentSku) == normalized) {
        return item;
      }
    }

    return null;
  }

  static List<StockItem> get activeItems {
    return items
        .where((item) => item.status == StockItemStatus.active)
        .toList(growable: false);
  }

  static List<StockItem> get sellableItems {
    return items.where((item) => item.isSellable).toList(growable: false);
  }

  static List<StockItem> get lowStockItems {
    return items.where((item) => item.isLowStock).toList(growable: false);
  }

  static List<StockItem> get reorderItems {
    return items.where((item) => item.shouldReorder).toList(growable: false);
  }

  static void restoreItems(Iterable<StockItem> items) {
    final restored = <String, StockItem>{};
    final skuOwners = <String, String>{};

    for (final item in items) {
      _validateItem(item);

      if (restored.containsKey(item.id)) {
        throw StockItemEngineException(
          'Duplicate Stock Item ID "${item.id}" found during restore.',
        );
      }

      final sku = item.internalSku;

      if (sku != null && sku.trim().isNotEmpty) {
        final normalizedSku = _normalizeSku(sku);
        final existingOwner = skuOwners[normalizedSku];

        if (existingOwner != null && existingOwner != item.id) {
          throw StockItemEngineException(
            'Stock Item SKU "$sku" is assigned to multiple items.',
          );
        }

        skuOwners[normalizedSku] = item.id;
      }

      restored[item.id] = item;
    }

    _itemsById
      ..clear()
      ..addAll(restored);
  }

  static void clearForTesting() {
    _itemsById.clear();
  }

  static void _validateItem(StockItem item) {
    if (item.id.trim().isEmpty) {
      throw const StockItemEngineException('Stock Item ID is required.');
    }

    if (item.name.trim().isEmpty) {
      throw const StockItemEngineException('Stock Item name is required.');
    }

    if (item.baseUnit.trim().isEmpty) {
      throw const StockItemEngineException('Stock Item base unit is required.');
    }

    if (item.costBasis < 0) {
      throw const StockItemEngineException(
        'Stock Item cost basis cannot be negative.',
      );
    }

    if (item.defaultSellingPrice < 0) {
      throw const StockItemEngineException(
        'Stock Item selling price cannot be negative.',
      );
    }

    if (item.minimumStockLevel < 0 || item.reorderLevel < 0) {
      throw const StockItemEngineException(
        'Stock thresholds cannot be negative.',
      );
    }

    if (item.availableQuantity < 0 ||
        item.reservedQuantity < 0 ||
        item.damagedQuantity < 0) {
      throw const StockItemEngineException(
        'Stored Stock Item quantities cannot be negative.',
      );
    }

    if (item.updatedAt.isBefore(item.createdAt)) {
      throw const StockItemEngineException(
        'Stock Item update date cannot be before its creation date.',
      );
    }
  }

  static void _ensureUniqueSku(StockItem item, {String? ignoredStockItemId}) {
    final sku = item.internalSku;

    if (sku == null || sku.trim().isEmpty) {
      return;
    }

    final normalized = _normalizeSku(sku);

    for (final existing in _itemsById.values) {
      if (existing.id == ignoredStockItemId) {
        continue;
      }

      final existingSku = existing.internalSku;

      if (existingSku != null &&
          existingSku.trim().isNotEmpty &&
          _normalizeSku(existingSku) == normalized) {
        throw StockItemEngineException(
          'Stock Item SKU "$sku" already belongs to "${existing.name}".',
        );
      }
    }
  }

  static String _normalizeSku(String sku) {
    return sku.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '');
  }

  static bool _itemsAreEquivalent(StockItem first, StockItem second) {
    final firstJson = first.toJson();
    final secondJson = second.toJson();

    if (firstJson.length != secondJson.length) {
      return false;
    }

    for (final entry in firstJson.entries) {
      if (secondJson[entry.key] != entry.value) {
        return false;
      }
    }

    return true;
  }
}
