enum CheckoutSessionStatus {
  started,
  awaitingPayment,
  paymentConfirmed,
  completed,
  canceled,
  failed,
}

enum CheckoutInputSource {
  manual,
  barcodeScanner,
  register,
  selfCheckout,
  externalIntegration,
}

class CheckoutLine {
  final String id;
  final String stockItemId;
  final String productName;

  final int quantity;
  final String baseUnit;

  final double unitCost;
  final double unitSellingPrice;

  final String? barcodeMappingId;
  final CheckoutInputSource inputSource;

  final DateTime addedAt;
  final DateTime updatedAt;

  final Map<String, dynamic> metadata;

  const CheckoutLine({
    required this.id,
    required this.stockItemId,
    required this.productName,
    required this.quantity,
    required this.baseUnit,
    required this.unitCost,
    required this.unitSellingPrice,
    this.barcodeMappingId,
    this.inputSource = CheckoutInputSource.manual,
    required this.addedAt,
    required this.updatedAt,
    this.metadata = const {},
  });

  double get totalCost => unitCost * quantity;

  double get totalRevenue => unitSellingPrice * quantity;

  double get expectedProfit => totalRevenue - totalCost;

  bool get isValid {
    return id.trim().isNotEmpty &&
        stockItemId.trim().isNotEmpty &&
        productName.trim().isNotEmpty &&
        quantity > 0 &&
        baseUnit.trim().isNotEmpty &&
        unitCost >= 0 &&
        unitSellingPrice >= 0 &&
        !updatedAt.isBefore(addedAt);
  }

  CheckoutLine copyWith({
    String? id,
    String? stockItemId,
    String? productName,
    int? quantity,
    String? baseUnit,
    double? unitCost,
    double? unitSellingPrice,
    String? barcodeMappingId,
    CheckoutInputSource? inputSource,
    DateTime? addedAt,
    DateTime? updatedAt,
    Map<String, dynamic>? metadata,
  }) {
    return CheckoutLine(
      id: id ?? this.id,
      stockItemId: stockItemId ?? this.stockItemId,
      productName: productName ?? this.productName,
      quantity: quantity ?? this.quantity,
      baseUnit: baseUnit ?? this.baseUnit,
      unitCost: unitCost ?? this.unitCost,
      unitSellingPrice: unitSellingPrice ?? this.unitSellingPrice,
      barcodeMappingId: barcodeMappingId ?? this.barcodeMappingId,
      inputSource: inputSource ?? this.inputSource,
      addedAt: addedAt ?? this.addedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      metadata: metadata ?? this.metadata,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'stockItemId': stockItemId,
      'productName': productName,
      'quantity': quantity,
      'baseUnit': baseUnit,
      'unitCost': unitCost,
      'unitSellingPrice': unitSellingPrice,
      'barcodeMappingId': barcodeMappingId,
      'inputSource': inputSource.name,
      'addedAt': addedAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'metadata': metadata,
    };
  }

