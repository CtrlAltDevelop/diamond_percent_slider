import 'dart:ui' as ui;

import 'package:diamond_percent_slider/diamond_percent_slider.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const Key _capture = Key('capture');

Future<ui.Color> _pixelAt(WidgetTester tester, Offset at) async {
  final RenderRepaintBoundary boundary =
      tester.renderObject(find.byKey(_capture)) as RenderRepaintBoundary;
  final ui.Color? color = await tester.runAsync(() async {
    final ui.Image image = await boundary.toImage();
    final data = (await image.toByteData())!;
    final int i = (at.dy.round() * image.width + at.dx.round()) * 4;
    return ui.Color.fromARGB(
      255,
      data.getUint8(i),
      data.getUint8(i + 1),
      data.getUint8(i + 2),
    );
  });
  return color!;
}

Widget _host(DiamondPercentSlider slider) => MaterialApp(
  home: Scaffold(
    body: Center(
      child: RepaintBoundary(
        key: _capture,
        child: SizedBox(width: 400, child: slider),
      ),
    ),
  ),
);

void main() {
  group('activeGradient', () {
    testWidgets('colours the filled track along the gradient', (tester) async {
      await tester.pumpWidget(
        _host(
          DiamondPercentSlider(
            value: 100,
            nodes: 2,
            activeGradient: const LinearGradient(
              colors: <Color>[Color(0xFFFF0000), Color(0xFF0000FF)],
            ),
            onChanged: (_) {},
          ),
        ),
      );
      final Rect box = tester.getRect(find.byKey(_capture));
      final double y = tester.getCenter(find.byType(Slider)).dy - box.top;
      final ui.Color near = await _pixelAt(tester, Offset(400 * 0.15, y));
      final ui.Color far = await _pixelAt(tester, Offset(400 * 0.85, y));
      expect(near.r, greaterThan(near.b));
      expect(far.b, greaterThan(far.r));
    });

    testWidgets('leaves the track a flat colour without one', (tester) async {
      await tester.pumpWidget(
        _host(
          DiamondPercentSlider(
            value: 100,
            nodes: 2,
            activeColor: const Color(0xFF00AA00),
            onChanged: (_) {},
          ),
        ),
      );
      final Rect box = tester.getRect(find.byKey(_capture));
      final double y = tester.getCenter(find.byType(Slider)).dy - box.top;
      final ui.Color a = await _pixelAt(tester, Offset(400 * 0.15, y));
      final ui.Color b = await _pixelAt(tester, Offset(400 * 0.85, y));
      expect(a, b);
    });
  });
}
