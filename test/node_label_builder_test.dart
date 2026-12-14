import 'package:diamond_percent_slider/diamond_percent_slider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget host(Widget slider) => MaterialApp(
  home: Scaffold(
    body: Center(child: SizedBox(width: 400, child: slider)),
  ),
);

void main() {
  group('nodeLabelBuilder', () {
    testWidgets('builds a widget per node with its index and value', (
      tester,
    ) async {
      final List<(int, int)> seen = <(int, int)>[];
      await tester.pumpWidget(
        host(
          DiamondPercentSlider(
            value: 0,
            showLabels: true,
            onChanged: (_) {},
            nodeLabelBuilder: (context, index, value) {
              seen.add((index, value));
              return Icon(Icons.star, key: ValueKey<int>(index));
            },
          ),
        ),
      );
      expect(find.byType(Icon), findsNWidgets(5));
      expect(seen.toSet(), <(int, int)>{
        (0, 0),
        (1, 25),
        (2, 50),
        (3, 75),
        (4, 100),
      });
    });

    testWidgets('centres each widget under its node', (tester) async {
      await tester.pumpWidget(
        host(
          DiamondPercentSlider(
            value: 0,
            showLabels: true,
            onChanged: (_) {},
            nodeLabelBuilder: (context, index, value) =>
                SizedBox(key: ValueKey<int>(index), width: 20, height: 30),
          ),
        ),
      );
      final Rect slider = tester.getRect(find.byType(Slider));
      final Offset first = tester.getCenter(find.byKey(const ValueKey<int>(0)));
      final Offset mid = tester.getCenter(find.byKey(const ValueKey<int>(2)));
      expect(mid.dx, closeTo(slider.center.dx, 0.5));
      expect(first.dx, lessThan(mid.dx));
      // The row is as tall as the widgets it holds.
      expect(tester.getSize(find.byKey(const ValueKey<int>(2))).height, 30);
    });

    testWidgets('does nothing without showLabels', (tester) async {
      await tester.pumpWidget(
        host(
          DiamondPercentSlider(
            value: 0,
            onChanged: (_) {},
            nodeLabelBuilder: (c, i, v) => const Icon(Icons.star),
          ),
        ),
      );
      expect(find.byType(Icon), findsNothing);
    });

    testWidgets('respects showEndLabelsOnly', (tester) async {
      await tester.pumpWidget(
        host(
          DiamondPercentSlider(
            value: 0,
            showLabels: true,
            showEndLabelsOnly: true,
            onChanged: (_) {},
            nodeLabelBuilder: (c, i, v) => const Icon(Icons.star),
          ),
        ),
      );
      expect(find.byType(Icon), findsNWidgets(2));
    });
  });
}
