import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/dhikrs.dart';
import '../data/gardens.dart';
import '../l10n/strings.dart';
import '../logic/tree_rules.dart';

/// Весь прогресс игрока. Пока хранится только на телефоне.
/// Позже сюда подключим Firebase (вход + облако).
class GameState extends ChangeNotifier {
  static const _key = 'kausar_state_v1';

  Lang lang = Lang.kz;
  int drops = 0;
  int totalDhikr = 0;
  Map<String, int> perDhikr = {};
  Set<String> owned = {};
  int currentGarden = 0;
  int streak = 0;
  String? lastDay;
  int todayCount = 0;

  /// Дерево: сколько зикров «вложено» в дерево, когда был последний,
  /// насколько оно увяло (0 здоровое, 1 засохло) и какой зикр читаем сейчас.
  int treeTaps = 0;
  int lastTapMs = 0;
  double wilt = 0;
  String dhikrId = 'subhanallah';
  String? firstDay;

  SharedPreferences? _prefs;

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs!.getString(_key);
    if (raw != null) {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      lang = Lang.values[(m['lang'] ?? 0) as int];
      drops = m['drops'] ?? 0;
      totalDhikr = m['total'] ?? 0;
      perDhikr = Map<String, int>.from(m['per'] ?? {});
      owned = Set<String>.from(m['owned'] ?? []);
      currentGarden = m['garden'] ?? 0;
      streak = m['streak'] ?? 0;
      lastDay = m['lastDay'];
      todayCount = m['today'] ?? 0;
      treeTaps = m['treeTaps'] ?? 0;
      lastTapMs = m['lastTapMs'] ?? 0;
      wilt = (m['wilt'] ?? 0).toDouble();
      dhikrId = m['dhikrId'] ?? 'subhanallah';
      firstDay = m['firstDay'];
    }
    firstDay ??= _day(DateTime.now());
    _rollDay();
    refreshWilt();
    notifyListeners();
  }

  void _save() {
    _prefs?.setString(
      _key,
      jsonEncode({
        'lang': lang.index,
        'drops': drops,
        'total': totalDhikr,
        'per': perDhikr,
        'owned': owned.toList(),
        'garden': currentGarden,
        'streak': streak,
        'lastDay': lastDay,
        'today': todayCount,
        'treeTaps': treeTaps,
        'lastTapMs': lastTapMs,
        'wilt': wilt,
        'dhikrId': dhikrId,
        'firstDay': firstDay,
      }),
    );
  }

  static String _day(DateTime d) => '${d.year}-${d.month}-${d.day}';

  /// Новый день: сбрасываем счётчик «сегодня», стрик рвётся, если пропущен день.
  void _rollDay() {
    final today = _day(DateTime.now());
    if (lastDay == today) return;
    final yesterday = _day(DateTime.now().subtract(const Duration(days: 1)));
    if (lastDay != yesterday) streak = 0;
    todayCount = 0;
  }

  void addDhikr(String id, int dropValue) {
    _countDhikr(id, dropValue);
    _save();
    notifyListeners();
  }

  void _countDhikr(String id, int dropValue) {
    final today = _day(DateTime.now());
    if (lastDay != today) {
      _rollDay();
      streak += 1;
      lastDay = today;
    }
    totalDhikr++;
    todayCount++;
    perDhikr[id] = (perDhikr[id] ?? 0) + 1;
    drops += dropValue;
  }

  // ---------- Дерево ----------

  Dhikr get dhikr => dhikrs.firstWhere((d) => d.id == dhikrId, orElse: () => dhikrs.first);
  int get treeLevel => TreeRules.levelFor(treeTaps);
  double get levelProgress => TreeRules.progressFor(treeTaps);
  double get growth => TreeRules.growthFor(treeTaps);
  bool get treeMaxed => treeLevel >= TreeRules.maxLevel;

  /// Пересчитать увядание по времени простоя (при старте и возврате в приложение).
  void refreshWilt() {
    if (lastTapMs == 0) return;
    final idle = Duration(milliseconds: DateTime.now().millisecondsSinceEpoch - lastTapMs);
    final w = max(wilt, TreeRules.wiltFor(idle));
    if (w != wilt) {
      wilt = w;
      notifyListeners();
    }
  }

  /// Один зикр на дереве. Возвращает true, если открылся новый уровень.
  bool tapTree() {
    final before = treeLevel;
    _countDhikr(dhikr.id, dhikr.drops);
    if (!treeMaxed) treeTaps++;
    lastTapMs = DateTime.now().millisecondsSinceEpoch;
    wilt = max(0, wilt - TreeRules.healPerTap);
    _save();
    notifyListeners();
    return treeLevel > before;
  }

  void setDhikr(String id) {
    dhikrId = id;
    _save();
    notifyListeners();
  }

  /// Только для демо: +1 уровень дерева, чтобы быстро посмотреть рост.
  void demoLevelUp() {
    if (treeMaxed) return;
    treeTaps = (treeLevel + 1) * TreeRules.tapsPerLevel;
    _save();
    notifyListeners();
  }

  /// Только для демо: показать увядшее дерево.
  void demoWilt() {
    wilt = wilt > 0 ? 0 : 1;
    notifyListeners();
  }

  Garden get garden => gardens[currentGarden];

  /// Следующий предмет, который можно вырастить (идём по порядку,
  /// как уровни: так сад всегда растёт красиво).
  GardenItem? get nextItem {
    for (final it in garden.items) {
      if (!owned.contains(it.id)) return it;
    }
    return null;
  }

  bool isGardenDone(int index) => gardens[index].items.every((i) => owned.contains(i.id));
  bool isGardenUnlocked(int index) => index == 0 || isGardenDone(index - 1);

  double gardenProgress(int index) {
    final g = gardens[index];
    final have = g.items.where((i) => owned.contains(i.id)).length;
    return have / g.items.length;
  }

  /// true, если сад после этого полностью вырос.
  bool grow(GardenItem item) {
    if (drops < item.cost || owned.contains(item.id)) return false;
    drops -= item.cost;
    owned.add(item.id);
    _save();
    notifyListeners();
    return isGardenDone(currentGarden);
  }

  void openGarden(int index) {
    if (!isGardenUnlocked(index)) return;
    currentGarden = index;
    _save();
    notifyListeners();
  }

  void toggleLang() {
    lang = lang == Lang.kz ? Lang.ru : Lang.kz;
    _save();
    notifyListeners();
  }

  /// Только для демо: дать капли, чтобы быстро посмотреть все сады.
  void demoBonus() {
    drops += 500;
    _save();
    notifyListeners();
  }
}
