import '../models/purchase_order.dart';

class PurchaseOrderEngineException implements Exception {
  final String message;

  const PurchaseOrderEngineException(this.message);

  @override
  String toString() => 'PurchaseOrderEngineException: $message';
}

class PurchaseOrderEngine {
  PurchaseOrderEngine._();

  static final Map<String, PurchaseOrder> _ordersById = {};

  static List<PurchaseOrder> get orders {
    final result = _ordersById.values.toList()
      ..sort((first, second) => second.orderDate.compareTo(first.orderDate));

    return List.unmodifiable(result);
  }

  static PurchaseOrder? findById(String purchaseOrderId) {
    return _ordersById[purchaseOrderId];
  }

  static bool containsOrder(String purchaseOrderId) {
    return _ordersById.containsKey(purchaseOrderId);
  }

  static PurchaseOrder commit(PurchaseOrder order) {
    _validateOrder(order);

    final existing = _ordersById[order.id];

    if (existing != null) {
      if (_ordersAreEquivalent(existing, order)) {
        return existing;
      }

      throw PurchaseOrderEngineException(
        'Purchase Order ID "${order.id}" already exists with different data.',
      );
    }

    _ensureUniqueOrderNumber(order);

    _ordersById[order.id] = order;
    return order;
  }

  static PurchaseOrder updateDraft(PurchaseOrder order) {
    _validateOrder(order);

    final existing = _ordersById[order.id];

    if (existing == null) {
      throw PurchaseOrderEngineException(
        'Purchase Order "${order.id}" was not found.',
      );
    }

    if (existing.status != PurchaseOrderStatus.draft) {
      throw const PurchaseOrderEngineException(
        'Only draft Purchase Orders can be edited directly.',
      );
    }

    if (order.status != PurchaseOrderStatus.draft) {
      throw const PurchaseOrderEngineException(
        'Draft editing cannot change the Purchase Order status.',
      );
    }

    _ensureUniqueOrderNumber(order, ignoredPurchaseOrderId: order.id);

    _ordersById[order.id] = order;
    return order;
  }

  static bool canTransition({
    required PurchaseOrderStatus from,
    required PurchaseOrderStatus to,
  }) {
    if (from == to) return true;

    return switch (from) {
      PurchaseOrderStatus.draft =>
        to == PurchaseOrderStatus.ordered || to == PurchaseOrderStatus.canceled,

      PurchaseOrderStatus.ordered =>
        to == PurchaseOrderStatus.confirmed ||
            to == PurchaseOrderStatus.canceled,

      PurchaseOrderStatus.confirmed =>
        to == PurchaseOrderStatus.inTransit ||
            to == PurchaseOrderStatus.partiallyDelivered ||
            to == PurchaseOrderStatus.fullyDelivered ||
            to == PurchaseOrderStatus.canceled,

      PurchaseOrderStatus.inTransit =>
        to == PurchaseOrderStatus.partiallyDelivered ||
            to == PurchaseOrderStatus.fullyDelivered ||
            to == PurchaseOrderStatus.canceled,

      PurchaseOrderStatus.partiallyDelivered =>
        to == PurchaseOrderStatus.fullyDelivered ||
            to == PurchaseOrderStatus.closed,

      PurchaseOrderStatus.fullyDelivered => to == PurchaseOrderStatus.closed,

      PurchaseOrderStatus.closed || PurchaseOrderStatus.canceled => false,
    };
  }

  static PurchaseOrder transitionStatus({
    required String purchaseOrderId,
    required PurchaseOrderStatus nextStatus,
    required DateTime changedAt,
  }) {
    final current = _ordersById[purchaseOrderId];

    if (current == null) {
      throw PurchaseOrderEngineException(
        'Purchase Order "$purchaseOrderId" was not found.',
      );
    }

    if (!canTransition(from: current.status, to: nextStatus)) {
      throw PurchaseOrderEngineException(
        'Purchase Order cannot move from '
        '${current.status.name} to ${nextStatus.name}.',
      );
    }

    final updated = current.copyWith(
      status: nextStatus,
      confirmedAt: nextStatus == PurchaseOrderStatus.confirmed
          ? changedAt
          : current.confirmedAt,
      completedAt:
          nextStatus == PurchaseOrderStatus.fullyDelivered ||
              nextStatus == PurchaseOrderStatus.closed
          ? changedAt
          : current.completedAt,
      updatedAt: changedAt,
    );

    _validateStatusConsistency(updated);

    _ordersById[purchaseOrderId] = updated;
    return updated;
  }

