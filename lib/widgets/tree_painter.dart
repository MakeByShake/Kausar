import 'dart:math';
import 'package:flutter/material.dart';

/// Одна ветка дерева. Геометрия фиксирована (сид), поэтому дерево на любом
/// уровне выглядит как «то же самое» дерево, просто выросшее.
class TreeBranch {
  TreeBranch(this.angle, this.len, this.depth, this.birth, this.seed);
  final double angle; // абсолютный угол, -pi/2 — вверх
  final double len; // длина в единицах `unit`
  final int depth;
  final double birth; // при каком росте (0..1) ветка появляется
  final double seed; // 0..1 для случайных мелочей
  final kids = <TreeBranch>[];
}

/// Форма дерева: строится один раз.
class TreeShape {
  TreeShape._(this.root);
  final TreeBranch root;

  static const maxDepth = 6;
  static final TreeShape standard = TreeShape.build(7);

  static TreeShape build(int seed) {
    final r = Random(seed);
    TreeBranch make(double angle, double len, int depth, double birth) {
      final b = TreeBranch(angle, len, depth, birth, r.nextDouble());
      if (depth < maxDepth) {
        final n = depth == 0 ? 3 : (r.nextDouble() < .4 ? 3 : 2);
        for (var i = 0; i < n; i++) {
          final spread = (depth == 0 ? .6 : .52) + r.nextDouble() * .22;
          final side = (i - (n - 1) / 2) / max(1, (n - 1) / 2); // -1..1
          var a = angle + side * spread + (r.nextDouble() - .5) * .3;
          a += (-pi / 2 - a) * .18; // ветки тянутся к свету
          final l = len * (.64 + r.nextDouble() * .14);
          final bb = min(.9, birth + .12 + r.nextDouble() * .05);
          b.kids.add(make(a, l, depth + 1, bb));
        }
      }
      return b;
    }

    return TreeShape._(make(-pi / 2, 1.0, 0, 0));
  }
}

class _Leaf {
  _Leaf(this.pos, this.depth, this.seed, this.scale, this.alpha);
  final Offset pos;
  final int depth;
  final double seed;
  final double scale;
  final double alpha;
}

