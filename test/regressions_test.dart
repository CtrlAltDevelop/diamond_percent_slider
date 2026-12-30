import 'package:diamond_percent_slider/diamond_percent_slider.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  testWidgets('arrow keys move a snapToNodes slider off its node', (
    tester,
  ) async {
    final List<int> seen = <int>[];
    await tester.pumpWidget(
      host(
        Held(
          seen,
          initial: 25,
          (v, set) => DiamondPercentSlider(
            value: v,
            snapToNodes: true,
            autofocus: true,
            onChanged: set,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(seen, <int>[26]);
  });

  testWidgets('arrow keys move a snapToNodes range slider', (tester) async {
    final List<(int, int)> seen = <(int, int)>[];
    var range = (25, 75);
    await tester.pumpWidget(
      host(
        StatefulBuilder(
          builder: (context, setState) => DiamondRangeSlider(
            start: range.$1,
            end: range.$2,
            snapToNodes: true,
            onChanged: (s, e) {
              seen.add((s, e));
              setState(() => range = (s, e));
            },
          ),
        ),
      ),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(range, isNot((25, 75)));
    expect(seen, hasLength(1));
  });

  testWidgets('a double tap on the reset value stays quiet', (tester) async {
    var ends = 0;
    await tester.pumpWidget(
      host(
        DiamondPercentSlider(
          value: 50,
          resetValue: 50,
          onChanged: (_) {},
          onChangeEnd: (_) => ends++,
        ),
      ),
    );
    final Offset thumb = onTrack(tester, 0.5);
    await tester.tapAt(thumb);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(thumb);
    await tester.pumpAndSettle();
    // One per tap from the Slider itself, and none from a reset.
    expect(ends, 2);
  });

  testWidgets('PageUp does not leave the thumb leaning', (tester) async {
    await tester.pumpWidget(
      host(
        Held(
          <int>[],
          initial: 50,
          (v, set) => DiamondPercentSlider(
            value: v,
            pageStep: 10,
            autofocus: true,
            onChanged: set,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.pageUp);
    await tester.pumpAndSettle();
    final thumb = themeOf(tester).thumbShape! as DiamondSliderThumbShape;
    expect(thumb.angle, 0);
  });

  testWidgets('PageUp never lowers a value above softMax', (tester) async {
    final List<int> seen = <int>[];
    await tester.pumpWidget(
      host(
        Held(
          seen,
          initial: 90,
          (v, set) => DiamondPercentSlider(
            value: v,
            softMax: 50,
            pageStep: 10,
            autofocus: true,
            onChanged: set,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.pageUp);
    await tester.pump();
    expect(seen, isEmpty);
  });

  testWidgets('onChangeStart reports the value above softMax as shown', (
    tester,
  ) async {
    int? started;
    await tester.pumpWidget(
      host(
        DiamondPercentSlider(
          value: 90,
          softMax: 50,
          onChangeStart: (v) => started = v,
          onChanged: (_) {},
        ),
      ),
    );
    await drag(tester, onTrack(tester, 0.9), onTrack(tester, 0.2));
    expect(started, 90);
  });

  testWidgets('the tilt releases the animations it replaces', (tester) async {
    var live = 0;
    void count(ObjectEvent event) {
      if (event is ObjectCreated && event.className == 'CurvedAnimation') {
        if (identical(event.object.runtimeType, CurvedAnimation)) live++;
      }
      if (event is ObjectDisposed && event.object is CurvedAnimation) live--;
    }

    Widget build() => host(
      Held(
        <int>[],
        initial: 50,
        (v, set) => DiamondPercentSlider(value: v, onChanged: set),
      ),
    );
    await tester.pumpWidget(build());
    FlutterMemoryAllocations.instance.addListener(count);
    addTearDown(() => FlutterMemoryAllocations.instance.removeListener(count));
    final TestGesture gesture = await tester.startGesture(onTrack(tester, 0.5));
    for (var i = 0; i < 20; i++) {
      await gesture.moveTo(onTrack(tester, i.isEven ? 0.8 : 0.2));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await tester.pumpAndSettle();
    expect(live, lessThanOrEqualTo(1));
  });

  testWidgets('the bubble stays on screen at the edge', (tester) async {
    await tester.pumpWidget(
      const Align(
        alignment: Alignment.topLeft,
        child: SizedBox(width: 200, height: 100),
      ),
    );
    final canvas = TestRecordingCanvas();
    final painter = TextPainter(
      text: const TextSpan(text: 'a long label'),
      textDirection: TextDirection.ltr,
    );
    addTearDown(painter.dispose);
    for (final double x in <double>[0, 200]) {
      const DiamondSliderValueIndicatorShape(color: Color(0xFF000000)).paint(
        TestRecordingPaintingContext(canvas),
        Offset(x, 80),
        activationAnimation: const AlwaysStoppedAnimation<double>(1),
        enableAnimation: const AlwaysStoppedAnimation<double>(1),
        isDiscrete: true,
        labelPainter: painter,
        parentBox: tester.renderObject<RenderBox>(find.byType(SizedBox)),
        sliderTheme: const SliderThemeData(),
        textDirection: TextDirection.ltr,
        value: 0,
        textScaleFactor: 1,
        sizeWithOverflow: const Size(200, 100),
      );
    }
    final List<RRect> bubbles = <RRect>[
      for (final i in canvas.invocations)
        if (i.invocation.memberName == #drawRRect)
          i.invocation.positionalArguments.first as RRect,
    ];
    expect(bubbles, hasLength(2));
    expect(bubbles.first.left, greaterThanOrEqualTo(0));
    expect(bubbles.last.right, lessThanOrEqualTo(200));
  });

  testWidgets('a form field never saves a value off the scale', (tester) async {
    final GlobalKey<FormState> form = GlobalKey<FormState>();
    int? saved;
    await tester.pumpWidget(
      host(
        Form(
          key: form,
          child: DiamondSliderFormField(
            min: 10,
            max: 20,
            initialValue: 500,
            onSaved: (v) => saved = v,
          ),
        ),
      ),
    );
    form.currentState!.save();
    expect(saved, 20);
  });

  testWidgets('equal themes compare equal', (tester) async {
    // ignore: prefer_const_constructors
    final a = DiamondSliderTheme(thumbSize: 16);
    // ignore: prefer_const_constructors
    final b = DiamondSliderTheme(thumbSize: 16);
    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(a, isNot(a.copyWith(thumbSize: 17)));
  });
}
