enum StockItemCondition {
  newItem,
  likeNew,
  good,
  fair,
  poor,
  damaged,
  refurbished,
  sealed,
  unknown,
}

enum StockItemStatus { active, reserved, soldOut, damaged, returned, archived }

class StockItem {
  final String id;
  final String? catalogProductId;

  final String name;
  final String? category;
  final String? internalSku;
  final String? location;

  final StockItemCondition condition;
  final StockItemStatus status;

  final bool? tested;
  final String? notes;

  final List<String> actualPhotoUrls;

  final double costBasis;
  final double defaultSellingPrice;

  final String baseUnit;
  final int minimumStockLevel;
  final int reorderLevel;

  final int availableQuantity;
  final int reservedQuantity;
  final int damagedQuantity;

  final String? sourcePurchaseOrderId;
  final String? sourceReceivingSessionId;
  final String? sourceResellerLotId;
  final String? sourceType;

  final DateTime createdAt;
  final DateTime updatedAt;

  const StockItem({
    required this.id,
    this.catalogProductId,
    required this.name,
    this.category,
    this.internalSku,
    this.location,
    this.condition = StockItemCondition.unknown,
    this.status = StockItemStatus.active,
    this.tested,
    this.notes,
    this.actualPhotoUrls = const [],
    required this.costBasis,
    required this.defaultSellingPrice,
    this.baseUnit = 'unit',
    this.minimumStockLevel = 0,
    this.reorderLevel = 0,
    this.availableQuantity = 0,
    this.reservedQuantity = 0,
    this.damagedQuantity = 0,
    this.sourcePurchaseOrderId,
    this.sourceReceivingSessionId,
    this.sourceResellerLotId,
    this.sourceType,
    required this.createdAt,
    required this.updatedAt,
  });

  int get totalPhysicalQuantity {
    return availableQuantity + reservedQuantity + damagedQuantity;
  }

  bool get isLowStock {
    return availableQuantity <= minimumStockLevel;
  }

  bool get shouldReorder {
    return availableQuantity <= reorderLevel;
  }

  bool get isSellable {
    return status == StockItemStatus.active && availableQuantity > 0;
  }

  double get potentialProfitPerUnit {
    return defaultSellingPrice - costBasis;
  }

  StockItem copyWith({
    String? id,
    String? catalogProductId,
    String? name,
    String? category,
    String? internalSku,
    String? location,
    StockItemCondition? condition,
    StockItemStatus? status,
    bool? tested,
    String? notes,
    List<String>? actualPhotoUrls,
    double? costBasis,
    double? defaultSellingPrice,
    String? baseUnit,
    int? minimumStockLevel,
    int? reorderLevel,
    int? availableQuantity,
    int? reservedQuantity,
    int? damagedQuantity,
    String? sourcePurchaseOrderId,
    String? sourceReceivingSessionId,
    String? sourceResellerLotId,
    String? sourceType,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return StockItem(
      id: id ?? this.id,
      catalogProductId: catalogProductId ?? this.catalogProductId,
      name: name ?? this.name,
      category: category ?? this.category,
      internalSku: internalSku ?? this.internalSku,
      location: location ?? this.location,
      condition: condition ?? this.condition,
      status: status ?? this.status,
      tested: tested ?? this.tested,
      notes: notes ?? this.notes,
      actualPhotoUrls: actualPhotoUrls ?? this.actualPhotoUrls,
      costBasis: costBasis ?? this.costBasis,
      defaultSellingPrice: defaultSellingPrice ?? this.defaultSellingPrice,
      baseUnit: baseUnit ?? this.baseUnit,
      minimumStockLevel: minimumStockLevel ?? this.minimumStockLevel,
      reorderLevel: reorderLevel ?? this.reorderLevel,
      availableQuantity: availableQuantity ?? this.availableQuantity,
      reservedQuantity: reservedQuantity ?? this.reservedQuantity,
      damagedQuantity: damagedQuantity ?? this.damagedQuantity,
      sourcePurchaseOrderId:
          sourcePurchaseOrderId ?? this.sourcePurchaseOrderId,
      sourceReceivingSessionId:
          sourceReceivingSessionId ?? this.sourceReceivingSessionId,
      sourceResellerLotId: sourceResellerLotId ?? this.sourceResellerLotId,
      sourceType: sourceType ?? this.sourceType,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'catalogProductId': catalogProductId,
      'name': name,
      'category': category,
      'internalSku': internalSku,
      'location': location,
      'condition': condition.name,
      'status': status.name,
      'tested': tested,
      'notes': notes,
      'actualPhotoUrls': actualPhotoUrls,
      'costBasis': costBasis,
      'defaultSellingPrice': defaultSellingPrice,
      'baseUnit': baseUnit,
      'minimumStockLevel': minimumStockLevel,
      'reorderLevel': reorderLevel,
      'availableQuantity': availableQuantity,
      'reservedQuantity': reservedQuantity,
      'damagedQuantity': damagedQuantity,
      'sourcePurchaseOrderId': sourcePurchaseOrderId,
      'sourceReceivingSessionId': sourceReceivingSessionId,
      'sourceResellerLotId': sourceResellerLotId,
      'sourceType': sourceType,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory StockItem.fromJson(Map<String, dynamic> json) {
    return StockItem(
      id: json['id'] as String,
      catalogProductId: json['catalogProductId'] as String?,
      name: json['name'] as String,
      category: json['category'] as String?,
      internalSku: json['internalSku'] as String?,
      location: json['location'] as String?,
      condition: StockItemCondition.values.byName(
        json['condition'] as String? ?? StockItemCondition.unknown.name,
      ),
      status: StockItemStatus.values.byName(
        json['status'] as String? ?? StockItemStatus.active.name,
      ),
      tested: json['tested'] as bool?,
      notes: json['notes'] as String?,
      actualPhotoUrls: List<String>.from(json['actualPhotoUrls'] ?? const []),
      costBasis: (json['costBasis'] as num).toDouble(),
      defaultSellingPrice: (json['defaultSellingPrice'] as num).toDouble(),
      baseUnit: json['baseUnit'] as String? ?? 'unit',
      minimumStockLevel: json['minimumStockLevel'] as int? ?? 0,
      reorderLevel: json['reorderLevel'] as int? ?? 0,
      availableQuantity: json['availableQuantity'] as int? ?? 0,
      reservedQuantity: json['reservedQuantity'] as int? ?? 0,
      damagedQuantity: json['damagedQuantity'] as int? ?? 0,
      sourcePurchaseOrderId: json['sourcePurchaseOrderId'] as String?,
      sourceReceivingSessionId: json['sourceReceivingSessionId'] as String?,
      sourceResellerLotId: json['sourceResellerLotId'] as String?,
      sourceType: json['sourceType'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }
}
