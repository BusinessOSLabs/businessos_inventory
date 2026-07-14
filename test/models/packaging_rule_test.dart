import 'package:businessos_inventory/models/packaging_rule.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  PackagingRule buildRule() {
    return PackagingRule(
      id: 'packaging-rule-1',
      stockItemId: 'stock-item-1',
      packageName: 'Carton',
      baseUnit: 'bottle',
      unitsPerPackage: 24,
      packageBarcode: '1234567890123',
      status: PackagingRuleStatus.active,
      userConfirmed: true,
      createdAt: DateTime(2026, 7, 13, 9),
      updatedAt: DateTime(2026, 7, 13, 9),
    );
  }

  test('converts packages into base units', () {
    final rule = buildRule();

    expect(rule.toBaseUnits(4), 96);
  });

  test('converts base units into packages', () {
    final rule = buildRule();

    expect(rule.toPackages(48), 2);
  });

  test('supports partial package calculations', () {
    final rule = buildRule();

    expect(rule.toPackages(36), 1.5);
  });

  test('rejects negative package quantity', () {
    final rule = buildRule();

    expect(() => rule.toBaseUnits(-1), throwsArgumentError);
  });

  test('rejects negative base-unit quantity', () {
    final rule = buildRule();

    expect(() => rule.toPackages(-24), throwsArgumentError);
  });

  test('recognizes a valid packaging rule', () {
    final rule = buildRule();

    expect(rule.isValid, isTrue);
  });

  test('zero units per package is invalid', () {
    final rule = buildRule().copyWith(unitsPerPackage: 0);

    expect(rule.isValid, isFalse);
  });

  test('serializes and restores packaging rule', () {
    final original = buildRule();

    final restored = PackagingRule.fromJson(original.toJson());

    expect(restored.id, original.id);
    expect(restored.stockItemId, original.stockItemId);
    expect(restored.unitsPerPackage, 24);
    expect(restored.packageBarcode, original.packageBarcode);
    expect(restored.userConfirmed, isTrue);
  });

  test('inactive packaging rule is not active', () {
    final rule = buildRule().copyWith(status: PackagingRuleStatus.inactive);

    expect(rule.isActive, isFalse);
  });
}
