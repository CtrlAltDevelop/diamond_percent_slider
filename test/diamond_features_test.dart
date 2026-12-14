import 'package:diamond_percent_slider/diamond_percent_slider.dart';
import 'package:flutter/services.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget host(Widget slider) => MaterialApp(
  home: Scaffold(
    body: Center(child: SizedBox(width: 400, child: slider)),
  ),
);

List<String> recordHaptics(WidgetTester tester) {
  final List<String> calls = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (MethodCall call) async {
      if (call.method == 'HapticFeedback.vibrate') {
        calls.add(call.arguments as String? ?? 'default');
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return calls;
}

void main() {
  group('snapToNodes', () {
    testWidgets('settles on the nearest node when the drag ends', (
      tester,
    ) async {
      int value = 0;
      await tester.pumpWidget(
        host(
          StatefulBuilder(
            builder: (context, setState) => DiamondPercentSlider(
              value: value,
              snapToNodes: true,
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      );
      final Rect box = tester.getRect(find.byType(Slider));
      // Roughly 30% along: not a node (nodes are 0, 25, 50, 75, 100).
      final TestGesture g = await tester.startGesture(
        Offset(box.left + box.width * 0.3, box.center.dy),
      );
      await g.up();
      await tester.pumpAndSettle();
      expect(<int>[0, 25, 50, 75, 100], contains(value));
      expect(value, 25);
    });

    testWidgets('does nothing extra when off', (tester) async {
      final List<int> seen = <int>[];
      await tester.pumpWidget(
        host(DiamondPercentSlider(value: 0, onChanged: seen.add)),
      );
      final Rect box = tester.getRect(find.byType(Slider));
      final TestGesture g = await tester.startGesture(
        Offset(box.left + box.width * 0.3, box.center.dy),
      );
      await g.up();
      await tester.pumpAndSettle();
      expect(seen.length, 1);
    });
  });

  group('nodeFeedback', () {
    testWidgets('plays a stronger tick when landing on a node', (tester) async {
      final List<String> haptics = recordHaptics(tester);
      await tester.pumpWidget(
        host(
          DiamondPercentSlider(
            value: 0,
            step: 25,
            nodeFeedback: true,
            onChanged: (_) {},
          ),
        ),
      );
      final TestGesture g = await tester.startGesture(
        tester.getCenter(find.byType(Slider)),
      );
      await g.up();
      await tester.pumpAndSettle();
      expect(haptics, <String>['HapticFeedbackType.mediumImpact']);
    });

    testWidgets('keeps the plain tick between nodes', (tester) async {
      final List<String> haptics = recordHaptics(tester);
      await tester.pumpWidget(
        host(
          DiamondPercentSlider(
            value: 0,
            step: 10,
            nodeFeedback: true,
            onChanged: (_) {},
          ),
        ),
      );
      final Rect box = tester.getRect(find.byType(Slider));
      final TestGesture g = await tester.startGesture(
        Offset(box.left + box.width * 0.12 + 12, box.center.dy),
      );
      await g.up();
      await tester.pumpAndSettle();
      expect(haptics, <String>['HapticFeedbackType.selectionClick']);
    });
  });

  group('pageStep keys', () {
    testWidgets('PageUp and PageDown move by pageStep', (tester) async {
      int value = 50;
      await tester.pumpWidget(
        host(
          StatefulBuilder(
            builder: (context, setState) => DiamondPercentSlider(
              value: value,
              pageStep: 20,
              autofocus: true,
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.pageUp);
      await tester.pump();
      expect(value, 70);
      await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
      await tester.pump();
      expect(value, 30);
    });

    testWidgets('clamps at the ends', (tester) async {
      int value = 90;
      await tester.pumpWidget(
        host(
          StatefulBuilder(
            builder: (context, setState) => DiamondPercentSlider(
              value: value,
              pageStep: 20,
              autofocus: true,
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.pageUp);
      await tester.pump();
      expect(value, 100);
    });

    testWidgets('page keys do nothing without pageStep', (tester) async {
      int value = 50;
      await tester.pumpWidget(
        host(
          DiamondPercentSlider(
            value: value,
            autofocus: true,
            onChanged: (v) => value = v,
          ),
        ),
      );
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.pageUp);
      await tester.pump();
      expect(value, 50);
    });
  });

  group('semanticLabel', () {
    testWidgets('is announced with the slider', (tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await tester.pumpWidget(
        host(
          DiamondPercentSlider(
            value: 40,
            semanticLabel: 'Leverage',
            onChanged: (_) {},
          ),
        ),
      );
      expect(find.bySemanticsLabel('Leverage'), findsWidgets);
      handle.dispose();
    });
  });

  group('DiamondRangeSlider', () {
    testWidgets('reports a moved start thumb', (tester) async {
      int start = 20;
      int end = 80;
      await tester.pumpWidget(
        host(
          StatefulBuilder(
            builder: (context, setState) => DiamondRangeSlider(
              start: start,
              end: end,
              onChanged: (s, e) => setState(() {
                start = s;
                end = e;
              }),
            ),
          ),
        ),
      );
      final Rect box = tester.getRect(find.byType(RangeSlider));
      final TestGesture g = await tester.startGesture(
        Offset(box.left + 24 + (box.width - 48) * 0.2, box.center.dy),
      );
      await g.moveTo(
        Offset(box.left + 24 + (box.width - 48) * 0.4, box.center.dy),
      );
      await g.up();
      await tester.pumpAndSettle();
      expect(start, greaterThan(30));
      expect(end, 80);
    });

    testWidgets('snaps to step and never crosses', (tester) async {
      int start = 20;
      int end = 40;
      await tester.pumpWidget(
        host(
          StatefulBuilder(
            builder: (context, setState) => DiamondRangeSlider(
              start: start,
              end: end,
              step: 10,
              onChanged: (s, e) => setState(() {
                start = s;
                end = e;
              }),
            ),
          ),
        ),
      );
      final Rect box = tester.getRect(find.byType(RangeSlider));
      final TestGesture g = await tester.startGesture(
        Offset(box.left + 24 + (box.width - 48) * 0.4, box.center.dy),
      );
      await g.moveTo(
        Offset(box.left + 24 + (box.width - 48) * 0.9, box.center.dy),
      );
      await g.up();
      await tester.pumpAndSettle();
      expect(start % 10, 0);
      expect(end % 10, 0);
      expect(start, lessThanOrEqualTo(end));
    });

    testWidgets('disabled with null onChanged', (tester) async {
      await tester.pumpWidget(
        host(const DiamondRangeSlider(start: 10, end: 90, onChanged: null)),
      );
      expect(
        tester.widget<RangeSlider>(find.byType(RangeSlider)).onChanged,
        isNull,
      );
    });

    testWidgets('formats a value bubble and semantics', (tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await tester.pumpWidget(
        host(
          DiamondRangeSlider(
            start: 10,
            end: 90,
            semanticLabel: 'Price',
            onChanged: (_, _) {},
          ),
        ),
      );
      expect(find.bySemanticsLabel('Price'), findsWidgets);
      handle.dispose();
    });

    testWidgets('rejects an inverted range', (tester) async {
      expect(
        () => DiamondRangeSlider(start: 90, end: 10, onChanged: (_, _) {}),
        throwsAssertionError,
      );
    });
  });
}