  factory CheckoutLine.fromJson(Map<String, dynamic> json) {
    return CheckoutLine(
      id: json['id'] as String,
      stockItemId: json['stockItemId'] as String,
      productName: json['productName'] as String,
      quantity: json['quantity'] as int,
      baseUnit: json['baseUnit'] as String,
      unitCost: (json['unitCost'] as num).toDouble(),
      unitSellingPrice: (json['unitSellingPrice'] as num).toDouble(),
      barcodeMappingId: json['barcodeMappingId'] as String?,
      inputSource: CheckoutInputSource.values.byName(
        json['inputSource'] as String? ?? CheckoutInputSource.manual.name,
      ),
      addedAt: DateTime.parse(json['addedAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      metadata: Map<String, dynamic>.from(json['metadata'] ?? const {}),
    );
  }
}

class CheckoutSession {
  final String id;
  final CheckoutSessionStatus status;
  final CheckoutInputSource source;

  final List<CheckoutLine> lines;

  final String currencyCode;
  final String salesChannel;

  final String? paymentReference;
  final String? failureReason;
  final String? notes;

  final DateTime startedAt;
  final DateTime updatedAt;
  final DateTime? paymentConfirmedAt;
  final DateTime? completedAt;
  final DateTime? canceledAt;
  final DateTime? failedAt;

  final String? deviceId;
  final String? userId;
  final String? branchId;

  final Map<String, dynamic> metadata;

  const CheckoutSession({
    required this.id,
    this.status = CheckoutSessionStatus.started,
    this.source = CheckoutInputSource.manual,
    this.lines = const [],
    required this.currencyCode,
    required this.salesChannel,
    this.paymentReference,
    this.failureReason,
    this.notes,
    required this.startedAt,
    required this.updatedAt,
    this.paymentConfirmedAt,
    this.completedAt,
    this.canceledAt,
    this.failedAt,
    this.deviceId,
    this.userId,
    this.branchId,
    this.metadata = const {},
  });

  int get totalQuantity {
    return lines.fold(0, (total, line) => total + line.quantity);
  }

  double get subtotal {
    return lines.fold(0, (total, line) => total + line.totalRevenue);
  }

  double get totalCost {
    return lines.fold(0, (total, line) => total + line.totalCost);
  }

  double get expectedProfit => subtotal - totalCost;

  bool get isEditable {
    return status == CheckoutSessionStatus.started;
  }

  bool get canAwaitPayment {
    return status == CheckoutSessionStatus.started && lines.isNotEmpty;
  }

  bool get canConfirmPayment {
    return status == CheckoutSessionStatus.awaitingPayment && lines.isNotEmpty;
  }

  bool get canComplete {
    return status == CheckoutSessionStatus.paymentConfirmed &&
        lines.isNotEmpty &&
        paymentConfirmedAt != null;
  }

  bool get isTerminal {
    return status == CheckoutSessionStatus.completed ||
        status == CheckoutSessionStatus.canceled ||
        status == CheckoutSessionStatus.failed;
  }

  bool get isValid {
    return id.trim().isNotEmpty &&
        currencyCode.trim().isNotEmpty &&
        salesChannel.trim().isNotEmpty &&
        lines.every((line) => line.isValid) &&
        !updatedAt.isBefore(startedAt);
  }

  CheckoutSession copyWith({
    String? id,
    CheckoutSessionStatus? status,
    CheckoutInputSource? source,
    List<CheckoutLine>? lines,
    String? currencyCode,
    String? salesChannel,
    String? paymentReference,
    String? failureReason,
    String? notes,
    DateTime? startedAt,
    DateTime? updatedAt,
    DateTime? paymentConfirmedAt,
    DateTime? completedAt,
    DateTime? canceledAt,
    DateTime? failedAt,
    String? deviceId,
    String? userId,
    String? branchId,
    Map<String, dynamic>? metadata,
  }) {
    return CheckoutSession(
      id: id ?? this.id,
      status: status ?? this.status,
      source: source ?? this.source,
      lines: lines ?? this.lines,
      currencyCode: currencyCode ?? this.currencyCode,
      salesChannel: salesChannel ?? this.salesChannel,
      paymentReference: paymentReference ?? this.paymentReference,
      failureReason: failureReason ?? this.failureReason,
      notes: notes ?? this.notes,
      startedAt: startedAt ?? this.startedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      paymentConfirmedAt: paymentConfirmedAt ?? this.paymentConfirmedAt,
      completedAt: completedAt ?? this.completedAt,
      canceledAt: canceledAt ?? this.canceledAt,
      failedAt: failedAt ?? this.failedAt,
      deviceId: deviceId ?? this.deviceId,
      userId: userId ?? this.userId,
      branchId: branchId ?? this.branchId,
      metadata: metadata ?? this.metadata,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'status': status.name,
      'source': source.name,
      'lines': lines.map((line) => line.toJson()).toList(),
      'currencyCode': currencyCode,
      'salesChannel': salesChannel,
      'paymentReference': paymentReference,
      'failureReason': failureReason,
      'notes': notes,
      'startedAt': startedAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'paymentConfirmedAt': paymentConfirmedAt?.toIso8601String(),
      'completedAt': completedAt?.toIso8601String(),
      'canceledAt': canceledAt?.toIso8601String(),
      'failedAt': failedAt?.toIso8601String(),
      'deviceId': deviceId,
      'userId': userId,
      'branchId': branchId,
      'metadata': metadata,
    };
  }

  factory CheckoutSession.fromJson(Map<String, dynamic> json) {
    return CheckoutSession(
      id: json['id'] as String,
      status: CheckoutSessionStatus.values.byName(json['status'] as String),
      source: CheckoutInputSource.values.byName(
        json['source'] as String? ?? CheckoutInputSource.manual.name,
      ),
      lines: (json['lines'] as List<dynamic>? ?? const [])
          .map(
            (line) =>
                CheckoutLine.fromJson(Map<String, dynamic>.from(line as Map)),
          )
          .toList(growable: false),
      currencyCode: json['currencyCode'] as String,
      salesChannel: json['salesChannel'] as String,
      paymentReference: json['paymentReference'] as String?,
      failureReason: json['failureReason'] as String?,
      notes: json['notes'] as String?,
      startedAt: DateTime.parse(json['startedAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      paymentConfirmedAt: json['paymentConfirmedAt'] == null
          ? null
          : DateTime.parse(json['paymentConfirmedAt'] as String),
      completedAt: json['completedAt'] == null
          ? null
          : DateTime.parse(json['completedAt'] as String),
      canceledAt: json['canceledAt'] == null
          ? null
          : DateTime.parse(json['canceledAt'] as String),
      failedAt: json['failedAt'] == null
          ? null
          : DateTime.parse(json['failedAt'] as String),
      deviceId: json['deviceId'] as String?,
      userId: json['userId'] as String?,
      branchId: json['branchId'] as String?,
      metadata: Map<String, dynamic>.from(json['metadata'] ?? const {}),
    );
  }
}
