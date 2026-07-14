import 'package:businessos_inventory/engine/business_event_engine.dart';
import 'package:businessos_inventory/engine/inventory_engine.dart';
import 'package:businessos_inventory/engine/purchase_order_engine.dart';
import 'package:businessos_inventory/engine/receiving_commit_coordinator.dart';
import 'package:businessos_inventory/engine/receiving_session_engine.dart';
import 'package:businessos_inventory/models/purchase_order.dart';
import 'package:businessos_inventory/models/receiving_session.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() {
    BusinessEventEngine.clearForTesting();
    InventoryEngine.clearForTesting();
    PurchaseOrderEngine.clearForTesting();
    ReceivingSessionEngine.clearForTesting();
  });

  PurchaseOrder buildPurchaseOrder({int orderedQuantity = 96}) {
    final now = DateTime(2026, 7, 13, 8);

    return PurchaseOrder(
      id: 'purchase-order-1',
      orderNumber: 'PO-1001',
      supplierName: 'ABC Wholesale',
      status: PurchaseOrderStatus.confirmed,
      orderDate: now,
      confirmedAt: now,
      currencyCode: 'USD',
      lines: [
        PurchaseOrderLine(
          id: 'purchase-order-line-1',
          stockItemId: 'stock-item-1',
          productName: 'Peak Milk',
          orderedQuantity: orderedQuantity,
          unitCost: 2,
        ),
      ],
      createdAt: now,
      updatedAt: now,
    );
  }

  ReceivingSession buildReceivingSession({
    String id = 'receiving-session-1',
    String? purchaseOrderId = 'purchase-order-1',
    int acceptedQuantity = 94,
    int damagedQuantity = 2,
  }) {
    final now = DateTime(2026, 7, 13, 10);

    return ReceivingSession(
      id: id,
      purchaseOrderId: purchaseOrderId,
      supplierName: 'ABC Wholesale',
      invoiceNumber: 'INV-1001',
      status: ReceivingSessionStatus.awaitingConfirmation,
      lines: [
        ReceivingSessionLine(
          id: 'receiving-line-1',
          stockItemId: 'stock-item-1',
          productName: 'Peak Milk',
          purchaseOrderLineId: purchaseOrderId == null
              ? null
              : 'purchase-order-line-1',
          baseUnit: 'unit',
          expectedQuantity: purchaseOrderId == null ? 0 : 96,
          detectedQuantity: acceptedQuantity + damagedQuantity,
          acceptedQuantity: acceptedQuantity,
          damagedQuantity: damagedQuantity,
          verificationStatus: ReceivingVerificationStatus.scannerCounted,
        ),
      ],
      startedAt: now,
      updatedAt: now,
    );
  }

  test('commits receiving session, event, inventory, and order', () {
    PurchaseOrderEngine.commit(buildPurchaseOrder());

    ReceivingSessionEngine.commit(buildReceivingSession());

    final result = ReceivingCommitCoordinator.commit(
      sessionId: 'receiving-session-1',
      businessEventId: 'business-event-1',
      transactionIdByReceivingLineId: const {
        'receiving-line-1': 'transaction-1',
      },
      committedAt: DateTime(2026, 7, 13, 11),
    );

    expect(result.session.status, ReceivingSessionStatus.completed);

    expect(result.inventoryTransactions, hasLength(1));

    expect(InventoryEngine.availableQuantityFor('stock-item-1'), 94);

    final order = PurchaseOrderEngine.findById('purchase-order-1');

    expect(order?.status, PurchaseOrderStatus.partiallyDelivered);

    expect(order?.lines.first.receivedQuantity, 94);

    expect(order?.lines.first.outstandingQuantity, 2);

    expect(BusinessEventEngine.events, hasLength(1));
  });

  test('fully accepted delivery completes Purchase Order', () {
    PurchaseOrderEngine.commit(buildPurchaseOrder());

    ReceivingSessionEngine.commit(
      buildReceivingSession(acceptedQuantity: 96, damagedQuantity: 0),
    );

    ReceivingCommitCoordinator.commit(
      sessionId: 'receiving-session-1',
      businessEventId: 'business-event-1',
      transactionIdByReceivingLineId: const {
        'receiving-line-1': 'transaction-1',
      },
      committedAt: DateTime(2026, 7, 13, 11),
    );

    final order = PurchaseOrderEngine.findById('purchase-order-1');

    expect(order?.status, PurchaseOrderStatus.fullyDelivered);

    expect(InventoryEngine.availableQuantityFor('stock-item-1'), 96);
  });

  test('supports unplanned delivery without Purchase Order', () {
    ReceivingSessionEngine.commit(
      buildReceivingSession(
        purchaseOrderId: null,
        acceptedQuantity: 10,
        damagedQuantity: 0,
      ),
    );

    final result = ReceivingCommitCoordinator.commit(
      sessionId: 'receiving-session-1',
      businessEventId: 'business-event-1',
      transactionIdByReceivingLineId: const {
        'receiving-line-1': 'transaction-1',
      },
      committedAt: DateTime(2026, 7, 13, 11),
    );

    expect(result.inventoryTransactions, hasLength(1));

    expect(result.inventoryTransactions.first.type.name, 'unplannedDelivery');

    expect(InventoryEngine.availableQuantityFor('stock-item-1'), 10);
  });

  test('session not ready for completion changes nothing', () {
    final now = DateTime(2026, 7, 13, 10);

    ReceivingSessionEngine.commit(
      ReceivingSession(
        id: 'receiving-session-1',
        supplierName: 'ABC Wholesale',
        status: ReceivingSessionStatus.open,
        lines: const [],
        startedAt: now,
        updatedAt: now,
      ),
    );

    expect(
      () => ReceivingCommitCoordinator.commit(
        sessionId: 'receiving-session-1',
        businessEventId: 'business-event-1',
        transactionIdByReceivingLineId: const {},
        committedAt: DateTime(2026, 7, 13, 11),
      ),
      throwsA(isA<ReceivingCommitException>()),
    );

    expect(BusinessEventEngine.events, isEmpty);
    expect(InventoryEngine.transactions, isEmpty);
  });

  test('missing transaction ID changes nothing', () {
    PurchaseOrderEngine.commit(buildPurchaseOrder());

    ReceivingSessionEngine.commit(buildReceivingSession());

    expect(
      () => ReceivingCommitCoordinator.commit(
        sessionId: 'receiving-session-1',
        businessEventId: 'business-event-1',
        transactionIdByReceivingLineId: const {},
        committedAt: DateTime(2026, 7, 13, 11),
      ),
      throwsA(isA<ReceivingCommitException>()),
    );

    expect(BusinessEventEngine.events, isEmpty);
    expect(InventoryEngine.transactions, isEmpty);

    expect(
      PurchaseOrderEngine.findById(
        'purchase-order-1',
      )?.lines.first.receivedQuantity,
      0,
    );
  });

  test('Purchase Order failure rolls back event and inventory', () {
    PurchaseOrderEngine.commit(buildPurchaseOrder(orderedQuantity: 50));

    ReceivingSessionEngine.commit(
      buildReceivingSession(acceptedQuantity: 94, damagedQuantity: 2),
    );

    expect(
      () => ReceivingCommitCoordinator.commit(
        sessionId: 'receiving-session-1',
        businessEventId: 'business-event-1',
        transactionIdByReceivingLineId: const {
          'receiving-line-1': 'transaction-1',
        },
        committedAt: DateTime(2026, 7, 13, 11),
      ),
      throwsA(isA<ReceivingCommitException>()),
    );

    expect(BusinessEventEngine.events, isEmpty);
    expect(InventoryEngine.transactions, isEmpty);

    expect(InventoryEngine.availableQuantityFor('stock-item-1'), 0);

    expect(
      PurchaseOrderEngine.findById(
        'purchase-order-1',
      )?.lines.first.receivedQuantity,
      0,
    );

    expect(
      ReceivingSessionEngine.findById('receiving-session-1')?.status,
      ReceivingSessionStatus.awaitingConfirmation,
    );
  });
}
