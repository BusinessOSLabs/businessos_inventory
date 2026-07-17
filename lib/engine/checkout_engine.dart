import '../models/barcode_mapping.dart';
import '../models/checkout_session.dart';
import '../models/stock_item.dart';
import 'barcode_engine.dart';
import 'inventory_engine.dart';
import 'stock_item_engine.dart';

class CheckoutEngineException implements Exception {
  final String message;

  const CheckoutEngineException(this.message);

  @override
  String toString() => 'CheckoutEngineException: $message';
}

class CheckoutEngine {
  CheckoutEngine._();

  static final Map<String, CheckoutSession> _sessionsById = {};

  static List<CheckoutSession> get sessions {
    final result = _sessionsById.values.toList()
      ..sort((first, second) => second.startedAt.compareTo(first.startedAt));

    return List.unmodifiable(result);
  }

  static CheckoutSession? findById(String sessionId) {
    return _sessionsById[sessionId];
  }

  static CheckoutSession start(CheckoutSession session) {
    _validateSession(session);

    if (session.status != CheckoutSessionStatus.started) {
      throw const CheckoutEngineException(
        'New checkout sessions must start in the started state.',
      );
    }

    final existing = _sessionsById[session.id];

    if (existing != null) {
      if (_sessionsAreEquivalent(existing, session)) {
        return existing;
      }

      throw CheckoutEngineException(
        'Checkout Session ID "${session.id}" already exists '
        'with different data.',
      );
    }

    _sessionsById[session.id] = session;
    return session;
  }

  static CheckoutSession addStockItem({
    required String sessionId,
    required String stockItemId,
    int quantity = 1,
    double? unitSellingPrice,
    CheckoutInputSource inputSource = CheckoutInputSource.manual,
    String? barcodeMappingId,
    required DateTime addedAt,
  }) {
    if (quantity <= 0) {
      throw const CheckoutEngineException(
        'Checkout quantity must be greater than zero.',
      );
    }

    final current = _requireEditableSession(sessionId);
    final stockItem = StockItemEngine.findById(stockItemId);

    if (stockItem == null) {
      throw CheckoutEngineException('Stock Item "$stockItemId" was not found.');
    }

    final existingLineIndex = current.lines.indexWhere(
      (line) => line.stockItemId == stockItemId,
    );

    final existingQuantity = existingLineIndex == -1
        ? 0
        : current.lines[existingLineIndex].quantity;

    final requestedQuantity = existingQuantity + quantity;

    _ensureStockAvailable(
      stockItem: stockItem,
      requestedQuantity: requestedQuantity,
    );

    final updatedLines = [...current.lines];

    if (existingLineIndex == -1) {
      updatedLines.add(
        CheckoutLine(
          id: 'checkout-line-${current.id}-${stockItem.id}',
          stockItemId: stockItem.id,
          productName: stockItem.name,
          quantity: quantity,
          baseUnit: stockItem.baseUnit,
          unitCost: stockItem.costBasis,
          unitSellingPrice: unitSellingPrice ?? stockItem.defaultSellingPrice,
          barcodeMappingId: barcodeMappingId,
          inputSource: inputSource,
          addedAt: addedAt,
          updatedAt: addedAt,
        ),
      );
    } else {
      final existingLine = updatedLines[existingLineIndex];

      updatedLines[existingLineIndex] = existingLine.copyWith(
        quantity: requestedQuantity,
        unitSellingPrice: unitSellingPrice ?? existingLine.unitSellingPrice,
        barcodeMappingId: barcodeMappingId ?? existingLine.barcodeMappingId,
        inputSource: inputSource,
        updatedAt: addedAt,
      );
    }

    final updated = current.copyWith(lines: updatedLines, updatedAt: addedAt);

    _validateSession(updated);
    _sessionsById[sessionId] = updated;
    return updated;
  }

  static CheckoutSession addBarcode({
    required String sessionId,
    required String barcode,
    required DateTime scannedAt,
    int scanCount = 1,
  }) {
    if (scanCount <= 0) {
      throw const CheckoutEngineException(
        'Barcode scan count must be greater than zero.',
      );
    }

    final resolution = BarcodeEngine.resolve(barcode);

    if (!resolution.isMatched) {
      throw CheckoutEngineException(resolution.message);
    }

    final mapping = resolution.mapping!;
    final stockItem = _resolveStockItem(mapping);

    if (stockItem == null) {
      throw CheckoutEngineException(
        'Barcode "${resolution.normalizedBarcode}" does not resolve '
        'to a sellable Stock Item.',
      );
    }

    return addStockItem(
      sessionId: sessionId,
      stockItemId: stockItem.id,
      quantity: resolution.quantityMultiplier * scanCount,
      barcodeMappingId: mapping.id,
      inputSource: CheckoutInputSource.barcodeScanner,
      addedAt: scannedAt,
    );
  }

