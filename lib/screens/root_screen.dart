import 'package:flutter/material.dart';
import '../l10n/strings.dart';
import '../main.dart';
import 'dhikr_list_screen.dart';
import 'dua_screen.dart';
import 'profile_screen.dart';
import 'tree_screen.dart';

/// Корень приложения: вкладки Дерево · Зикры · Дуа · Профиль.
class RootScreen extends StatefulWidget {
  const RootScreen({super.key});
  @override
  State<RootScreen> createState() => _RootScreenState();
}

class _RootScreenState extends State<RootScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: game,
      builder: (context, _) {
        final l = game.lang;
        return Scaffold(
          body: IndexedStack(index: _tab, children: const [TreeScreen(), DhikrListScreen(pick: true, embedded: true), DuaScreen(), ProfileScreen()]),
          bottomNavigationBar: NavigationBarTheme(
            data: NavigationBarThemeData(
              backgroundColor: Colors.white,
              indicatorColor: const Color(0xFFCCF3EC),
              labelTextStyle: WidgetStateProperty.all(const TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: Color(0xFF0C7D72))),
            ),
            child: NavigationBar(
              height: 68,
              selectedIndex: _tab,
              onDestinationSelected: (i) => setState(() => _tab = i),
              destinations: [
                NavigationDestination(icon: const Text('🌳', style: TextStyle(fontSize: 24)), label: tr('tree', l)),
                NavigationDestination(icon: const Text('📿', style: TextStyle(fontSize: 24)), label: tr('dhikrs', l)),
                NavigationDestination(icon: const Text('🤲', style: TextStyle(fontSize: 24)), label: tr('dua', l)),
                NavigationDestination(icon: const Text('👤', style: TextStyle(fontSize: 24)), label: tr('profile', l)),
              ],
            ),
          ),
        );
      },
    );
  }
}
