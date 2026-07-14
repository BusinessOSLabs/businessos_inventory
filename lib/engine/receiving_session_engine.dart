import '../models/receiving_session.dart';

class ReceivingSessionEngineException implements Exception {
  final String message;

  const ReceivingSessionEngineException(this.message);

  @override
  String toString() => 'ReceivingSessionEngineException: $message';
}

class ReceivingSessionEngine {
  ReceivingSessionEngine._();

  static final Map<String, ReceivingSession> _sessionsById = {};

  static List<ReceivingSession> get sessions {
    final result = _sessionsById.values.toList()
      ..sort((first, second) => second.startedAt.compareTo(first.startedAt));

    return List.unmodifiable(result);
  }

  static ReceivingSession? findById(String sessionId) {
    return _sessionsById[sessionId];
  }

  static ReceivingSession commit(ReceivingSession session) {
    _validateSession(session);

    final existing = _sessionsById[session.id];

    if (existing != null) {
      if (_sessionsAreEquivalent(existing, session)) {
        return existing;
      }

      throw ReceivingSessionEngineException(
        'Receiving Session ID "${session.id}" already exists '
        'with different data.',
      );
    }

    _ensurePurchaseOrderHasNoActiveSession(session);

    _sessionsById[session.id] = session;
    return session;
  }

  static ReceivingSession open({
    required String sessionId,
    required DateTime openedAt,
  }) {
    final current = _requireSession(sessionId);

    if (current.status != ReceivingSessionStatus.draft) {
      throw const ReceivingSessionEngineException(
        'Only draft Receiving Sessions can be opened.',
      );
    }

    final updated = current.copyWith(
      status: ReceivingSessionStatus.open,
      updatedAt: openedAt,
    );

    _sessionsById[sessionId] = updated;
    return updated;
  }

  static ReceivingSession pause({
    required String sessionId,
    required DateTime pausedAt,
  }) {
    final current = _requireSession(sessionId);

    if (current.status != ReceivingSessionStatus.open) {
      throw const ReceivingSessionEngineException(
        'Only an open Receiving Session can be paused.',
      );
    }

    final updated = current.copyWith(
      status: ReceivingSessionStatus.paused,
      pausedAt: pausedAt,
      updatedAt: pausedAt,
    );

    _sessionsById[sessionId] = updated;
    return updated;
  }

  static ReceivingSession resume({
    required String sessionId,
    required DateTime resumedAt,
  }) {
    final current = _requireSession(sessionId);

    if (current.status != ReceivingSessionStatus.paused) {
      throw const ReceivingSessionEngineException(
        'Only a paused Receiving Session can be resumed.',
      );
    }

    final updated = ReceivingSession(
      id: current.id,
      purchaseOrderId: current.purchaseOrderId,
      supplierName: current.supplierName,
      supplierId: current.supplierId,
      invoiceNumber: current.invoiceNumber,
      status: ReceivingSessionStatus.open,
      lines: current.lines,
      startedAt: current.startedAt,
      updatedAt: resumedAt,
      pausedAt: null,
      completedAt: current.completedAt,
      canceledAt: current.canceledAt,
      notes: current.notes,
    );

    _sessionsById[sessionId] = updated;
    return updated;
  }

  static ReceivingSession addDetectedQuantity({
    required String sessionId,
    required String lineId,
    required int quantity,
    required DateTime detectedAt,
    String? barcodeMappingId,
    String? packagingRuleId,
  }) {
    if (quantity <= 0) {
      throw const ReceivingSessionEngineException(
        'Detected quantity must be greater than zero.',
      );
    }

    final current = _requireSession(sessionId);

    if (!current.canScan) {
      throw const ReceivingSessionEngineException(
        'Products can only be scanned while the Receiving Session is open.',
      );
    }

    final lineIndex = current.lines.indexWhere((line) => line.id == lineId);

    if (lineIndex == -1) {
      throw ReceivingSessionEngineException(
        'Receiving Session line "$lineId" was not found.',
      );
    }

    final currentLine = current.lines[lineIndex];

    final updatedLine = currentLine.copyWith(
      detectedQuantity: currentLine.detectedQuantity + quantity,
      barcodeMappingId: barcodeMappingId ?? currentLine.barcodeMappingId,
      packagingRuleId: packagingRuleId ?? currentLine.packagingRuleId,
    );

    final updatedLines = [...current.lines];
    updatedLines[lineIndex] = updatedLine;

    final updated = current.copyWith(
      lines: updatedLines,
      updatedAt: detectedAt,
    );

    _validateSession(updated);

    _sessionsById[sessionId] = updated;
    return updated;
  }

