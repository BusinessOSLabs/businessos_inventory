class BusinessProfile {
  final String businessName;
  final String? ownerName;
  final String? industry;
  final DateTime createdAt;
  final DateTime updatedAt;

  const BusinessProfile({
    required this.businessName,
    this.ownerName,
    this.industry,
    required this.createdAt,
    required this.updatedAt,
  });

  BusinessProfile copyWith({
    String? businessName,
    String? ownerName,
    String? industry,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return BusinessProfile(
      businessName: businessName ?? this.businessName,
      ownerName: ownerName ?? this.ownerName,
      industry: industry ?? this.industry,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
