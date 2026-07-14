import '../models/inventory_transaction.dart';

class InventoryEngineException implements Exception {
  final String message;

  const InventoryEngineException(this.message);

  @override
  String toString() => 'InventoryEngineException: $message';
}

class InventoryEngine {
  InventoryEngine._();

  static final Map<String, InventoryTransaction> _transactionsById = {};

  static List<InventoryTransaction> get transactions {
    final result = _transactionsById.values.toList()
      ..sort((first, second) => second.createdAt.compareTo(first.createdAt));

    return List.unmodifiable(result);
  }

  static InventoryTransaction? findTransaction(String transactionId) {
    return _transactionsById[transactionId];
  }

  static List<InventoryTransaction> transactionsForStockItem(
    String stockItemId,
  ) {
    return transactions
        .where((transaction) => transaction.stockItemId == stockItemId)
        .toList();
  }

  static int availableQuantityFor(String stockItemId) {
    return _transactionsById.values
        .where(
          (transaction) =>
              transaction.stockItemId == stockItemId &&
              transaction.affectsStockBalance,
        )
        .fold<int>(
          0,
          (total, transaction) => total + transaction.quantityChange,
        );
  }

  static Map<String, int> buildAvailableBalances() {
    final balances = <String, int>{};

    for (final transaction in _transactionsById.values) {
      if (!transaction.affectsStockBalance) continue;

      balances.update(
        transaction.stockItemId,
        (current) => current + transaction.quantityChange,
        ifAbsent: () => transaction.quantityChange,
      );
    }

    return Map.unmodifiable(balances);
  }

  static InventoryTransaction commit(
    InventoryTransaction transaction, {
    bool allowNegativeInventory = false,
  }) {
    _validateTransaction(transaction);

    final existing = _transactionsById[transaction.id];

    if (existing != null) {
      if (_transactionsAreEquivalent(existing, transaction)) {
        return existing;
      }

      throw InventoryEngineException(
        'Transaction ID "${transaction.id}" already exists '
        'with different data.',
      );
    }

    if (transaction.affectsStockBalance &&
        transaction.quantityChange < 0 &&
        !allowNegativeInventory) {
      final currentBalance = availableQuantityFor(transaction.stockItemId);

      final resultingBalance = currentBalance + transaction.quantityChange;

      if (resultingBalance < 0) {
        throw InventoryEngineException(
          'Transaction would reduce "${transaction.stockItemId}" '
          'below zero. Current balance: $currentBalance. '
          'Requested change: ${transaction.quantityChange}.',
        );
      }
    }

    _transactionsById[transaction.id] = transaction;
    return transaction;
  }

  static List<InventoryTransaction> commitBatch(
    Iterable<InventoryTransaction> transactions, {
    bool allowNegativeInventory = false,
  }) {
    final pending = transactions.toList();

    final duplicateIds = <String>{};
    final seenIds = <String>{};

    for (final transaction in pending) {
      if (!seenIds.add(transaction.id)) {
        duplicateIds.add(transaction.id);
      }
    }

    if (duplicateIds.isNotEmpty) {
      throw InventoryEngineException(
        'Batch contains duplicate transaction IDs: '
        '${duplicateIds.join(', ')}.',
      );
    }

    final temporaryTransactions = Map<String, InventoryTransaction>.from(
      _transactionsById,
    );

    for (final transaction in pending) {
      _validateTransaction(transaction);

      final existing = temporaryTransactions[transaction.id];

      if (existing != null) {
        if (_transactionsAreEquivalent(existing, transaction)) {
          continue;
        }

        throw InventoryEngineException(
          'Transaction ID "${transaction.id}" already exists '
          'with different data.',
        );
      }

      if (transaction.affectsStockBalance &&
          transaction.quantityChange < 0 &&
          !allowNegativeInventory) {
        final currentBalance = temporaryTransactions.values
            .where(
              (item) =>
                  item.stockItemId == transaction.stockItemId &&
                  item.affectsStockBalance,
            )
            .fold<int>(0, (total, item) => total + item.quantityChange);

        final resultingBalance = currentBalance + transaction.quantityChange;

        if (resultingBalance < 0) {
          throw InventoryEngineException(
            'Batch would reduce "${transaction.stockItemId}" '
            'below zero.',
          );
        }
      }

      temporaryTransactions[transaction.id] = transaction;
    }

    _transactionsById
      ..clear()
      ..addAll(temporaryTransactions);

    return pending
        .map((transaction) => _transactionsById[transaction.id]!)
        .toList(growable: false);
  }

  static InventoryTransaction reverse({
    required String originalTransactionId,
    required String reversalTransactionId,
    required String businessEventId,
    required String reason,
    required DateTime reversedAt,
    String? notes,
  }) {
    final original = _transactionsById[originalTransactionId];

    if (original == null) {
      throw InventoryEngineException(
        'Original transaction "$originalTransactionId" was not found.',
      );
    }

    if (!original.isCompleted) {
      throw const InventoryEngineException(
        'Only completed transactions can be reversed.',
      );
    }

    if (original.isReversed) {
      throw InventoryEngineException(
        'Transaction "$originalTransactionId" is already reversed.',
      );
    }

    final reversal = InventoryTransaction(
      id: reversalTransactionId,
      stockItemId: original.stockItemId,
      businessEventId: businessEventId,
      type: InventoryTransactionType.reversal,
      status: InventoryTransactionStatus.completed,
      quantityChange: -original.quantityChange,
      baseUnit: original.baseUnit,
      sourceSessionId: original.sourceSessionId,
      sourcePurchaseOrderId: original.sourcePurchaseOrderId,
      sourceSaleId: original.sourceSaleId,
      sourceReturnId: original.sourceReturnId,
      originalTransactionId: original.id,
      unitCost: original.unitCost,
      unitSellingPrice: original.unitSellingPrice,
      reason: reason,
      notes: notes,
      createdAt: reversedAt,
      completedAt: reversedAt,
      metadata: {...original.metadata, 'reversesTransactionId': original.id},
    );

    commit(reversal, allowNegativeInventory: true);

    _transactionsById[originalTransactionId] = original.copyWith(
      status: InventoryTransactionStatus.reversed,
    );

    return reversal;
  }

  static void restoreTransactions(Iterable<InventoryTransaction> transactions) {
    final restored = <String, InventoryTransaction>{};

    for (final transaction in transactions) {
      _validateTransaction(transaction);

      if (restored.containsKey(transaction.id)) {
        throw InventoryEngineException(
          'Duplicate transaction ID "${transaction.id}" found during restore.',
        );
      }

      restored[transaction.id] = transaction;
    }

    _transactionsById
      ..clear()
      ..addAll(restored);
  }

  static void clearForTesting() {
    _transactionsById.clear();
  }

  static void _validateTransaction(InventoryTransaction transaction) {
    if (!transaction.isValid) {
      throw InventoryEngineException(
        'Inventory transaction "${transaction.id}" is invalid.',
      );
    }

    if (transaction.unitCost != null && transaction.unitCost! < 0) {
      throw const InventoryEngineException('Unit cost cannot be negative.');
    }

    if (transaction.unitSellingPrice != null &&
        transaction.unitSellingPrice! < 0) {
      throw const InventoryEngineException(
        'Unit selling price cannot be negative.',
      );
    }
  }

  static bool _transactionsAreEquivalent(
    InventoryTransaction first,
    InventoryTransaction second,
  ) {
    return first.toJson().toString() == second.toJson().toString();
  }
}
