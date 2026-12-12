import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../l10n/strings.dart';
import '../logic/tap_guard.dart';
import '../logic/tree_rules.dart';
import '../main.dart';
import '../widgets/juicy.dart';
import '../widgets/tree_view.dart';
import 'dhikr_list_screen.dart';

/// Главный экран: одно дерево, которое растёт от зикров.
/// 100 зикров = 1 уровень, 200 уровней, не чаще одного зикра в секунду.
class TreeScreen extends StatefulWidget {
  const TreeScreen({super.key});
  @override
  State<TreeScreen> createState() => _TreeScreenState();
}

class _Float {
  _Float(this.pos, this.key);
  final Offset pos;
  final int key;
}

class _TreeScreenState extends State<TreeScreen> with WidgetsBindingObserver {
  // Лимит на дереве включён всегда: 1 зикр в секунду (решение Qazaq, 2026-12-11).
  final _guard = TapGuard(enabled: true);
  int _bump = 0;
  bool _tooFast = false;
  int _levelUpKey = 0;
  bool _showLevelUp = false;
  final _floats = <_Float>[];
  int _floatKey = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    game.refreshWilt();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) game.refreshWilt();
  }

  void _onTap(TapDownDetails e) {
    final r = _guard.tap(nowMs: DateTime.now().millisecondsSinceEpoch, pos: Point(e.localPosition.dx, e.localPosition.dy), minIntervalMs: max(TreeRules.minIntervalMs, game.dhikr.minIntervalMs));
    switch (r) {
      case TapResult.tooFast:
        setState(() => _tooFast = true);
        Future.delayed(const Duration(milliseconds: 600), () {
          if (mounted) setState(() => _tooFast = false);
        });
      case TapResult.suspicious:
        _askHuman();
      case TapResult.counted:
        HapticFeedback.lightImpact();
        final up = game.tapTree();
        final k = ++_floatKey;
        setState(() {
          _bump++;
          _floats.add(_Float(e.localPosition, k));
        });
        Future.delayed(const Duration(milliseconds: 900), () {
          if (mounted) setState(() => _floats.removeWhere((x) => x.key == k));
        });
        if (up) _levelUp();
    }
  }

  void _levelUp() {
    HapticFeedback.heavyImpact();
    setState(() {
      _showLevelUp = true;
      _levelUpKey++;
    });
    Future.delayed(const Duration(milliseconds: 1800), () {
      if (mounted) setState(() => _showLevelUp = false);
    });
  }

  void _askHuman() {
    final l = game.lang;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: Text(tr('locked_title', l)),
        content: Text(tr('locked_body', l)),
        actions: [
          TextButton(
            onPressed: () {
              _guard.unlock();
              Navigator.pop(context);
            },
            child: Text(tr('i_am_here', l)),
          ),
        ],
      ),
    );
  }

  void _pickDhikr() => Navigator.push(context, MaterialPageRoute(builder: (_) => const DhikrListScreen(pick: true)));

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: game,
      builder: (context, _) {
        final l = game.lang;
        final d = game.dhikr;
        final g = game.growth;
        final level = game.treeLevel;
        final sky = _Sky.of(g, game.wilt);
        // Кадры от ИИ (assets/tree/) идут со своим небом на весь экран.
        final framed = TreeFrames.has(level);
        return Scaffold(
          body: Stack(children: [
            Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: framed ? const [Color(0xFF0B1030), Color(0xFF2A1A3F)] : [sky.top, sky.bottom])))),
            if (framed) Positioned.fill(child: TreeView(growth: g, level: level, wilt: game.wilt, bump: _bump)),
            // Холмы и земля. Чем больше дерево, тем ниже и мельче холмы: ощущение исполина.
            if (!framed) Positioned(left: -80, right: -80, bottom: 0, height: 190 * (1 - .55 * g), child: CustomPaint(painter: _HillsPainter(sky.hillBack, sky.hillFront))),
            SafeArea(
              child: Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                  child: Row(children: [
                    GestureDetector(onLongPress: game.demoLevelUp, child: Pill(icon: '🌳', text: '${tr('level', l)} $level', color: const Color(0xFF34B44A))),
                    const SizedBox(width: 8),
                    GestureDetector(onLongPress: game.demoWilt, child: Pill(icon: '🔥', text: '${game.streak}', color: const Color(0xFFFF7043))),
                    const Spacer(),
                    Pill(icon: '📿', text: '${game.todayCount}', color: const Color(0xFF29B6F6)),
                  ]),
                ),
                const SizedBox(height: 10),
                _dhikrCard(d, l),
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: _onTap,
                    child: Stack(children: [
                      if (!framed) Positioned.fill(child: TreeView(growth: g, level: level, wilt: game.wilt, bump: _bump)),
                      for (final f in _floats)
                        Positioned(
                          key: ValueKey(f.key),
                          left: f.pos.dx - 20,
                          top: f.pos.dy - 20,
                          child: Text('+1', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: game.wilt > 0 ? const Color(0xFF7EE0FF) : Colors.white, shadows: const [Shadow(color: Colors.black38, blurRadius: 6)])).animate().moveY(begin: 0, end: -80, duration: 850.ms, curve: Curves.easeOut).fadeOut(delay: 350.ms, duration: 500.ms).scaleXY(begin: .6, end: 1.2, duration: 300.ms, curve: Curves.easeOutBack),
                        ),
                      if (_showLevelUp)
                        Center(
                          key: ValueKey(_levelUpKey),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
                            decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFFFFF3C4), Color(0xFFFFD36E)]), borderRadius: BorderRadius.circular(30), border: Border.all(color: Colors.white, width: 4), boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 16, offset: Offset(0, 8))]),
                            child: Column(mainAxisSize: MainAxisSize.min, children: [
                              Text(game.treeMaxed ? '🌟' : '✨', style: const TextStyle(fontSize: 42)),
                              Text(game.treeMaxed ? tr('tree_max', l) : '${tr('level_up', l)} $level', textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF8A4B00))),
                            ]),
                          ).animate().scale(curve: Curves.elasticOut, duration: 900.ms).then(delay: 500.ms).fadeOut(duration: 400.ms),
                        ),
                      Positioned(
                        left: 0,
                        right: 0,
                        top: 8,
                        child: AnimatedOpacity(
                          opacity: _tooFast ? 1 : 0,
                          duration: 120.ms,
                          child: Text(tr('too_fast', l), textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800, shadows: [Shadow(color: Colors.black45, blurRadius: 6)])),
                        ),
                      ),
                      if (game.wilt > .05)
                        Positioned(
                          left: 24,
                          right: 24,
                          bottom: 8,
                          child: Text(tr('tree_wilting', l), textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, shadows: [Shadow(color: Colors.black45, blurRadius: 6)])),
                        ),
                    ]),
                  ),
                ),
                _progress(level, l),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                  child: Text(tr('reminder', l), textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 11, shadows: [Shadow(blurRadius: 4, color: Colors.black54)])),
                ),
              ]),
            ),
          ]),
        );
      },
    );
  }

  Widget _dhikrCard(dynamic d, Lang l) => GestureDetector(
        onTap: _pickDhikr,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: .88), borderRadius: BorderRadius.circular(22), border: Border.all(color: Colors.white, width: 3), boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, 5))]),
          child: Row(children: [
            Expanded(
              child: Column(children: [
                Text(d.arabic, textAlign: TextAlign.center, textDirection: TextDirection.rtl, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 26, color: Color(0xFF0C7D72), height: 1.5)),
                Text('${d.translit} · ${l == Lang.kz ? d.kz : d.ru}', textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: Color(0xFF2E4A47))),
              ]),
            ),
            const Icon(Icons.swap_horiz_rounded, color: Color(0xFF14A99A)),
          ]),
        ),
      );

  Widget _progress(int level, Lang l) {
    final left = TreeRules.tapsPerLevel - (game.treeTaps % TreeRules.tapsPerLevel);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
      decoration: BoxDecoration(color: Colors.black.withValues(alpha: .28), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white70, width: 2)),
      child: Column(children: [
        Row(children: [
          Text('${tr('level', l)} $level', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
          const Spacer(),
          Text(game.treeMaxed ? 'MAX' : '$left ${tr('to_next', l)}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
        ]),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: game.levelProgress),
            duration: 250.ms,
            builder: (_, v, _) => LinearProgressIndicator(value: v, minHeight: 14, backgroundColor: Colors.white24, color: game.growth >= .75 ? const Color(0xFFFFD23F) : const Color(0xFF7BE36B)),
          ),
        ),
      ]),
    );
  }
}

