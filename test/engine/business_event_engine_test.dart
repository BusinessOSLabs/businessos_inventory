import 'package:businessos_inventory/engine/business_event_engine.dart';
import 'package:businessos_inventory/models/business_event.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(BusinessEventEngine.clearForTesting);

  BusinessEvent completedSaleEvent({String id = 'event-sale-1'}) {
    final now = DateTime(2026, 7, 12, 8);

    return BusinessEvent(
      id: id,
      type: BusinessEventType.saleCompleted,
      status: BusinessEventStatus.completed,
      createdAt: now,
      completedAt: now,
      relatedSaleId: 'sale-1',
      relatedProductIds: const ['product-1'],
    );
  }

  test('commits a valid completed event', () {
    final event = completedSaleEvent();

    final committed = BusinessEventEngine.commit(event);

    expect(committed.id, event.id);
    expect(BusinessEventEngine.events, hasLength(1));
  });

  test('returns existing result when identical event is retried', () {
    final event = completedSaleEvent();

    BusinessEventEngine.commit(event);
    final retried = BusinessEventEngine.commit(event);

    expect(retried.id, event.id);
    expect(BusinessEventEngine.events, hasLength(1));
  });

  test('rejects duplicate ID containing different event data', () {
    BusinessEventEngine.commit(completedSaleEvent());

    final differentEvent = completedSaleEvent().copyWith(
      notes: 'Different event data',
    );

    expect(
      () => BusinessEventEngine.commit(differentEvent),
      throwsA(isA<BusinessEventException>()),
    );
  });

  test('allows a completed event to be reversed once', () {
    BusinessEventEngine.commit(completedSaleEvent());

    final reversal = BusinessEventEngine.reverse(
      originalEventId: 'event-sale-1',
      reversalEventId: 'event-reversal-1',
      reason: 'Sale entered by mistake',
      reversedAt: DateTime(2026, 7, 12, 9),
    );

    final original = BusinessEventEngine.findById('event-sale-1');

    expect(reversal.type, BusinessEventType.reversal);
    expect(original?.status, BusinessEventStatus.reversed);
    expect(original?.reversalEventId, reversal.id);
  });

  test('prevents reversing the same event twice', () {
    BusinessEventEngine.commit(completedSaleEvent());

    BusinessEventEngine.reverse(
      originalEventId: 'event-sale-1',
      reversalEventId: 'event-reversal-1',
      reason: 'Sale entered by mistake',
      reversedAt: DateTime(2026, 7, 12, 9),
    );

    expect(
      () => BusinessEventEngine.reverse(
        originalEventId: 'event-sale-1',
        reversalEventId: 'event-reversal-2',
        reason: 'Second reversal attempt',
        reversedAt: DateTime(2026, 7, 12, 10),
      ),
      throwsA(isA<BusinessEventException>()),
    );
  });

  test('rejects completed events without completion date', () {
    final invalidEvent = BusinessEvent(
      id: 'invalid-event',
      type: BusinessEventType.saleCompleted,
      status: BusinessEventStatus.completed,
      createdAt: DateTime(2026, 7, 12),
    );

    expect(
      () => BusinessEventEngine.commit(invalidEvent),
      throwsA(isA<BusinessEventException>()),
    );
  });
}
