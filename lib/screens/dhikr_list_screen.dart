import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../data/dhikrs.dart';
import '../l10n/strings.dart';
import '../main.dart';
import 'tasbih_screen.dart';

/// Список зикров. [pick] — выбрать зикр для дерева (вместо открытия тасбиха).
/// [embedded] — экран живёт во вкладке: без кнопки «назад», выбор не закрывает экран.
class DhikrListScreen extends StatelessWidget {
  const DhikrListScreen({super.key, this.pick = false, this.embedded = false});
  final bool pick;
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: game,
      builder: (context, _) {
        final l = game.lang;
        return Scaffold(
          body: Container(
            decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF1FB5A6), Color(0xFF7FE0C9)])),
            child: SafeArea(
              child: Column(children: [
                Row(children: [
                  if (!embedded) IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 30)) else const SizedBox(width: 16),
                  Text(pick ? tr('choose_dhikr', l) : tr('dhikrs', l), style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
                  const Spacer(),
                  Padding(padding: const EdgeInsets.only(right: 16), child: Text('${tr('today', l)}: ${game.todayCount}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800))),
                ]),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: dhikrs.length,
                    itemBuilder: (context, i) {
                      final d = dhikrs[i];
                      final selected = pick && d.id == game.dhikrId;
                      return GestureDetector(
                        onTap: () {
                          if (!pick) {
                            Navigator.push(context, MaterialPageRoute(builder: (_) => TasbihScreen(dhikr: d)));
                            return;
                          }
                          game.setDhikr(d.id);
                          if (!embedded) Navigator.pop(context);
                        },
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: selected ? const Color(0xFFFF9F1C) : Colors.transparent, width: 3),
                            boxShadow: const [BoxShadow(color: Color(0x33000000), offset: Offset(0, 5), blurRadius: 0)],
                          ),
                          child: Row(children: [
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(d.arabic, textDirection: TextDirection.rtl, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 24, color: Color(0xFF0C7D72), height: 1.6)),
                                Text(d.translit, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                                Text(l == Lang.kz ? d.kz : d.ru, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.grey.shade700)),
                              ]),
                            ),
                            const SizedBox(width: 8),
                            if (pick)
                              Icon(selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked, color: selected ? const Color(0xFFFF9F1C) : Colors.grey.shade400, size: 30)
                            else
                              Column(children: [
                                Text('×${d.target}', style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFFFF9F1C), fontSize: 18)),
                                Text('💧${d.drops}', style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF29B6F6))),
                              ]),
                          ]),
                        ),
                      ).animate().fadeIn(delay: (40 * i).ms).slideX(begin: .15, curve: Curves.easeOutBack);
                    },
                  ),
                ),
              ]),
            ),
          ),
        );
      },
    );
  }
}
