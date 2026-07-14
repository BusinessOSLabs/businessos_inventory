import 'package:businessos_inventory/models/barcode_mapping.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  BarcodeMapping buildMapping() {
    return BarcodeMapping(
      id: 'barcode-mapping-1',
      barcode: ' 0 12345 67890 5 ',
      format: BarcodeFormat.upcA,
      targetType: BarcodeTargetType.stockItem,
      stockItemId: 'stock-item-1',
      quantityMultiplier: 1,
      status: BarcodeMappingStatus.active,
      userConfirmed: true,
      source: 'manual',
      createdAt: DateTime(2026, 7, 13, 8),
      updatedAt: DateTime(2026, 7, 13, 8),
    );
  }

  test('normalizes barcode by removing spaces', () {
    final mapping = buildMapping();

    expect(mapping.normalizedBarcode, '012345678905');
  });

  test('recognizes a valid stock-item target', () {
    final mapping = buildMapping();

    expect(mapping.hasValidTarget, isTrue);
  });

  test('rejects missing target reference', () {
    final mapping = buildMapping().copyWith(stockItemId: '');

    expect(mapping.hasValidTarget, isFalse);
  });

  test('requires a positive quantity multiplier', () {
    final mapping = buildMapping().copyWith(quantityMultiplier: 0);

    expect(mapping.hasValidQuantityMultiplier, isFalse);
  });

  test('serializes and restores barcode mapping', () {
    final original = buildMapping();

    final restored = BarcodeMapping.fromJson(original.toJson());

    expect(restored.id, original.id);
    expect(restored.normalizedBarcode, original.normalizedBarcode);
    expect(restored.targetType, original.targetType);
    expect(restored.stockItemId, original.stockItemId);
    expect(restored.quantityMultiplier, 1);
    expect(restored.userConfirmed, isTrue);
  });

  test('inactive mapping is not active', () {
    final mapping = buildMapping().copyWith(
      status: BarcodeMappingStatus.inactive,
    );

    expect(mapping.isActive, isFalse);
  });
}
