import 'package:businessos_inventory/engine/purchase_order_engine.dart';
import 'package:businessos_inventory/models/purchase_order.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(PurchaseOrderEngine.clearForTesting);

  PurchaseOrderLine line({
    String id = 'line-1',
    String stockItemId = 'stock-item-1',
    String productName = 'Peak Milk',
    int orderedQuantity = 96,
    int receivedQuantity = 0,
  }) {
    return PurchaseOrderLine(
      id: id,
      stockItemId: stockItemId,
      productName: productName,
      orderedQuantity: orderedQuantity,
      receivedQuantity: receivedQuantity,
      baseUnit: 'unit',
      packageName: 'Carton',
      unitsPerPackage: 24,
      unitCost: 2,
    );
  }

  PurchaseOrder order({
    String id = 'purchase-order-1',
    String orderNumber = 'PO-1001',
    PurchaseOrderStatus status = PurchaseOrderStatus.draft,
    List<PurchaseOrderLine>? lines,
    DateTime? confirmedAt,
    DateTime? completedAt,
  }) {
    final now = DateTime(2026, 7, 13, 8);

    return PurchaseOrder(
      id: id,
      orderNumber: orderNumber,
      supplierId: 'supplier-1',
      supplierName: 'ABC Wholesale',
      status: status,
      orderDate: now,
      expectedDeliveryDate: now.add(const Duration(days: 2)),
      confirmedAt: confirmedAt,
      completedAt: completedAt,
      currencyCode: 'USD',
      lines: lines ?? [line()],
      createdAt: now,
      updatedAt: now,
    );
  }

  test('commits a valid draft Purchase Order', () {
    final purchaseOrder = order();

    final committed = PurchaseOrderEngine.commit(purchaseOrder);

    expect(committed.id, purchaseOrder.id);
    expect(PurchaseOrderEngine.orders, hasLength(1));
  });

  test('identical retry does not duplicate Purchase Order', () {
    final purchaseOrder = order();

    PurchaseOrderEngine.commit(purchaseOrder);
    PurchaseOrderEngine.commit(purchaseOrder);

    expect(PurchaseOrderEngine.orders, hasLength(1));
  });

  test('duplicate order number is rejected', () {
    PurchaseOrderEngine.commit(order());

    expect(
      () => PurchaseOrderEngine.commit(
        order(id: 'purchase-order-2', orderNumber: 'PO 1001'),
      ),
      throwsA(isA<PurchaseOrderEngineException>()),
    );
  });

  test('draft may transition to ordered', () {
    PurchaseOrderEngine.commit(order());

    final updated = PurchaseOrderEngine.transitionStatus(
      purchaseOrderId: 'purchase-order-1',
      nextStatus: PurchaseOrderStatus.ordered,
      changedAt: DateTime(2026, 7, 13, 9),
    );

    expect(updated.status, PurchaseOrderStatus.ordered);
  });

  test('ordered may transition to confirmed', () {
    PurchaseOrderEngine.commit(order(status: PurchaseOrderStatus.ordered));

    final updated = PurchaseOrderEngine.transitionStatus(
      purchaseOrderId: 'purchase-order-1',
      nextStatus: PurchaseOrderStatus.confirmed,
      changedAt: DateTime(2026, 7, 13, 9),
    );

    expect(updated.status, PurchaseOrderStatus.confirmed);
    expect(updated.confirmedAt, isNotNull);
  });

  test('closed order cannot transition again', () {
    final completedAt = DateTime(2026, 7, 13, 10);

    PurchaseOrderEngine.commit(
      order(
        status: PurchaseOrderStatus.closed,
        lines: [line(receivedQuantity: 96)],
        confirmedAt: DateTime(2026, 7, 13, 9),
        completedAt: completedAt,
      ),
    );

    expect(
      () => PurchaseOrderEngine.transitionStatus(
        purchaseOrderId: 'purchase-order-1',
        nextStatus: PurchaseOrderStatus.ordered,
        changedAt: DateTime(2026, 7, 13, 11),
      ),
      throwsA(isA<PurchaseOrderEngineException>()),
    );
  });

  test('receiving partial quantity updates outstanding stock', () {
    PurchaseOrderEngine.commit(
      order(
        status: PurchaseOrderStatus.confirmed,
        confirmedAt: DateTime(2026, 7, 13, 9),
      ),
    );

    final updated = PurchaseOrderEngine.applyReceivedQuantities(
      purchaseOrderId: 'purchase-order-1',
      receivedByLineId: const {'line-1': 94},
      receivedAt: DateTime(2026, 7, 13, 10),
    );

    expect(updated.status, PurchaseOrderStatus.partiallyDelivered);
    expect(updated.lines.first.receivedQuantity, 94);
    expect(updated.lines.first.outstandingQuantity, 2);
  });

  test('receiving remaining quantity fully delivers order', () {
    PurchaseOrderEngine.commit(
      order(
        status: PurchaseOrderStatus.partiallyDelivered,
        lines: [line(receivedQuantity: 94)],
        confirmedAt: DateTime(2026, 7, 13, 9),
      ),
    );

    final updated = PurchaseOrderEngine.applyReceivedQuantities(
      purchaseOrderId: 'purchase-order-1',
      receivedByLineId: const {'line-1': 2},
      receivedAt: DateTime(2026, 7, 13, 10),
    );

    expect(updated.status, PurchaseOrderStatus.fullyDelivered);
    expect(updated.lines.first.receivedQuantity, 96);
    expect(updated.totalOutstandingQuantity, 0);
    expect(updated.completedAt, isNotNull);
  });

  test('receiving excess quantity requires explicit permission', () {
    PurchaseOrderEngine.commit(
      order(
        status: PurchaseOrderStatus.confirmed,
        confirmedAt: DateTime(2026, 7, 13, 9),
      ),
    );

    expect(
      () => PurchaseOrderEngine.applyReceivedQuantities(
        purchaseOrderId: 'purchase-order-1',
        receivedByLineId: const {'line-1': 100},
        receivedAt: DateTime(2026, 7, 13, 10),
      ),
      throwsA(isA<PurchaseOrderEngineException>()),
    );
  });

  test('explicit excess receipt may be accepted', () {
    PurchaseOrderEngine.commit(
      order(
        status: PurchaseOrderStatus.confirmed,
        confirmedAt: DateTime(2026, 7, 13, 9),
      ),
    );

    final updated = PurchaseOrderEngine.applyReceivedQuantities(
      purchaseOrderId: 'purchase-order-1',
      receivedByLineId: const {'line-1': 100},
      receivedAt: DateTime(2026, 7, 13, 10),
      allowExcess: true,
    );

    expect(updated.lines.first.receivedQuantity, 100);
    expect(updated.lines.first.excessQuantity, 4);
    expect(updated.status, PurchaseOrderStatus.fullyDelivered);
  });

  test('draft Purchase Order cannot receive stock', () {
    PurchaseOrderEngine.commit(order());

    expect(
      () => PurchaseOrderEngine.applyReceivedQuantities(
        purchaseOrderId: 'purchase-order-1',
        receivedByLineId: const {'line-1': 10},
        receivedAt: DateTime(2026, 7, 13, 10),
      ),
      throwsA(isA<PurchaseOrderEngineException>()),
    );
  });

  test('canceled Purchase Order cannot receive stock', () {
    PurchaseOrderEngine.commit(order(status: PurchaseOrderStatus.canceled));

    expect(
      () => PurchaseOrderEngine.applyReceivedQuantities(
        purchaseOrderId: 'purchase-order-1',
        receivedByLineId: const {'line-1': 10},
        receivedAt: DateTime(2026, 7, 13, 10),
      ),
      throwsA(isA<PurchaseOrderEngineException>()),
    );
  });

  test('unknown Purchase Order line is rejected', () {
    PurchaseOrderEngine.commit(
      order(
        status: PurchaseOrderStatus.confirmed,
        confirmedAt: DateTime(2026, 7, 13, 9),
      ),
    );

    expect(
      () => PurchaseOrderEngine.applyReceivedQuantities(
        purchaseOrderId: 'purchase-order-1',
        receivedByLineId: const {'missing-line': 1},
        receivedAt: DateTime(2026, 7, 13, 10),
      ),
      throwsA(isA<PurchaseOrderEngineException>()),
    );
  });

  test('lists receivable and outstanding orders', () {
    PurchaseOrderEngine.commit(
      order(
        status: PurchaseOrderStatus.confirmed,
        confirmedAt: DateTime(2026, 7, 13, 9),
      ),
    );

    expect(PurchaseOrderEngine.receivableOrders, hasLength(1));
    expect(PurchaseOrderEngine.outstandingOrders, hasLength(1));
  });
}
