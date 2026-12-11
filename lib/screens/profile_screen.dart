import 'package:flutter/material.dart';
import '../data/dhikrs.dart';
import '../l10n/strings.dart';
import '../logic/tree_rules.dart';
import '../main.dart';
import '../widgets/juicy.dart';
import '../widgets/tree_view.dart';
import 'home_screen.dart';

/// Профиль: личная статистика (только для себя, без рейтингов), язык.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  int _daysInApp() {
    final f = game.firstDay;
    if (f == null) return 1;
    final p = f.split('-').map(int.parse).toList();
    return DateTime.now().difference(DateTime(p[0], p[1], p[2])).inDays + 1;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: game,
      builder: (context, _) {
        final l = game.lang;
        final mine = dhikrs.where((d) => (game.perDhikr[d.id] ?? 0) > 0).toList()..sort((a, b) => (game.perDhikr[b.id] ?? 0).compareTo(game.perDhikr[a.id] ?? 0));
        return Scaffold(
          body: Container(
            decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF1FB5A6), Color(0xFF7FE0C9)])),
            child: SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: [
                  Text(tr('profile', l), style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 12),
                  Container(
                    height: 170,
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: .25), borderRadius: BorderRadius.circular(28), border: Border.all(color: Colors.white, width: 3)),
                    child: Row(children: [
                      SizedBox(width: 150, child: Padding(padding: const EdgeInsets.all(8), child: TreeView(growth: game.growth, level: game.treeLevel, wilt: game.wilt))),
                      Expanded(
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${tr('level', l)} ${game.treeLevel} / ${TreeRules.maxLevel}', style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
                          const SizedBox(height: 4),
                          Text('🌳 ${game.treeTaps}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                          Text('🔥 ${game.streak} ${tr('streak', l)}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                          Text('📅 ${tr('days_in_app', l)}: ${_daysInApp()} ${tr('days', l)}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                        ]),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(child: _stat('📿', tr('total_dhikr', l), '${game.totalDhikr}')),
                    const SizedBox(width: 10),
                    Expanded(child: _stat('☀️', tr('today', l), '${game.todayCount}')),
                  ]),
                  const SizedBox(height: 16),
                  Text(tr('my_dhikrs', l), style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 8),
                  for (final d in mine)
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
                      child: Row(children: [
                        Expanded(child: Text(d.translit, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
                        Text('${game.perDhikr[d.id]}', style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF0C7D72), fontSize: 16)),
                      ]),
                    ),
                  if (mine.isEmpty) Text(tr('tap_tree', l), style: const TextStyle(color: Colors.white70)),
                  const SizedBox(height: 16),
                  Row(children: [
                    Expanded(child: JuicyButton(onTap: game.toggleLang, colors: const [Color(0xFFFFC94D), Color(0xFFFF9F1C)], padding: const EdgeInsets.symmetric(vertical: 12), child: Text('${tr('language', l)}: ${l == Lang.kz ? 'Қазақша' : 'Русский'}', style: const TextStyle(fontSize: 16)))),
                  ]),
                  const SizedBox(height: 10),
                  JuicyButton(
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HomeScreen())),
                    colors: const [Color(0xFF7BE36B), Color(0xFF34B44A)],
                    shadow: const Color(0xFF23853A),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text('🌴 ${tr('garden_proto', l)}', style: const TextStyle(fontSize: 16)),
                  ),
                  const SizedBox(height: 16),
                  Text(tr('reminder', l), textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 11)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _stat(String icon, String label, String value) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
        child: Column(children: [
          Text(icon, style: const TextStyle(fontSize: 26)),
          Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xFF0C7D72))),
          Text(label, style: TextStyle(color: Colors.grey.shade700, fontWeight: FontWeight.w700, fontSize: 12)),
        ]),
      );
}
