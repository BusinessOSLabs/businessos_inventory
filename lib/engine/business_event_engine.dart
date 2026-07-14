import '../models/business_event.dart';

class BusinessEventException implements Exception {
  final String message;

  const BusinessEventException(this.message);

  @override
  String toString() => 'BusinessEventException: $message';
}

class BusinessEventEngine {
  BusinessEventEngine._();

  static final Map<String, BusinessEvent> _eventsById = {};

  static List<BusinessEvent> get events {
    final events = _eventsById.values.toList()
      ..sort((first, second) => second.createdAt.compareTo(first.createdAt));

    return List.unmodifiable(events);
  }

  static BusinessEvent? findById(String eventId) {
    return _eventsById[eventId];
  }

  static bool containsEvent(String eventId) {
    return _eventsById.containsKey(eventId);
  }

  static bool canTransition({
    required BusinessEventStatus from,
    required BusinessEventStatus to,
  }) {
    if (from == to) return true;

    return switch (from) {
      BusinessEventStatus.draft =>
        to == BusinessEventStatus.pending ||
            to == BusinessEventStatus.completed ||
            to == BusinessEventStatus.canceled ||
            to == BusinessEventStatus.failed,

      BusinessEventStatus.pending =>
        to == BusinessEventStatus.completed ||
            to == BusinessEventStatus.canceled ||
            to == BusinessEventStatus.failed,

      BusinessEventStatus.completed => to == BusinessEventStatus.reversed,

      BusinessEventStatus.canceled ||
      BusinessEventStatus.failed ||
      BusinessEventStatus.reversed => false,
    };
  }

  static BusinessEvent commit(BusinessEvent event) {
    _validateEvent(event);

    final existingEvent = _eventsById[event.id];

    if (existingEvent != null) {
      if (_eventsAreEquivalent(existingEvent, event)) {
        return existingEvent;
      }

      throw BusinessEventException(
        'Event ID "${event.id}" already exists with different data.',
      );
    }

    _eventsById[event.id] = event;
    return event;
  }

  static BusinessEvent transitionStatus({
    required String eventId,
    required BusinessEventStatus nextStatus,
    DateTime? completedAt,
  }) {
    final currentEvent = _eventsById[eventId];

    if (currentEvent == null) {
      throw BusinessEventException('Business Event "$eventId" was not found.');
    }

    if (!canTransition(from: currentEvent.status, to: nextStatus)) {
      throw BusinessEventException(
        'Business Event cannot move from '
        '${currentEvent.status.name} to ${nextStatus.name}.',
      );
    }

    final updatedEvent = currentEvent.copyWith(
      status: nextStatus,
      completedAt: nextStatus == BusinessEventStatus.completed
          ? completedAt ?? DateTime.now()
          : currentEvent.completedAt,
    );

    _eventsById[eventId] = updatedEvent;
    return updatedEvent;
  }

  static BusinessEvent createCorrection({
    required String id,
    required String originalEventId,
    required String reason,
    required DateTime createdAt,
    String? notes,
    Map<String, dynamic> metadata = const {},
  }) {
    final originalEvent = _eventsById[originalEventId];

    if (originalEvent == null) {
      throw BusinessEventException(
        'Original Business Event "$originalEventId" was not found.',
      );
    }

    if (originalEvent.status != BusinessEventStatus.completed) {
      throw const BusinessEventException(
        'Only completed Business Events can be corrected.',
      );
    }

    final correctionEvent = BusinessEvent(
      id: id,
      type: BusinessEventType.correction,
      status: BusinessEventStatus.completed,
      createdAt: createdAt,
      completedAt: createdAt,
      sourceSessionId: originalEvent.sourceSessionId,
      relatedPurchaseOrderId: originalEvent.relatedPurchaseOrderId,
      relatedSaleId: originalEvent.relatedSaleId,
      relatedReturnId: originalEvent.relatedReturnId,
      relatedProductIds: originalEvent.relatedProductIds,
      relatedTransactionIds: originalEvent.relatedTransactionIds,
      reason: reason,
      notes: notes,
      originalEventId: originalEventId,
      metadata: metadata,
    );

    return commit(correctionEvent);
  }

  static BusinessEvent reverse({
    required String originalEventId,
    required String reversalEventId,
    required String reason,
    required DateTime reversedAt,
    String? notes,
    Map<String, dynamic> metadata = const {},
  }) {
    final originalEvent = _eventsById[originalEventId];

    if (originalEvent == null) {
      throw BusinessEventException(
        'Original Business Event "$originalEventId" was not found.',
      );
    }

    if (originalEvent.status != BusinessEventStatus.completed) {
      throw const BusinessEventException(
        'Only completed Business Events can be reversed.',
      );
    }

    if (originalEvent.reversalEventId != null) {
      throw BusinessEventException(
        'Business Event "$originalEventId" has already been reversed.',
      );
    }

    final reversalEvent = BusinessEvent(
      id: reversalEventId,
      type: BusinessEventType.reversal,
      status: BusinessEventStatus.completed,
      createdAt: reversedAt,
      completedAt: reversedAt,
      sourceSessionId: originalEvent.sourceSessionId,
      relatedPurchaseOrderId: originalEvent.relatedPurchaseOrderId,
      relatedSaleId: originalEvent.relatedSaleId,
      relatedReturnId: originalEvent.relatedReturnId,
      relatedProductIds: originalEvent.relatedProductIds,
      relatedTransactionIds: originalEvent.relatedTransactionIds,
      reason: reason,
      notes: notes,
      originalEventId: originalEventId,
      metadata: metadata,
    );

    commit(reversalEvent);

    _eventsById[originalEventId] = originalEvent.copyWith(
      status: BusinessEventStatus.reversed,
      reversalEventId: reversalEventId,
    );

    return reversalEvent;
  }

  static void restoreEvents(Iterable<BusinessEvent> events) {
    final restoredEvents = <String, BusinessEvent>{};

    for (final event in events) {
      _validateEvent(event);

      if (restoredEvents.containsKey(event.id)) {
        throw BusinessEventException(
          'Duplicate Business Event ID "${event.id}" found during restore.',
        );
      }

      restoredEvents[event.id] = event;
    }

    _eventsById
      ..clear()
      ..addAll(restoredEvents);
  }

  static void clearForTesting() {
    _eventsById.clear();
  }

  static void _validateEvent(BusinessEvent event) {
    if (event.id.trim().isEmpty) {
      throw const BusinessEventException('Business Event ID is required.');
    }

    if (event.status == BusinessEventStatus.completed &&
        event.completedAt == null) {
      throw const BusinessEventException(
        'Completed Business Events require a completion date.',
      );
    }

    if (event.status != BusinessEventStatus.completed &&
        event.completedAt != null) {
      throw const BusinessEventException(
        'Only completed Business Events may have a completion date.',
      );
    }

    if (event.type == BusinessEventType.correction &&
        event.originalEventId == null) {
      throw const BusinessEventException(
        'Correction Events require an original Event ID.',
      );
    }

    if (event.type == BusinessEventType.reversal &&
        event.originalEventId == null) {
      throw const BusinessEventException(
        'Reversal Events require an original Event ID.',
      );
    }

    if (event.originalEventId == event.id) {
      throw const BusinessEventException(
        'A Business Event cannot reference itself as the original Event.',
      );
    }

    if (event.reversalEventId == event.id) {
      throw const BusinessEventException(
        'A Business Event cannot reference itself as its reversal.',
      );
    }
  }

  static bool _eventsAreEquivalent(BusinessEvent first, BusinessEvent second) {
    return first.toJson().toString() == second.toJson().toString();
  }
}
