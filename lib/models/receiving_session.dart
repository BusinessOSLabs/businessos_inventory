enum ReceivingSessionStatus {
  draft,
  open,
  paused,
  awaitingReview,
  awaitingConfirmation,
  completed,
  canceled,
  failed,
}

enum ReceivingVerificationStatus {
  notVerified,
  individuallyCounted,
  scannerCounted,
  packageCounted,
  sealedNotIndividuallyCounted,
  supplierDeclared,
  partiallyVerified,
  disputed,
}

enum ReceivingLineClassification {
  expected,
  unexpected,
  excess,
  short,
  damaged,
  rejected,
  disputed,
}

class ReceivingSessionLine {
  final String id;
  final String stockItemId;
  final String productName;

  final String? purchaseOrderLineId;
  final String? barcodeMappingId;
  final String? packagingRuleId;

  final String baseUnit;
  final int expectedQuantity;
  final int previouslyReceivedQuantity;

  final int detectedQuantity;
  final int acceptedQuantity;
  final int damagedQuantity;
  final int rejectedQuantity;

  final ReceivingVerificationStatus verificationStatus;
  final List<ReceivingLineClassification> classifications;

  final String? notes;

  const ReceivingSessionLine({
    required this.id,
    required this.stockItemId,
    required this.productName,
    this.purchaseOrderLineId,
    this.barcodeMappingId,
    this.packagingRuleId,
    this.baseUnit = 'unit',
    this.expectedQuantity = 0,
    this.previouslyReceivedQuantity = 0,
    this.detectedQuantity = 0,
    this.acceptedQuantity = 0,
    this.damagedQuantity = 0,
    this.rejectedQuantity = 0,
    this.verificationStatus = ReceivingVerificationStatus.notVerified,
    this.classifications = const [],
    this.notes,
  });

  int get totalAccountedQuantity {
    return acceptedQuantity + damagedQuantity + rejectedQuantity;
  }

  int get remainingExpectedQuantity {
    final remaining =
        expectedQuantity - previouslyReceivedQuantity - acceptedQuantity;

    return remaining > 0 ? remaining : 0;
  }

  int get excessQuantity {
    final totalReceived = previouslyReceivedQuantity + acceptedQuantity;

    final excess = totalReceived - expectedQuantity;

    return excess > 0 ? excess : 0;
  }

  int get unresolvedDetectedQuantity {
    final unresolved = detectedQuantity - totalAccountedQuantity;

    return unresolved > 0 ? unresolved : 0;
  }

  bool get isFullyClassified {
    return detectedQuantity == totalAccountedQuantity;
  }

  bool get hasDamage => damagedQuantity > 0;

  bool get hasRejectedQuantity => rejectedQuantity > 0;

  bool get hasShortage {
    return expectedQuantity > 0 && remainingExpectedQuantity > 0;
  }

  bool get isUnexpected {
    return purchaseOrderLineId == null && expectedQuantity == 0;
  }

  bool get isValid {
    return id.trim().isNotEmpty &&
        stockItemId.trim().isNotEmpty &&
        productName.trim().isNotEmpty &&
        baseUnit.trim().isNotEmpty &&
        expectedQuantity >= 0 &&
        previouslyReceivedQuantity >= 0 &&
        detectedQuantity >= 0 &&
        acceptedQuantity >= 0 &&
        damagedQuantity >= 0 &&
        rejectedQuantity >= 0 &&
        totalAccountedQuantity <= detectedQuantity;
  }

