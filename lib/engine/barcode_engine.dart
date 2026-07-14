import '../models/barcode_mapping.dart';

class BarcodeEngineException implements Exception {
  final String message;

  const BarcodeEngineException(this.message);

  @override
  String toString() => 'BarcodeEngineException: $message';
}

enum BarcodeResolutionStatus { matched, unknown, inactive, conflicted }

class BarcodeResolution {
  final BarcodeResolutionStatus status;
  final String normalizedBarcode;
  final BarcodeMapping? mapping;
  final List<BarcodeMapping> conflictingMappings;
  final String message;

  const BarcodeResolution({
    required this.status,
    required this.normalizedBarcode,
    this.mapping,
    this.conflictingMappings = const [],
    required this.message,
  });

  bool get isMatched {
    return status == BarcodeResolutionStatus.matched && mapping != null;
  }

  int get quantityMultiplier {
    return mapping?.quantityMultiplier ?? 0;
  }
}

class BarcodeEngine {
  BarcodeEngine._();

  static final Map<String, BarcodeMapping> _mappingsById = {};

  static List<BarcodeMapping> get mappings {
    final result = _mappingsById.values.toList()
      ..sort(
        (first, second) =>
            first.normalizedBarcode.compareTo(second.normalizedBarcode),
      );

    return List.unmodifiable(result);
  }

  static BarcodeMapping? findById(String mappingId) {
    return _mappingsById[mappingId];
  }

  static String normalize(String barcode) {
    return barcode.replaceAll(RegExp(r'\s+'), '').trim();
  }

  static BarcodeMapping commit(BarcodeMapping mapping) {
    _validateMapping(mapping);

    final existing = _mappingsById[mapping.id];

    if (existing != null) {
      if (_mappingsAreEquivalent(existing, mapping)) {
        return existing;
      }

      throw BarcodeEngineException(
        'Barcode Mapping ID "${mapping.id}" already exists '
        'with different data.',
      );
    }

    _ensureNoActiveConflict(mapping);

    _mappingsById[mapping.id] = mapping;
    return mapping;
  }

  static BarcodeMapping update(BarcodeMapping mapping) {
    _validateMapping(mapping);

    if (!_mappingsById.containsKey(mapping.id)) {
      throw BarcodeEngineException(
        'Barcode Mapping "${mapping.id}" was not found.',
      );
    }

    _ensureNoActiveConflict(mapping, ignoredMappingId: mapping.id);

    _mappingsById[mapping.id] = mapping;
    return mapping;
  }

  static BarcodeResolution resolve(String barcode) {
    final normalized = normalize(barcode);

    if (normalized.isEmpty) {
      return const BarcodeResolution(
        status: BarcodeResolutionStatus.unknown,
        normalizedBarcode: '',
        message: 'No barcode was provided.',
      );
    }

    final matching = _mappingsById.values
        .where((mapping) => mapping.normalizedBarcode == normalized)
        .toList(growable: false);

    if (matching.isEmpty) {
      return BarcodeResolution(
        status: BarcodeResolutionStatus.unknown,
        normalizedBarcode: normalized,
        message: 'Barcode is not linked to a known product.',
      );
    }

    final activeMappings = matching
        .where((mapping) => mapping.status == BarcodeMappingStatus.active)
        .toList(growable: false);

    if (activeMappings.length > 1) {
      return BarcodeResolution(
        status: BarcodeResolutionStatus.conflicted,
        normalizedBarcode: normalized,
        conflictingMappings: activeMappings,
        message: 'Barcode is linked to multiple active targets.',
      );
    }

    if (activeMappings.length == 1) {
      final mapping = activeMappings.single;

      return BarcodeResolution(
        status: BarcodeResolutionStatus.matched,
        normalizedBarcode: normalized,
        mapping: mapping,
        message: 'Barcode matched successfully.',
      );
    }

    return BarcodeResolution(
      status: BarcodeResolutionStatus.inactive,
      normalizedBarcode: normalized,
      conflictingMappings: matching,
      message: 'Barcode exists, but no active mapping is available.',
    );
  }

