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
        final n = depth == 0 ? 4 : (r.nextDouble() < .4 ? 3 : 2);
        for (var i = 0; i < n; i++) {
          final spread = (depth == 0 ? .75 : .55) + r.nextDouble() * .22;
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

/// Мировое дерево, нарисованное кодом. [growth] 0..1 — от семени до
/// огромного золотого дерева (200 уровней), [wilt] 0..1 — увядание,
/// [sway] — наклон от тапа (радианы), [t] — время в секундах для покачивания,
/// облаков, светлячков, искр и падающих листьев.
///
/// Чем больше дерево, тем мельче вокруг него холмы и тем ближе облака к
/// кроне — так дерево кажется исполинским.
class TreePainter extends CustomPainter {
  TreePainter({required this.growth, this.wilt = 0, this.sway = 0, this.t = 0, TreeShape? shape}) : shape = shape ?? TreeShape.standard;

  final double growth;
  final double wilt;
  final double sway;
  final double t;
  final TreeShape shape;

  /// Фаза золота: начинается с 75% роста (уровень 150), полная на 200.
  double get gold => _smooth((growth - .75) / .25);

  /// Фаза волшебства: с ~35% (светлячки, звёзды, облака у кроны).
  double get magic => _smooth((growth - .35) / .3);

  static const _leafGreenYoung = Color(0xFF46B84E);
  static const _leafGreen = Color(0xFF5FD34A);
  static const _leafGold = Color(0xFFFFC928);
  static const _leafWilt = Color(0xFFC98A2B);
  static const _trunk = Color(0xFF6E4120);
  static const _trunkGold = Color(0xFFB8842C);

  @override
  void paint(Canvas canvas, Size size) {
    final base = Offset(size.width / 2, size.height * .9);
    final unitFull = min(size.width, size.height) * .31;
    final unit = unitFull * (.13 + .87 * pow(growth, .9));
    final canopy = base + Offset(0, -unit * 2.15);
    final mg = magic;
    final gld = gold;

    _stars(canvas, size, mg);
    if (gld > 0) _rays(canvas, canopy, unit, gld);
    _clouds(canvas, size, base, unit, mg, front: false);
    _soil(canvas, base, unitFull);

    canvas.save();
    canvas.translate(base.dx, base.dy);
    canvas.rotate(sway + sin(t * .9) * .006);
    canvas.translate(-base.dx, -base.dy);
    if (growth < .1) {
      _sprout(canvas, base, size, growth);
    } else {
      _roots(canvas, base, unit, growth);
      _tree(canvas, base, canopy, unit, growth);
    }
    canvas.restore();

    _clouds(canvas, size, base, unit, mg, front: true);
    if (mg > 0) _fireflies(canvas, canopy, unit, mg);
    if (gld > 0) _islands(canvas, canopy, unit, gld);
    if (wilt > 0) _fallingLeaves(canvas, base, unit, size);
  }

  // ---------- фон ----------

  void _stars(Canvas c, Size s, double mg) {
    if (mg <= 0) return;
    final p = Paint();
    for (var i = 0; i < 70; i++) {
      final x = _frac(sin(i * 12.9898) * 43758.5453) * s.width;
      final y = _frac(sin(i * 78.233) * 12345.678) * s.height * .75;
      final tw = .35 + .65 * (.5 + .5 * sin(t * (1.5 + _frac(i * .3)) + i));
      p.color = Colors.white.withValues(alpha: mg * tw * .9);
      c.drawCircle(Offset(x, y), .8 + _frac(i * .71) * 1.4, p);
    }
  }

  void _rays(Canvas c, Offset center, double unit, double gld) {
    final p = Paint()..color = const Color(0xFFFFE9A8).withValues(alpha: .09 * gld);
    final len = unit * 5;
    for (var i = 0; i < 14; i++) {
      final a = i * pi / 7 + t * .05;
      final w = .09 + .04 * sin(t * .7 + i);
      final path = Path()
        ..moveTo(center.dx, center.dy)
        ..lineTo(center.dx + cos(a - w) * len, center.dy + sin(a - w) * len)
        ..lineTo(center.dx + cos(a + w) * len, center.dy + sin(a + w) * len)
        ..close();
      c.drawPath(path, p);
    }
    // Нимб за кроной.
    c.drawCircle(
      center,
      unit * 2.6,
      Paint()..shader = RadialGradient(colors: [const Color(0xFFFFE28A).withValues(alpha: .5 * gld), const Color(0xFFFFE28A).withValues(alpha: 0)]).createShader(Rect.fromCircle(center: center, radius: unit * 2.6)),
    );
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = unit * .06
      ..color = const Color(0xFFFFF1C2).withValues(alpha: .35 * gld);
    c.drawCircle(center, unit * (2.9 + .05 * sin(t)), ring);
  }

  /// Облака на высоте кроны: сзади (под деревом) и спереди (полупрозрачные).
  void _clouds(Canvas c, Size s, Offset base, double unit, double mg, {required bool front}) {
    if (mg <= 0) return;
    final p = Paint();
    for (var i = 0; i < 5; i++) {
      if ((i >= 3) != front) continue;
      final w = unit * (.5 + _frac(i * .37) * .35);
      final x = (_frac(t * .012 * (1 + i * .15) + i * .29) * 1.4 - .2) * s.width;
      final y = base.dy - unit * (.45 + _frac(i * .53) * 1.1);
      p.color = Colors.white.withValues(alpha: mg * (front ? .3 : .8));
      for (var k = 0; k < 4; k++) {
        final dx = (k - 1.5) * w * .28;
        final r = w * (.22 + .1 * sin(k * 1.7 + i));
        c.drawCircle(Offset(x + dx, y - (k == 1 || k == 2 ? r * .35 : 0)), r, p);
      }
    }
  }

  // ---------- земля и корни ----------

  void _soil(Canvas c, Offset base, double unit) {
    final w = unit * (.6 + growth * 1.6);
    c.drawOval(Rect.fromCenter(center: base + Offset(0, unit * .04), width: w, height: unit * .22), Paint()..color = const Color(0xFF5C3A1E));
    c.drawOval(Rect.fromCenter(center: base, width: w * .8, height: unit * .13), Paint()..color = const Color(0xFF8B5A2B));
  }

  void _roots(Canvas c, Offset base, double unit, double g) {
    final a = _smooth((g - .3) / .25);
    if (a <= 0) return;
    final p = Paint()
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..color = Color.lerp(_trunk, _trunkGold, gold)!;
    for (var i = 0; i < 7; i++) {
      final side = i.isEven ? 1 : -1;
      final f = _frac(i * .47);
      final len = unit * (.45 + f * .5) * a;
      final end = base + Offset(side * len, unit * (.06 + f * .08));
      final ctrl = base + Offset(side * len * .4, -unit * .12);
      p.strokeWidth = unit * (.12 - .01 * i) * a;
      c.drawPath(Path()..moveTo(base.dx, base.dy)..quadraticBezierTo(ctrl.dx, ctrl.dy, end.dx, end.dy), p);
      if (gold > 0) {
        c.drawCircle(end, unit * .035 * gold, Paint()..color = const Color(0xFFFFF1A8).withValues(alpha: gold));
      }
    }
  }

  // ---------- росток ----------

  void _sprout(Canvas c, Offset base, Size size, double g) {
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
    c.drawPath(Path()..moveTo(base.dx, base.dy)..quadraticBezierTo(base.dx + h * .12, base.dy - h * .55, top.dx, top.dy), stem);
    final leaf = Paint()..color = _leafGreenYoung;
    final lw = h * .55;
    final lh = h * .3;
    void drawLeaf(double dir, double rot) {
      c.save();
      c.translate(top.dx, top.dy + h * .05);
      c.rotate(dir * rot);
      c.drawOval(Rect.fromCenter(center: Offset(dir * lw * .5, 0), width: lw, height: lh), leaf);
      c.drawOval(Rect.fromCenter(center: Offset(dir * lw * .5, -lh * .12), width: lw * .5, height: lh * .3), Paint()..color = Colors.white.withValues(alpha: .25));
      c.restore();
    }

    drawLeaf(-1, -.5 + .3 * k);
    drawLeaf(1, -.5 + .3 * k);
    if (g > .06) {
      final k3 = _smooth((g - .06) / .04);
      c.save();
      c.translate(top.dx, top.dy);
      c.rotate(-pi / 2 + .3);
      c.drawOval(Rect.fromCenter(center: Offset(lw * .35 * k3, 0), width: lw * .7 * k3, height: lh * .7 * k3), leaf);
      c.restore();
    }
  }

  // ---------- дерево ----------

  void _tree(Canvas c, Offset base, Offset canopy, double unit, double g) {
    final gld = gold;
    final leaves = <_Leaf>[];
    final masses = <_Leaf>[];
    final fruitSpots = <_Leaf>[];

    final trunkPaint = Paint()
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final trunkColor = Color.lerp(_trunk, _trunkGold, gld)!;
    final veinPaint = Paint()
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..color = const Color(0xFFFFF1A8).withValues(alpha: .75 * gld);

    // Ствол-исполин: расширяется книзу.
    final rootS = _smooth(g / .12);
    final trunkTop = base + Offset(0, -unit * rootS);
    final bw = unit * .34 * (.5 + .5 * rootS);
    final tw = unit * .2 * (.5 + .5 * rootS);
    c.drawPath(
      Path()
        ..moveTo(base.dx - bw, base.dy + unit * .02)
        ..quadraticBezierTo(base.dx - tw * 1.1, base.dy - unit * .45, trunkTop.dx - tw * .5, trunkTop.dy)
        ..lineTo(trunkTop.dx + tw * .5, trunkTop.dy)
        ..quadraticBezierTo(base.dx + tw * 1.1, base.dy - unit * .45, base.dx + bw, base.dy + unit * .02)
        ..close(),
      Paint()..color = trunkColor,
    );
    // Блик и тень на стволе.
    c.drawPath(
      Path()
        ..moveTo(base.dx - bw * .55, base.dy)
        ..quadraticBezierTo(base.dx - tw * .7, base.dy - unit * .5, trunkTop.dx - tw * .25, trunkTop.dy)
        ..lineTo(trunkTop.dx - tw * .05, trunkTop.dy)
        ..quadraticBezierTo(base.dx - tw * .4, base.dy - unit * .5, base.dx - bw * .3, base.dy)
        ..close(),
      Paint()..color = Colors.white.withValues(alpha: .12),
    );
    if (gld > 0) {
      veinPaint.strokeWidth = max(1, unit * .018);
      for (var i = 0; i < 3; i++) {
        final x0 = base.dx + (i - 1) * bw * .45;
        c.drawPath(Path()..moveTo(x0, base.dy - unit * .05)..quadraticBezierTo(x0 + (i - 1) * unit * .05, base.dy - unit * .5, trunkTop.dx + (i - 1) * tw * .3, trunkTop.dy - unit * .05), veinPaint);
      }
    }

    void branch(TreeBranch b, Offset start) {
      if (g <= b.birth) return;
      final s = _smooth((g - b.birth) / .12);
      final end = start + Offset(cos(b.angle), sin(b.angle)) * (b.len * unit * s);
      if (b.depth > 0) {
        trunkPaint
          ..strokeWidth = max(1.5, unit * .2 * pow(.68, b.depth) * (.45 + .55 * s))
          ..color = Color.lerp(trunkColor, Colors.black, b.depth * .04)!;
        c.drawLine(start, end, trunkPaint);
        if (gld > 0 && b.depth <= 2) {
          veinPaint.strokeWidth = max(1, trunkPaint.strokeWidth * .18);
          c.drawLine(start, end, veinPaint);
        }
      }
      final alpha = b.depth == 0 ? 1 - _smooth((g - .18) / .15) : 1.0;
      if (alpha > 0) leaves.add(_Leaf(end, b.depth, b.seed, s, alpha));
      if (b.depth == 2 || b.depth == 3) masses.add(_Leaf(end, b.depth, b.seed, s, 1));
      if (b.depth >= 4 && b.seed > .45) fruitSpots.add(_Leaf(end, b.depth, b.seed, s, 1));
      for (final k in b.kids) {
        branch(k, end);
      }
    }

    branch(shape.root, base);

    // Цвета кроны.
    var leafBase = Color.lerp(_leafGreenYoung, _leafGreen, (g * 2).clamp(0, 1))!;
    leafBase = Color.lerp(leafBase, _leafGold, gld)!;
    leafBase = Color.lerp(leafBase, _leafWilt, wilt * .9)!;
    final light = Color.lerp(leafBase, Colors.white, .22)!;
    final dark = Color.lerp(leafBase, Colors.black, .28)!;
    final leafScale = .55 + .45 * _smooth((g - .1) / .6);
    final lp = Paint();

    // Большие массы кроны (облачные ярусы) — объём исполинского дерева.
    final massScale = _smooth((g - .4) / .35) * (1 - wilt * .8);
    for (final m in masses) {
      final r = unit * (m.depth == 2 ? .62 : .42) * m.scale * massScale;
      if (r <= 0) continue;
      for (var i = 0; i < 3; i++) {
        final a = m.seed * 6.28 + i * 2.1;
        final off = Offset(cos(a), sin(a)) * r * .45;
        lp.color = i == 0 ? dark : (i == 1 ? leafBase : light);
        c.drawCircle(m.pos + off + Offset(0, -i * r * .12), r * (i == 2 ? .45 : 1 - i * .15), lp);
      }
    }

    for (final l in leaves) {
      final r = unit * .26 * pow(.86, l.depth) * l.scale * leafScale;
      for (var i = 0; i < 3; i++) {
        final h = _frac(l.seed * 17.31 + i * .37 + l.depth * .11);
        if (h < wilt * .85) continue; // лист опал
        final a = l.seed * 6.28 + i * 2.1;
        final off = Offset(cos(a), sin(a)) * r * .55 + Offset(0, wilt * r * .5);
        lp.color = (i == 0 ? dark : (i == 1 ? leafBase : light)).withValues(alpha: l.alpha);
        c.drawCircle(l.pos + off, r * (i == 2 ? .75 : 1), lp);
      }
    }

    // Цветение (уровни ~65–115), потом плоды, в золоте — светящиеся фонарики.
    final blossom = _bump(g, .32, .58);
    final fruit = _smooth((g - .56) / .1) * (1 - wilt);
    final fp = Paint();
    for (final f in fruitSpots) {
      final r = unit * .075 * f.scale;
      final p = f.pos + Offset(cos(f.seed * 9) * r * 2, sin(f.seed * 7) * r * 2 + r * (1 + gld * 1.5));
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
        if (gld > 0) {
          // Фонарик на нити.
          c.drawLine(f.pos, p, Paint()..color = const Color(0xFFFFF1A8).withValues(alpha: .6 * gld)..strokeWidth = 1);
          c.drawCircle(p, r * 2.4 * (.9 + .1 * sin(t * 2 + f.seed * 10)), Paint()..color = fc.withValues(alpha: .3 * gld * fruit));
        }
        c.drawCircle(p, r * fruit, Paint()..color = fc.withValues(alpha: fruit));
        c.drawCircle(p + Offset(-r * .3, -r * .3), r * .35 * fruit, Paint()..color = Colors.white.withValues(alpha: .6 * fruit));
      }
    }

    // Искры вокруг золотого дерева.
    if (gld > 0) {
      final sp = Paint();
      for (var i = 0; i < 30; i++) {
        final a = i * 2.39996 + t * .15;
        final rad = unit * (1.3 + _frac(i * .618) * 2.0);
        final p = canopy + Offset(cos(a) * rad * 1.25, sin(a) * rad * .8);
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

  // ---------- волшебство ----------

  void _fireflies(Canvas c, Offset canopy, double unit, double mg) {
    final p = Paint();
    for (var i = 0; i < 26; i++) {
      final x = canopy.dx + sin(t * .3 + i * 1.3) * unit * 2.4 + cos(t * .9 + i) * unit * .15;
      final y = canopy.dy + cos(t * .25 + i * .7) * unit * 1.7 + sin(t * 1.1 + i) * unit * .1;
      final a = mg * (.3 + .7 * (.5 + .5 * sin(t * 2.2 + i * 2.4)));
      final r = 1.5 + _frac(i * .43) * 2;
      p.color = const Color(0xFFFFF59D).withValues(alpha: a * .35);
      c.drawCircle(Offset(x, y), r * 3, p);
      p.color = const Color(0xFFFFFDE7).withValues(alpha: a);
      c.drawCircle(Offset(x, y), r, p);
    }
  }

  /// Парящие островки листьев вокруг золотой кроны.
  void _islands(Canvas c, Offset canopy, double unit, double gld) {
    final a = _smooth((gld - .2) / .6);
    if (a <= 0) return;
    for (var i = 0; i < 6; i++) {
      final ang = t * .08 + i * 1.047;
      final p = canopy + Offset(cos(ang) * unit * 2.6, sin(ang) * unit * 1.1 + sin(t * .6 + i) * unit * .12);
      final r = unit * (.14 + _frac(i * .37) * .08) * a;
      c.drawPath(Path()..moveTo(p.dx - r, p.dy + r * .2)..lineTo(p.dx, p.dy + r * 1.3)..lineTo(p.dx + r, p.dy + r * .2)..close(), Paint()..color = const Color(0xFF8B5A2B).withValues(alpha: a));
      for (var k = 0; k < 4; k++) {
        final o = Offset((k - 1.5) * r * .6, -r * .2 * (k == 1 || k == 2 ? 1.6 : 1));
        c.drawCircle(p + o, r * .7, Paint()..color = Color.lerp(_leafGold, Colors.white, k * .12)!.withValues(alpha: a));
      }
      final tw = .5 + .5 * sin(t * 3 + i);
      c.drawPath(_star(p + Offset(0, -r * 1.3), r * .5 * tw), Paint()..color = Colors.white.withValues(alpha: a * tw));
    }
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
