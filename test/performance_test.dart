import 'package:diamond_percent_slider/diamond_percent_slider.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget host(Widget child) => MaterialApp(
  home: Scaffold(
    body: Center(child: SizedBox(width: 400, child: child)),
  ),
);

void main() {
  testWidgets('an inline formatter that changes its output relabels', (
    tester,
  ) async {
    Widget build(String unit) => host(
      DiamondPercentSlider(
        value: 0,
        showLabels: true,
        labelFormatter: (v) => '$v$unit',
        onChanged: (_) {},
      ),
    );
    await tester.pumpWidget(build('x'));
    await tester.pumpWidget(build('y'));
    expect(find.text('50y'), findsOneWidget);
    expect(find.text('50x'), findsNothing);
  });

  testWidgets('cacheNodeLabels builds node widgets once across steps', (
    tester,
  ) async {
    var builds = 0;
    Widget label(BuildContext context, int index, int value) {
      builds++;
      return Text('$value');
    }

    Widget build(int value, {ThemeData? theme}) => MaterialApp(
      theme: theme,
      home: Scaffold(
        body: DiamondPercentSlider(
          value: value,
          showLabels: true,
          cacheNodeLabels: true,
          nodeLabelBuilder: label,
          onChanged: (_) {},
        ),
      ),
    );
    await tester.pumpWidget(build(0));
    await tester.pumpWidget(build(1));
    await tester.pumpWidget(build(2));
    expect(builds, 5);
  });

  testWidgets('a cached label still follows the theme it reads', (
    tester,
  ) async {
    Widget label(BuildContext context, int index, int value) =>
        Text('${Theme.of(context).brightness.name} $value');
    Widget build(Brightness brightness) => MaterialApp(
      theme: ThemeData(brightness: brightness),
      home: Scaffold(
        body: DiamondPercentSlider(
          value: 0,
          showLabels: true,
          cacheNodeLabels: true,
          nodeLabelBuilder: label,
          onChanged: (_) {},
        ),
      ),
    );
    await tester.pumpWidget(build(Brightness.light));
    await tester.pumpWidget(build(Brightness.dark));
    await tester.pumpAndSettle();
    expect(find.text('dark 50'), findsOneWidget);
  });

  testWidgets('tilting repaints the thumb without rebuilding the Slider', (
    tester,
  ) async {
    var value = 50;
    await tester.pumpWidget(
      host(
        StatefulBuilder(
          builder: (context, setState) => DiamondPercentSlider(
            value: value,
            onChanged: (v) => setState(() => value = v),
          ),
        ),
      ),
    );
    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(find.byType(Slider)),
    );
    await gesture.moveBy(const Offset(60, 0));
    await tester.pump();
    var rebuilds = 0;
    debugOnRebuildDirtyWidget = (element, _) {
      if (element.widget is Slider) rebuilds++;
    };
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    debugOnRebuildDirtyWidget = null;
    expect(rebuilds, 0);
    final SliderThemeData data = tester
        .widget<SliderTheme>(find.byType(SliderTheme))
        .data;
    expect((data.thumbShape! as DiamondSliderThumbShape).angle, isNot(0));
    await gesture.up();
    await tester.pumpAndSettle();
  });

  test('a fully shown bubble paints without a layer', () {
    const shape = DiamondSliderValueIndicatorShape(color: Color(0xFF000000));
    final canvas = TestRecordingCanvas();
    final painter = TextPainter(
      text: const TextSpan(text: '1'),
      textDirection: TextDirection.ltr,
    );
    final box = RenderConstrainedBox(
      additionalConstraints: const BoxConstraints(),
    );
    void paint(double t) => shape.paint(
      TestRecordingPaintingContext(canvas),
      const Offset(50, 50),
      activationAnimation: AlwaysStoppedAnimation<double>(t),
      enableAnimation: const AlwaysStoppedAnimation<double>(1),
      isDiscrete: true,
      labelPainter: painter,
      parentBox: box,
      sliderTheme: const SliderThemeData(),
      textDirection: TextDirection.ltr,
      value: 0,
      textScaleFactor: 1,
      sizeWithOverflow: const Size(100, 100),
    );
    int layers() => canvas.invocations
        .where((i) => i.invocation.memberName == #saveLayer)
        .length;

    paint(1);
    expect(layers(), 0);
    paint(0.5);
    expect(layers(), 1);
    painter.dispose();
  });
}
