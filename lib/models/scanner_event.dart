enum ScannerInputSource {
  hardwareUsb,
  hardwareBluetooth,
  phoneCamera,
  manualEntry,
  unknown,
}

enum ScannerMode {
  receiving,
  checkout,
  inventoryCount,
  productLookup,
  quickAdd,
  returnItem,
}

enum ScannerEventStatus {
  detected,
  matched,
  unknown,
  inactive,
  conflicted,
  rejected,
}

class ScannerEvent {
  final String id;
  final String rawValue;
  final String normalizedValue;

  final ScannerInputSource inputSource;
  final ScannerMode mode;
  final ScannerEventStatus status;

  final String? barcodeMappingId;
  final String? catalogProductId;
  final String? stockItemId;
  final String? packagingRuleId;

  final int quantityMultiplier;

  final DateTime detectedAt;

  final String? message;
  final Map<String, dynamic> metadata;

  const ScannerEvent({
    required this.id,
    required this.rawValue,
    required this.normalizedValue,
    required this.inputSource,
    required this.mode,
    required this.status,
    this.barcodeMappingId,
    this.catalogProductId,
    this.stockItemId,
    this.packagingRuleId,
    this.quantityMultiplier = 0,
    required this.detectedAt,
    this.message,
    this.metadata = const {},
  });

  bool get isMatched {
    return status == ScannerEventStatus.matched && barcodeMappingId != null;
  }

  bool get isUnknown {
    return status == ScannerEventStatus.unknown;
  }

  bool get hasValidQuantityMultiplier {
    if (!isMatched) return quantityMultiplier == 0;

    return quantityMultiplier > 0;
  }

  ScannerEvent copyWith({
    String? id,
    String? rawValue,
    String? normalizedValue,
    ScannerInputSource? inputSource,
    ScannerMode? mode,
    ScannerEventStatus? status,
    String? barcodeMappingId,
    String? catalogProductId,
    String? stockItemId,
    String? packagingRuleId,
    int? quantityMultiplier,
    DateTime? detectedAt,
    String? message,
    Map<String, dynamic>? metadata,
  }) {
    return ScannerEvent(
      id: id ?? this.id,
      rawValue: rawValue ?? this.rawValue,
      normalizedValue: normalizedValue ?? this.normalizedValue,
      inputSource: inputSource ?? this.inputSource,
      mode: mode ?? this.mode,
      status: status ?? this.status,
      barcodeMappingId: barcodeMappingId ?? this.barcodeMappingId,
      catalogProductId: catalogProductId ?? this.catalogProductId,
      stockItemId: stockItemId ?? this.stockItemId,
      packagingRuleId: packagingRuleId ?? this.packagingRuleId,
      quantityMultiplier: quantityMultiplier ?? this.quantityMultiplier,
      detectedAt: detectedAt ?? this.detectedAt,
      message: message ?? this.message,
      metadata: metadata ?? this.metadata,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'rawValue': rawValue,
      'normalizedValue': normalizedValue,
      'inputSource': inputSource.name,
      'mode': mode.name,
      'status': status.name,
      'barcodeMappingId': barcodeMappingId,
      'catalogProductId': catalogProductId,
      'stockItemId': stockItemId,
      'packagingRuleId': packagingRuleId,
      'quantityMultiplier': quantityMultiplier,
      'detectedAt': detectedAt.toIso8601String(),
      'message': message,
      'metadata': metadata,
    };
  }

  factory ScannerEvent.fromJson(Map<String, dynamic> json) {
    return ScannerEvent(
      id: json['id'] as String,
      rawValue: json['rawValue'] as String,
      normalizedValue: json['normalizedValue'] as String,
      inputSource: ScannerInputSource.values.byName(
        json['inputSource'] as String,
      ),
      mode: ScannerMode.values.byName(json['mode'] as String),
      status: ScannerEventStatus.values.byName(json['status'] as String),
      barcodeMappingId: json['barcodeMappingId'] as String?,
      catalogProductId: json['catalogProductId'] as String?,
      stockItemId: json['stockItemId'] as String?,
      packagingRuleId: json['packagingRuleId'] as String?,
      quantityMultiplier: json['quantityMultiplier'] as int? ?? 0,
      detectedAt: DateTime.parse(json['detectedAt'] as String),
      message: json['message'] as String?,
      metadata: Map<String, dynamic>.from(json['metadata'] ?? const {}),
    );
  }
}
