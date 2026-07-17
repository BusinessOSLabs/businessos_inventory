import '../models/business_event.dart';
import '../models/checkout_session.dart';
import '../models/inventory_transaction.dart';
import '../models/sale_record.dart';
import 'business_event_engine.dart';
import 'checkout_engine.dart';
import 'inventory_engine.dart';

class CheckoutCommitException implements Exception {
  final String message;

  const CheckoutCommitException(this.message);

  @override
  String toString() => 'CheckoutCommitException: $message';
}

class CheckoutCommitResult {
  final CheckoutSession session;
  final BusinessEvent businessEvent;
  final List<InventoryTransaction> inventoryTransactions;
  final List<SaleRecord> saleRecords;

  const CheckoutCommitResult({
    required this.session,
    required this.businessEvent,
    required this.inventoryTransactions,
    required this.saleRecords,
  });

  int get totalQuantity {
    return saleRecords.fold(0, (total, sale) => total + sale.quantity);
  }

  double get totalRevenue {
    return saleRecords.fold(0, (total, sale) => total + sale.totalSale);
  }

  double get totalProfit {
    return saleRecords.fold(0, (total, sale) => total + sale.profit);
  }
}

class CheckoutCommitCoordinator {
  CheckoutCommitCoordinator._();

  static CheckoutCommitResult commit({
    required String sessionId,
    required String saleId,
    required String businessEventId,
    required Map<String, String> transactionIdByCheckoutLineId,
    required DateTime committedAt,
    String? notes,
  }) {
    final session = CheckoutEngine.findById(sessionId);

    if (session == null) {
      throw CheckoutCommitException(
        'Checkout Session "$sessionId" was not found.',
      );
    }

    if (!session.canComplete) {
      throw const CheckoutCommitException(
        'Checkout payment must be confirmed before completion.',
      );
    }

    if (saleId.trim().isEmpty) {
      throw const CheckoutCommitException('Sale ID is required.');
    }

    if (businessEventId.trim().isEmpty) {
      throw const CheckoutCommitException('Business Event ID is required.');
    }

    if (session.lines.isEmpty) {
      throw const CheckoutCommitException(
        'Checkout must contain at least one line.',
      );
    }

    _validateTransactionIds(
      lines: session.lines,
      transactionIdByCheckoutLineId: transactionIdByCheckoutLineId,
    );

    _validateAvailability(session);

    final transactions = session.lines
        .map(
          (line) => InventoryTransaction(
            id: transactionIdByCheckoutLineId[line.id]!,
            stockItemId: line.stockItemId,
            businessEventId: businessEventId,
            type: InventoryTransactionType.sale,
            status: InventoryTransactionStatus.completed,
            quantityChange: -line.quantity,
            baseUnit: line.baseUnit,
            sourceSaleId: saleId,
            unitCost: line.unitCost,
            unitSellingPrice: line.unitSellingPrice,
            reason: 'Checkout completed',
            notes: notes,
            createdAt: committedAt,
            completedAt: committedAt,
            deviceId: session.deviceId,
            userId: session.userId,
            branchId: session.branchId,
            metadata: {
              'checkoutSessionId': session.id,
              'checkoutLineId': line.id,
              'productName': line.productName,
              'salesChannel': session.salesChannel,
              'checkoutSource': session.source.name,
              'barcodeMappingId': line.barcodeMappingId,
              'paymentReference': session.paymentReference,
            },
          ),
        )
        .toList(growable: false);

    final saleRecords = session.lines
        .map(
          (line) => SaleRecord(
            itemName: line.productName,
            channel: session.salesChannel,
            quantity: line.quantity,
            totalSale: line.totalRevenue,
            profit: line.expectedProfit,
            soldAt: committedAt,
          ),
        )
        .toList(growable: false);

    final event = BusinessEvent(
      id: businessEventId,
      type: BusinessEventType.saleCompleted,
      status: BusinessEventStatus.completed,
      createdAt: committedAt,
      completedAt: committedAt,
      relatedSaleId: saleId,
      relatedProductIds: session.lines
          .map((line) => line.stockItemId)
          .toSet()
          .toList(growable: false),
      relatedTransactionIds: transactions
          .map((transaction) => transaction.id)
          .toList(growable: false),
      reason: 'Checkout completed',
      notes: notes,
      deviceId: session.deviceId,
      userId: session.userId,
      branchId: session.branchId,
      metadata: {
        'checkoutSessionId': session.id,
        'checkoutSource': session.source.name,
        'salesChannel': session.salesChannel,
        'currencyCode': session.currencyCode,
        'paymentReference': session.paymentReference,
        'totalQuantity': session.totalQuantity,
        'totalRevenue': session.subtotal,
        'totalCost': session.totalCost,
        'profit': session.expectedProfit,
      },
    );

    final eventSnapshot = List<BusinessEvent>.from(BusinessEventEngine.events);
    final transactionSnapshot = List<InventoryTransaction>.from(
      InventoryEngine.transactions,
    );
    final checkoutSnapshot = CheckoutEngine.sessions.toList();

    try {
      BusinessEventEngine.commit(event);
      InventoryEngine.commitBatch(transactions);

      final completedSession = CheckoutEngine.markCompleted(
        sessionId: session.id,
        completedAt: committedAt,
      );

      return CheckoutCommitResult(
        session: completedSession,
        businessEvent: event,
        inventoryTransactions: transactions,
        saleRecords: saleRecords,
      );
    } catch (error) {
      BusinessEventEngine.restoreEvents(eventSnapshot);
      InventoryEngine.restoreTransactions(transactionSnapshot);
      CheckoutEngine.restoreSessions(checkoutSnapshot);

      if (error is CheckoutCommitException) {
        rethrow;
      }

      throw CheckoutCommitException(
        'Checkout commit failed and all engine changes were rolled back: '
        '$error',
      );
    }
  }

  static void _validateAvailability(CheckoutSession session) {
    for (final line in session.lines) {
      final available = InventoryEngine.availableQuantityFor(line.stockItemId);

      if (line.quantity > available) {
        throw CheckoutCommitException(
          'Not enough stock for "${line.productName}". '
          'Available: $available. Requested: ${line.quantity}.',
        );
      }
    }
  }

  static void _validateTransactionIds({
    required List<CheckoutLine> lines,
    required Map<String, String> transactionIdByCheckoutLineId,
  }) {
    final transactionIds = <String>{};

    for (final line in lines) {
      final transactionId = transactionIdByCheckoutLineId[line.id];

      if (transactionId == null || transactionId.trim().isEmpty) {
        throw CheckoutCommitException(
          'A transaction ID is required for Checkout line "${line.id}".',
        );
      }

      if (!transactionIds.add(transactionId)) {
        throw CheckoutCommitException(
          'Duplicate Inventory Transaction ID "$transactionId" was provided.',
        );
      }
    }
  }
}
