import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'tree_painter.dart';

/// Кадры дерева от художника/ИИ: `assets/tree/tree_000.png` … `tree_200.png`
/// (по одному на уровень). Если кадр для уровня есть — показываем его,
/// иначе дерево рисуется кодом ([TreePainter]).
class TreeFrames {
  TreeFrames._();
  static const dir = 'assets/tree';
  static final Map<int, String> _files = {};

  /// Путь к кадру уровня (png, webp или jpg — что лежит в папке).
  static String file(int level) => _files[level] ?? '$dir/tree_${level.toString().padLeft(3, '0')}.png';

  static Future<void> preload() async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final re = RegExp(r'tree_(\d{3})\.(png|webp|jpg)$');
    for (final a in manifest.listAssets()) {
      final m = re.firstMatch(a);
      if (a.startsWith('$dir/') && m != null) _files[int.parse(m.group(1)!)] = a;
    }
  }

  static bool has(int level) => _files.containsKey(level);

  /// Есть ли вообще кадры от художника/ИИ.
  static bool get any => _files.isNotEmpty;
}

/// Дерево с покачиванием: от тапа ([bump] меняется) и слегка само по себе.
class TreeView extends StatefulWidget {
  const TreeView({super.key, required this.growth, required this.level, this.wilt = 0, this.bump = 0});
  final double growth;
  final int level;
  final double wilt;
  final int bump;

  @override
  State<TreeView> createState() => _TreeViewState();
}

class _TreeViewState extends State<TreeView> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  double _t = 0;
  double _tapAt = -10;
  double _dir = 1;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((d) => setState(() => _t = d.inMicroseconds / 1e6))..start();
  }

  @override
  void didUpdateWidget(TreeView old) {
    super.didUpdateWidget(old);
    if (old.bump != widget.bump) {
      _tapAt = _t;
      _dir = Random().nextBool() ? 1 : -1;
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  /// Затухающее качание после тапа: большое дерево качается меньше.
  double get _sway {
    final dt = _t - _tapAt;
    if (dt > 2.2) return 0;
    return _dir * .07 * (1 - .6 * widget.growth) * sin(dt * 13) * exp(-dt * 3.2);
  }

  @override
  Widget build(BuildContext context) {
    final sway = _sway;
    final dt = _t - _tapAt;
    final pop = dt < .35 ? 1 + .035 * sin(dt / .35 * pi) : 1.0;
    if (TreeFrames.has(widget.level)) {
      return Transform(
        alignment: Alignment.bottomCenter,
        transform: Matrix4.identity()
          ..scaleByDouble(pop, pop, 1, 1)
          ..rotateZ(sway),
        child: Image.asset(TreeFrames.file(widget.level), fit: BoxFit.cover, gaplessPlayback: true, filterQuality: FilterQuality.medium),
      );
    }
    return Transform(
      alignment: Alignment.bottomCenter,
      transform: Matrix4.identity()..scaleByDouble(pop, pop, 1, 1),
      child: CustomPaint(painter: TreePainter(growth: widget.growth, wilt: widget.wilt, sway: sway, t: _t), size: Size.infinite),
    );
  }
}
