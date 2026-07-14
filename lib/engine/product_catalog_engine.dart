import '../models/catalog_product.dart';

class ProductCatalogException implements Exception {
  final String message;

  const ProductCatalogException(this.message);

  @override
  String toString() => 'ProductCatalogException: $message';
}

class ProductCatalogEngine {
  ProductCatalogEngine._();

  static final Map<String, CatalogProduct> _productsById = {};

  static List<CatalogProduct> get products {
    final result = _productsById.values.toList()
      ..sort(
        (first, second) => first.displayName.toLowerCase().compareTo(
          second.displayName.toLowerCase(),
        ),
      );

    return List.unmodifiable(result);
  }

  static CatalogProduct? findById(String productId) {
    return _productsById[productId];
  }

  static bool containsProduct(String productId) {
    return _productsById.containsKey(productId);
  }

  static CatalogProduct commit(CatalogProduct product) {
    _validateProduct(product);

    final existing = _productsById[product.id];

    if (existing != null) {
      if (_productsAreEquivalent(existing, product)) {
        return existing;
      }

      throw ProductCatalogException(
        'Catalog Product ID "${product.id}" already exists '
        'with different data.',
      );
    }

    _ensureProviderRecordIsNotConflicted(product);

    _productsById[product.id] = product;
    return product;
  }

  static CatalogProduct update(CatalogProduct product) {
    _validateProduct(product);

    final existing = _productsById[product.id];

    if (existing == null) {
      throw ProductCatalogException(
        'Catalog Product "${product.id}" was not found.',
      );
    }

    if (_wouldDowngradeConfirmedMatch(existing: existing, updated: product)) {
      throw const ProductCatalogException(
        'A confirmed catalog match cannot be silently downgraded.',
      );
    }

    _ensureProviderRecordIsNotConflicted(product, ignoredProductId: product.id);

    _productsById[product.id] = product;
    return product;
  }

  static CatalogProduct confirmMatch({
    required String productId,
    required DateTime confirmedAt,
  }) {
    final existing = _productsById[productId];

    if (existing == null) {
      throw ProductCatalogException(
        'Catalog Product "$productId" was not found.',
      );
    }

    if (existing.matchStatus == CatalogMatchStatus.manuallyCreated) {
      return existing;
    }

    if (existing.metadataProvider == null ||
        existing.metadataProvider!.trim().isEmpty ||
        existing.metadataProviderRecordId == null ||
        existing.metadataProviderRecordId!.trim().isEmpty) {
      throw const ProductCatalogException(
        'A provider-backed catalog match requires both a metadata '
        'provider and provider record ID before confirmation.',
      );
    }

    final confirmed = existing.copyWith(
      matchStatus: CatalogMatchStatus.userConfirmed,
      updatedAt: confirmedAt,
    );

    _productsById[productId] = confirmed;
    return confirmed;
  }

  static CatalogProduct markAsSuggested({
    required String productId,
    required CatalogMatchConfidence confidence,
    required DateTime updatedAt,
  }) {
    final existing = _productsById[productId];

    if (existing == null) {
      throw ProductCatalogException(
        'Catalog Product "$productId" was not found.',
      );
    }

    if (existing.isConfirmed) {
      throw const ProductCatalogException(
        'A confirmed product cannot be silently returned to suggested status.',
      );
    }

    final suggested = existing.copyWith(
      matchStatus: CatalogMatchStatus.suggested,
      matchConfidence: confidence,
      updatedAt: updatedAt,
    );

    _productsById[productId] = suggested;
    return suggested;
  }

  static List<CatalogProduct> search(String query) {
    final cleanQuery = query.trim().toLowerCase();

    if (cleanQuery.isEmpty) {
      return products;
    }

    return products
        .where((product) {
          final searchableValues = <String?>[
            product.name,
            product.displayName,
            product.category,
            product.brand,
            product.artist,
            product.creator,
            product.manufacturer,
            product.publisher,
            product.label,
            product.variant,
            product.edition,
            product.format,
            product.country,
            product.catalogNumber,
            product.metadataProvider,
            product.metadataProviderRecordId,
          ];

          return searchableValues.any(
            (value) => value?.toLowerCase().contains(cleanQuery) ?? false,
          );
        })
        .toList(growable: false);
  }

  static List<CatalogProduct> findByCatalogNumber(String catalogNumber) {
    final normalized = _normalizeCatalogNumber(catalogNumber);

    if (normalized.isEmpty) {
      return const [];
    }

    return products
        .where((product) {
          final productCatalogNumber = product.catalogNumber;

          if (productCatalogNumber == null) return false;

          return _normalizeCatalogNumber(productCatalogNumber) == normalized;
        })
        .toList(growable: false);
  }

