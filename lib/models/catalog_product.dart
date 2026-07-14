enum CatalogMatchStatus { unmatched, suggested, userConfirmed, manuallyCreated }

enum CatalogMatchConfidence { high, medium, low, manual, unknown }

class CatalogProduct {
  final String id;
  final String name;
  final String? category;
  final String? description;

  final String? brand;
  final String? artist;
  final String? creator;
  final String? manufacturer;
  final String? publisher;
  final String? label;

  final String? variant;
  final String? edition;
  final String? size;
  final String? color;
  final String? format;

  final int? releaseYear;
  final String? country;
  final String? catalogNumber;

  final String? metadataProvider;
  final String? metadataProviderRecordId;
  final String? catalogImageUrl;

  final CatalogMatchStatus matchStatus;
  final CatalogMatchConfidence matchConfidence;

  final DateTime createdAt;
  final DateTime updatedAt;

  const CatalogProduct({
    required this.id,
    required this.name,
    this.category,
    this.description,
    this.brand,
    this.artist,
    this.creator,
    this.manufacturer,
    this.publisher,
    this.label,
    this.variant,
    this.edition,
    this.size,
    this.color,
    this.format,
    this.releaseYear,
    this.country,
    this.catalogNumber,
    this.metadataProvider,
    this.metadataProviderRecordId,
    this.catalogImageUrl,
    this.matchStatus = CatalogMatchStatus.unmatched,
    this.matchConfidence = CatalogMatchConfidence.unknown,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isConfirmed {
    return matchStatus == CatalogMatchStatus.userConfirmed ||
        matchStatus == CatalogMatchStatus.manuallyCreated;
  }

  bool get isSuggested {
    return matchStatus == CatalogMatchStatus.suggested;
  }

  String get displayName {
    final cleanArtist = artist?.trim();

    if (cleanArtist != null && cleanArtist.isNotEmpty) {
      return '$cleanArtist — $name';
    }

    final cleanBrand = brand?.trim();

    if (cleanBrand != null && cleanBrand.isNotEmpty) {
      return '$cleanBrand $name';
    }

    return name;
  }

  CatalogProduct copyWith({
    String? id,
    String? name,
    String? category,
    String? description,
    String? brand,
    String? artist,
    String? creator,
    String? manufacturer,
    String? publisher,
    String? label,
    String? variant,
    String? edition,
    String? size,
    String? color,
    String? format,
    int? releaseYear,
    String? country,
    String? catalogNumber,
    String? metadataProvider,
    String? metadataProviderRecordId,
    String? catalogImageUrl,
    CatalogMatchStatus? matchStatus,
    CatalogMatchConfidence? matchConfidence,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return CatalogProduct(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      description: description ?? this.description,
      brand: brand ?? this.brand,
      artist: artist ?? this.artist,
      creator: creator ?? this.creator,
      manufacturer: manufacturer ?? this.manufacturer,
      publisher: publisher ?? this.publisher,
      label: label ?? this.label,
      variant: variant ?? this.variant,
      edition: edition ?? this.edition,
      size: size ?? this.size,
      color: color ?? this.color,
      format: format ?? this.format,
      releaseYear: releaseYear ?? this.releaseYear,
      country: country ?? this.country,
      catalogNumber: catalogNumber ?? this.catalogNumber,
      metadataProvider: metadataProvider ?? this.metadataProvider,
      metadataProviderRecordId:
          metadataProviderRecordId ?? this.metadataProviderRecordId,
      catalogImageUrl: catalogImageUrl ?? this.catalogImageUrl,
      matchStatus: matchStatus ?? this.matchStatus,
      matchConfidence: matchConfidence ?? this.matchConfidence,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'description': description,
      'brand': brand,
      'artist': artist,
      'creator': creator,
      'manufacturer': manufacturer,
      'publisher': publisher,
      'label': label,
      'variant': variant,
      'edition': edition,
      'size': size,
      'color': color,
      'format': format,
      'releaseYear': releaseYear,
      'country': country,
      'catalogNumber': catalogNumber,
      'metadataProvider': metadataProvider,
      'metadataProviderRecordId': metadataProviderRecordId,
      'catalogImageUrl': catalogImageUrl,
      'matchStatus': matchStatus.name,
      'matchConfidence': matchConfidence.name,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory CatalogProduct.fromJson(Map<String, dynamic> json) {
    return CatalogProduct(
      id: json['id'] as String,
      name: json['name'] as String,
      category: json['category'] as String?,
      description: json['description'] as String?,
      brand: json['brand'] as String?,
      artist: json['artist'] as String?,
      creator: json['creator'] as String?,
      manufacturer: json['manufacturer'] as String?,
      publisher: json['publisher'] as String?,
      label: json['label'] as String?,
      variant: json['variant'] as String?,
      edition: json['edition'] as String?,
      size: json['size'] as String?,
      color: json['color'] as String?,
      format: json['format'] as String?,
      releaseYear: json['releaseYear'] as int?,
      country: json['country'] as String?,
      catalogNumber: json['catalogNumber'] as String?,
      metadataProvider: json['metadataProvider'] as String?,
      metadataProviderRecordId: json['metadataProviderRecordId'] as String?,
      catalogImageUrl: json['catalogImageUrl'] as String?,
      matchStatus: CatalogMatchStatus.values.byName(
        json['matchStatus'] as String? ?? CatalogMatchStatus.unmatched.name,
      ),
      matchConfidence: CatalogMatchConfidence.values.byName(
        json['matchConfidence'] as String? ??
            CatalogMatchConfidence.unknown.name,
      ),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }
}
