enum PurchaseOrderStatus {
  draft,
  ordered,
  confirmed,
  inTransit,
  partiallyDelivered,
  fullyDelivered,
  closed,
  canceled,
}

class PurchaseOrderLine {
  final String id;
  final String stockItemId;
  final String productName;

  final int orderedQuantity;
  final int receivedQuantity;

  final String baseUnit;
  final String? packagingRuleId;
  final String? packageName;
  final int unitsPerPackage;

  final double unitCost;
  final String? notes;

  const PurchaseOrderLine({
    required this.id,
    required this.stockItemId,
    required this.productName,
    required this.orderedQuantity,
    this.receivedQuantity = 0,
    this.baseUnit = 'unit',
    this.packagingRuleId,
    this.packageName,
    this.unitsPerPackage = 1,
    required this.unitCost,
    this.notes,
  });

  int get outstandingQuantity {
    final remaining = orderedQuantity - receivedQuantity;
    return remaining < 0 ? 0 : remaining;
  }

  int get excessQuantity {
    final excess = receivedQuantity - orderedQuantity;
    return excess > 0 ? excess : 0;
  }

  bool get isFullyReceived {
    return receivedQuantity >= orderedQuantity;
  }

  bool get isPartiallyReceived {
    return receivedQuantity > 0 && receivedQuantity < orderedQuantity;
  }

  double get expectedLineCost {
    return orderedQuantity * unitCost;
  }

  bool get isValid {
    return id.trim().isNotEmpty &&
        stockItemId.trim().isNotEmpty &&
        productName.trim().isNotEmpty &&
        orderedQuantity > 0 &&
        receivedQuantity >= 0 &&
        baseUnit.trim().isNotEmpty &&
        unitsPerPackage > 0 &&
        unitCost >= 0;
  }

  PurchaseOrderLine copyWith({
    String? id,
    String? stockItemId,
    String? productName,
    int? orderedQuantity,
    int? receivedQuantity,
    String? baseUnit,
    String? packagingRuleId,
    String? packageName,
    int? unitsPerPackage,
    double? unitCost,
    String? notes,
  }) {
    return PurchaseOrderLine(
      id: id ?? this.id,
      stockItemId: stockItemId ?? this.stockItemId,
      productName: productName ?? this.productName,
      orderedQuantity: orderedQuantity ?? this.orderedQuantity,
      receivedQuantity: receivedQuantity ?? this.receivedQuantity,
      baseUnit: baseUnit ?? this.baseUnit,
      packagingRuleId: packagingRuleId ?? this.packagingRuleId,
      packageName: packageName ?? this.packageName,
      unitsPerPackage: unitsPerPackage ?? this.unitsPerPackage,
      unitCost: unitCost ?? this.unitCost,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'stockItemId': stockItemId,
      'productName': productName,
      'orderedQuantity': orderedQuantity,
      'receivedQuantity': receivedQuantity,
      'baseUnit': baseUnit,
      'packagingRuleId': packagingRuleId,
      'packageName': packageName,
      'unitsPerPackage': unitsPerPackage,
      'unitCost': unitCost,
      'notes': notes,
    };
  }

  factory PurchaseOrderLine.fromJson(Map<String, dynamic> json) {
    return PurchaseOrderLine(
      id: json['id'] as String,
      stockItemId: json['stockItemId'] as String,
      productName: json['productName'] as String,
      orderedQuantity: json['orderedQuantity'] as int,
      receivedQuantity: json['receivedQuantity'] as int? ?? 0,
      baseUnit: json['baseUnit'] as String? ?? 'unit',
      packagingRuleId: json['packagingRuleId'] as String?,
      packageName: json['packageName'] as String?,
      unitsPerPackage: json['unitsPerPackage'] as int? ?? 1,
      unitCost: (json['unitCost'] as num).toDouble(),
      notes: json['notes'] as String?,
    );
  }
}

class PurchaseOrder {
  final String id;
  final String orderNumber;

  final String? supplierId;
  final String supplierName;

  final PurchaseOrderStatus status;

  final DateTime orderDate;
  final DateTime? expectedDeliveryDate;
  final DateTime? confirmedAt;
  final DateTime? completedAt;

  final String currencyCode;

  final List<PurchaseOrderLine> lines;

  final double deliveryCost;
  final double taxAmount;
  final String? externalInvoiceNumber;
  final String? notes;

  final DateTime createdAt;
  final DateTime updatedAt;