  static CatalogProduct? findByProviderRecord({
    required String provider,
    required String providerRecordId,
  }) {
    final normalizedProvider = provider.trim().toLowerCase();
    final normalizedRecordId = providerRecordId.trim().toLowerCase();

    if (normalizedProvider.isEmpty || normalizedRecordId.isEmpty) {
      return null;
    }

    for (final product in _productsById.values) {
      if (product.metadataProvider?.trim().toLowerCase() ==
              normalizedProvider &&
          product.metadataProviderRecordId?.trim().toLowerCase() ==
              normalizedRecordId) {
        return product;
      }
    }

    return null;
  }

  static void restoreProducts(Iterable<CatalogProduct> products) {
    final restored = <String, CatalogProduct>{};
    final providerRecords = <String, String>{};

    for (final product in products) {
      _validateProduct(product);

      if (restored.containsKey(product.id)) {
        throw ProductCatalogException(
          'Duplicate Catalog Product ID "${product.id}" found during restore.',
        );
      }

      final providerKey = _providerRecordKey(product);

      if (providerKey != null) {
        final existingProductId = providerRecords[providerKey];

        if (existingProductId != null && existingProductId != product.id) {
          throw ProductCatalogException(
            'Catalog provider record is linked to multiple products: '
            '"$existingProductId" and "${product.id}".',
          );
        }

        providerRecords[providerKey] = product.id;
      }

      restored[product.id] = product;
    }

    _productsById
      ..clear()
      ..addAll(restored);
  }

  static void clearForTesting() {
    _productsById.clear();
  }

  static void _validateProduct(CatalogProduct product) {
    if (product.id.trim().isEmpty) {
      throw const ProductCatalogException('Catalog Product ID is required.');
    }

    if (product.name.trim().isEmpty) {
      throw const ProductCatalogException('Catalog Product name is required.');
    }

    if (product.releaseYear != null &&
        (product.releaseYear! < 1000 || product.releaseYear! > 9999)) {
      throw const ProductCatalogException(
        'Release year must contain four valid digits.',
      );
    }

    final hasProvider = product.metadataProvider?.trim().isNotEmpty ?? false;
    final hasProviderRecord =
        product.metadataProviderRecordId?.trim().isNotEmpty ?? false;

    if (hasProvider != hasProviderRecord) {
      throw const ProductCatalogException(
        'Metadata provider and provider record ID must be supplied together.',
      );
    }

    if (product.matchStatus == CatalogMatchStatus.userConfirmed &&
        (!hasProvider || !hasProviderRecord)) {
      throw const ProductCatalogException(
        'A user-confirmed external match requires provider information.',
      );
    }

    if (product.matchStatus == CatalogMatchStatus.manuallyCreated &&
        product.matchConfidence != CatalogMatchConfidence.manual) {
      throw const ProductCatalogException(
        'Manually created products must use manual match confidence.',
      );
    }

    if (product.updatedAt.isBefore(product.createdAt)) {
      throw const ProductCatalogException(
        'Catalog Product update date cannot be before its creation date.',
      );
    }
  }

  static void _ensureProviderRecordIsNotConflicted(
    CatalogProduct product, {
    String? ignoredProductId,
  }) {
    final providerKey = _providerRecordKey(product);

    if (providerKey == null) return;

    for (final existing in _productsById.values) {
      if (existing.id == ignoredProductId) continue;

      if (_providerRecordKey(existing) == providerKey) {
        throw ProductCatalogException(
          'This catalog provider record is already linked to '
          '"${existing.displayName}".',
        );
      }
    }
  }

  static bool _wouldDowngradeConfirmedMatch({
    required CatalogProduct existing,
    required CatalogProduct updated,
  }) {
    if (!existing.isConfirmed) return false;

    return !updated.isConfirmed;
  }

  static String? _providerRecordKey(CatalogProduct product) {
    final provider = product.metadataProvider?.trim().toLowerCase();
    final recordId = product.metadataProviderRecordId?.trim().toLowerCase();

    if (provider == null ||
        provider.isEmpty ||
        recordId == null ||
        recordId.isEmpty) {
      return null;
    }

    return '$provider::$recordId';
  }

  static String _normalizeCatalogNumber(String value) {
    return value.trim().toLowerCase().replaceAll(RegExp(r'[\s\-_.]+'), '');
  }

  static bool _productsAreEquivalent(
    CatalogProduct first,
    CatalogProduct second,
  ) {
    final firstJson = first.toJson();
    final secondJson = second.toJson();

    if (firstJson.length != secondJson.length) return false;

    for (final entry in firstJson.entries) {
      if (secondJson[entry.key] != entry.value) {
        return false;
      }
    }

    return true;
  }
}
