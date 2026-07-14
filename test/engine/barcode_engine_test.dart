import 'package:businessos_inventory/engine/barcode_engine.dart';
import 'package:businessos_inventory/models/barcode_mapping.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(BarcodeEngine.clearForTesting);

  BarcodeMapping buildMapping({
    String id = 'mapping-1',
    String barcode = '0 12345 67890 5',
    BarcodeTargetType targetType = BarcodeTargetType.stockItem,
    String? catalogProductId,
    String? stockItemId = 'stock-item-1',
    String? packagingRuleId,
    int quantityMultiplier = 1,
    BarcodeMappingStatus status = BarcodeMappingStatus.active,
  }) {
    final now = DateTime(2026, 7, 13, 3);

    return BarcodeMapping(
      id: id,
      barcode: barcode,
      format: BarcodeFormat.upcA,
      targetType: targetType,
      catalogProductId: catalogProductId,
      stockItemId: stockItemId,
      packagingRuleId: packagingRuleId,
      quantityMultiplier: quantityMultiplier,
      status: status,
      userConfirmed: true,
      source: 'manual',
      createdAt: now,
      updatedAt: now,
    );
  }

  test('commits and resolves a normalized barcode', () {
    BarcodeEngine.commit(buildMapping());

    final result = BarcodeEngine.resolve('012345678905');

    expect(result.status, BarcodeResolutionStatus.matched);
    expect(result.isMatched, isTrue);
    expect(result.mapping?.stockItemId, 'stock-item-1');
    expect(result.quantityMultiplier, 1);
  });

  test('identical retry does not duplicate mapping', () {
    final mapping = buildMapping();

    BarcodeEngine.commit(mapping);
    BarcodeEngine.commit(mapping);

    expect(BarcodeEngine.mappings, hasLength(1));
  });

  test('rejects active duplicate barcode mapping', () {
    BarcodeEngine.commit(buildMapping());

    expect(
      () => BarcodeEngine.commit(
        buildMapping(id: 'mapping-2', stockItemId: 'stock-item-2'),
      ),
      throwsA(isA<BarcodeEngineException>()),
    );
  });

  test('allows inactive mapping with same barcode', () {
    BarcodeEngine.commit(buildMapping());

    BarcodeEngine.commit(
      buildMapping(
        id: 'mapping-inactive',
        stockItemId: 'stock-item-2',
        status: BarcodeMappingStatus.inactive,
      ),
    );

    expect(BarcodeEngine.mappings, hasLength(2));
  });

  test('returns unknown result for missing barcode', () {
    final result = BarcodeEngine.resolve('999999999999');

    expect(result.status, BarcodeResolutionStatus.unknown);
    expect(result.isMatched, isFalse);
  });

  test('returns inactive when no active mapping exists', () {
    BarcodeEngine.commit(buildMapping(status: BarcodeMappingStatus.inactive));

    final result = BarcodeEngine.resolve('012345678905');

    expect(result.status, BarcodeResolutionStatus.inactive);
  });

  test('resolves carton barcode with quantity multiplier', () {
    BarcodeEngine.commit(
      buildMapping(
        id: 'carton-mapping',
        barcode: '9876543210123',
        targetType: BarcodeTargetType.packagingRule,
        stockItemId: null,
        packagingRuleId: 'packaging-rule-1',
        quantityMultiplier: 24,
      ),
    );

    final result = BarcodeEngine.resolve('9876543210123');

    expect(result.isMatched, isTrue);
    expect(result.mapping?.packagingRuleId, 'packaging-rule-1');
    expect(result.quantityMultiplier, 24);
  });

  test('rejects mapping with more than one target', () {
    final mapping = buildMapping(
      catalogProductId: 'catalog-product-1',
      stockItemId: 'stock-item-1',
    );

    expect(
      () => BarcodeEngine.commit(mapping),
      throwsA(isA<BarcodeEngineException>()),
    );
  });

  test('rejects mapping without target', () {
    final mapping = buildMapping(stockItemId: null);

    expect(
      () => BarcodeEngine.commit(mapping),
      throwsA(isA<BarcodeEngineException>()),
    );
  });

  test('rejects zero quantity multiplier', () {
    final mapping = buildMapping(quantityMultiplier: 0);

    expect(
      () => BarcodeEngine.commit(mapping),
      throwsA(isA<BarcodeEngineException>()),
    );
  });

  test('finds mappings for a stock item', () {
    BarcodeEngine.commit(buildMapping());

    final mappings = BarcodeEngine.mappingsForStockItem('stock-item-1');

    expect(mappings, hasLength(1));
  });

  test('restores valid mappings safely', () {
    BarcodeEngine.restoreMappings([
      buildMapping(),
      buildMapping(
        id: 'mapping-2',
        barcode: '9876543210123',
        stockItemId: 'stock-item-2',
      ),
    ]);

    expect(BarcodeEngine.mappings, hasLength(2));
  });
}
