import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/activity_event.dart';

class ActivityService {
  static const String _activityKey = 'businessos_activity_events';

  final List<ActivityEvent> _events = [];

  List<ActivityEvent> get events {
    final sortedEvents = [..._events];
    sortedEvents.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return sortedEvents;
  }

  Future<void> loadEvents() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_activityKey);

    if (saved == null) return;

    final List decoded = jsonDecode(saved);

    _events
      ..clear()
      ..addAll(
        decoded.map(
          (event) => ActivityEvent(
            id: event['id'] as String,
            type: ActivityEventType.values.firstWhere(
              (type) => type.name == event['type'],
              orElse: () => ActivityEventType.system,
            ),
            title: event['title'] as String,
            description: event['description'] as String?,
            createdAt: DateTime.parse(event['createdAt'] as String),
            metadata: Map<String, dynamic>.from(event['metadata'] ?? {}),
          ),
        ),
      );

    await removeOldEvents();
    await _saveEvents();
  }

  Future<void> _saveEvents() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      _activityKey,
      jsonEncode(
        _events.map((event) {
          return {
            'id': event.id,
            'type': event.type.name,
            'title': event.title,
            'description': event.description,
            'createdAt': event.createdAt.toIso8601String(),
            'metadata': event.metadata,
          };
        }).toList(),
      ),
    );
  }

  Future<void> addEvent(ActivityEvent event) async {
    _events.add(event);
    await removeOldEvents();
    await _saveEvents();
  }

  Future<void> logSale({
    required String itemName,
    required int quantity,
    required double totalSale,
    required double profit,
    required String channel,
    String? paymentReference,
  }) async {
    await addEvent(
      ActivityEvent(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        type: ActivityEventType.sale,
        title: 'Sold $itemName ×$quantity',
        description: paymentReference?.trim().isNotEmpty == true
            ? 'Payment reference: ${paymentReference!.trim()}'
            : 'Sale recorded successfully.',
        createdAt: DateTime.now(),
        metadata: {
          'itemName': itemName,
          'quantity': quantity,
          'totalSale': totalSale,
          'profit': profit,
          'channel': channel,
          if (paymentReference?.trim().isNotEmpty == true)
            'paymentReference': paymentReference!.trim(),
        },
      ),
    );
  }

  Future<void> logStockAdded({
    required String itemName,
    required int quantity,
  }) async {
    await addEvent(
      ActivityEvent(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        type: ActivityEventType.stockAdded,
        title: 'Added $quantity $itemName',
        description: 'Inventory stock was updated.',
        createdAt: DateTime.now(),
        metadata: {'itemName': itemName, 'quantity': quantity},
      ),
    );
  }

  Future<void> logLowStock({
    required String itemName,
    required int quantityLeft,
  }) async {
    await addEvent(
      ActivityEvent(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        type: ActivityEventType.lowStock,
        title: 'Low stock: $itemName',
        description: '$quantityLeft remaining.',
        createdAt: DateTime.now(),
        metadata: {'itemName': itemName, 'quantityLeft': quantityLeft},
      ),
    );
  }

  Future<void> removeOldEvents() async {
    final cutoff = DateTime.now().subtract(const Duration(hours: 48));
    _events.removeWhere((event) => event.createdAt.isBefore(cutoff));
  }

  Future<void> clearEvents() async {
    _events.clear();
    await _saveEvents();
  }
}
