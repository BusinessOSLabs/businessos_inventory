import 'package:businessos_inventory/models/inventory_transaction.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  InventoryTransaction buildTransaction({
    String id = 'transaction-1',
    InventoryTransactionType type = InventoryTransactionType.purchaseReceipt,
    InventoryTransactionStatus status = InventoryTransactionStatus.completed,
    int quantityChange = 24,
    String? originalTransactionId,
  }) {
    final createdAt = DateTime(2026, 7, 13, 10);

    return InventoryTransaction(
      id: id,
      stockItemId: 'stock-item-1',
      businessEventId: 'business-event-1',
      type: type,
      status: status,
      quantityChange: quantityChange,
      baseUnit: 'bottle',
      sourceSessionId: 'receiving-session-1',
      sourcePurchaseOrderId: 'purchase-order-1',
      originalTransactionId: originalTransactionId,
      unitCost: 2.50,
      reason: 'Supplier delivery accepted',
      createdAt: createdAt,
      completedAt: status == InventoryTransactionStatus.completed
          ? createdAt
          : null,
    );
  }

  test('completed receipt increases stock', () {
    final transaction = buildTransaction();

    expect(transaction.increasesStock, isTrue);
    expect(transaction.decreasesStock, isFalse);
    expect(transaction.absoluteQuantity, 24);
    expect(transaction.affectsStockBalance, isTrue);
  });

  test('completed sale decreases stock', () {
    final transaction = buildTransaction(
      type: InventoryTransactionType.sale,
      quantityChange: -2,
    );

    expect(transaction.decreasesStock, isTrue);
    expect(transaction.increasesStock, isFalse);
    expect(transaction.absoluteQuantity, 2);
  });

  test('draft transaction does not affect stock balance', () {
    final transaction = buildTransaction(
      status: InventoryTransactionStatus.draft,
    );

    expect(transaction.affectsStockBalance, isFalse);
    expect(transaction.completedAt, isNull);
    expect(transaction.isValid, isTrue);
  });

  test('zero quantity change is invalid', () {
    final transaction = buildTransaction(quantityChange: 0);

    expect(transaction.hasValidCoreData, isFalse);
    expect(transaction.isValid, isFalse);
  });

  test('completed transaction requires completion time', () {
    final transaction = InventoryTransaction(
      id: 'transaction-invalid',
      stockItemId: 'stock-item-1',
      businessEventId: 'business-event-1',
      type: InventoryTransactionType.purchaseReceipt,
      status: InventoryTransactionStatus.completed,
      quantityChange: 10,
      baseUnit: 'unit',
      createdAt: DateTime(2026, 7, 13, 10),
    );

    expect(transaction.hasValidCompletionState, isFalse);
    expect(transaction.isValid, isFalse);
  });

  test('reversal requires an original transaction reference', () {
    final transaction = buildTransaction(
      type: InventoryTransactionType.reversal,
      quantityChange: -24,
    );

    expect(transaction.requiresOriginalTransaction, isTrue);
    expect(transaction.hasValidOriginalTransactionReference, isFalse);
    expect(transaction.isValid, isFalse);
  });

  test('valid reversal references original transaction', () {
    final transaction = buildTransaction(
      id: 'transaction-reversal-1',
      type: InventoryTransactionType.reversal,
      quantityChange: -24,
      originalTransactionId: 'transaction-1',
    );

    expect(transaction.hasValidOriginalTransactionReference, isTrue);
    expect(transaction.isValid, isTrue);
  });

  test('transaction cannot reference itself as original', () {
    final transaction = buildTransaction(
      id: 'transaction-1',
      type: InventoryTransactionType.correction,
      originalTransactionId: 'transaction-1',
    );

    expect(transaction.hasValidOriginalTransactionReference, isFalse);
  });

  test('serializes and restores inventory transaction', () {
    final original = buildTransaction();

    final restored = InventoryTransaction.fromJson(original.toJson());

    expect(restored.id, original.id);
    expect(restored.stockItemId, original.stockItemId);
    expect(restored.businessEventId, original.businessEventId);
    expect(restored.type, original.type);
    expect(restored.status, original.status);
    expect(restored.quantityChange, 24);
    expect(restored.unitCost, 2.50);
    expect(restored.isValid, isTrue);
  });
}
