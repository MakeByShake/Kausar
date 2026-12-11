import 'dart:math';

/// Правила роста и увядания дерева. Чистые функции, покрыты тестами.
class TreeRules {
  TreeRules._();

  /// Тапов (зикров) на один уровень.
  static const tapsPerLevel = 100;

  /// Последний уровень: дерево полностью золотое.
  static const maxLevel = 200;

  /// Пауза между тапами на дереве: не чаще одного зикра в секунду.
  static const minIntervalMs = 1000;

  /// Через сколько часов без зикра листья начинают желтеть.
  static const wiltStartHours = 24.0;

  /// Через сколько часов без зикра дерево засохло полностью.
  static const wiltFullHours = 72.0;

  /// Сколько увядания снимает один тап (50 тапов — дерево снова здоровое).
  static const healPerTap = .02;

  static int levelFor(int taps) => min(taps ~/ tapsPerLevel, maxLevel);

  /// Прогресс внутри уровня 0..1. На последнем уровне всегда 1.
  static double progressFor(int taps) {
    if (levelFor(taps) >= maxLevel) return 1;
    return (taps % tapsPerLevel) / tapsPerLevel;
  }

  /// Непрерывный рост 0..1 для отрисовки: каждый тап чуть меняет дерево.
  static double growthFor(int taps) => min(taps / (tapsPerLevel * maxLevel), 1.0);

  /// Увядание 0..1 по времени простоя.
  static double wiltFor(Duration idle) {
    final h = idle.inMilliseconds / 3600000;
    return ((h - wiltStartHours) / (wiltFullHours - wiltStartHours)).clamp(0.0, 1.0);
  }
}