  ReceivingSessionLine copyWith({
    String? id,
    String? stockItemId,
    String? productName,
    String? purchaseOrderLineId,
    String? barcodeMappingId,
    String? packagingRuleId,
    String? baseUnit,
    int? expectedQuantity,
    int? previouslyReceivedQuantity,
    int? detectedQuantity,
    int? acceptedQuantity,
    int? damagedQuantity,
    int? rejectedQuantity,
    ReceivingVerificationStatus? verificationStatus,
    List<ReceivingLineClassification>? classifications,
    String? notes,
  }) {
    return ReceivingSessionLine(
      id: id ?? this.id,
      stockItemId: stockItemId ?? this.stockItemId,
      productName: productName ?? this.productName,
      purchaseOrderLineId: purchaseOrderLineId ?? this.purchaseOrderLineId,
      barcodeMappingId: barcodeMappingId ?? this.barcodeMappingId,
      packagingRuleId: packagingRuleId ?? this.packagingRuleId,
      baseUnit: baseUnit ?? this.baseUnit,
      expectedQuantity: expectedQuantity ?? this.expectedQuantity,
      previouslyReceivedQuantity:
          previouslyReceivedQuantity ?? this.previouslyReceivedQuantity,
      detectedQuantity: detectedQuantity ?? this.detectedQuantity,
      acceptedQuantity: acceptedQuantity ?? this.acceptedQuantity,
      damagedQuantity: damagedQuantity ?? this.damagedQuantity,
      rejectedQuantity: rejectedQuantity ?? this.rejectedQuantity,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      classifications: classifications ?? this.classifications,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'stockItemId': stockItemId,
      'productName': productName,
      'purchaseOrderLineId': purchaseOrderLineId,
      'barcodeMappingId': barcodeMappingId,
      'packagingRuleId': packagingRuleId,
      'baseUnit': baseUnit,
      'expectedQuantity': expectedQuantity,
      'previouslyReceivedQuantity': previouslyReceivedQuantity,
      'detectedQuantity': detectedQuantity,
      'acceptedQuantity': acceptedQuantity,
      'damagedQuantity': damagedQuantity,
      'rejectedQuantity': rejectedQuantity,
      'verificationStatus': verificationStatus.name,
      'classifications': classifications.map((value) => value.name).toList(),
      'notes': notes,
    };
  }

  factory ReceivingSessionLine.fromJson(Map<String, dynamic> json) {
    return ReceivingSessionLine(
      id: json['id'] as String,
      stockItemId: json['stockItemId'] as String,
      productName: json['productName'] as String,
      purchaseOrderLineId: json['purchaseOrderLineId'] as String?,
      barcodeMappingId: json['barcodeMappingId'] as String?,
      packagingRuleId: json['packagingRuleId'] as String?,
      baseUnit: json['baseUnit'] as String? ?? 'unit',
      expectedQuantity: json['expectedQuantity'] as int? ?? 0,
      previouslyReceivedQuantity:
          json['previouslyReceivedQuantity'] as int? ?? 0,
      detectedQuantity: json['detectedQuantity'] as int? ?? 0,
      acceptedQuantity: json['acceptedQuantity'] as int? ?? 0,
      damagedQuantity: json['damagedQuantity'] as int? ?? 0,
      rejectedQuantity: json['rejectedQuantity'] as int? ?? 0,
      verificationStatus: ReceivingVerificationStatus.values.byName(
        json['verificationStatus'] as String? ??
            ReceivingVerificationStatus.notVerified.name,
      ),
      classifications: (json['classifications'] as List<dynamic>? ?? const [])
          .map(
            (value) =>
                ReceivingLineClassification.values.byName(value as String),
          )
          .toList(),
      notes: json['notes'] as String?,
    );
  }
}

class ReceivingSession {
  final String id;
  final String? purchaseOrderId;

  final String supplierName;
  final String? supplierId;
  final String? invoiceNumber;

  final ReceivingSessionStatus status;
  final List<ReceivingSessionLine> lines;

  final DateTime startedAt;
  final DateTime updatedAt;
  final DateTime? pausedAt;
  final DateTime? completedAt;
  final DateTime? canceledAt;

  final String? notes;

  const ReceivingSession({
    required this.id,
    this.purchaseOrderId,
    required this.supplierName,
    this.supplierId,
    this.invoiceNumber,
    this.status = ReceivingSessionStatus.draft,
    this.lines = const [],
    required this.startedAt,
    required this.updatedAt,
    this.pausedAt,
    this.completedAt,
    this.canceledAt,
    this.notes,
  });

  int get totalDetectedQuantity {
    return lines.fold(0, (total, line) => total + line.detectedQuantity);
  }

  int get totalAcceptedQuantity {
    return lines.fold(0, (total, line) => total + line.acceptedQuantity);
  }

