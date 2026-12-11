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
  const size = Size(360, 420);
  final rec = ui.PictureRecorder();
  final c = Canvas(rec);
  final bg = Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF8FD9F4), Color(0xFFE2F7FF)]).createShader(Offset.zero & size);
  c.drawRect(Offset.zero & size, bg);
  c.drawOval(Rect.fromLTWH(-80, size.height * .82, size.width + 160, 160), Paint()..color = const Color(0xFF5BC25A));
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