  static PurchaseOrder applyReceivedQuantities({
    required String purchaseOrderId,
    required Map<String, int> receivedByLineId,
    required DateTime receivedAt,
    bool allowExcess = false,
  }) {
    final current = _ordersById[purchaseOrderId];

    if (current == null) {
      throw PurchaseOrderEngineException(
        'Purchase Order "$purchaseOrderId" was not found.',
      );
    }

    if (!current.canReceive) {
      throw PurchaseOrderEngineException(
        'Purchase Order "${current.orderNumber}" cannot receive stock '
        'while its status is ${current.status.name}.',
      );
    }

    if (receivedByLineId.isEmpty) {
      throw const PurchaseOrderEngineException(
        'At least one received quantity is required.',
      );
    }

    final knownLineIds = current.lines.map((line) => line.id).toSet();

    for (final entry in receivedByLineId.entries) {
      if (!knownLineIds.contains(entry.key)) {
        throw PurchaseOrderEngineException(
          'Purchase Order line "${entry.key}" was not found.',
        );
      }

      if (entry.value <= 0) {
        throw PurchaseOrderEngineException(
          'Received quantity for line "${entry.key}" must be greater than zero.',
        );
      }
    }

    final updatedLines = current.lines
        .map((line) {
          final receivedNow = receivedByLineId[line.id];

          if (receivedNow == null) {
            return line;
          }

          final newReceivedQuantity = line.receivedQuantity + receivedNow;

          if (!allowExcess && newReceivedQuantity > line.orderedQuantity) {
            throw PurchaseOrderEngineException(
              'Receiving $receivedNow unit(s) for "${line.productName}" '
              'would exceed the ordered quantity. '
              'Ordered: ${line.orderedQuantity}. '
              'Already received: ${line.receivedQuantity}.',
            );
          }

          return line.copyWith(receivedQuantity: newReceivedQuantity);
        })
        .toList(growable: false);

    final isFullyDelivered = updatedLines.every(
      (line) => line.receivedQuantity >= line.orderedQuantity,
    );

    final hasReceivedAnything = updatedLines.any(
      (line) => line.receivedQuantity > 0,
    );

    final nextStatus = isFullyDelivered
        ? PurchaseOrderStatus.fullyDelivered
        : hasReceivedAnything
        ? PurchaseOrderStatus.partiallyDelivered
        : current.status;

    final updated = current.copyWith(
      lines: updatedLines,
      status: nextStatus,
      completedAt: isFullyDelivered ? receivedAt : current.completedAt,
      updatedAt: receivedAt,
    );

    _validateOrder(updated);
    _validateStatusConsistency(updated);

    _ordersById[purchaseOrderId] = updated;
    return updated;
  }

  static List<PurchaseOrder> ordersForSupplier(String supplierName) {
    final normalized = supplierName.trim().toLowerCase();

    if (normalized.isEmpty) return const [];

    return orders
        .where((order) => order.supplierName.trim().toLowerCase() == normalized)
        .toList(growable: false);
  }

  static List<PurchaseOrder> get receivableOrders {
    return orders.where((order) => order.canReceive).toList(growable: false);
  }

  static List<PurchaseOrder> get outstandingOrders {
    return orders
        .where(
          (order) =>
              order.totalOutstandingQuantity > 0 &&
              order.status != PurchaseOrderStatus.canceled &&
              order.status != PurchaseOrderStatus.closed,
        )
        .toList(growable: false);
  }

  static void restoreOrders(Iterable<PurchaseOrder> orders) {
    final restored = <String, PurchaseOrder>{};
    final orderNumbers = <String, String>{};

    for (final order in orders) {
      _validateOrder(order);
      _validateStatusConsistency(order);

      if (restored.containsKey(order.id)) {
        throw PurchaseOrderEngineException(
          'Duplicate Purchase Order ID "${order.id}" found during restore.',
        );
      }

      final normalizedOrderNumber = _normalizeOrderNumber(order.orderNumber);

      final existingOrderId = orderNumbers[normalizedOrderNumber];

      if (existingOrderId != null && existingOrderId != order.id) {
        throw PurchaseOrderEngineException(
          'Purchase Order number "${order.orderNumber}" is duplicated.',
        );
      }

      orderNumbers[normalizedOrderNumber] = order.id;
      restored[order.id] = order;
    }

    _ordersById
      ..clear()
      ..addAll(restored);
  }

  static void clearForTesting() {
    _ordersById.clear();
  }

  static void _validateOrder(PurchaseOrder order) {
    if (!order.isValid) {
      throw PurchaseOrderEngineException(
        'Purchase Order "${order.id}" is invalid.',
      );
    }

    final lineIds = <String>{};

    for (final line in order.lines) {
      if (!lineIds.add(line.id)) {
        throw PurchaseOrderEngineException(
          'Purchase Order contains duplicate line ID "${line.id}".',
        );
      }
    }

    if (order.expectedDeliveryDate != null &&
        order.expectedDeliveryDate!.isBefore(order.orderDate)) {
      throw const PurchaseOrderEngineException(
        'Expected delivery date cannot be before the order date.',
      );
    }
  }

  static void _validateStatusConsistency(PurchaseOrder order) {
    if (order.status == PurchaseOrderStatus.partiallyDelivered &&
        !order.isPartiallyReceived) {
      throw const PurchaseOrderEngineException(
        'Partially delivered status requires a partial received quantity.',
      );
    }

    if (order.status == PurchaseOrderStatus.fullyDelivered &&
        !order.isFullyReceived) {
      throw const PurchaseOrderEngineException(
        'Fully delivered status requires all ordered quantities '
        'to be received.',
      );
    }

    if (order.status == PurchaseOrderStatus.confirmed &&
        order.confirmedAt == null) {
      throw const PurchaseOrderEngineException(
        'Confirmed Purchase Orders require a confirmation date.',
      );
    }

    if ((order.status == PurchaseOrderStatus.fullyDelivered ||
            order.status == PurchaseOrderStatus.closed) &&
        order.completedAt == null) {
      throw const PurchaseOrderEngineException(
        'Completed Purchase Orders require a completion date.',
      );
    }
  }

  static void _ensureUniqueOrderNumber(
    PurchaseOrder order, {
    String? ignoredPurchaseOrderId,
  }) {
    final normalized = _normalizeOrderNumber(order.orderNumber);

    for (final existing in _ordersById.values) {
      if (existing.id == ignoredPurchaseOrderId) continue;

      if (_normalizeOrderNumber(existing.orderNumber) == normalized) {
        throw PurchaseOrderEngineException(
          'Purchase Order number "${order.orderNumber}" already exists.',
        );
      }
    }
  }

  static String _normalizeOrderNumber(String value) {
    return value.trim().toLowerCase().replaceAll(RegExp(r'[\s\-_.]+'), '');
  }

  static bool _ordersAreEquivalent(PurchaseOrder first, PurchaseOrder second) {
    return first.toJson().toString() == second.toJson().toString();
  }
}
