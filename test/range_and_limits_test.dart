import 'package:diamond_percent_slider/diamond_percent_slider.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

List<Object?> haptics(WidgetTester tester) {
  final List<Object?> calls = <Object?>[];
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'HapticFeedback.vibrate') calls.add(call.arguments);
    return null;
  });
  addTearDown(
    () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
  );
  return calls;
}

/// Where [share] of the range slider's track sits on screen.
Offset onRange(WidgetTester tester, double share) {
  final Rect r = tester.getRect(find.byType(RangeSlider));
  return Offset(r.left + 14 + (r.width - 28) * share, r.center.dy);
}

/// Whether anything [finder] paints is a path of [color].
PaintPattern paintsPathOf(Color color) => paints
  ..something(
    (method, args) => method == #drawPath && (args[1] as Paint).color == color,
  );

Widget held(
  List<int> seen,
  int initial,
  Widget Function(int, ValueChanged<int>) build, {
  TextDirection direction = TextDirection.ltr,
}) => host(Held(seen, initial: initial, build), direction: direction);

/// A range slider that holds its own range, starting at [initial].
Widget heldRange(
  (int, int) initial,
  List<(int, int)> seen,
  Widget Function((int, int), DiamondRangeChanged) build,
) {
  var range = initial;
  return host(
    StatefulBuilder(
      builder: (context, setState) => build(range, (s, e) {
        seen.add((s, e));
        setState(() => range = (s, e));
      }),
    ),
  );
}

Future<void> wheel(WidgetTester tester, Offset delta) async {
  final TestPointer pointer = TestPointer(1, PointerDeviceKind.mouse);
  pointer.hover(tester.getCenter(find.byType(Slider)));
  await tester.sendEventToBinding(pointer.scroll(delta));
  await tester.pump();
}