  static ReceivingSession addUnexpectedLine({
    required String sessionId,
    required ReceivingSessionLine line,
    required DateTime addedAt,
  }) {
    final current = _requireSession(sessionId);

    if (!current.canScan) {
      throw const ReceivingSessionEngineException(
        'Unexpected products can only be added while the session is open.',
      );
    }

    if (!line.isUnexpected) {
      throw const ReceivingSessionEngineException(
        'Unexpected lines must not reference a Purchase Order line.',
      );
    }

    if (!line.isValid) {
      throw const ReceivingSessionEngineException(
        'Unexpected Receiving Session line is invalid.',
      );
    }

    if (current.lines.any((existing) => existing.id == line.id)) {
      throw ReceivingSessionEngineException(
        'Receiving Session line ID "${line.id}" already exists.',
      );
    }

    final updated = current.copyWith(
      lines: [...current.lines, line],
      updatedAt: addedAt,
    );

    _sessionsById[sessionId] = updated;
    return updated;
  }

  static ReceivingSession classifyLine({
    required String sessionId,
    required String lineId,
    required int acceptedQuantity,
    required int damagedQuantity,
    required int rejectedQuantity,
    required ReceivingVerificationStatus verificationStatus,
    required DateTime reviewedAt,
    List<ReceivingLineClassification> classifications = const [],
    String? notes,
  }) {
    final current = _requireSession(sessionId);

    if (current.status != ReceivingSessionStatus.open &&
        current.status != ReceivingSessionStatus.paused &&
        current.status != ReceivingSessionStatus.awaitingReview) {
      throw const ReceivingSessionEngineException(
        'This Receiving Session cannot be reviewed in its current state.',
      );
    }

    if (acceptedQuantity < 0 || damagedQuantity < 0 || rejectedQuantity < 0) {
      throw const ReceivingSessionEngineException(
        'Reviewed quantities cannot be negative.',
      );
    }

    final lineIndex = current.lines.indexWhere((line) => line.id == lineId);

    if (lineIndex == -1) {
      throw ReceivingSessionEngineException(
        'Receiving Session line "$lineId" was not found.',
      );
    }

    final currentLine = current.lines[lineIndex];

    final totalAccounted =
        acceptedQuantity + damagedQuantity + rejectedQuantity;

    if (totalAccounted > currentLine.detectedQuantity) {
      throw ReceivingSessionEngineException(
        'Reviewed quantity for "${currentLine.productName}" '
        'cannot exceed its detected quantity.',
      );
    }

    final updatedLine = currentLine.copyWith(
      acceptedQuantity: acceptedQuantity,
      damagedQuantity: damagedQuantity,
      rejectedQuantity: rejectedQuantity,
      verificationStatus: verificationStatus,
      classifications: classifications,
      notes: notes,
    );

    final updatedLines = [...current.lines];
    updatedLines[lineIndex] = updatedLine;

    final updated = current.copyWith(
      lines: updatedLines,
      status: ReceivingSessionStatus.awaitingReview,
      updatedAt: reviewedAt,
    );

    _validateSession(updated);

    _sessionsById[sessionId] = updated;
    return updated;
  }

  static ReceivingSession requestConfirmation({
    required String sessionId,
    required DateTime requestedAt,
  }) {
    final current = _requireSession(sessionId);

    if (current.status != ReceivingSessionStatus.awaitingReview &&
        current.status != ReceivingSessionStatus.open &&
        current.status != ReceivingSessionStatus.paused) {
      throw const ReceivingSessionEngineException(
        'This Receiving Session cannot request confirmation.',
      );
    }

    if (current.lines.isEmpty) {
      throw const ReceivingSessionEngineException(
        'Receiving Session must contain at least one line.',
      );
    }

    if (!current.isFullyReviewed) {
      throw const ReceivingSessionEngineException(
        'All detected quantities must be classified before confirmation.',
      );
    }

    if (current.totalAcceptedQuantity <= 0) {
      throw const ReceivingSessionEngineException(
        'At least one accepted unit is required before confirmation.',
      );
    }

    final updated = current.copyWith(
      status: ReceivingSessionStatus.awaitingConfirmation,
      updatedAt: requestedAt,
    );

    _sessionsById[sessionId] = updated;
    return updated;
  }