  int get totalDamagedQuantity {
    return lines.fold(0, (total, line) => total + line.damagedQuantity);
  }

  int get totalRejectedQuantity {
    return lines.fold(0, (total, line) => total + line.rejectedQuantity);
  }

  int get totalUnresolvedQuantity {
    return lines.fold(
      0,
      (total, line) => total + line.unresolvedDetectedQuantity,
    );
  }

  bool get hasUnresolvedQuantity {
    return totalUnresolvedQuantity > 0;
  }

  bool get isFullyReviewed {
    return lines.isNotEmpty && lines.every((line) => line.isFullyClassified);
  }

  bool get canScan {
    return status == ReceivingSessionStatus.open;
  }

  bool get canResume {
    return status == ReceivingSessionStatus.paused;
  }

  bool get canReview {
    return status == ReceivingSessionStatus.open ||
        status == ReceivingSessionStatus.paused;
  }

  bool get canComplete {
    return status == ReceivingSessionStatus.awaitingConfirmation &&
        lines.isNotEmpty &&
        isFullyReviewed &&
        totalAcceptedQuantity > 0;
  }

  bool get isTerminal {
    return status == ReceivingSessionStatus.completed ||
        status == ReceivingSessionStatus.canceled ||
        status == ReceivingSessionStatus.failed;
  }

  bool get isValid {
    return id.trim().isNotEmpty &&
        supplierName.trim().isNotEmpty &&
        !updatedAt.isBefore(startedAt) &&
        lines.every((line) => line.isValid);
  }

  ReceivingSession copyWith({
    String? id,
    String? purchaseOrderId,
    String? supplierName,
    String? supplierId,
    String? invoiceNumber,
    ReceivingSessionStatus? status,
    List<ReceivingSessionLine>? lines,
    DateTime? startedAt,
    DateTime? updatedAt,
    DateTime? pausedAt,
    DateTime? completedAt,
    DateTime? canceledAt,
    String? notes,
  }) {
    return ReceivingSession(
      id: id ?? this.id,
      purchaseOrderId: purchaseOrderId ?? this.purchaseOrderId,
      supplierName: supplierName ?? this.supplierName,
      supplierId: supplierId ?? this.supplierId,
      invoiceNumber: invoiceNumber ?? this.invoiceNumber,
      status: status ?? this.status,
      lines: lines ?? this.lines,
      startedAt: startedAt ?? this.startedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      pausedAt: pausedAt ?? this.pausedAt,
      completedAt: completedAt ?? this.completedAt,
      canceledAt: canceledAt ?? this.canceledAt,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'purchaseOrderId': purchaseOrderId,
      'supplierName': supplierName,
      'supplierId': supplierId,
      'invoiceNumber': invoiceNumber,
      'status': status.name,
      'lines': lines.map((line) => line.toJson()).toList(),
      'startedAt': startedAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'pausedAt': pausedAt?.toIso8601String(),
      'completedAt': completedAt?.toIso8601String(),
      'canceledAt': canceledAt?.toIso8601String(),
      'notes': notes,
    };
  }

  factory ReceivingSession.fromJson(Map<String, dynamic> json) {
    return ReceivingSession(
      id: json['id'] as String,
      purchaseOrderId: json['purchaseOrderId'] as String?,
      supplierName: json['supplierName'] as String,
      supplierId: json['supplierId'] as String?,
      invoiceNumber: json['invoiceNumber'] as String?,
      status: ReceivingSessionStatus.values.byName(json['status'] as String),
      lines: (json['lines'] as List<dynamic>? ?? const [])
          .map(
            (line) => ReceivingSessionLine.fromJson(
              Map<String, dynamic>.from(line as Map),
            ),
          )
          .toList(),
      startedAt: DateTime.parse(json['startedAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      pausedAt: json['pausedAt'] == null
          ? null
          : DateTime.parse(json['pausedAt'] as String),
      completedAt: json['completedAt'] == null
          ? null
          : DateTime.parse(json['completedAt'] as String),
      canceledAt: json['canceledAt'] == null
          ? null
          : DateTime.parse(json['canceledAt'] as String),
      notes: json['notes'] as String?,
    );
  }
}
