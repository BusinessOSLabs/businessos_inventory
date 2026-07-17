import '../models/packaging_rule.dart';

class PackagingRuleEngineException implements Exception {
  final String message;

  const PackagingRuleEngineException(this.message);

  @override
  String toString() => 'PackagingRuleEngineException: $message';
}

class PackagingRuleEngine {
  PackagingRuleEngine._();

  static final Map<String, PackagingRule> _rulesById = {};

  static List<PackagingRule> get rules {
    final result = _rulesById.values.toList()
      ..sort((a, b) {
        final stockCompare = a.stockItemId.compareTo(b.stockItemId);
        if (stockCompare != 0) return stockCompare;
        return a.packageName.toLowerCase().compareTo(
          b.packageName.toLowerCase(),
        );
      });

    return List.unmodifiable(result);
  }

  static PackagingRule? findById(String ruleId) => _rulesById[ruleId];

  static bool containsRule(String ruleId) => _rulesById.containsKey(ruleId);

  static PackagingRule commit(PackagingRule rule) {
    _validateRule(rule);

    final existing = _rulesById[rule.id];

    if (existing != null) {
      if (_rulesAreEquivalent(existing, rule)) return existing;

      throw PackagingRuleEngineException(
        'Packaging Rule ID "${rule.id}" already exists with different data.',
      );
    }

    _ensureNoDuplicateActiveRule(rule);
    _ensureNoBarcodeConflict(rule);

    _rulesById[rule.id] = rule;
    return rule;
  }

  static PackagingRule update(PackagingRule rule) {
    _validateRule(rule);

    if (!_rulesById.containsKey(rule.id)) {
      throw PackagingRuleEngineException(
        'Packaging Rule "${rule.id}" was not found.',
      );
    }

    _ensureNoDuplicateActiveRule(rule, ignoredRuleId: rule.id);
    _ensureNoBarcodeConflict(rule, ignoredRuleId: rule.id);

    _rulesById[rule.id] = rule;
    return rule;
  }

  static List<PackagingRule> forStockItem(String stockItemId) {
    final cleanId = stockItemId.trim();

    if (cleanId.isEmpty) return const [];

    return rules
        .where((rule) => rule.stockItemId == cleanId)
        .toList(growable: false);
  }

  static List<PackagingRule> get activeRules {
    return rules
        .where((rule) => rule.status == PackagingRuleStatus.active)
        .toList(growable: false);
  }

  static PackagingRule? findByPackageBarcode(String barcode) {
    final normalized = _normalizeBarcode(barcode);

    if (normalized.isEmpty) return null;

    for (final rule in _rulesById.values) {
      final packageBarcode = rule.packageBarcode;

      if (rule.status == PackagingRuleStatus.active &&
          packageBarcode != null &&
          _normalizeBarcode(packageBarcode) == normalized) {
        return rule;
      }
    }

    return null;
  }

  static int quantityMultiplierForRule(String ruleId) {
    final rule = _rulesById[ruleId];

    if (rule == null) {
      throw PackagingRuleEngineException(
        'Packaging Rule "$ruleId" was not found.',
      );
    }

    if (!rule.isActive) {
      throw PackagingRuleEngineException(
        'Packaging Rule "${rule.packageName}" is not active.',
      );
    }

    return rule.unitsPerPackage;
  }

  static int toBaseUnits({
    required String ruleId,
    required int packageQuantity,
  }) {
    final rule = _rulesById[ruleId];

    if (rule == null) {
      throw PackagingRuleEngineException(
        'Packaging Rule "$ruleId" was not found.',
      );
    }

    if (!rule.isActive) {
      throw PackagingRuleEngineException(
        'Packaging Rule "${rule.packageName}" is not active.',
      );
    }

    return rule.toBaseUnits(packageQuantity);
  }

