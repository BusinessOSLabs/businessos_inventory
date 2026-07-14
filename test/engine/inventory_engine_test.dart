import 'package:businessos_inventory/engine/inventory_engine.dart';
import 'package:businessos_inventory/models/inventory_transaction.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(InventoryEngine.clearForTesting);

  InventoryTransaction transaction({
    required String id,
    required int quantityChange,
    InventoryTransactionType type = InventoryTransactionType.purchaseReceipt,
    String stockItemId = 'stock-item-1',
  }) {
    final now = DateTime(2026, 7, 13, 11);

    return InventoryTransaction(
      id: id,
      stockItemId: stockItemId,
      businessEventId: 'event-$id',
      type: type,
      status: InventoryTransactionStatus.completed,
      quantityChange: quantityChange,
      baseUnit: 'unit',
      createdAt: now,
      completedAt: now,
    );
  }

  test('calculates balance from completed transactions', () {
    InventoryEngine.commit(transaction(id: 'receive-1', quantityChange: 24));

    InventoryEngine.commit(
      transaction(
        id: 'sale-1',
        quantityChange: -3,
        type: InventoryTransactionType.sale,
      ),
    );

    expect(InventoryEngine.availableQuantityFor('stock-item-1'), 21);
  });

  test('identical retry does not duplicate stock', () {
    final receipt = transaction(id: 'receive-1', quantityChange: 24);

    InventoryEngine.commit(receipt);
    InventoryEngine.commit(receipt);

    expect(InventoryEngine.transactions, hasLength(1));
    expect(InventoryEngine.availableQuantityFor('stock-item-1'), 24);
  });

  test('duplicate ID with different data is rejected', () {
    InventoryEngine.commit(transaction(id: 'receive-1', quantityChange: 24));

    expect(
      () => InventoryEngine.commit(
        transaction(id: 'receive-1', quantityChange: 48),
      ),
      throwsA(isA<InventoryEngineException>()),
    );
  });

  test('blocks inventory from going below zero', () {
    InventoryEngine.commit(transaction(id: 'receive-1', quantityChange: 2));

    expect(
      () => InventoryEngine.commit(
        transaction(
          id: 'sale-1',
          quantityChange: -3,
          type: InventoryTransactionType.sale,
        ),
      ),
      throwsA(isA<InventoryEngineException>()),
    );

    expect(InventoryEngine.availableQuantityFor('stock-item-1'), 2);
  });

  test('draft transactions do not affect stock balance', () {
    final now = DateTime(2026, 7, 13, 11);

    final draft = InventoryTransaction(
      id: 'draft-1',
      stockItemId: 'stock-item-1',
      businessEventId: 'event-draft-1',
      type: InventoryTransactionType.purchaseReceipt,
      status: InventoryTransactionStatus.draft,
      quantityChange: 20,
      baseUnit: 'unit',
      createdAt: now,
    );

    InventoryEngine.commit(draft);

    expect(InventoryEngine.availableQuantityFor('stock-item-1'), 0);
  });

  test('batch commit is atomic when one transaction fails', () {
    InventoryEngine.commit(
      transaction(id: 'receive-existing', quantityChange: 5),
    );

    final batch = [
      transaction(id: 'receive-2', quantityChange: 10),
      transaction(
        id: 'sale-too-large',
        quantityChange: -20,
        type: InventoryTransactionType.sale,
      ),
    ];

    expect(
      () => InventoryEngine.commitBatch(batch),
      throwsA(isA<InventoryEngineException>()),
    );

    expect(InventoryEngine.availableQuantityFor('stock-item-1'), 5);
    expect(InventoryEngine.findTransaction('receive-2'), isNull);
  });

  test('reversal restores the previous stock balance', () {
    InventoryEngine.commit(transaction(id: 'receive-1', quantityChange: 24));

    InventoryEngine.commit(
      transaction(
        id: 'sale-1',
        quantityChange: -4,
        type: InventoryTransactionType.sale,
      ),
    );

    InventoryEngine.reverse(
      originalTransactionId: 'sale-1',
      reversalTransactionId: 'reversal-1',
      businessEventId: 'event-reversal-1',
      reason: 'Sale entered by mistake',
      reversedAt: DateTime(2026, 7, 13, 12),
    );

    expect(InventoryEngine.availableQuantityFor('stock-item-1'), 24);

    expect(
      InventoryEngine.findTransaction('sale-1')?.status,
      InventoryTransactionStatus.reversed,
    );
  });

  test('builds balances for multiple stock items', () {
    InventoryEngine.commit(
      transaction(id: 'receive-a', quantityChange: 10, stockItemId: 'stock-a'),
    );

    InventoryEngine.commit(
      transaction(id: 'receive-b', quantityChange: 25, stockItemId: 'stock-b'),
    );

    final balances = InventoryEngine.buildAvailableBalances();

    expect(balances['stock-a'], 10);
    expect(balances['stock-b'], 25);
  });
}
