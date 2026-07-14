import 'package:businessos_inventory/models/receiving_session.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  ReceivingSessionLine buildLine({
    int expectedQuantity = 96,
    int previouslyReceivedQuantity = 0,
    int detectedQuantity = 96,
    int acceptedQuantity = 94,
    int damagedQuantity = 2,
    int rejectedQuantity = 0,
  }) {
    return ReceivingSessionLine(
      id: 'receiving-line-1',
      stockItemId: 'stock-item-1',
      productName: 'Peak Milk',
      purchaseOrderLineId: 'purchase-order-line-1',
      baseUnit: 'unit',
      expectedQuantity: expectedQuantity,
      previouslyReceivedQuantity: previouslyReceivedQuantity,
      detectedQuantity: detectedQuantity,
      acceptedQuantity: acceptedQuantity,
      damagedQuantity: damagedQuantity,
      rejectedQuantity: rejectedQuantity,
      verificationStatus: ReceivingVerificationStatus.scannerCounted,
    );
  }

  ReceivingSession buildSession({
    ReceivingSessionStatus status = ReceivingSessionStatus.awaitingConfirmation,
    List<ReceivingSessionLine>? lines,
  }) {
    final now = DateTime(2026, 7, 13, 12);

    return ReceivingSession(
      id: 'receiving-session-1',
      purchaseOrderId: 'purchase-order-1',
      supplierId: 'supplier-1',
      supplierName: 'ABC Wholesale',
      invoiceNumber: 'INV-1001',
      status: status,
      lines: lines ?? [buildLine()],
      startedAt: now,
      updatedAt: now,
    );
  }

  test('calculates receiving totals', () {
    final session = buildSession();

    expect(session.totalDetectedQuantity, 96);
    expect(session.totalAcceptedQuantity, 94);
    expect(session.totalDamagedQuantity, 2);
    expect(session.totalRejectedQuantity, 0);
  });

  test('line tracks fully classified quantity', () {
    final line = buildLine();

    expect(line.totalAccountedQuantity, 96);
    expect(line.isFullyClassified, isTrue);
    expect(line.unresolvedDetectedQuantity, 0);
  });

  test('line detects unresolved scanned quantity', () {
    final line = buildLine(
      detectedQuantity: 96,
      acceptedQuantity: 90,
      damagedQuantity: 2,
    );

    expect(line.unresolvedDetectedQuantity, 4);
    expect(line.isFullyClassified, isFalse);
  });

  test('calculates outstanding expected quantity', () {
    final line = buildLine(
      expectedQuantity: 96,
      detectedQuantity: 94,
      acceptedQuantity: 94,
      damagedQuantity: 0,
    );

    expect(line.remainingExpectedQuantity, 2);
    expect(line.hasShortage, isTrue);
  });

  test('calculates excess accepted quantity', () {
    final line = buildLine(
      expectedQuantity: 96,
      detectedQuantity: 100,
      acceptedQuantity: 100,
      damagedQuantity: 0,
    );

    expect(line.excessQuantity, 4);
  });

  test('open session permits scanning', () {
    final session = buildSession(status: ReceivingSessionStatus.open);

    expect(session.canScan, isTrue);
    expect(session.canComplete, isFalse);
  });

  test('paused session can resume', () {
    final session = buildSession(status: ReceivingSessionStatus.paused);

    expect(session.canResume, isTrue);
    expect(session.canScan, isFalse);
  });

  test('reviewed session can complete', () {
    final session = buildSession();

    expect(session.isFullyReviewed, isTrue);
    expect(session.canComplete, isTrue);
  });

  test('session with unresolved scans cannot complete', () {
    final session = buildSession(
      lines: [
        buildLine(
          detectedQuantity: 96,
          acceptedQuantity: 90,
          damagedQuantity: 2,
        ),
      ],
    );

    expect(session.hasUnresolvedQuantity, isTrue);
    expect(session.canComplete, isFalse);
  });

  test('serializes and restores receiving session', () {
    final original = buildSession();

    final restored = ReceivingSession.fromJson(original.toJson());

    expect(restored.id, original.id);
    expect(restored.purchaseOrderId, original.purchaseOrderId);
    expect(restored.lines, hasLength(1));
    expect(restored.totalAcceptedQuantity, 94);
    expect(restored.totalDamagedQuantity, 2);
    expect(restored.isValid, isTrue);
  });

  test('invalid line cannot account for more than detected', () {
    final line = buildLine(
      detectedQuantity: 10,
      acceptedQuantity: 10,
      damagedQuantity: 2,
    );

    expect(line.isValid, isFalse);
  });
}
