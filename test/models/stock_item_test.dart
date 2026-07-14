import 'package:businessos_inventory/models/stock_item.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  StockItem buildStockItem() {
    return StockItem(
      id: 'stock-item-1',
      catalogProductId: 'catalog-product-1',
      name: 'Thriller',
      category: 'Music',
      internalSku: 'CD-0001',
      location: 'Shelf A',
      condition: StockItemCondition.good,
      status: StockItemStatus.active,
      tested: true,
      notes: 'Original case included.',
      actualPhotoUrls: const ['photo-1.jpg'],
      costBasis: 4,
      defaultSellingPrice: 12,
      baseUnit: 'copy',
      minimumStockLevel: 1,
      reorderLevel: 2,
      availableQuantity: 3,
      reservedQuantity: 1,
      damagedQuantity: 1,
      createdAt: DateTime(2026, 7, 12, 9),
      updatedAt: DateTime(2026, 7, 12, 9),
    );
  }

  test('calculates total physical quantity', () {
    final stockItem = buildStockItem();

    expect(stockItem.totalPhysicalQuantity, 5);
  });

  test('calculates potential profit per unit', () {
    final stockItem = buildStockItem();

    expect(stockItem.potentialProfitPerUnit, 8);
  });

  test('identifies sellable stock', () {
    final stockItem = buildStockItem();

    expect(stockItem.isSellable, isTrue);
  });

  test('identifies low stock and reorder need', () {
    final stockItem = buildStockItem().copyWith(availableQuantity: 1);

    expect(stockItem.isLowStock, isTrue);
    expect(stockItem.shouldReorder, isTrue);
  });

  test('serializes and restores stock item', () {
    final original = buildStockItem();

    final restored = StockItem.fromJson(original.toJson());

    expect(restored.id, original.id);
    expect(restored.catalogProductId, original.catalogProductId);
    expect(restored.availableQuantity, original.availableQuantity);
    expect(restored.condition, original.condition);
    expect(restored.totalPhysicalQuantity, 5);
  });

  test('sold-out stock is not sellable', () {
    final stockItem = buildStockItem().copyWith(
      status: StockItemStatus.soldOut,
      availableQuantity: 0,
    );

    expect(stockItem.isSellable, isFalse);
  });
}
