import 'package:flutter_test/flutter_test.dart';
import 'package:kausar/logic/tree_rules.dart';

void main() {
  test('100 тапов = 1 уровень, потолок 200', () {
    expect(TreeRules.levelFor(0), 0);
    expect(TreeRules.levelFor(99), 0);
    expect(TreeRules.levelFor(100), 1);
    expect(TreeRules.levelFor(20000), 200);
    expect(TreeRules.levelFor(999999), 200);
  });

  test('прогресс внутри уровня', () {
    expect(TreeRules.progressFor(0), 0);
    expect(TreeRules.progressFor(150), .5);
    expect(TreeRules.progressFor(20000), 1);
    expect(TreeRules.growthFor(10000), .5);
    expect(TreeRules.growthFor(99999), 1);
  });

  test('увядание начинается через сутки и полное через трое', () {
    expect(TreeRules.wiltFor(const Duration(hours: 5)), 0);
    expect(TreeRules.wiltFor(const Duration(hours: 24)), 0);
    expect(TreeRules.wiltFor(const Duration(hours: 48)), closeTo(.5, 1e-9));
    expect(TreeRules.wiltFor(const Duration(hours: 72)), 1);
    expect(TreeRules.wiltFor(const Duration(days: 30)), 1);
  });
}