  static CheckoutSession setLineQuantity({
    required String sessionId,
    required String lineId,
    required int quantity,
    required DateTime changedAt,
  }) {
    if (quantity <= 0) {
      throw const CheckoutEngineException(
        'Checkout line quantity must be greater than zero.',
      );
    }

    final current = _requireEditableSession(sessionId);
    final lineIndex = current.lines.indexWhere((line) => line.id == lineId);

    if (lineIndex == -1) {
      throw CheckoutEngineException('Checkout line "$lineId" was not found.');
    }

    final line = current.lines[lineIndex];
    final stockItem = StockItemEngine.findById(line.stockItemId);

    if (stockItem == null) {
      throw CheckoutEngineException(
        'Stock Item "${line.stockItemId}" was not found.',
      );
    }

    _ensureStockAvailable(stockItem: stockItem, requestedQuantity: quantity);

    final updatedLines = [...current.lines];
    updatedLines[lineIndex] = line.copyWith(
      quantity: quantity,
      updatedAt: changedAt,
    );

    final updated = current.copyWith(lines: updatedLines, updatedAt: changedAt);

    _validateSession(updated);
    _sessionsById[sessionId] = updated;
    return updated;
  }

  static CheckoutSession removeLine({
    required String sessionId,
    required String lineId,
    required DateTime removedAt,
  }) {
    final current = _requireEditableSession(sessionId);

    if (!current.lines.any((line) => line.id == lineId)) {
      throw CheckoutEngineException('Checkout line "$lineId" was not found.');
    }

    final updated = current.copyWith(
      lines: current.lines
          .where((line) => line.id != lineId)
          .toList(growable: false),
      updatedAt: removedAt,
    );

    _sessionsById[sessionId] = updated;
    return updated;
  }

  static CheckoutSession requestPayment({
    required String sessionId,
    required DateTime requestedAt,
  }) {
    final current = _requireSession(sessionId);

    if (!current.canAwaitPayment) {
      throw const CheckoutEngineException(
        'Checkout must contain at least one item before requesting payment.',
      );
    }

    _validateAvailability(current);

    final updated = current.copyWith(
      status: CheckoutSessionStatus.awaitingPayment,
      updatedAt: requestedAt,
    );

    _sessionsById[sessionId] = updated;
    return updated;
  }

  static CheckoutSession confirmPayment({
    required String sessionId,
    required String paymentReference,
    required DateTime confirmedAt,
  }) {
    final current = _requireSession(sessionId);

    if (!current.canConfirmPayment) {
      throw const CheckoutEngineException(
        'Checkout is not awaiting payment confirmation.',
      );
    }

    if (paymentReference.trim().isEmpty) {
      throw const CheckoutEngineException('Payment reference is required.');
    }

    _validateAvailability(current);

    final updated = current.copyWith(
      status: CheckoutSessionStatus.paymentConfirmed,
      paymentReference: paymentReference.trim(),
      paymentConfirmedAt: confirmedAt,
      updatedAt: confirmedAt,
    );

    _sessionsById[sessionId] = updated;
    return updated;
  }

  static CheckoutSession markCompleted({
    required String sessionId,
    required DateTime completedAt,
  }) {
    final current = _requireSession(sessionId);

    if (!current.canComplete) {
      throw const CheckoutEngineException(
        'Checkout payment must be confirmed before completion.',
      );
    }

    final updated = current.copyWith(
      status: CheckoutSessionStatus.completed,
      completedAt: completedAt,
      updatedAt: completedAt,
    );

    _validateSession(updated);
    _sessionsById[sessionId] = updated;
    return updated;
  }

  static CheckoutSession cancel({
    required String sessionId,
    required DateTime canceledAt,
    String? reason,
  }) {
    final current = _requireSession(sessionId);

    if (current.isTerminal) {
      throw const CheckoutEngineException(
        'A terminal checkout session cannot be canceled.',
      );
    }

    final updated = current.copyWith(
      status: CheckoutSessionStatus.canceled,
      notes: reason ?? current.notes,
      canceledAt: canceledAt,
      updatedAt: canceledAt,
    );

    _sessionsById[sessionId] = updated;
    return updated;
  }

  static CheckoutSession fail({
    required String sessionId,
    required String reason,
    required DateTime failedAt,
  }) {
    final current = _requireSession(sessionId);

    if (current.isTerminal) {
      throw const CheckoutEngineException(
        'A terminal checkout session cannot fail.',
      );
    }

    if (reason.trim().isEmpty) {
      throw const CheckoutEngineException(
        'Checkout failure reason is required.',
      );
    }

    final updated = current.copyWith(
      status: CheckoutSessionStatus.failed,
      failureReason: reason.trim(),
      failedAt: failedAt,
      updatedAt: failedAt,
    );

    _sessionsById[sessionId] = updated;
    return updated;
  }

