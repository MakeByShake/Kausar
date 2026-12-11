import 'package:flutter/material.dart';
import '../l10n/strings.dart';
import '../main.dart';

/// Раздел дуа. Пока заглушка: тексты добавим только после проверки устаза
/// (см. docs/content-review.md).
class DuaScreen extends StatelessWidget {
  const DuaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: game,
      builder: (context, _) {
        final l = game.lang;
        return Scaffold(
          body: Container(
            decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF5B4BC4), Color(0xFFB08BE0)])),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tr('dua', l), style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900)),
                  const Spacer(),
                  const Center(child: Text('🤲', style: TextStyle(fontSize: 72))),
                  const SizedBox(height: 16),
                  Text(tr('dua_soon', l), textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
                  const Spacer(flex: 2),
                ]),
              ),
            ),
          ),
        );
      },
    );
  }
}
