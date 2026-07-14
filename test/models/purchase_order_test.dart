import 'package:businessos_inventory/models/purchase_order.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  PurchaseOrderLine buildLine({
    String id = 'line-1',
    int orderedQuantity = 96,
    int receivedQuantity = 0,
    double unitCost = 2,
  }) {
    return PurchaseOrderLine(
      id: id,
      stockItemId: 'stock-item-1',
      productName: 'Peak Milk',
      orderedQuantity: orderedQuantity,
      receivedQuantity: receivedQuantity,
      baseUnit: 'unit',
      packageName: 'Carton',
      unitsPerPackage: 24,
      unitCost: unitCost,
    );
  }

  PurchaseOrder buildOrder({
    PurchaseOrderStatus status = PurchaseOrderStatus.confirmed,
    List<PurchaseOrderLine>? lines,
  }) {
    final now = DateTime(2026, 7, 13, 7);

    return PurchaseOrder(
      id: 'purchase-order-1',
      orderNumber: 'PO-1001',
      supplierId: 'supplier-1',
      supplierName: 'ABC Wholesale',
      status: status,
      orderDate: now,
      expectedDeliveryDate: now.add(const Duration(days: 3)),
      confirmedAt: now,
      currencyCode: 'USD',
      lines: lines ?? [buildLine()],
      deliveryCost: 10,
      taxAmount: 5,
      createdAt: now,
      updatedAt: now,
    );
  }

  test('calculates outstanding quantity', () {
    final line = buildLine(orderedQuantity: 96, receivedQuantity: 94);

    expect(line.outstandingQuantity, 2);
    expect(line.excessQuantity, 0);
  });

  test('calculates excess received quantity', () {
    final line = buildLine(orderedQuantity: 96, receivedQuantity: 100);

    expect(line.outstandingQuantity, 0);
    expect(line.excessQuantity, 4);
  });

  test('calculates expected line cost', () {
    final line = buildLine(orderedQuantity: 24, unitCost: 2.50);

    expect(line.expectedLineCost, 60);
  });

  test('calculates purchase order totals', () {
    final order = buildOrder(
      lines: [
        buildLine(id: 'line-1', orderedQuantity: 24, unitCost: 2),
        PurchaseOrderLine(
          id: 'line-2',
          stockItemId: 'stock-item-2',
          productName: 'Milo',
          orderedQuantity: 10,
          unitCost: 3,
        ),
      ],
    );

    expect(order.totalOrderedQuantity, 34);
    expect(order.subtotal, 78);
    expect(order.totalCost, 93);
  });

  test('identifies partial delivery', () {
    final order = buildOrder(lines: [buildLine(receivedQuantity: 40)]);

    expect(order.isPartiallyReceived, isTrue);
    expect(order.isFullyReceived, isFalse);
  });

  test('identifies full delivery', () {
    final order = buildOrder(lines: [buildLine(receivedQuantity: 96)]);

    expect(order.isFullyReceived, isTrue);
    expect(order.totalOutstandingQuantity, 0);
  });

  test('confirmed order can receive stock', () {
    final order = buildOrder();

    expect(order.canReceive, isTrue);
  });

  test('draft order cannot receive stock', () {
    final order = buildOrder(status: PurchaseOrderStatus.draft);

    expect(order.canReceive, isFalse);
  });

  test('canceled order cannot receive stock', () {
    final order = buildOrder(status: PurchaseOrderStatus.canceled);

    expect(order.canReceive, isFalse);
  });

  test('serializes and restores purchase order', () {
    final original = buildOrder();

    final restored = PurchaseOrder.fromJson(original.toJson());

    expect(restored.id, original.id);
    expect(restored.orderNumber, original.orderNumber);
    expect(restored.supplierName, original.supplierName);
    expect(restored.lines, hasLength(1));
    expect(restored.lines.first.orderedQuantity, 96);
    expect(restored.totalCost, original.totalCost);
    expect(restored.isValid, isTrue);
  });

  test('purchase order requires at least one line', () {
    final order = buildOrder(lines: const []);

    expect(order.isValid, isFalse);
  });
}
