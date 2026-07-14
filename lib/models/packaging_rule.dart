enum PackagingRuleStatus { active, inactive, pendingReview, archived }

class PackagingRule {
  final String id;
  final String stockItemId;

  final String packageName;
  final String baseUnit;

  final int unitsPerPackage;

  final String? packageBarcode;
  final String? notes;

  final PackagingRuleStatus status;
  final bool userConfirmed;

  final DateTime createdAt;
  final DateTime updatedAt;

  const PackagingRule({
    required this.id,
    required this.stockItemId,
    required this.packageName,
    required this.baseUnit,
    required this.unitsPerPackage,
    this.packageBarcode,
    this.notes,
    this.status = PackagingRuleStatus.active,
    this.userConfirmed = false,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isActive => status == PackagingRuleStatus.active;

  bool get isValid {
    return id.trim().isNotEmpty &&
        stockItemId.trim().isNotEmpty &&
        packageName.trim().isNotEmpty &&
        baseUnit.trim().isNotEmpty &&
        unitsPerPackage > 0;
  }

  int toBaseUnits(int packageQuantity) {
    if (packageQuantity < 0) {
      throw ArgumentError.value(
        packageQuantity,
        'packageQuantity',
        'Package quantity cannot be negative.',
      );
    }

    return packageQuantity * unitsPerPackage;
  }

  double toPackages(int baseUnitQuantity) {
    if (baseUnitQuantity < 0) {
      throw ArgumentError.value(
        baseUnitQuantity,
        'baseUnitQuantity',
        'Base-unit quantity cannot be negative.',
      );
    }

    return baseUnitQuantity / unitsPerPackage;
  }

  PackagingRule copyWith({
    String? id,
    String? stockItemId,
    String? packageName,
    String? baseUnit,
    int? unitsPerPackage,
    String? packageBarcode,
    String? notes,
    PackagingRuleStatus? status,
    bool? userConfirmed,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PackagingRule(
      id: id ?? this.id,
      stockItemId: stockItemId ?? this.stockItemId,
      packageName: packageName ?? this.packageName,
      baseUnit: baseUnit ?? this.baseUnit,
      unitsPerPackage: unitsPerPackage ?? this.unitsPerPackage,
      packageBarcode: packageBarcode ?? this.packageBarcode,
      notes: notes ?? this.notes,
      status: status ?? this.status,
      userConfirmed: userConfirmed ?? this.userConfirmed,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'stockItemId': stockItemId,
      'packageName': packageName,
      'baseUnit': baseUnit,
      'unitsPerPackage': unitsPerPackage,
      'packageBarcode': packageBarcode,
      'notes': notes,
      'status': status.name,
      'userConfirmed': userConfirmed,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory PackagingRule.fromJson(Map<String, dynamic> json) {
    return PackagingRule(
      id: json['id'] as String,
      stockItemId: json['stockItemId'] as String,
      packageName: json['packageName'] as String,
      baseUnit: json['baseUnit'] as String,
      unitsPerPackage: json['unitsPerPackage'] as int,
      packageBarcode: json['packageBarcode'] as String?,
      notes: json['notes'] as String?,
      status: PackagingRuleStatus.values.byName(
        json['status'] as String? ?? PackagingRuleStatus.active.name,
      ),
      userConfirmed: json['userConfirmed'] as bool? ?? false,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }
}
