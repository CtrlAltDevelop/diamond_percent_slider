import 'package:diamond_percent_slider/diamond_percent_slider.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget host(Widget child, {DiamondSliderTheme? theme}) => MaterialApp(
  theme: ThemeData(extensions: <ThemeExtension<dynamic>>[?theme]),
  home: Scaffold(
    body: Center(child: SizedBox(width: 400, child: child)),
  ),
);

Widget slider(
  DiamondSliderController? controller, {
  bool enabled = true,
  List<int>? seen,
  Key? key,
}) => DiamondPercentSlider(
  key: key,
  value: 0,
  enabled: enabled,
  controller: controller,
  enableFeedback: false,
  onChanged: (v) => seen?.add(v),
);

void main() {
  testWidgets('an interrupted animateTo still completes', (tester) async {
    final controller = DiamondSliderController();
    await tester.pumpWidget(host(slider(controller)));
    var first = false;
    controller.animateTo(80).then((_) => first = true);
    await tester.pump(const Duration(milliseconds: 50));
    controller.animateTo(20);
    await tester.pumpAndSettle();
    expect(first, isTrue);
  });

  testWidgets('animateTo completes when the slider is removed', (tester) async {
    final controller = DiamondSliderController();
    await tester.pumpWidget(host(slider(controller)));
    var done = false;
    controller.animateTo(80).then((_) => done = true);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(done, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('disabling stops a glide', (tester) async {
    final controller = DiamondSliderController();
    final seen = <int>[];
    await tester.pumpWidget(host(slider(controller, seen: seen)));
    controller.animateTo(100, duration: const Duration(seconds: 1));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(
      host(slider(controller, seen: seen, enabled: false)),
    );
    seen.clear();
    await tester.pumpAndSettle();
    expect(seen, isEmpty);
  });

  testWidgets('a controller moved to a new slider stays attached', (
    tester,
  ) async {
    final controller = DiamondSliderController();
    await tester.pumpWidget(
      host(slider(controller, key: const ValueKey<int>(1))),
    );
    await tester.pumpWidget(
      host(slider(controller, key: const ValueKey<int>(2))),
    );
    expect(controller.isAttached, isTrue);
  });

  testWidgets('range slider honours indicatorTextStyle', (tester) async {
    await tester.pumpWidget(
      host(
        DiamondRangeSlider(start: 10, end: 20, onChanged: (_, _) {}),
        theme: const DiamondSliderTheme(
          indicatorTextStyle: TextStyle(fontSize: 21),
        ),
      ),
    );
    final data = tester.widget<SliderTheme>(find.byType(SliderTheme)).data;
    expect(data.valueIndicatorTextStyle!.fontSize, 21);
  });

  testWidgets('a node between steps still gets the node haptic', (
    tester,
  ) async {
    final calls = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') calls.add(call.arguments);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final controller = DiamondSliderController();
    var value = 20;
    await tester.pumpWidget(
      host(
        StatefulBuilder(
          builder: (context, setState) => DiamondPercentSlider(
            value: value,
            step: 10,
            nodeFeedback: true,
            pageStep: 10,
            autofocus: true,
            onChanged: (v) => setState(() => value = v),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.pageUp);
    expect(value, 30);
    expect(calls, <Object?>['HapticFeedbackType.mediumImpact']);
    controller.detach();
  });
}