  static ReceivingSession complete({
    required String sessionId,
    required DateTime completedAt,
  }) {
    final current = _requireSession(sessionId);

    if (!current.canComplete) {
      throw const ReceivingSessionEngineException(
        'Receiving Session is not ready to be completed.',
      );
    }

    final updated = current.copyWith(
      status: ReceivingSessionStatus.completed,
      completedAt: completedAt,
      updatedAt: completedAt,
    );

    _validateSession(updated);

    _sessionsById[sessionId] = updated;
    return updated;
  }

  static ReceivingSession cancel({
    required String sessionId,
    required DateTime canceledAt,
    String? reason,
  }) {
    final current = _requireSession(sessionId);

    if (current.isTerminal) {
      throw const ReceivingSessionEngineException(
        'A terminal Receiving Session cannot be canceled.',
      );
    }

    final updated = current.copyWith(
      status: ReceivingSessionStatus.canceled,
      canceledAt: canceledAt,
      updatedAt: canceledAt,
      notes: reason ?? current.notes,
    );

    _sessionsById[sessionId] = updated;
    return updated;
  }

  static List<ReceivingSession> get activeSessions {
    return sessions
        .where((session) => !session.isTerminal)
        .toList(growable: false);
  }

  static List<ReceivingSession> sessionsForPurchaseOrder(
    String purchaseOrderId,
  ) {
    return sessions
        .where((session) => session.purchaseOrderId == purchaseOrderId)
        .toList(growable: false);
  }

  static void restoreSessions(Iterable<ReceivingSession> sessions) {
    final restored = <String, ReceivingSession>{};

    for (final session in sessions) {
      _validateSession(session);

      if (restored.containsKey(session.id)) {
        throw ReceivingSessionEngineException(
          'Duplicate Receiving Session ID "${session.id}" found during restore.',
        );
      }

      if (session.purchaseOrderId != null && !session.isTerminal) {
        final hasExistingActiveSession = restored.values.any(
          (existing) =>
              existing.purchaseOrderId == session.purchaseOrderId &&
              !existing.isTerminal,
        );

        if (hasExistingActiveSession) {
          throw ReceivingSessionEngineException(
            'Purchase Order "${session.purchaseOrderId}" has '
            'multiple active Receiving Sessions.',
          );
        }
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

  static ReceivingSession _requireSession(String sessionId) {
    final session = _sessionsById[sessionId];

    if (session == null) {
      throw ReceivingSessionEngineException(
        'Receiving Session "$sessionId" was not found.',
      );
    }

    return session;
  }

  static void _ensurePurchaseOrderHasNoActiveSession(ReceivingSession session) {
    final purchaseOrderId = session.purchaseOrderId;

    if (purchaseOrderId == null || session.isTerminal) return;

    final conflictingSession = _sessionsById.values.any(
      (existing) =>
          existing.purchaseOrderId == purchaseOrderId && !existing.isTerminal,
    );

    if (conflictingSession) {
      throw ReceivingSessionEngineException(
        'Purchase Order "$purchaseOrderId" already has '
        'an active Receiving Session.',
      );
    }
  }

  static void _validateSession(ReceivingSession session) {
    if (!session.isValid) {
      throw ReceivingSessionEngineException(
        'Receiving Session "${session.id}" is invalid.',
      );
    }

    final lineIds = <String>{};

    for (final line in session.lines) {
      if (!lineIds.add(line.id)) {
        throw ReceivingSessionEngineException(
          'Receiving Session contains duplicate line ID "${line.id}".',
        );
      }
    }

    if (session.status == ReceivingSessionStatus.paused &&
        session.pausedAt == null) {
      throw const ReceivingSessionEngineException(
        'Paused Receiving Sessions require a paused date.',
      );
    }

    if (session.status == ReceivingSessionStatus.completed &&
        session.completedAt == null) {
      throw const ReceivingSessionEngineException(
        'Completed Receiving Sessions require a completion date.',
      );
    }

    if (session.status == ReceivingSessionStatus.canceled &&
        session.canceledAt == null) {
      throw const ReceivingSessionEngineException(
        'Canceled Receiving Sessions require a cancellation date.',
      );
    }

    if (session.status == ReceivingSessionStatus.awaitingConfirmation &&
        (!session.isFullyReviewed || session.totalAcceptedQuantity <= 0)) {
      throw const ReceivingSessionEngineException(
        'Sessions awaiting confirmation must be fully reviewed '
        'and contain accepted stock.',
      );
    }
  }

  static bool _sessionsAreEquivalent(
    ReceivingSession first,
    ReceivingSession second,
  ) {
    return first.toJson().toString() == second.toJson().toString();
  }
}