  static void restoreSessions(Iterable<CheckoutSession> sessions) {
    final restored = <String, CheckoutSession>{};

    for (final session in sessions) {
      _validateSession(session);

      if (restored.containsKey(session.id)) {
        throw CheckoutEngineException(
          'Duplicate Checkout Session ID "${session.id}" found during restore.',
        );
      }

      restored[session.id] = session;
    }

    _sessionsById
      ..clear()
      ..addAll(restored);
  }

  static void clearForTesting() {
    _sessionsById.clear();
  }

  static CheckoutSession _requireSession(String sessionId) {
    final session = _sessionsById[sessionId];

    if (session == null) {
      throw CheckoutEngineException(
        'Checkout Session "$sessionId" was not found.',
      );
    }

    return session;
  }

  static CheckoutSession _requireEditableSession(String sessionId) {
    final session = _requireSession(sessionId);

    if (!session.isEditable) {
      throw const CheckoutEngineException(
        'Checkout items can only be changed while the session is started.',
      );
    }

    return session;
  }

  static void _validateAvailability(CheckoutSession session) {
    for (final line in session.lines) {
      final stockItem = StockItemEngine.findById(line.stockItemId);

      if (stockItem == null) {
        throw CheckoutEngineException(
          'Stock Item "${line.stockItemId}" was not found.',
        );
      }

      _ensureStockAvailable(
        stockItem: stockItem,
        requestedQuantity: line.quantity,
      );
    }
  }

  static void _ensureStockAvailable({
    required StockItem stockItem,
    required int requestedQuantity,
  }) {
    final available = InventoryEngine.availableQuantityFor(stockItem.id);

    if (requestedQuantity > available) {
      throw CheckoutEngineException(
        'Not enough stock for "${stockItem.name}". '
        'Available: $available. Requested: $requestedQuantity.',
      );
    }
  }

  static StockItem? _resolveStockItem(BarcodeMapping mapping) {
    switch (mapping.targetType) {
      case BarcodeTargetType.stockItem:
        final stockItemId = mapping.stockItemId;
        return stockItemId == null
            ? null
            : StockItemEngine.findById(stockItemId);

      case BarcodeTargetType.catalogProduct:
        final catalogProductId = mapping.catalogProductId;

        if (catalogProductId == null) return null;

        final candidates = StockItemEngine.forCatalogProduct(catalogProductId)
            .where((item) => InventoryEngine.availableQuantityFor(item.id) > 0)
            .toList(growable: false);

        if (candidates.length == 1) {
          return candidates.single;
        }

        if (candidates.isEmpty) {
          return null;
        }

        throw CheckoutEngineException(
          'Barcode maps to multiple Stock Items. '
          'A specific Stock Item mapping is required for checkout.',
        );

      case BarcodeTargetType.packagingRule:
        return null;
    }
  }

  static void _validateSession(CheckoutSession session) {
    if (!session.isValid) {
      throw CheckoutEngineException(
        'Checkout Session "${session.id}" is invalid.',
      );
    }

    final lineIds = <String>{};
    final stockItemIds = <String>{};

    for (final line in session.lines) {
      if (!lineIds.add(line.id)) {
        throw CheckoutEngineException(
          'Checkout contains duplicate line ID "${line.id}".',
        );
      }

      if (!stockItemIds.add(line.stockItemId)) {
        throw CheckoutEngineException(
          'Checkout contains duplicate Stock Item "${line.stockItemId}".',
        );
      }
    }

    if (session.status == CheckoutSessionStatus.paymentConfirmed &&
        session.paymentConfirmedAt == null) {
      throw const CheckoutEngineException(
        'Payment-confirmed checkouts require a confirmation time.',
      );
    }

    if (session.status == CheckoutSessionStatus.completed &&
        (session.paymentConfirmedAt == null || session.completedAt == null)) {
      throw const CheckoutEngineException(
        'Completed checkouts require payment and completion times.',
      );
    }

    if (session.status == CheckoutSessionStatus.canceled &&
        session.canceledAt == null) {
      throw const CheckoutEngineException(
        'Canceled checkouts require a cancellation time.',
      );
    }

    if (session.status == CheckoutSessionStatus.failed &&
        (session.failedAt == null ||
            session.failureReason == null ||
            session.failureReason!.trim().isEmpty)) {
      throw const CheckoutEngineException(
        'Failed checkouts require a failure time and reason.',
      );
    }
  }

  static bool _sessionsAreEquivalent(
    CheckoutSession first,
    CheckoutSession second,
  ) {
    return first.toJson().toString() == second.toJson().toString();
  }
}