  const PurchaseOrder({
    required this.id,
    required this.orderNumber,
    this.supplierId,
    required this.supplierName,
    this.status = PurchaseOrderStatus.draft,
    required this.orderDate,
    this.expectedDeliveryDate,
    this.confirmedAt,
    this.completedAt,
    required this.currencyCode,
    this.lines = const [],
    this.deliveryCost = 0,
    this.taxAmount = 0,
    this.externalInvoiceNumber,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  int get totalOrderedQuantity {
    return lines.fold(0, (total, line) => total + line.orderedQuantity);
  }

  int get totalReceivedQuantity {
    return lines.fold(0, (total, line) => total + line.receivedQuantity);
  }

  int get totalOutstandingQuantity {
    return lines.fold(0, (total, line) => total + line.outstandingQuantity);
  }

  double get subtotal {
    return lines.fold(0, (total, line) => total + line.expectedLineCost);
  }

  double get totalCost {
    return subtotal + deliveryCost + taxAmount;
  }

  bool get hasReceivedAnything {
    return totalReceivedQuantity > 0;
  }

  bool get isFullyReceived {
    return lines.isNotEmpty && lines.every((line) => line.isFullyReceived);
  }

  bool get isPartiallyReceived {
    return hasReceivedAnything && !isFullyReceived;
  }

  bool get canReceive {
    return switch (status) {
      PurchaseOrderStatus.ordered ||
      PurchaseOrderStatus.confirmed ||
      PurchaseOrderStatus.inTransit ||
      PurchaseOrderStatus.partiallyDelivered => true,

      PurchaseOrderStatus.draft ||
      PurchaseOrderStatus.fullyDelivered ||
      PurchaseOrderStatus.closed ||
      PurchaseOrderStatus.canceled => false,
    };
  }

  bool get isValid {
    return id.trim().isNotEmpty &&
        orderNumber.trim().isNotEmpty &&
        supplierName.trim().isNotEmpty &&
        currencyCode.trim().isNotEmpty &&
        lines.isNotEmpty &&
        lines.every((line) => line.isValid) &&
        deliveryCost >= 0 &&
        taxAmount >= 0 &&
        !updatedAt.isBefore(createdAt);
  }

  PurchaseOrder copyWith({
    String? id,
    String? orderNumber,
    String? supplierId,
    String? supplierName,
    PurchaseOrderStatus? status,
    DateTime? orderDate,
    DateTime? expectedDeliveryDate,
    DateTime? confirmedAt,
    DateTime? completedAt,
    String? currencyCode,
    List<PurchaseOrderLine>? lines,
    double? deliveryCost,
    double? taxAmount,
    String? externalInvoiceNumber,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PurchaseOrder(
      id: id ?? this.id,
      orderNumber: orderNumber ?? this.orderNumber,
      supplierId: supplierId ?? this.supplierId,
      supplierName: supplierName ?? this.supplierName,
      status: status ?? this.status,
      orderDate: orderDate ?? this.orderDate,
      expectedDeliveryDate: expectedDeliveryDate ?? this.expectedDeliveryDate,
      confirmedAt: confirmedAt ?? this.confirmedAt,
      completedAt: completedAt ?? this.completedAt,
      currencyCode: currencyCode ?? this.currencyCode,
      lines: lines ?? this.lines,
      deliveryCost: deliveryCost ?? this.deliveryCost,
      taxAmount: taxAmount ?? this.taxAmount,
      externalInvoiceNumber:
          externalInvoiceNumber ?? this.externalInvoiceNumber,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'orderNumber': orderNumber,
      'supplierId': supplierId,
      'supplierName': supplierName,
      'status': status.name,
      'orderDate': orderDate.toIso8601String(),
      'expectedDeliveryDate': expectedDeliveryDate?.toIso8601String(),
      'confirmedAt': confirmedAt?.toIso8601String(),
      'completedAt': completedAt?.toIso8601String(),
      'currencyCode': currencyCode,
      'lines': lines.map((line) => line.toJson()).toList(),
      'deliveryCost': deliveryCost,
      'taxAmount': taxAmount,
      'externalInvoiceNumber': externalInvoiceNumber,
      'notes': notes,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory PurchaseOrder.fromJson(Map<String, dynamic> json) {
    return PurchaseOrder(
      id: json['id'] as String,
      orderNumber: json['orderNumber'] as String,
      supplierId: json['supplierId'] as String?,
      supplierName: json['supplierName'] as String,
      status: PurchaseOrderStatus.values.byName(json['status'] as String),
      orderDate: DateTime.parse(json['orderDate'] as String),
      expectedDeliveryDate: json['expectedDeliveryDate'] == null
          ? null
          : DateTime.parse(json['expectedDeliveryDate'] as String),
      confirmedAt: json['confirmedAt'] == null
          ? null
          : DateTime.parse(json['confirmedAt'] as String),
      completedAt: json['completedAt'] == null
          ? null
          : DateTime.parse(json['completedAt'] as String),
      currencyCode: json['currencyCode'] as String,
      lines: (json['lines'] as List<dynamic>? ?? const [])
          .map(
            (line) => PurchaseOrderLine.fromJson(
              Map<String, dynamic>.from(line as Map),
            ),
          )
          .toList(),
      deliveryCost: (json['deliveryCost'] as num? ?? 0).toDouble(),
      taxAmount: (json['taxAmount'] as num? ?? 0).toDouble(),
      externalInvoiceNumber: json['externalInvoiceNumber'] as String?,
      notes: json['notes'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }
}
