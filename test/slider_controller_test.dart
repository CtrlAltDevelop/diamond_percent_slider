import 'package:diamond_percent_slider/diamond_percent_slider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget host({
  required DiamondSliderController controller,
  required List<int> seen,
  int initial = 0,
  bool enabled = true,
}) => MaterialApp(
  home: Scaffold(
    body: Center(
      child: SizedBox(
        width: 400,
        child: _Holder(
          controller: controller,
          seen: seen,
          initial: initial,
          enabled: enabled,
        ),
      ),
    ),
  ),
);

class _Holder extends StatefulWidget {
  const _Holder({
    required this.controller,
    required this.seen,
    required this.initial,
    required this.enabled,
  });

  final DiamondSliderController controller;
  final List<int> seen;
  final int initial;
  final bool enabled;

  @override
  State<_Holder> createState() => _HolderState();
}

class _HolderState extends State<_Holder> {
  late int value = widget.initial;

  @override
  Widget build(BuildContext context) => DiamondPercentSlider(
    value: value,
    enabled: widget.enabled,
    controller: widget.controller,
    enableFeedback: false,
    onChanged: (v) {
      widget.seen.add(v);
      setState(() => value = v);
    },
  );
}

void main() {
  group('DiamondSliderController', () {
    testWidgets('animateTo glides through values and lands on the target', (
      tester,
    ) async {
      final DiamondSliderController controller = DiamondSliderController();
      final List<int> seen = <int>[];
      await tester.pumpWidget(host(controller: controller, seen: seen));
      expect(controller.isAttached, isTrue);

      final Future<void> done = controller.animateTo(
        80,
        duration: const Duration(milliseconds: 200),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(seen, isNotEmpty);
      expect(seen.last, inInclusiveRange(1, 79));
      await tester.pumpAndSettle();
      await done;

      expect(seen.last, 80);
      expect(<int>[...seen]..sort(), seen, reason: 'values only rise');
    });

    testWidgets('animates downward too', (tester) async {
      final DiamondSliderController controller = DiamondSliderController();
      final List<int> seen = <int>[];
      await tester.pumpWidget(
        host(controller: controller, seen: seen, initial: 90),
      );
      unawaited(controller.animateTo(10));
      await tester.pumpAndSettle();
      expect(seen.last, 10);
    });

    testWidgets('a touch on the slider stops the animation', (tester) async {
      final DiamondSliderController controller = DiamondSliderController();
      final List<int> seen = <int>[];
      await tester.pumpWidget(host(controller: controller, seen: seen));
      unawaited(
        controller.animateTo(100, duration: const Duration(seconds: 1)),
      );
      await tester.pump(const Duration(milliseconds: 100));
      final TestGesture g = await tester.startGesture(
        tester.getCenter(find.byType(Slider)),
      );
      await g.up();
      await tester.pumpAndSettle();
      expect(seen.last, isNot(100));
    });

    testWidgets('does nothing on a disabled slider', (tester) async {
      final DiamondSliderController controller = DiamondSliderController();
      final List<int> seen = <int>[];
      await tester.pumpWidget(
        host(controller: controller, seen: seen, enabled: false),
      );
      await controller.animateTo(50);
      expect(seen, isEmpty);
    });

    testWidgets('detaches when the slider goes', (tester) async {
      final DiamondSliderController controller = DiamondSliderController();
      await tester.pumpWidget(host(controller: controller, seen: <int>[]));
      await tester.pumpWidget(const SizedBox());
      expect(controller.isAttached, isFalse);
    });
  });
}

void unawaited(Future<void> future) {}
