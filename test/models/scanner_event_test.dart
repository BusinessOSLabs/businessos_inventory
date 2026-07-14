import 'package:businessos_inventory/models/scanner_event.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  ScannerEvent buildEvent({
    ScannerEventStatus status = ScannerEventStatus.matched,
    int quantityMultiplier = 1,
    String? barcodeMappingId = 'mapping-1',
  }) {
    return ScannerEvent(
      id: 'scanner-event-1',
      rawValue: ' 012345678905 ',
      normalizedValue: '012345678905',
      inputSource: ScannerInputSource.phoneCamera,
      mode: ScannerMode.receiving,
      status: status,
      barcodeMappingId: barcodeMappingId,
      stockItemId: 'stock-item-1',
      quantityMultiplier: quantityMultiplier,
      detectedAt: DateTime(2026, 7, 13, 18),
      message: 'Barcode matched.',
    );
  }

  test('matched event is recognized', () {
    final event = buildEvent();

    expect(event.isMatched, isTrue);
    expect(event.isUnknown, isFalse);
  });

  test('unknown event is recognized', () {
    final event = buildEvent(
      status: ScannerEventStatus.unknown,
      quantityMultiplier: 0,
      barcodeMappingId: null,
    );

    expect(event.isUnknown, isTrue);
    expect(event.isMatched, isFalse);
  });

  test('matched event requires positive multiplier', () {
    final event = buildEvent(quantityMultiplier: 0);

    expect(event.hasValidQuantityMultiplier, isFalse);
  });

  test('unmatched event uses zero multiplier', () {
    final event = buildEvent(
      status: ScannerEventStatus.unknown,
      quantityMultiplier: 0,
      barcodeMappingId: null,
    );

    expect(event.hasValidQuantityMultiplier, isTrue);
  });

  test('serializes and restores scanner event', () {
    final original = buildEvent();

    final restored = ScannerEvent.fromJson(original.toJson());

    expect(restored.id, original.id);
    expect(restored.normalizedValue, original.normalizedValue);
    expect(restored.inputSource, original.inputSource);
    expect(restored.mode, original.mode);
    expect(restored.status, original.status);
    expect(restored.quantityMultiplier, 1);
  });
}
