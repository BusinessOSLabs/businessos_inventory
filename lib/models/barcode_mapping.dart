enum BarcodeFormat {
  upcA,
  upcE,
  ean8,
  ean13,
  code39,
  code93,
  code128,
  qrCode,
  dataMatrix,
  itf,
  unknown,
}

enum BarcodeMappingStatus {
  active,
  inactive,
  pendingReview,
  conflicted,
  archived,
}

enum BarcodeTargetType { catalogProduct, stockItem, packagingRule }

class BarcodeMapping {
  final String id;
  final String barcode;
  final BarcodeFormat format;
  final BarcodeTargetType targetType;

  final String? catalogProductId;
  final String? stockItemId;
  final String? packagingRuleId;

  final int quantityMultiplier;
  final BarcodeMappingStatus status;

  final bool userConfirmed;
  final String? source;
  final String? notes;

  final DateTime createdAt;
  final DateTime updatedAt;

  const BarcodeMapping({
    required this.id,
    required this.barcode,
    this.format = BarcodeFormat.unknown,
    required this.targetType,
    this.catalogProductId,
    this.stockItemId,
    this.packagingRuleId,
    this.quantityMultiplier = 1,
    this.status = BarcodeMappingStatus.active,
    this.userConfirmed = false,
    this.source,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  String get normalizedBarcode {
    return barcode.replaceAll(RegExp(r'\s+'), '').trim();
  }

  bool get isActive {
    return status == BarcodeMappingStatus.active;
  }

  bool get hasValidTarget {
    return switch (targetType) {
      BarcodeTargetType.catalogProduct =>
        catalogProductId != null && catalogProductId!.trim().isNotEmpty,
      BarcodeTargetType.stockItem =>
        stockItemId != null && stockItemId!.trim().isNotEmpty,
      BarcodeTargetType.packagingRule =>
        packagingRuleId != null && packagingRuleId!.trim().isNotEmpty,
    };
  }

  bool get hasValidQuantityMultiplier {
    return quantityMultiplier > 0;
  }

  BarcodeMapping copyWith({
    String? id,
    String? barcode,
    BarcodeFormat? format,
    BarcodeTargetType? targetType,
    String? catalogProductId,
    String? stockItemId,
    String? packagingRuleId,
    int? quantityMultiplier,
    BarcodeMappingStatus? status,
    bool? userConfirmed,
    String? source,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return BarcodeMapping(
      id: id ?? this.id,
      barcode: barcode ?? this.barcode,
      format: format ?? this.format,
      targetType: targetType ?? this.targetType,
      catalogProductId: catalogProductId ?? this.catalogProductId,
      stockItemId: stockItemId ?? this.stockItemId,
      packagingRuleId: packagingRuleId ?? this.packagingRuleId,
      quantityMultiplier: quantityMultiplier ?? this.quantityMultiplier,
      status: status ?? this.status,
      userConfirmed: userConfirmed ?? this.userConfirmed,
      source: source ?? this.source,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'barcode': barcode,
      'format': format.name,
      'targetType': targetType.name,
      'catalogProductId': catalogProductId,
      'stockItemId': stockItemId,
      'packagingRuleId': packagingRuleId,
      'quantityMultiplier': quantityMultiplier,
      'status': status.name,
      'userConfirmed': userConfirmed,
      'source': source,
      'notes': notes,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory BarcodeMapping.fromJson(Map<String, dynamic> json) {
    return BarcodeMapping(
      id: json['id'] as String,
      barcode: json['barcode'] as String,
      format: BarcodeFormat.values.byName(
        json['format'] as String? ?? BarcodeFormat.unknown.name,
      ),
      targetType: BarcodeTargetType.values.byName(json['targetType'] as String),
      catalogProductId: json['catalogProductId'] as String?,
      stockItemId: json['stockItemId'] as String?,
      packagingRuleId: json['packagingRuleId'] as String?,
      quantityMultiplier: json['quantityMultiplier'] as int? ?? 1,
      status: BarcodeMappingStatus.values.byName(
        json['status'] as String? ?? BarcodeMappingStatus.active.name,
      ),
      userConfirmed: json['userConfirmed'] as bool? ?? false,
      source: json['source'] as String?,
      notes: json['notes'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }
}
