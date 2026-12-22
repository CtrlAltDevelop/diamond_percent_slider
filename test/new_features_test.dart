import 'package:diamond_percent_slider/diamond_percent_slider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget host(Widget child, {TextDirection direction = TextDirection.ltr}) =>
    MaterialApp(
      home: Directionality(
        textDirection: direction,
        child: Scaffold(
          body: Center(child: SizedBox(width: 400, child: child)),
        ),
      ),
    );

/// A slider that holds its own value, so drags accumulate.
class Held extends StatefulWidget {
  const Held(this.seen, this.build, {this.initial = 0, super.key});

  final int initial;
  final List<int> seen;
  final Widget Function(int value, ValueChanged<int> onChanged) build;

  @override
  State<Held> createState() => _HeldState();
}

class _HeldState extends State<Held> {
  late int value = widget.initial;

  @override
  Widget build(BuildContext context) => widget.build(value, (v) {
    widget.seen.add(v);
    setState(() => value = v);
  });
}

SliderThemeData themeOf(WidgetTester tester) =>
    tester.widget<SliderTheme>(find.byType(SliderTheme)).data;

DiamondSliderTrackShape trackOf(WidgetTester tester) =>
    themeOf(tester).trackShape! as DiamondSliderTrackShape;

/// Where [share] of the track sits on screen, left to right.
Offset onTrack(WidgetTester tester, double share) {
  final Rect r = tester.getRect(find.byType(Slider));
  return Offset(r.left + 14 + (r.width - 28) * share, r.center.dy);
}

Future<void> drag(WidgetTester tester, Offset from, Offset to) async {
  final TestGesture g = await tester.startGesture(from);
  await g.moveTo(Offset.lerp(from, to, 0.5)!);
  await g.moveTo(to);
  await g.up();
  await tester.pumpAndSettle();
}