  static void restoreRules(Iterable<PackagingRule> rules) {
    final restored = <String, PackagingRule>{};
    final activeRuleKeys = <String, String>{};
    final activeBarcodes = <String, String>{};

    for (final rule in rules) {
      _validateRule(rule);

      if (restored.containsKey(rule.id)) {
        throw PackagingRuleEngineException(
          'Duplicate Packaging Rule ID "${rule.id}" found during restore.',
        );
      }

      if (rule.status == PackagingRuleStatus.active) {
        final ruleKey = _activeRuleKey(rule);
        final existingRuleId = activeRuleKeys[ruleKey];

        if (existingRuleId != null && existingRuleId != rule.id) {
          throw PackagingRuleEngineException(
            'Duplicate active packaging rule for '
            '"${rule.packageName}" on Stock Item "${rule.stockItemId}".',
          );
        }

        activeRuleKeys[ruleKey] = rule.id;

        final barcode = rule.packageBarcode;

        if (barcode != null && barcode.trim().isNotEmpty) {
          final normalizedBarcode = _normalizeBarcode(barcode);
          final existingBarcodeRuleId = activeBarcodes[normalizedBarcode];

          if (existingBarcodeRuleId != null &&
              existingBarcodeRuleId != rule.id) {
            throw PackagingRuleEngineException(
              'Package barcode "$barcode" belongs to multiple active rules.',
            );
          }

          activeBarcodes[normalizedBarcode] = rule.id;
        }
      }

      restored[rule.id] = rule;
    }

    _rulesById
      ..clear()
      ..addAll(restored);
  }

  static void clearForTesting() {
    _rulesById.clear();
  }

  static void _validateRule(PackagingRule rule) {
    if (!rule.isValid) {
      throw PackagingRuleEngineException(
        'Packaging Rule "${rule.id}" is invalid.',
      );
    }

    final barcode = rule.packageBarcode;

    if (barcode != null && _normalizeBarcode(barcode).isEmpty) {
      throw const PackagingRuleEngineException(
        'Package barcode cannot contain only whitespace.',
      );
    }

    if (rule.updatedAt.isBefore(rule.createdAt)) {
      throw const PackagingRuleEngineException(
        'Packaging Rule update date cannot be before its creation date.',
      );
    }
  }

  static void _ensureNoDuplicateActiveRule(
    PackagingRule rule, {
    String? ignoredRuleId,
  }) {
    if (rule.status != PackagingRuleStatus.active) return;

    final ruleKey = _activeRuleKey(rule);

    for (final existing in _rulesById.values) {
      if (existing.id == ignoredRuleId ||
          existing.status != PackagingRuleStatus.active) {
        continue;
      }

      if (_activeRuleKey(existing) == ruleKey) {
        throw PackagingRuleEngineException(
          'An active "${rule.packageName}" rule with '
          '${rule.unitsPerPackage} ${rule.baseUnit}(s) already exists '
          'for this Stock Item.',
        );
      }
    }
  }

  static void _ensureNoBarcodeConflict(
    PackagingRule rule, {
    String? ignoredRuleId,
  }) {
    if (rule.status != PackagingRuleStatus.active) return;

    final barcode = rule.packageBarcode;

    if (barcode == null || barcode.trim().isEmpty) return;

    final normalized = _normalizeBarcode(barcode);

    for (final existing in _rulesById.values) {
      if (existing.id == ignoredRuleId ||
          existing.status != PackagingRuleStatus.active) {
        continue;
      }

      final existingBarcode = existing.packageBarcode;

      if (existingBarcode != null &&
          _normalizeBarcode(existingBarcode) == normalized) {
        throw PackagingRuleEngineException(
          'Package barcode "$barcode" already belongs to '
          '"${existing.packageName}".',
        );
      }
    }
  }

  static String _activeRuleKey(PackagingRule rule) {
    final packageName = rule.packageName.trim().toLowerCase();
    final baseUnit = rule.baseUnit.trim().toLowerCase();

    return '${rule.stockItemId}::$packageName::$baseUnit::'
        '${rule.unitsPerPackage}';
  }

  static String _normalizeBarcode(String barcode) {
    return barcode.replaceAll(RegExp(r'\s+'), '').trim();
  }

  static bool _rulesAreEquivalent(PackagingRule first, PackagingRule second) {
    final firstJson = first.toJson();
    final secondJson = second.toJson();

    if (firstJson.length != secondJson.length) return false;

    for (final entry in firstJson.entries) {
      if (secondJson[entry.key] != entry.value) return false;
    }

    return true;
  }
}