void main() {
  testWidgets('softMin stops a drag on the first step inside it', (
    tester,
  ) async {
    final List<int> seen = <int>[];
    await tester.pumpWidget(
      held(
        seen,
        50,
        (v, set) => DiamondPercentSlider(
          value: v,
          step: 10,
          softMin: 15,
          onChanged: set,
        ),
      ),
    );
    await drag(tester, onTrack(tester, 0.5), onTrack(tester, 0));
    expect(seen.last, 20);
  });

  testWidgets('secondaryValue is painted on the track, and clamped', (
    tester,
  ) async {
    Widget build({required bool enabled}) => host(
      DiamondPercentSlider(
        value: 20,
        secondaryValue: 500,
        secondaryColor: const Color(0xFFFF0000),
        enabled: enabled,
        onChanged: (_) {},
      ),
    );
    await tester.pumpWidget(build(enabled: true));
    expect(tester.widget<Slider>(find.byType(Slider)).secondaryTrackValue, 100);
    expect(find.byType(Slider), paintsPathOf(const Color(0xFFFF0000)));
    await tester.pumpWidget(build(enabled: false));
    expect(find.byType(Slider), isNot(paintsPathOf(const Color(0xFFFF0000))));
  });

  testWidgets('activeColorBuilder follows the value', (tester) async {
    await tester.pumpWidget(
      held(
        <int>[],
        10,
        (v, set) => DiamondPercentSlider(
          value: v,
          activeColorBuilder: (v) =>
              v > 50 ? const Color(0xFFFF0000) : const Color(0xFF00FF00),
          onChanged: set,
        ),
      ),
    );
    expect(trackOf(tester).activeColor, const Color(0xFF00FF00));
    await drag(tester, onTrack(tester, 0.1), onTrack(tester, 0.9));
    expect(trackOf(tester).activeColor, const Color(0xFFFF0000));
    expect(thumbOf(tester).borderColor, const Color(0xFFFF0000));
  });

  testWidgets('Home and End move to the reachable ends', (tester) async {
    final List<int> seen = <int>[];
    await tester.pumpWidget(
      held(
        seen,
        50,
        (v, set) => DiamondPercentSlider(
          value: v,
          softMax: 80,
          homeEndKeys: true,
          autofocus: true,
          onChanged: set,
        ),
      ),
    );
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.end);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.home);
    await tester.pump();
    expect(seen, <int>[80, 0]);
  });

  group('scroll wheel', () {
    Widget build(List<int> seen, {TextDirection? direction, int at = 50}) =>
        held(
          seen,
          at,
          (v, set) => DiamondPercentSlider(
            value: v,
            step: 5,
            enableScrollWheel: true,
            onChanged: set,
          ),
          direction: direction ?? TextDirection.ltr,
        );

    testWidgets('moves a step a notch', (tester) async {
      final List<int> seen = <int>[];
      await tester.pumpWidget(build(seen));
      await wheel(tester, const Offset(0, -20));
      await wheel(tester, const Offset(0, 20));
      await wheel(tester, const Offset(20, 0));
      expect(seen, <int>[55, 50, 55]);
    });

    testWidgets('mirrors sideways scrolling under RTL', (tester) async {
      final List<int> seen = <int>[];
      await tester.pumpWidget(build(seen, direction: TextDirection.rtl));
      await wheel(tester, const Offset(20, 0));
      expect(seen, <int>[45]);
    });

    testWidgets('is left to the list behind at a limit', (tester) async {
      final ScrollController scroll = ScrollController(
        initialScrollOffset: 100,
      );
      addTearDown(scroll.dispose);
      await tester.pumpWidget(
        host(
          ListView(
            controller: scroll,
            children: <Widget>[
              const SizedBox(height: 120),
              DiamondPercentSlider(
                value: 100,
                enableScrollWheel: true,
                onChanged: (_) {},
              ),
              const SizedBox(height: 2000),
            ],
          ),
        ),
      );
      await wheel(tester, const Offset(0, -20));
      expect(scroll.offset, 80);
    });
  });

  group('range slider', () {
    testWidgets('runs vertically, min at the bottom, with labels', (
      tester,
    ) async {
      final List<(int, int)> seen = <(int, int)>[];
      await tester.pumpWidget(
        heldRange(
          (25, 75),
          seen,
          (r, set) => SizedBox(
            height: 300,
            child: DiamondRangeSlider(
              start: r.$1,
              end: r.$2,
              axis: Axis.vertical,
              showLabels: true,
              showValueIndicator: ShowValueIndicator.alwaysVisible,
              onChanged: set,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        tester.getCenter(find.text('0%')).dy,
        greaterThan(tester.getCenter(find.text('100%')).dy),
      );
      final Rect r = tester.getRect(find.byType(RangeSlider));
      final Offset top = Offset(r.center.dx, r.top + 14 + (r.height - 28) / 4);
      await drag(tester, top, Offset(top.dx, r.top));
      expect(seen.last, (25, 100));
    });

    testWidgets('snapToNodes settles both thumbs on release', (tester) async {
      final List<(int, int)> seen = <(int, int)>[];
      (int, int)? ended;
      await tester.pumpWidget(
        heldRange(
          (25, 75),
          seen,
          (r, set) => DiamondRangeSlider(
            start: r.$1,
            end: r.$2,
            snapToNodes: true,
            onChanged: set,
            onChangeEnd: (s, e) => ended = (s, e),
          ),
        ),
      );
      await drag(tester, onRange(tester, 0.75), onRange(tester, 0.9));
      expect(seen.last, (25, 100));
      expect(ended, (25, 100));
    });

    testWidgets('snapToNodes leaves a range that maxGap would break', (
      tester,
    ) async {
      final List<(int, int)> seen = <(int, int)>[];
      await tester.pumpWidget(
        heldRange(
          (25, 40),
          seen,
          (r, set) => DiamondRangeSlider(
            start: r.$1,
            end: r.$2,
            maxGap: 20,
            snapToNodes: true,
            onChanged: set,
          ),
        ),
      );
      await drag(tester, onRange(tester, 0.4), onRange(tester, 0.44));
      expect(seen.last, (25, 44));
    });

    testWidgets('nodeFeedback is stronger on a node', (tester) async {
      final List<Object?> calls = haptics(tester);
      await tester.pumpWidget(
        heldRange(
          (10, 30),
          <(int, int)>[],
          (r, set) => DiamondRangeSlider(
            start: r.$1,
            end: r.$2,
            nodeFeedback: true,
            onChanged: set,
          ),
        ),
      );
      await drag(tester, onRange(tester, 0.3), onRange(tester, 0.5));
      expect(calls.last, 'HapticFeedbackType.mediumImpact');
    });

    testWidgets('nodeValues places nodes and labels unevenly', (tester) async {
      await tester.pumpWidget(
        host(
          DiamondRangeSlider(
            start: 5,
            end: 25,
            nodeValues: const <int>[0, 5, 25, 100],
            showLabels: true,
            onChanged: (_, _) {},
          ),
        ),
      );
      expect(
        tester.getCenter(find.text('25%')).dx,
        closeTo(onRange(tester, 0.25).dx, 0.5),
      );
    });

    testWidgets('nodeLabelBuilder builds the labels', (tester) async {
      await tester.pumpWidget(
        host(
          DiamondRangeSlider(
            start: 0,
            end: 50,
            nodes: 3,
            showLabels: true,
            nodeLabelBuilder: (context, i, v) => Text('node $i is $v'),
            onChanged: (_, _) {},
          ),
        ),
      );
      expect(find.text('node 1 is 50'), findsOneWidget);
    });

    testWidgets('onChangeStart reports the range a drag began on', (
      tester,
    ) async {
      (int, int)? started;
      await tester.pumpWidget(
        heldRange(
          (25, 75),
          <(int, int)>[],
          (r, set) => DiamondRangeSlider(
            start: r.$1,
            end: r.$2,
            onChanged: set,
            onChangeStart: (s, e) => started = (s, e),
          ),
        ),
      );
      await drag(tester, onRange(tester, 0.75), onRange(tester, 0.9));
      expect(started, (25, 75));
    });
  });

  group('range controller', () {
    Widget build(
      DiamondRangeSliderController controller,
      List<(int, int)> seen, {
      bool enabled = true,
    }) => heldRange(
      (0, 100),
      seen,
      (r, set) => DiamondRangeSlider(
        start: r.$1,
        end: r.$2,
        step: 5,
        minGap: 10,
        controller: controller,
        onChanged: enabled ? set : null,
      ),
    );

    testWidgets('glides to a target within the gap limits', (tester) async {
      final DiamondRangeSliderController controller =
          DiamondRangeSliderController();
      final List<(int, int)> seen = <(int, int)>[];
      await tester.pumpWidget(build(controller, seen));
      var done = false;
      controller.animateTo(52, 54).then((_) => done = true);
      await tester.pumpAndSettle();
      expect(done, isTrue);
      expect(seen.last, (50, 60));
      expect(seen.length, greaterThan(1));
      for (final (int s, int e) in seen) {
        expect(s % 5 + e % 5, 0);
        expect(e - s, greaterThanOrEqualTo(10));
      }
    });

    testWidgets('is stopped by a touch and still completes', (tester) async {
      final DiamondRangeSliderController controller =
          DiamondRangeSliderController();
      final List<(int, int)> seen = <(int, int)>[];
      await tester.pumpWidget(build(controller, seen));
      var done = false;
      controller
          .animateTo(40, 60, duration: const Duration(seconds: 1))
          .then((_) => done = true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final TestGesture g = await tester.startGesture(const Offset(5, 5));
      await g.up();
      final TestGesture touch = await tester.startGesture(
        tester.getTopLeft(find.byType(RangeSlider)) + const Offset(2, 2),
      );
      await touch.up();
      await tester.pumpAndSettle();
      expect(done, isTrue);
      expect(seen.last, isNot((40, 60)));
    });

    testWidgets('keeps a huge maxGap on the scale', (tester) async {
      final DiamondRangeSliderController controller =
          DiamondRangeSliderController();
      final List<(int, int)> seen = <(int, int)>[];
      await tester.pumpWidget(
        heldRange(
          (20, 40),
          seen,
          (r, set) => DiamondRangeSlider(
            start: r.$1,
            end: r.$2,
            maxGap: 1000,
            controller: controller,
            onChanged: set,
          ),
        ),
      );
      controller.animateTo(-500, 500);
      await tester.pumpAndSettle();
      expect(seen.last, (0, 100));
      expect(seen.every((r) => r.$1 >= 0 && r.$2 <= 100), isTrue);
    });

    testWidgets('is stopped by a key press', (tester) async {
      final DiamondRangeSliderController controller =
          DiamondRangeSliderController();
      final List<(int, int)> seen = <(int, int)>[];
      await tester.pumpWidget(build(controller, seen));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      var done = false;
      controller
          .animateTo(40, 60, duration: const Duration(seconds: 1))
          .then((_) => done = true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(done, isTrue);
      expect(seen.last, isNot((40, 60)));
    });

    testWidgets('does nothing when disabled, and detaches', (tester) async {
      final DiamondRangeSliderController controller =
          DiamondRangeSliderController();
      final List<(int, int)> seen = <(int, int)>[];
      await tester.pumpWidget(build(controller, seen, enabled: false));
      await controller.animateTo(40, 60);
      expect(seen, isEmpty);
      await tester.pumpWidget(const SizedBox());
      expect(controller.isAttached, isFalse);
      expect(() => controller.animateTo(1, 2), throwsStateError);
    });
  });

  testWidgets('range form field validates, saves and resets', (tester) async {
    final GlobalKey<FormState> form = GlobalKey<FormState>();
    (int, int)? saved;
    await tester.pumpWidget(
      host(
        Form(
          key: form,
          child: DiamondRangeSliderFormField(
            initialStart: 20,
            initialEnd: 60,
            validator: (r) => r!.$2 > 80 ? 'Too high' : null,
            onSaved: (r) => saved = r,
          ),
        ),
      ),
    );
    await drag(tester, onRange(tester, 0.6), onRange(tester, 0.9));
    expect(form.currentState!.validate(), isFalse);
    await tester.pump();
    expect(find.text('Too high'), findsOneWidget);
    form.currentState!.reset();
    await tester.pump();
    form.currentState!.save();
    expect(saved, (20, 60));
  });
}