double _smooth(double x) {
  final t = x.clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// Плавный «горб»: 0 до [a], 1 между [a]+w и [b]-w, 0 после [b].
double _bump(double x, double a, double b, [double w = .06]) => _smooth((x - a) / w) * (1 - _smooth((x - b + w) / w));

double _frac(double x) => x - x.floorToDouble();

/// Дерево, нарисованное кодом. [growth] 0..1 — от семени до золотого дерева
/// (200 уровней), [wilt] 0..1 — увядание, [sway] — наклон от тапа (радианы),
/// [t] — время в секундах для лёгкого покачивания, искр и падающих листьев.
class TreePainter extends CustomPainter {
  TreePainter({required this.growth, this.wilt = 0, this.sway = 0, this.t = 0, TreeShape? shape}) : shape = shape ?? TreeShape.standard;

  final double growth;
  final double wilt;
  final double sway;
  final double t;
  final TreeShape shape;

  /// Фаза золота: начинается с 75% роста (уровень 150), полная на 200.
  double get gold => _smooth((growth - .75) / .25);

  static const _leafGreenYoung = Color(0xFF46B84E);
  static const _leafGreen = Color(0xFF6DD24C);
  static const _leafGold = Color(0xFFFFC928);
  static const _leafWilt = Color(0xFFC98A2B);
  static const _trunk = Color(0xFF7B4A22);
  static const _trunkGold = Color(0xFFC0892E);

  @override
  void paint(Canvas canvas, Size size) {
    final base = Offset(size.width / 2, size.height * .88);
    final unitFull = min(size.width, size.height) * .26;
    _soil(canvas, base, unitFull);

    canvas.save();
    canvas.translate(base.dx, base.dy);
    canvas.rotate(sway + sin(t * .9) * .006);
    canvas.translate(-base.dx, -base.dy);

    if (growth < .1) {
      _sprout(canvas, base, size, growth);
    } else {
      _tree(canvas, base, unitFull * (.18 + .82 * pow(growth, .85)), growth);
    }
    canvas.restore();

    if (wilt > 0) _fallingLeaves(canvas, base, unitFull, size);
  }

  void _soil(Canvas c, Offset base, double unit) {
    final w = unit * (.9 + growth * 1.9);
    c.drawOval(Rect.fromCenter(center: base + Offset(0, unit * .05), width: w, height: unit * .32), Paint()..color = const Color(0xFF5C3A1E));
    c.drawOval(Rect.fromCenter(center: base, width: w * .8, height: unit * .18), Paint()..color = const Color(0xFF8B5A2B));
  }

  void _sprout(Canvas c, Offset base, Size size, double g) {
    // Семя в земле, потом росток с двумя листочками.
    if (g < .012) {
      final s = .55 + .45 * _smooth(g / .012);
      final r = size.shortestSide * .06 * s;
      c.drawOval(Rect.fromCenter(center: base + Offset(0, -r * .4), width: r * 1.3, height: r * 1.8), Paint()..color = const Color(0xFF9C6B3C));
      c.drawOval(Rect.fromCenter(center: base + Offset(-r * .2, -r * .8), width: r * .35, height: r * .6), Paint()..color = const Color(0xFFD9B384));
      return;
    }
    final k = _smooth((g - .012) / .088);
    final h = size.height * .14 * (.15 + .85 * k);
    final stem = Paint()
      ..color = const Color(0xFF4CAF50)
      ..strokeWidth = 3 + 3 * k
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final top = base + Offset(sin(k * 2) * h * .08, -h);
    final path = Path()
      ..moveTo(base.dx, base.dy)
      ..quadraticBezierTo(base.dx + h * .12, base.dy - h * .55, top.dx, top.dy);
    c.drawPath(path, stem);
    final leaf = Paint()..color = _leafGreenYoung;
    final lw = h * .55;
    final lh = h * .3;
    void drawLeaf(double dir, double at, double rot) {
      c.save();
      c.translate(top.dx, top.dy + h * at);
      c.rotate(dir * rot);
      c.drawOval(Rect.fromCenter(center: Offset(dir * lw * .5, 0), width: lw, height: lh), leaf);
      c.drawOval(Rect.fromCenter(center: Offset(dir * lw * .5, -lh * .12), width: lw * .5, height: lh * .3), Paint()..color = Colors.white.withValues(alpha: .25));
      c.restore();
    }

    drawLeaf(-1, .05, -.5 + .3 * k);
    drawLeaf(1, .05, -.5 + .3 * k);
    if (g > .06) {
      final k3 = _smooth((g - .06) / .04);
      c.save();
      c.translate(top.dx, top.dy);
      c.rotate(-pi / 2 + .3);
      c.drawOval(Rect.fromCenter(center: Offset(lw * .35 * k3, 0), width: lw * .7 * k3, height: lh * .7 * k3), leaf);
      c.restore();
    }
  }

  void _tree(Canvas c, Offset base, double unit, double g) {
    final gld = gold;
    final leaves = <_Leaf>[];
    final fruitSpots = <_Leaf>[];

    final canopyCenter = base + Offset(0, -unit * 2.1);
    if (gld > 0) {
      // Сияние за кроной.
      c.drawCircle(
        canopyCenter,
        unit * 2.4,
        Paint()
          ..shader = RadialGradient(colors: [const Color(0xFFFFE28A).withValues(alpha: .45 * gld), const Color(0xFFFFE28A).withValues(alpha: 0)]).createShader(Rect.fromCircle(center: canopyCenter, radius: unit * 2.4)),
      );
    }

    final trunkPaint = Paint()
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final trunkColor = Color.lerp(_trunk, _trunkGold, gld)!;

    void branch(TreeBranch b, Offset start) {
      if (g <= b.birth) return;
      final s = _smooth((g - b.birth) / .12);
      final end = start + Offset(cos(b.angle), sin(b.angle)) * (b.len * unit * s);
      trunkPaint
        ..strokeWidth = max(1.5, unit * .19 * pow(.7, b.depth) * (.45 + .55 * s))
        ..color = Color.lerp(trunkColor, Colors.black, b.depth * .04)!;
      c.drawLine(start, end, trunkPaint);
      // Листья на конце каждой ветки; у ствола — только пока дерево молодое.
      final alpha = b.depth == 0 ? 1 - _smooth((g - .18) / .15) : 1.0;
      if (alpha > 0) leaves.add(_Leaf(end, b.depth, b.seed, s, alpha));
      if (b.depth >= 4 && b.seed > .45) fruitSpots.add(_Leaf(end, b.depth, b.seed, s, 1));
      for (final k in b.kids) {
        branch(k, end);
      }
    }

    branch(shape.root, base);

    // Крона.
    var leafBase = Color.lerp(_leafGreenYoung, _leafGreen, (g * 2).clamp(0, 1))!;
    leafBase = Color.lerp(leafBase, _leafGold, gld)!;
    leafBase = Color.lerp(leafBase, _leafWilt, wilt * .9)!;
    final light = Color.lerp(leafBase, Colors.white, .28)!;
    final dark = Color.lerp(leafBase, Colors.black, .22)!;
    final leafScale = .55 + .45 * _smooth((g - .1) / .6);
    final lp = Paint();
    for (final l in leaves) {
      final r = unit * .24 * pow(.86, l.depth) * l.scale * leafScale;
      for (var i = 0; i < 3; i++) {
        final h = _frac(l.seed * 17.31 + i * .37 + l.depth * .11);
        if (h < wilt * .85) continue; // лист опал
        final a = l.seed * 6.28 + i * 2.1;
        final off = Offset(cos(a), sin(a)) * r * .55 + Offset(0, wilt * r * .5);
        lp.color = (i == 0 ? dark : (i == 1 ? leafBase : light)).withValues(alpha: l.alpha);
        c.drawCircle(l.pos + off, r * (i == 2 ? .75 : 1), lp);
      }
    }

    // Цветение (уровни ~65–115), потом плоды, в золоте — светящиеся.
    final blossom = _bump(g, .32, .58);
    final fruit = _smooth((g - .56) / .1) * (1 - wilt);
    final fp = Paint();
    for (final f in fruitSpots) {
      final r = unit * .07 * f.scale;
      final p = f.pos + Offset(cos(f.seed * 9) * r * 2, sin(f.seed * 7) * r * 2 + r);
      if (blossom > 0) {
        fp.color = const Color(0xFFFF8BC8).withValues(alpha: blossom * (1 - wilt));
        for (var i = 0; i < 5; i++) {
          final a = i * 1.2566 + f.seed;
          c.drawCircle(p + Offset(cos(a), sin(a)) * r * .7, r * .55, fp);
        }
        c.drawCircle(p, r * .4, Paint()..color = const Color(0xFFFFF3B0).withValues(alpha: blossom));
      }
      if (fruit > 0) {
        final fc = Color.lerp(const Color(0xFFFF6B4A), const Color(0xFFFFE066), gld)!;
        if (gld > 0) c.drawCircle(p, r * 2.2, Paint()..color = fc.withValues(alpha: .25 * gld * fruit));
        c.drawCircle(p, r * fruit, Paint()..color = fc.withValues(alpha: fruit));
        c.drawCircle(p + Offset(-r * .3, -r * .3), r * .35 * fruit, Paint()..color = Colors.white.withValues(alpha: .6 * fruit));
      }
    }

    // Искры вокруг золотого дерева.
    if (gld > 0) {
      final sp = Paint()..color = Colors.white;
      for (var i = 0; i < 22; i++) {
        final a = i * 2.39996 + t * .15;
        final rad = unit * (1.3 + _frac(i * .618) * 1.6);
        final p = canopyCenter + Offset(cos(a) * rad * 1.25, sin(a) * rad * .8);
        final tw = (.5 + .5 * sin(t * 3 + i * 1.7)) * gld;
        final sz = unit * .05 * (.6 + tw);
        sp.color = const Color(0xFFFFF6C8).withValues(alpha: tw);
        c.drawPath(_star(p, sz), sp);
      }
    }
  }

  Path _star(Offset c, double r) {
    final p = Path();
    for (var i = 0; i < 8; i++) {
      final rr = i.isEven ? r : r * .35;
      final a = i * pi / 4 - pi / 2;
      final pt = c + Offset(cos(a), sin(a)) * rr;
      i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
    }
    return p..close();
  }

  void _fallingLeaves(Canvas c, Offset base, double unit, Size size) {
    final n = (wilt * 14).round();
    final top = base.dy - unit * 3;
    final paint = Paint();
    for (var i = 0; i < n; i++) {
      final ph = _frac(t * .09 + i * .173);
      final x = base.dx + ((i % 7) - 3) * unit * .45 + sin(t * 1.4 + i) * unit * .25;
      final y = top + (base.dy - top) * ph;
      paint.color = Color.lerp(_leafWilt, const Color(0xFF8B5A2B), ph)!.withValues(alpha: (1 - ph).clamp(0, 1) * .9);
      c.save();
      c.translate(x, y);
      c.rotate(t * 2 + i);
      c.drawOval(Rect.fromCenter(center: Offset.zero, width: unit * .16, height: unit * .09), paint);
      c.restore();
    }
  }

  @override
  bool shouldRepaint(TreePainter o) => o.growth != growth || o.wilt != wilt || o.sway != sway || o.t != t;
}
