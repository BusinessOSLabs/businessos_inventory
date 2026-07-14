import 'package:businessos_inventory/engine/receiving_session_engine.dart';
import 'package:businessos_inventory/models/receiving_session.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(ReceivingSessionEngine.clearForTesting);

  ReceivingSessionLine line({
    int detectedQuantity = 0,
    int acceptedQuantity = 0,
    int damagedQuantity = 0,
    int rejectedQuantity = 0,
  }) {
    return ReceivingSessionLine(
      id: 'line-1',
      stockItemId: 'stock-item-1',
      productName: 'Peak Milk',
      purchaseOrderLineId: 'po-line-1',
      baseUnit: 'unit',
      expectedQuantity: 96,
      detectedQuantity: detectedQuantity,
      acceptedQuantity: acceptedQuantity,
      damagedQuantity: damagedQuantity,
      rejectedQuantity: rejectedQuantity,
    );
  }

  ReceivingSession session({
    ReceivingSessionStatus status = ReceivingSessionStatus.draft,
    List<ReceivingSessionLine>? lines,
    DateTime? pausedAt,
    DateTime? completedAt,
    DateTime? canceledAt,
  }) {
    final now = DateTime(2026, 7, 13, 13);

    return ReceivingSession(
      id: 'session-1',
      purchaseOrderId: 'purchase-order-1',
      supplierName: 'ABC Wholesale',
      status: status,
      lines: lines ?? [line()],
      startedAt: now,
      updatedAt: now,
      pausedAt: pausedAt,
      completedAt: completedAt,
      canceledAt: canceledAt,
    );
  }

  test('commits and opens a draft session', () {
    ReceivingSessionEngine.commit(session());

    final opened = ReceivingSessionEngine.open(
      sessionId: 'session-1',
      openedAt: DateTime(2026, 7, 13, 14),
    );

    expect(opened.status, ReceivingSessionStatus.open);
    expect(opened.canScan, isTrue);
  });

  test('pauses and resumes an open session', () {
    ReceivingSessionEngine.commit(session(status: ReceivingSessionStatus.open));

    final paused = ReceivingSessionEngine.pause(
      sessionId: 'session-1',
      pausedAt: DateTime(2026, 7, 13, 14),
    );

    expect(paused.status, ReceivingSessionStatus.paused);
    expect(paused.pausedAt, isNotNull);

    final resumed = ReceivingSessionEngine.resume(
      sessionId: 'session-1',
      resumedAt: DateTime(2026, 7, 13, 15),
    );

    expect(resumed.status, ReceivingSessionStatus.open);
    expect(resumed.pausedAt, isNull);
  });

  test('adds detected quantity while session is open', () {
    ReceivingSessionEngine.commit(session(status: ReceivingSessionStatus.open));

    final updated = ReceivingSessionEngine.addDetectedQuantity(
      sessionId: 'session-1',
      lineId: 'line-1',
      quantity: 24,
      detectedAt: DateTime(2026, 7, 13, 14),
      packagingRuleId: 'carton-rule-1',
    );

    expect(updated.lines.first.detectedQuantity, 24);
    expect(updated.lines.first.packagingRuleId, 'carton-rule-1');
  });

  test('cannot scan while paused', () {
    ReceivingSessionEngine.commit(
      session(
        status: ReceivingSessionStatus.paused,
        pausedAt: DateTime(2026, 7, 13, 14),
      ),
    );

    expect(
      () => ReceivingSessionEngine.addDetectedQuantity(
        sessionId: 'session-1',
        lineId: 'line-1',
        quantity: 1,
        detectedAt: DateTime(2026, 7, 13, 15),
      ),
      throwsA(isA<ReceivingSessionEngineException>()),
    );
  });

  test('classifies detected stock', () {
    ReceivingSessionEngine.commit(
      session(
        status: ReceivingSessionStatus.open,
        lines: [line(detectedQuantity: 96)],
      ),
    );

    final updated = ReceivingSessionEngine.classifyLine(
      sessionId: 'session-1',
      lineId: 'line-1',
      acceptedQuantity: 94,
      damagedQuantity: 2,
      rejectedQuantity: 0,
      verificationStatus: ReceivingVerificationStatus.scannerCounted,
      reviewedAt: DateTime(2026, 7, 13, 14),
    );

    expect(updated.lines.first.acceptedQuantity, 94);
    expect(updated.lines.first.damagedQuantity, 2);
    expect(updated.lines.first.isFullyClassified, isTrue);
  });

  test('cannot classify more than detected', () {
    ReceivingSessionEngine.commit(
      session(
        status: ReceivingSessionStatus.open,
        lines: [line(detectedQuantity: 10)],
      ),
    );

    expect(
      () => ReceivingSessionEngine.classifyLine(
        sessionId: 'session-1',
        lineId: 'line-1',
        acceptedQuantity: 10,
        damagedQuantity: 1,
        rejectedQuantity: 0,
        verificationStatus: ReceivingVerificationStatus.scannerCounted,
        reviewedAt: DateTime(2026, 7, 13, 14),
      ),
      throwsA(isA<ReceivingSessionEngineException>()),
    );
  });

  test('fully reviewed session requests confirmation', () {
    ReceivingSessionEngine.commit(
      session(
        status: ReceivingSessionStatus.awaitingReview,
        lines: [
          line(detectedQuantity: 96, acceptedQuantity: 94, damagedQuantity: 2),
        ],
      ),
    );

    final updated = ReceivingSessionEngine.requestConfirmation(
      sessionId: 'session-1',
      requestedAt: DateTime(2026, 7, 13, 15),
    );

    expect(updated.status, ReceivingSessionStatus.awaitingConfirmation);
    expect(updated.canComplete, isTrue);
  });

  test('unresolved quantities block confirmation', () {
    ReceivingSessionEngine.commit(
      session(
        status: ReceivingSessionStatus.awaitingReview,
        lines: [
          line(detectedQuantity: 96, acceptedQuantity: 90, damagedQuantity: 2),
        ],
      ),
    );

    expect(
      () => ReceivingSessionEngine.requestConfirmation(
        sessionId: 'session-1',
        requestedAt: DateTime(2026, 7, 13, 15),
      ),
      throwsA(isA<ReceivingSessionEngineException>()),
    );
  });

  test('completes a confirmed session', () {
    ReceivingSessionEngine.commit(
      session(
        status: ReceivingSessionStatus.awaitingConfirmation,
        lines: [
          line(detectedQuantity: 96, acceptedQuantity: 94, damagedQuantity: 2),
        ],
      ),
    );

    final completed = ReceivingSessionEngine.complete(
      sessionId: 'session-1',
      completedAt: DateTime(2026, 7, 13, 16),
    );

    expect(completed.status, ReceivingSessionStatus.completed);
    expect(completed.completedAt, isNotNull);
  });

  test('completed session cannot be canceled', () {
    ReceivingSessionEngine.commit(
      session(
        status: ReceivingSessionStatus.completed,
        lines: [line(detectedQuantity: 96, acceptedQuantity: 96)],
        completedAt: DateTime(2026, 7, 13, 16),
      ),
    );

    expect(
      () => ReceivingSessionEngine.cancel(
        sessionId: 'session-1',
        canceledAt: DateTime(2026, 7, 13, 17),
      ),
      throwsA(isA<ReceivingSessionEngineException>()),
    );
  });

  test('blocks two active sessions for one Purchase Order', () {
    ReceivingSessionEngine.commit(session());

    final second = ReceivingSession(
      id: 'session-2',
      purchaseOrderId: 'purchase-order-1',
      supplierName: 'ABC Wholesale',
      startedAt: DateTime(2026, 7, 13, 14),
      updatedAt: DateTime(2026, 7, 13, 14),
    );

    expect(
      () => ReceivingSessionEngine.commit(second),
      throwsA(isA<ReceivingSessionEngineException>()),
    );
  });

  test('allows a new session after previous one is completed', () {
    ReceivingSessionEngine.commit(
      session(
        status: ReceivingSessionStatus.completed,
        lines: [line(detectedQuantity: 96, acceptedQuantity: 96)],
        completedAt: DateTime(2026, 7, 13, 16),
      ),
    );

    final second = ReceivingSession(
      id: 'session-2',
      purchaseOrderId: 'purchase-order-1',
      supplierName: 'ABC Wholesale',
      startedAt: DateTime(2026, 7, 14, 10),
      updatedAt: DateTime(2026, 7, 14, 10),
    );

    ReceivingSessionEngine.commit(second);

    expect(ReceivingSessionEngine.sessions, hasLength(2));
  });
}
