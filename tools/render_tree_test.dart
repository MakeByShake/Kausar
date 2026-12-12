// Рендер дерева по уровням в PNG. Запуск:
//   flutter test tools/render_tree_test.dart
// Кадры: docs/tree-preview/level_000.png … level_200.png (а также wilt_*.png).
// Это не тест приложения, а инструмент: flutter test даёт готовый движок рисования.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kausar/logic/tree_rules.dart';
import 'package:kausar/widgets/tree_painter.dart';

Future<void> _render(String path, double growth, double wilt) async {
  const size = Size(360, 480);
  final rec = ui.PictureRecorder();
  final c = Canvas(rec);
  // Небо как в приложении: утро → день → сумерки → золотая ночь.
  const tops = [Color(0xFF8FD9F4), Color(0xFF3FA9EE), Color(0xFF1E2A6E), Color(0xFF150F3A)];
  const bottoms = [Color(0xFFE2F7FF), Color(0xFFBDEBFF), Color(0xFFB07BD8), Color(0xFFF2A14E)];
  final pos = (growth * 3).clamp(0.0, 2.999);
  final i = pos.floor();
  final top = Color.lerp(tops[i], tops[i + 1], pos - i)!;
  final bottom = Color.lerp(bottoms[i], bottoms[i + 1], pos - i)!;
  c.drawRect(Offset.zero & size, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [top, bottom]).createShader(Offset.zero & size));
  final hh = 120 * (1 - .55 * growth);
  c.drawOval(Rect.fromLTWH(-80, size.height - hh * .6, size.width + 160, hh * 1.6), Paint()..color = Color.lerp(const Color(0xFF5BC25A), const Color(0xFF7A5E22), growth)!);
  TreePainter(growth: growth, wilt: wilt, t: 1.3).paint(c, size);
  final img = await rec.endRecording().toImage(size.width.toInt(), size.height.toInt());
  final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
}

void main() {
  test('рендер уровней дерева', () async {
    final dir = Directory('docs/tree-preview')..createSync(recursive: true);
    for (var lvl = 0; lvl <= TreeRules.maxLevel; lvl++) {
      await _render('${dir.path}/level_${lvl.toString().padLeft(3, '0')}.png', lvl / TreeRules.maxLevel, 0);
    }
    for (final w in [.33, .66, 1.0]) {
      await _render('${dir.path}/wilt_${(w * 100).round()}.png', .6, w);
    }
    expect(dir.listSync().length, greaterThan(200));
  }, timeout: const Timeout(Duration(minutes: 5)));
}
