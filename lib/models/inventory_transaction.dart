enum InventoryTransactionType {
  openingStock,
  purchaseReceipt,
  quickAdd,
  resellerLotReceipt,
  unplannedDelivery,
  sale,
  returnToStock,
  damage,
  expiration,
  supplierShortage,
  excessDelivery,
  stockAdjustment,
  inventoryCountAdjustment,
  transferIn,
  transferOut,
  reservation,
  releaseReservation,
  correction,
  reversal,
}

enum InventoryTransactionStatus { draft, completed, canceled, failed, reversed }

class InventoryTransaction {
  final String id;
  final String stockItemId;
  final String businessEventId;

  final InventoryTransactionType type;
  final InventoryTransactionStatus status;

  /// The permanent stock effect in the Stock Item's base unit.
  ///
  /// Examples:
  /// +24 = received 24 units
  /// -2 = sold 2 units
  /// -1 = damaged 1 unit
  final int quantityChange;

  final String baseUnit;

  final String? sourceSessionId;
  final String? sourcePurchaseOrderId;
  final String? sourceSaleId;
  final String? sourceReturnId;

  /// Required for correction and reversal transactions.
  final String? originalTransactionId;

  final double? unitCost;
  final double? unitSellingPrice;

  final String? reason;
  final String? notes;

  final DateTime createdAt;
  final DateTime? completedAt;

  final String? deviceId;
  final String? userId;
  final String? branchId;

  final Map<String, dynamic> metadata;

  const InventoryTransaction({
    required this.id,
    required this.stockItemId,
    required this.businessEventId,
    required this.type,
    required this.status,
    required this.quantityChange,
    required this.baseUnit,
    this.sourceSessionId,
    this.sourcePurchaseOrderId,
    this.sourceSaleId,
    this.sourceReturnId,
    this.originalTransactionId,
    this.unitCost,
    this.unitSellingPrice,
    this.reason,
    this.notes,
    required this.createdAt,
    this.completedAt,
    this.deviceId,
    this.userId,
    this.branchId,
    this.metadata = const {},
  });

  bool get isCompleted {
    return status == InventoryTransactionStatus.completed;
  }

  bool get isReversed {
    return status == InventoryTransactionStatus.reversed;
  }

  bool get increasesStock {
    return quantityChange > 0;
  }

  bool get decreasesStock {
    return quantityChange < 0;
  }

  int get absoluteQuantity {
    return quantityChange.abs();
  }

  /// Only completed transactions affect the authoritative stock balance.
  bool get affectsStockBalance {
    return status == InventoryTransactionStatus.completed ||
        status == InventoryTransactionStatus.reversed;
  }

  bool get requiresOriginalTransaction {
    return type == InventoryTransactionType.correction ||
        type == InventoryTransactionType.reversal;
  }

  bool get hasValidOriginalTransactionReference {
    if (!requiresOriginalTransaction) return true;

    return originalTransactionId != null &&
        originalTransactionId!.trim().isNotEmpty &&
        originalTransactionId != id;
  }

  bool get hasValidCompletionState {
    if (status == InventoryTransactionStatus.completed ||
        status == InventoryTransactionStatus.reversed) {
      return completedAt != null;
    }

    return completedAt == null;
  }

  bool get hasValidCoreData {
    return id.trim().isNotEmpty &&
        stockItemId.trim().isNotEmpty &&
        businessEventId.trim().isNotEmpty &&
        baseUnit.trim().isNotEmpty &&
        quantityChange != 0;
  }

  bool get isValid {
    return hasValidCoreData &&
        hasValidCompletionState &&
        hasValidOriginalTransactionReference;
  }

  InventoryTransaction copyWith({
    String? id,
    String? stockItemId,
    String? businessEventId,
    InventoryTransactionType? type,
    InventoryTransactionStatus? status,
    int? quantityChange,
    String? baseUnit,
    String? sourceSessionId,
    String? sourcePurchaseOrderId,
    String? sourceSaleId,
    String? sourceReturnId,
    String? originalTransactionId,
    double? unitCost,
    double? unitSellingPrice,
    String? reason,
    String? notes,
    DateTime? createdAt,
    DateTime? completedAt,
    String? deviceId,
    String? userId,
    String? branchId,
    Map<String, dynamic>? metadata,
  }) {
    return InventoryTransaction(
      id: id ?? this.id,
      stockItemId: stockItemId ?? this.stockItemId,
      businessEventId: businessEventId ?? this.businessEventId,
      type: type ?? this.type,
      status: status ?? this.status,
      quantityChange: quantityChange ?? this.quantityChange,
      baseUnit: baseUnit ?? this.baseUnit,
      sourceSessionId: sourceSessionId ?? this.sourceSessionId,
      sourcePurchaseOrderId:
          sourcePurchaseOrderId ?? this.sourcePurchaseOrderId,
      sourceSaleId: sourceSaleId ?? this.sourceSaleId,
      sourceReturnId: sourceReturnId ?? this.sourceReturnId,
      originalTransactionId:
          originalTransactionId ?? this.originalTransactionId,
      unitCost: unitCost ?? this.unitCost,
      unitSellingPrice: unitSellingPrice ?? this.unitSellingPrice,
      reason: reason ?? this.reason,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      completedAt: completedAt ?? this.completedAt,
      deviceId: deviceId ?? this.deviceId,
      userId: userId ?? this.userId,
      branchId: branchId ?? this.branchId,
      metadata: metadata ?? this.metadata,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'stockItemId': stockItemId,
      'businessEventId': businessEventId,
      'type': type.name,
      'status': status.name,
      'quantityChange': quantityChange,
      'baseUnit': baseUnit,
      'sourceSessionId': sourceSessionId,
      'sourcePurchaseOrderId': sourcePurchaseOrderId,
      'sourceSaleId': sourceSaleId,
      'sourceReturnId': sourceReturnId,
      'originalTransactionId': originalTransactionId,
      'unitCost': unitCost,
      'unitSellingPrice': unitSellingPrice,
      'reason': reason,
      'notes': notes,
      'createdAt': createdAt.toIso8601String(),
      'completedAt': completedAt?.toIso8601String(),
      'deviceId': deviceId,
      'userId': userId,
      'branchId': branchId,
      'metadata': metadata,
    };
  }

  factory InventoryTransaction.fromJson(Map<String, dynamic> json) {
    return InventoryTransaction(
      id: json['id'] as String,
      stockItemId: json['stockItemId'] as String,
      businessEventId: json['businessEventId'] as String,
      type: InventoryTransactionType.values.byName(json['type'] as String),
      status: InventoryTransactionStatus.values.byName(
        json['status'] as String,
      ),
      quantityChange: json['quantityChange'] as int,
      baseUnit: json['baseUnit'] as String,
      sourceSessionId: json['sourceSessionId'] as String?,
      sourcePurchaseOrderId: json['sourcePurchaseOrderId'] as String?,
      sourceSaleId: json['sourceSaleId'] as String?,
      sourceReturnId: json['sourceReturnId'] as String?,
      originalTransactionId: json['originalTransactionId'] as String?,
      unitCost: (json['unitCost'] as num?)?.toDouble(),
      unitSellingPrice: (json['unitSellingPrice'] as num?)?.toDouble(),
      reason: json['reason'] as String?,
      notes: json['notes'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      completedAt: json['completedAt'] == null
          ? null
          : DateTime.parse(json['completedAt'] as String),
      deviceId: json['deviceId'] as String?,
      userId: json['userId'] as String?,
      branchId: json['branchId'] as String?,
      metadata: Map<String, dynamic>.from(json['metadata'] ?? const {}),
    );
  }
}
