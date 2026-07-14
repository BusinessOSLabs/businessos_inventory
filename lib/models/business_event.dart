enum BusinessEventType {
  productCreated,
  productUpdated,
  barcodeMapped,
  packagingRuleCreated,
  purchaseOrderCreated,
  purchaseOrderUpdated,
  purchaseOrderConfirmed,
  purchaseOrderCanceled,
  receivingStarted,
  productScanned,
  unknownBarcodeDetected,
  stockAccepted,
  stockRejected,
  supplierShortageRecorded,
  excessDeliveryRecorded,
  damageRecorded,
  quickAddCompleted,
  resellerLotCreated,
  checkoutStarted,
  productAddedToCart,
  paymentConfirmed,
  saleCompleted,
  saleCanceled,
  returnRecorded,
  refundRecorded,
  inventoryCountCompleted,
  inventoryAdjustmentApproved,
  expenseAdded,
  backupExported,
  backupRestored,
  correction,
  reversal,
  system,
}

enum BusinessEventStatus {
  draft,
  pending,
  completed,
  canceled,
  failed,
  reversed,
}

class BusinessEvent {
  final String id;
  final BusinessEventType type;
  final BusinessEventStatus status;
  final DateTime createdAt;
  final DateTime? completedAt;

  final String? sourceSessionId;
  final String? relatedPurchaseOrderId;
  final String? relatedSaleId;
  final String? relatedReturnId;

  final List<String> relatedProductIds;
  final List<String> relatedTransactionIds;

  final String? reason;
  final String? notes;

  final String? originalEventId;
  final String? reversalEventId;

  final String? deviceId;
  final String? userId;
  final String? branchId;

  final Map<String, dynamic> metadata;

  const BusinessEvent({
    required this.id,
    required this.type,
    required this.status,
    required this.createdAt,
    this.completedAt,
    this.sourceSessionId,
    this.relatedPurchaseOrderId,
    this.relatedSaleId,
    this.relatedReturnId,
    this.relatedProductIds = const [],
    this.relatedTransactionIds = const [],
    this.reason,
    this.notes,
    this.originalEventId,
    this.reversalEventId,
    this.deviceId,
    this.userId,
    this.branchId,
    this.metadata = const {},
  });

  bool get isCompleted => status == BusinessEventStatus.completed;

  bool get isReversed => status == BusinessEventStatus.reversed;

  bool get isTerminal {
    return switch (status) {
      BusinessEventStatus.completed ||
      BusinessEventStatus.canceled ||
      BusinessEventStatus.failed ||
      BusinessEventStatus.reversed => true,
      BusinessEventStatus.draft || BusinessEventStatus.pending => false,
    };
  }

  BusinessEvent copyWith({
    String? id,
    BusinessEventType? type,
    BusinessEventStatus? status,
    DateTime? createdAt,
    DateTime? completedAt,
    String? sourceSessionId,
    String? relatedPurchaseOrderId,
    String? relatedSaleId,
    String? relatedReturnId,
    List<String>? relatedProductIds,
    List<String>? relatedTransactionIds,
    String? reason,
    String? notes,
    String? originalEventId,
    String? reversalEventId,
    String? deviceId,
    String? userId,
    String? branchId,
    Map<String, dynamic>? metadata,
  }) {
    return BusinessEvent(
      id: id ?? this.id,
      type: type ?? this.type,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      completedAt: completedAt ?? this.completedAt,
      sourceSessionId: sourceSessionId ?? this.sourceSessionId,
      relatedPurchaseOrderId:
          relatedPurchaseOrderId ?? this.relatedPurchaseOrderId,
      relatedSaleId: relatedSaleId ?? this.relatedSaleId,
      relatedReturnId: relatedReturnId ?? this.relatedReturnId,
      relatedProductIds: relatedProductIds ?? this.relatedProductIds,
      relatedTransactionIds:
          relatedTransactionIds ?? this.relatedTransactionIds,
      reason: reason ?? this.reason,
      notes: notes ?? this.notes,
      originalEventId: originalEventId ?? this.originalEventId,
      reversalEventId: reversalEventId ?? this.reversalEventId,
      deviceId: deviceId ?? this.deviceId,
      userId: userId ?? this.userId,
      branchId: branchId ?? this.branchId,
      metadata: metadata ?? this.metadata,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.name,
      'status': status.name,
      'createdAt': createdAt.toIso8601String(),
      'completedAt': completedAt?.toIso8601String(),
      'sourceSessionId': sourceSessionId,
      'relatedPurchaseOrderId': relatedPurchaseOrderId,
      'relatedSaleId': relatedSaleId,
      'relatedReturnId': relatedReturnId,
      'relatedProductIds': relatedProductIds,
      'relatedTransactionIds': relatedTransactionIds,
      'reason': reason,
      'notes': notes,
      'originalEventId': originalEventId,
      'reversalEventId': reversalEventId,
      'deviceId': deviceId,
      'userId': userId,
      'branchId': branchId,
      'metadata': metadata,
    };
  }

  factory BusinessEvent.fromJson(Map<String, dynamic> json) {
    return BusinessEvent(
      id: json['id'] as String,
      type: BusinessEventType.values.byName(json['type'] as String),
      status: BusinessEventStatus.values.byName(json['status'] as String),
      createdAt: DateTime.parse(json['createdAt'] as String),
      completedAt: json['completedAt'] == null
          ? null
          : DateTime.parse(json['completedAt'] as String),
      sourceSessionId: json['sourceSessionId'] as String?,
      relatedPurchaseOrderId: json['relatedPurchaseOrderId'] as String?,
      relatedSaleId: json['relatedSaleId'] as String?,
      relatedReturnId: json['relatedReturnId'] as String?,
      relatedProductIds: List<String>.from(
        json['relatedProductIds'] ?? const [],
      ),
      relatedTransactionIds: List<String>.from(
        json['relatedTransactionIds'] ?? const [],
      ),
      reason: json['reason'] as String?,
      notes: json['notes'] as String?,
      originalEventId: json['originalEventId'] as String?,
      reversalEventId: json['reversalEventId'] as String?,
      deviceId: json['deviceId'] as String?,
      userId: json['userId'] as String?,
      branchId: json['branchId'] as String?,
      metadata: Map<String, dynamic>.from(json['metadata'] ?? const {}),
    );
  }
}
