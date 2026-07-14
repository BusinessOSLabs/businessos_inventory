import '../models/business_event.dart';
import '../models/inventory_transaction.dart';
import '../models/receiving_session.dart';
import 'business_event_engine.dart';
import 'inventory_engine.dart';
import 'purchase_order_engine.dart';
import 'receiving_session_engine.dart';

class ReceivingCommitException implements Exception {
  final String message;

  const ReceivingCommitException(this.message);

  @override
  String toString() => 'ReceivingCommitException: $message';
}

class ReceivingCommitResult {
  final ReceivingSession session;
  final BusinessEvent businessEvent;
  final List<InventoryTransaction> inventoryTransactions;

  const ReceivingCommitResult({
    required this.session,
    required this.businessEvent,
    required this.inventoryTransactions,
  });
}

class ReceivingCommitCoordinator {
  ReceivingCommitCoordinator._();

  static ReceivingCommitResult commit({
    required String sessionId,
    required String businessEventId,
    required Map<String, String> transactionIdByReceivingLineId,
    required DateTime committedAt,
    String? notes,
  }) {
    final session = ReceivingSessionEngine.findById(sessionId);

    if (session == null) {
      throw ReceivingCommitException(
        'Receiving Session "$sessionId" was not found.',
      );
    }

    if (!session.canComplete) {
      throw const ReceivingCommitException(
        'Receiving Session is not ready for final confirmation.',
      );
    }

    final acceptedLines = session.lines
        .where((line) => line.acceptedQuantity > 0)
        .toList(growable: false);

    if (acceptedLines.isEmpty) {
      throw const ReceivingCommitException(
        'Receiving Session contains no accepted stock.',
      );
    }

    _validateTransactionIds(
      acceptedLines: acceptedLines,
      transactionIdByReceivingLineId: transactionIdByReceivingLineId,
    );

    final transactionIds = acceptedLines
        .map((line) => transactionIdByReceivingLineId[line.id]!)
        .toList(growable: false);

    final transactions = acceptedLines
        .map((line) {
          return InventoryTransaction(
            id: transactionIdByReceivingLineId[line.id]!,
            stockItemId: line.stockItemId,
            businessEventId: businessEventId,
            type: session.purchaseOrderId == null
                ? InventoryTransactionType.unplannedDelivery
                : InventoryTransactionType.purchaseReceipt,
            status: InventoryTransactionStatus.completed,
            quantityChange: line.acceptedQuantity,
            baseUnit: line.baseUnit,
            sourceSessionId: session.id,
            sourcePurchaseOrderId: session.purchaseOrderId,
            reason: 'Received stock accepted',
            notes: line.notes,
            createdAt: committedAt,
            completedAt: committedAt,
            metadata: {
              'receivingLineId': line.id,
              'productName': line.productName,
              'verificationStatus': line.verificationStatus.name,
              'damagedQuantity': line.damagedQuantity,
              'rejectedQuantity': line.rejectedQuantity,
            },
          );
        })
        .toList(growable: false);

    final event = BusinessEvent(
      id: businessEventId,
      type: BusinessEventType.stockAccepted,
      status: BusinessEventStatus.completed,
      createdAt: committedAt,
      completedAt: committedAt,
      sourceSessionId: session.id,
      relatedPurchaseOrderId: session.purchaseOrderId,
      relatedProductIds: acceptedLines
          .map((line) => line.stockItemId)
          .toSet()
          .toList(growable: false),
      relatedTransactionIds: transactionIds,
      reason: 'Receiving Session completed',
      notes: notes,
      metadata: {
        'supplierName': session.supplierName,
        'invoiceNumber': session.invoiceNumber,
        'acceptedQuantity': session.totalAcceptedQuantity,
        'damagedQuantity': session.totalDamagedQuantity,
        'rejectedQuantity': session.totalRejectedQuantity,
      },
    );

    final eventSnapshot = List<BusinessEvent>.from(BusinessEventEngine.events);

    final inventorySnapshot = List<InventoryTransaction>.from(
      InventoryEngine.transactions,
    );

    final orderSnapshot = PurchaseOrderEngine.orders.toList();

    final sessionSnapshot = ReceivingSessionEngine.sessions.toList();

    try {
      BusinessEventEngine.commit(event);

      InventoryEngine.commitBatch(transactions);

      final purchaseOrderId = session.purchaseOrderId;

      if (purchaseOrderId != null) {
        final quantitiesByPurchaseOrderLineId = <String, int>{};

        for (final line in acceptedLines) {
          final purchaseOrderLineId = line.purchaseOrderLineId;

          if (purchaseOrderLineId == null) {
            continue;
          }

          quantitiesByPurchaseOrderLineId.update(
            purchaseOrderLineId,
            (current) => current + line.acceptedQuantity,
            ifAbsent: () => line.acceptedQuantity,
          );
        }

        if (quantitiesByPurchaseOrderLineId.isNotEmpty) {
          PurchaseOrderEngine.applyReceivedQuantities(
            purchaseOrderId: purchaseOrderId,
            receivedByLineId: quantitiesByPurchaseOrderLineId,
            receivedAt: committedAt,
          );
        }
      }

      final completedSession = ReceivingSessionEngine.complete(
        sessionId: session.id,
        completedAt: committedAt,
      );

      return ReceivingCommitResult(
        session: completedSession,
        businessEvent: event,
        inventoryTransactions: transactions,
      );
    } catch (error) {
      BusinessEventEngine.restoreEvents(eventSnapshot);

      InventoryEngine.restoreTransactions(inventorySnapshot);

      PurchaseOrderEngine.restoreOrders(orderSnapshot);

      ReceivingSessionEngine.restoreSessions(sessionSnapshot);

      if (error is ReceivingCommitException) {
        rethrow;
      }

      throw ReceivingCommitException(
        'Receiving commit failed and all changes were rolled back: '
        '$error',
      );
    }
  }

  static void _validateTransactionIds({
    required List<ReceivingSessionLine> acceptedLines,
    required Map<String, String> transactionIdByReceivingLineId,
  }) {
    final transactionIds = <String>{};

    for (final line in acceptedLines) {
      final transactionId = transactionIdByReceivingLineId[line.id];

      if (transactionId == null || transactionId.trim().isEmpty) {
        throw ReceivingCommitException(
          'A transaction ID is required for Receiving '
          'Session line "${line.id}".',
        );
      }

      if (!transactionIds.add(transactionId)) {
        throw ReceivingCommitException(
          'Duplicate Inventory Transaction ID '
          '"$transactionId" was provided.',
        );
      }
    }
  }
}