  static List<BarcodeMapping> mappingsForStockItem(String stockItemId) {
    return mappings
        .where((mapping) => mapping.stockItemId == stockItemId)
        .toList(growable: false);
  }

  static List<BarcodeMapping> mappingsForCatalogProduct(
    String catalogProductId,
  ) {
    return mappings
        .where((mapping) => mapping.catalogProductId == catalogProductId)
        .toList(growable: false);
  }

  static List<BarcodeMapping> mappingsForPackagingRule(String packagingRuleId) {
    return mappings
        .where((mapping) => mapping.packagingRuleId == packagingRuleId)
        .toList(growable: false);
  }

  static void restoreMappings(Iterable<BarcodeMapping> mappings) {
    final restored = <String, BarcodeMapping>{};

    for (final mapping in mappings) {
      _validateMapping(mapping);

      if (restored.containsKey(mapping.id)) {
        throw BarcodeEngineException(
          'Duplicate Barcode Mapping ID "${mapping.id}" '
          'found during restore.',
        );
      }

      if (mapping.status == BarcodeMappingStatus.active) {
        final conflict = restored.values.any(
          (existing) =>
              existing.status == BarcodeMappingStatus.active &&
              existing.normalizedBarcode == mapping.normalizedBarcode,
        );

        if (conflict) {
          throw BarcodeEngineException(
            'Multiple active mappings use barcode '
            '"${mapping.normalizedBarcode}".',
          );
        }
      }

      restored[mapping.id] = mapping;
    }

    _mappingsById
      ..clear()
      ..addAll(restored);
  }

  static void clearForTesting() {
    _mappingsById.clear();
  }

  static void _validateMapping(BarcodeMapping mapping) {
    if (mapping.id.trim().isEmpty) {
      throw const BarcodeEngineException('Barcode Mapping ID is required.');
    }

    if (mapping.normalizedBarcode.isEmpty) {
      throw const BarcodeEngineException('Barcode value is required.');
    }

    if (!mapping.hasValidTarget) {
      throw const BarcodeEngineException(
        'Barcode Mapping requires a valid target.',
      );
    }

    if (!mapping.hasValidQuantityMultiplier) {
      throw const BarcodeEngineException(
        'Barcode quantity multiplier must be greater than zero.',
      );
    }

    if (mapping.updatedAt.isBefore(mapping.createdAt)) {
      throw const BarcodeEngineException(
        'Barcode Mapping update date cannot be before '
        'its creation date.',
      );
    }

    final targetCount = [
      mapping.catalogProductId,
      mapping.stockItemId,
      mapping.packagingRuleId,
    ].where((value) => value?.trim().isNotEmpty ?? false).length;

    if (targetCount != 1) {
      throw const BarcodeEngineException(
        'Barcode Mapping must reference exactly one target.',
      );
    }
  }

  static void _ensureNoActiveConflict(
    BarcodeMapping mapping, {
    String? ignoredMappingId,
  }) {
    if (mapping.status != BarcodeMappingStatus.active) {
      return;
    }

    for (final existing in _mappingsById.values) {
      if (existing.id == ignoredMappingId) continue;

      if (existing.status == BarcodeMappingStatus.active &&
          existing.normalizedBarcode == mapping.normalizedBarcode) {
        throw BarcodeEngineException(
          'Barcode "${mapping.normalizedBarcode}" already has '
          'an active mapping.',
        );
      }
    }
  }

  static bool _mappingsAreEquivalent(
    BarcodeMapping first,
    BarcodeMapping second,
  ) {
    final firstJson = first.toJson();
    final secondJson = second.toJson();

    if (firstJson.length != secondJson.length) {
      return false;
    }

    for (final entry in firstJson.entries) {
      if (secondJson[entry.key] != entry.value) {
        return false;
      }
    }

    return true;
  }
}
