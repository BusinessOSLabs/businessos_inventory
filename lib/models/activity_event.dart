enum ActivityEventType {
  sale,
  stockAdded,
  stockUpdated,
  lowStock,
  purchaseOrder,
  expense,
  supplier,
  priceChange,
  system,
}

class ActivityEvent {
  final String id;
  final ActivityEventType type;
  final String title;
  final String? description;
  final DateTime createdAt;
  final Map<String, dynamic> metadata;

  const ActivityEvent({
    required this.id,
    required this.type,
    required this.title,
    this.description,
    required this.createdAt,
    this.metadata = const {},
  });

  ActivityEvent copyWith({
    String? id,
    ActivityEventType? type,
    String? title,
    String? description,
    DateTime? createdAt,
    Map<String, dynamic>? metadata,
  }) {
    return ActivityEvent(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
      metadata: metadata ?? this.metadata,
    );
  }
}