/// Небо и холмы меняются с ростом: утро → день → золотой закат.
class _Sky {
  const _Sky(this.top, this.bottom, this.hillBack, this.hillFront);
  final Color top, bottom, hillBack, hillFront;

  static _Sky of(double g, double wilt) {
    // Утро → день → волшебные сумерки → золотая ночь.
    const stops = [
      _Sky(Color(0xFF8FD9F4), Color(0xFFE2F7FF), Color(0xFF8ED66B), Color(0xFF5BC25A)),
      _Sky(Color(0xFF3FA9EE), Color(0xFFBDEBFF), Color(0xFF6CCB5F), Color(0xFF3FAF4F)),
      _Sky(Color(0xFF1E2A6E), Color(0xFFB07BD8), Color(0xFF3F8F7A), Color(0xFF2B6B5A)),
      _Sky(Color(0xFF150F3A), Color(0xFFF2A14E), Color(0xFFB08A3A), Color(0xFF7A5E22)),
    ];
    _Sky mix(_Sky x, _Sky y, double t) => _Sky(Color.lerp(x.top, y.top, t)!, Color.lerp(x.bottom, y.bottom, t)!, Color.lerp(x.hillBack, y.hillBack, t)!, Color.lerp(x.hillFront, y.hillFront, t)!);
    final pos = (g * 3).clamp(0.0, 2.999);
    var s = mix(stops[pos.floor()], stops[pos.floor() + 1], pos - pos.floor());
    if (wilt > 0) s = mix(s, const _Sky(Color(0xFF9FB3C8), Color(0xFFE6E2D6), Color(0xFFB8A96A), Color(0xFF9B8A4E)), wilt * .7);
    return s;
  }
}

class _HillsPainter extends CustomPainter {
  _HillsPainter(this.back, this.front);
  final Color back, front;
  @override
  void paint(Canvas c, Size s) {
    c.drawOval(Rect.fromLTWH(-s.width * .1, s.height * .18, s.width * .8, s.height * 1.4), Paint()..color = back);
    c.drawOval(Rect.fromLTWH(s.width * .35, s.height * .28, s.width * .9, s.height * 1.4), Paint()..color = back);
    c.drawOval(Rect.fromLTWH(-s.width * .2, s.height * .5, s.width * 1.4, s.height * 1.6), Paint()..color = front);
  }

  @override
  bool shouldRepaint(_HillsPainter o) => o.back != back || o.front != front;
}