void main() {
  group('range slider', () {
    testWidgets('labels its nodes', (tester) async {
      await tester.pumpWidget(
        host(
          DiamondRangeSlider(
            start: 25,
            end: 75,
            showLabels: true,
            onChanged: (_, _) {},
          ),
        ),
      );
      expect(find.text('50%'), findsOneWidget);
      expect(
        tester.getCenter(find.text('50%')).dx,
        closeTo(tester.getCenter(find.byType(RangeSlider)).dx, 0.5),
      );
      await tester.pumpWidget(
        host(
          DiamondRangeSlider(
            start: 25,
            end: 75,
            showLabels: true,
            showEndLabelsOnly: true,
            onChanged: (_, _) {},
          ),
        ),
      );
      expect(find.text('50%'), findsNothing);
      expect(find.text('100%'), findsOneWidget);
    });

    testWidgets('takes its own colours and gradient', (tester) async {
      await tester.pumpWidget(
        host(
          DiamondRangeSlider(
            start: 25,
            end: 75,
            activeColor: Colors.red,
            inactiveColor: Colors.green,
            indicatorColor: Colors.blue,
            activeGradient: const LinearGradient(
              colors: <Color>[Colors.red, Colors.blue],
            ),
            onChanged: (_, _) {},
          ),
        ),
      );
      final SliderThemeData data = themeOf(tester);
      expect(data.activeTrackColor, Colors.red);
      expect(data.inactiveTrackColor, Colors.green);
      expect(data.valueIndicatorColor, Colors.blue);
      expect(tester.takeException(), isNull);
    });

    Future<(int, int)> dragged(
      WidgetTester tester, {
      required double from,
      required double to,
      int minGap = 0,
      int? maxGap,
    }) async {
      var range = (20, 60);
      (int, int)? ended;
      await tester.pumpWidget(
        host(
          StatefulBuilder(
            builder: (context, setState) => DiamondRangeSlider(
              start: range.$1,
              end: range.$2,
              minGap: minGap,
              maxGap: maxGap,
              enableFeedback: false,
              onChanged: (s, e) => setState(() => range = (s, e)),
              onChangeEnd: (s, e) => ended = (s, e),
            ),
          ),
        ),
      );
      final Rect r = tester.getRect(find.byType(RangeSlider));
      Offset at(double share) =>
          Offset(r.left + 14 + (r.width - 28) * share, r.center.dy);
      await drag(tester, at(from), at(to));
      expect(ended, range);
      return range;
    }

    testWidgets('stops a thumb at the minimum gap', (tester) async {
      expect(await dragged(tester, from: 0.2, to: 0.9, minGap: 10), (50, 60));
    });

    testWidgets('stops the upper thumb at the minimum gap', (tester) async {
      expect(await dragged(tester, from: 0.6, to: 0, minGap: 10), (20, 30));
    });

    testWidgets('stops a thumb at the maximum gap', (tester) async {
      expect(await dragged(tester, from: 0.6, to: 1, maxGap: 50), (20, 70));
    });
  });

  group('vertical', () {
    Widget vertical(List<int> seen, {bool labels = false}) => host(
      SizedBox(
        height: 300,
        child: Held(
          seen,
          (value, onChanged) => DiamondPercentSlider(
            value: value,
            axis: Axis.vertical,
            showLabels: labels,
            onChanged: onChanged,
          ),
        ),
      ),
      direction: TextDirection.rtl,
    );

    testWidgets('rises as the thumb is dragged up', (tester) async {
      final List<int> seen = <int>[];
      await tester.pumpWidget(vertical(seen));
      final Rect r = tester.getRect(find.byType(RotatedBox));
      expect(r.height, 300);
      await drag(tester, r.center, Offset(r.center.dx, r.top + 1));
      expect(seen.last, 100);
    });

    testWidgets('labels run beside the track, min at the bottom', (
      tester,
    ) async {
      await tester.pumpWidget(vertical(<int>[], labels: true));
      final Rect r = tester.getRect(find.byType(RotatedBox));
      expect(tester.getCenter(find.text('0%')).dy, closeTo(r.bottom - 14, 0.5));
      expect(tester.getCenter(find.text('100%')).dy, closeTo(r.top + 14, 0.5));
      expect(tester.getCenter(find.text('50%')).dy, closeTo(r.center.dy, 0.5));
    });
  });

  group('tapLabelsToJump', () {
    for (final TextDirection direction in TextDirection.values) {
      testWidgets('jumps to the tapped label ($direction)', (tester) async {
        final List<int> seen = <int>[];
        final List<int> ended = <int>[];
        await tester.pumpWidget(
          host(
            Held(
              seen,
              (value, onChanged) => DiamondPercentSlider(
                value: value,
                showLabels: true,
                tapLabelsToJump: true,
                onChanged: onChanged,
                onChangeEnd: ended.add,
              ),
            ),
            direction: direction,
          ),
        );
        await tester.tap(find.text('75%'));
        await tester.pumpAndSettle();
        expect(seen, <int>[75]);
        expect(ended, <int>[75]);
      });
    }

    testWidgets('is off by default', (tester) async {
      final List<int> seen = <int>[];
      await tester.pumpWidget(
        host(
          DiamondPercentSlider(value: 0, showLabels: true, onChanged: seen.add),
        ),
      );
      await tester.tap(find.text('75%'), warnIfMissed: false);
      expect(seen, isEmpty);
    });
  });

  group('resetValue', () {
    Future<List<int>> tapTwice(
      WidgetTester tester, {
      required double share,
      Duration between = const Duration(milliseconds: 60),
    }) async {
      final List<int> seen = <int>[];
      await tester.pumpWidget(
        host(
          Held(
            initial: 50,
            seen,
            (value, onChanged) => DiamondPercentSlider(
              value: value,
              resetValue: 10,
              onChanged: onChanged,
            ),
          ),
        ),
      );
      await tester.tapAt(onTrack(tester, share));
      await tester.pump(between);
      await tester.tapAt(onTrack(tester, share));
      await tester.pumpAndSettle();
      return seen;
    }

    testWidgets('a double tap on the thumb resets', (tester) async {
      expect((await tapTwice(tester, share: 0.5)).last, 10);
    });

    testWidgets('a double tap elsewhere does not', (tester) async {
      expect((await tapTwice(tester, share: 0.9)).last, 90);
    });

    testWidgets('two slow taps do not', (tester) async {
      final List<int> seen = await tapTwice(
        tester,
        share: 0.5,
        between: const Duration(seconds: 1),
      );
      expect(seen, isNot(contains(10)));
    });
  });

  group('fillOrigin', () {
    testWidgets('is handed to the track as a share of it', (tester) async {
      await tester.pumpWidget(
        host(
          DiamondPercentSlider(
            value: 20,
            min: -50,
            max: 50,
            fillOrigin: 0,
            onChanged: (_) {},
          ),
        ),
      );
      expect(trackOf(tester).origin, 0.5);
    });

    testWidgets('fills only between the origin and the thumb', (tester) async {
      await tester.pumpWidget(
        host(
          DiamondPercentSlider(
            value: 0,
            min: -50,
            max: 50,
            fillOrigin: 0,
            activeColor: const Color(0xFFFF0000),
            onChanged: (_) {},
          ),
        ),
      );
      // Only the centre node is reached: no line run is filled.
      expect(
        find.byType(Slider),
        isNot(paints..line(color: const Color(0xFFFF0000))),
      );
    });
  });

  group('softMax', () {
    testWidgets('holds drags at the last step within it', (tester) async {
      final List<int> seen = <int>[];
      await tester.pumpWidget(
        host(
          Held(
            seen,
            (value, onChanged) => DiamondPercentSlider(
              value: value,
              step: 10,
              softMax: 75,
              onChanged: onChanged,
            ),
          ),
        ),
      );
      await drag(tester, onTrack(tester, 0), onTrack(tester, 1));
      expect(seen.last, 70);
      expect(seen.every((v) => v <= 70), isTrue);
    });

    testWidgets('holds the controller too', (tester) async {
      final DiamondSliderController controller = DiamondSliderController();
      final List<int> seen = <int>[];
      await tester.pumpWidget(
        host(
          Held(
            seen,
            (value, onChanged) => DiamondPercentSlider(
              value: value,
              softMax: 40,
              controller: controller,
              onChanged: onChanged,
            ),
          ),
        ),
      );
      controller.animateTo(100);
      await tester.pumpAndSettle();
      expect(seen.last, 40);
    });
  });

  group('nodeValues', () {
    Widget custom(TextDirection direction) => host(
      DiamondPercentSlider(
        value: 1,
        min: 1,
        max: 101,
        showLabels: true,
        nodeValues: const <int>[1, 11, 26, 101],
        onChanged: (_) {},
      ),
      direction: direction,
    );

    testWidgets('places each node and label at its value', (tester) async {
      await tester.pumpWidget(custom(TextDirection.ltr));
      expect(trackOf(tester).nodes, 4);
      expect(trackOf(tester).positions, <double>[0, 0.1, 0.25, 1]);
      expect(
        tester.getCenter(find.text('26%')).dx,
        closeTo(onTrack(tester, 0.25).dx, 0.5),
      );
    });

    testWidgets('keeps the values mirrored under right-to-left', (
      tester,
    ) async {
      await tester.pumpWidget(custom(TextDirection.rtl));
      expect(
        tester.getCenter(find.text('1%')).dx,
        greaterThan(tester.getCenter(find.text('26%')).dx),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('refuses values that do not span the scale', (tester) async {
      await tester.pumpWidget(
        host(
          DiamondPercentSlider(
            value: 0,
            nodeValues: const <int>[0, 50],
            onChanged: (_) {},
          ),
        ),
      );
      expect(tester.takeException(), isAssertionError);
    });
  });

  group('DiamondSliderFormField', () {
    testWidgets('validates, saves and resets', (tester) async {
      final GlobalKey<FormState> form = GlobalKey<FormState>();
      final List<int> changes = <int>[];
      int? saved;
      await tester.pumpWidget(
        host(
          Form(
            key: form,
            child: DiamondSliderFormField(
              initialValue: 20,
              validator: (v) => v! > 50 ? 'Too high' : null,
              onSaved: (v) => saved = v,
              onChanged: changes.add,
            ),
          ),
        ),
      );
      await drag(tester, onTrack(tester, 0.2), onTrack(tester, 1));
      expect(changes.last, 100);
      expect(form.currentState!.validate(), isFalse);
      await tester.pump();
      expect(find.text('Too high'), findsOneWidget);

      form.currentState!.reset();
      await tester.pump();
      expect(form.currentState!.validate(), isTrue);
      form.currentState!.save();
      expect(saved, 20);
    });

    testWidgets('can be disabled', (tester) async {
      await tester.pumpWidget(host(DiamondSliderFormField(enabled: false)));
      expect(tester.widget<Slider>(find.byType(Slider)).onChanged, isNull);
    });
  });
}
