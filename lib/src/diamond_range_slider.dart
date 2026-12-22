import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

import 'diamond_path.dart';
import 'diamond_percent_slider.dart' show DiamondSliderLabelFormatter;
import 'diamond_slider_shapes.dart';
import 'diamond_slider_theme.dart';

/// Called with the new [start] and [end] of a [DiamondRangeSlider].
typedef DiamondRangeChanged = void Function(int start, int end);

/// A diamond scale with two thumbs, selecting an integer range.
///
/// ```dart
/// DiamondRangeSlider(
///   start: low,
///   end: high,
///   onChanged: (s, e) => setState(() { low = s; high = e; }),
/// )
/// ```
///
/// The thumbs cannot cross. Underneath it is the framework's [RangeSlider], so
/// keyboard control and semantics come with it. Colours and metrics come from
/// [DiamondSliderTheme], like [DiamondPercentSlider].
class DiamondRangeSlider extends StatelessWidget {
  /// Creates a range slider. A null [onChanged] disables it.
  const DiamondRangeSlider({
    required this.start,
    required this.end,
    required this.onChanged,
    this.min = 0,
    this.max = 100,
    this.step = 1,
    this.nodes = 5,
    this.enableFeedback = true,
    this.showValueIndicator,
    this.labelFormatter,
    this.semanticLabel,
    this.onChangeEnd,
    super.key,
  }) : assert(max > min, 'max has to be above min'),
       assert(start <= end, 'start cannot be above end'),
       assert(step > 0, 'step has to be positive'),
       assert(nodes >= 2, 'a scale needs at least its two ends'),
       assert(
         (max - min) % step == 0,
         'step has to divide the range, or max is not reachable',
       );

  /// The lower thumb's value. Clamped into [min]–[max] for display.
  final int start;

  /// The upper thumb's value. Clamped into [min]–[max] for display.
  final int end;

  /// Called with the new range as a thumb moves. Null disables the slider.
  final DiamondRangeChanged? onChanged;

  /// Called with the range a drag ended on.
  final DiamondRangeChanged? onChangeEnd;

  /// The lowest value.
  final int min;

  /// The highest value.
  final int max;

  /// The gap between selectable values. Must divide `max - min`.
  final int step;

  /// How many diamonds the scale is drawn with, ends included.
  final int nodes;

  /// Whether a haptic tick is played each time either value changes.
  final bool enableFeedback;

  /// When the bubbles above the thumbs are shown, as on [RangeSlider].
  final ShowValueIndicator? showValueIndicator;

  /// Formats the bubbles. Defaults to `'42%'`.
  final DiamondSliderLabelFormatter? labelFormatter;

  /// A label for screen readers, read before the values.
  final String? semanticLabel;

  int _snap(double raw) =>
      (min + ((raw - min) / step).round() * step).clamp(min, max);

  @override
  Widget build(BuildContext context) {
    final DiamondSliderTheme theme = DiamondSliderTheme.of(context);
    final bool interactive = onChanged != null;
    final Color active = interactive
        ? theme.activeColor!
        : theme.disabledColor!;
    final Color inactive = interactive
        ? theme.inactiveColor!
        : theme.disabledColor!.withValues(alpha: theme.disabledOpacity / 2);
    final DiamondSliderLabelFormatter format =
        labelFormatter ?? (int v) => '$v%';
    final int lo = start.clamp(min, max);
    final int hi = end.clamp(min, max);

    void changed(RangeValues raw) {
      final int s = _snap(raw.start);
      final int e = _snap(raw.end);
      if (s == lo && e == hi) return;
      if (enableFeedback) HapticFeedback.selectionClick();
      onChanged?.call(s, e);
    }

    final Widget slider = SliderTheme(
      data: SliderThemeData(
        activeTrackColor: active,
        inactiveTrackColor: inactive,
        trackHeight: theme.nodeSize > theme.trackThickness
            ? theme.nodeSize
            : theme.trackThickness,
        overlayColor: theme.overlayColor,
        overlayShape: RoundSliderOverlayShape(
          overlayRadius: theme.overlayRadius,
        ),
        rangeTrackShape: _DiamondRangeTrackShape(
          nodes: nodes,
          activeColor: active,
          inactiveColor: inactive,
          nodeSize: theme.nodeSize,
          thickness: theme.trackThickness,
        ),
        rangeThumbShape: _DiamondRangeThumbShape(
          size: theme.thumbSize,
          color: interactive ? theme.thumbColor! : theme.disabledColor!,
          borderColor: interactive
              ? theme.thumbBorderColor ?? theme.activeColor!
              : theme.disabledColor!,
          borderWidth: theme.thumbBorderWidth,
        ),
        rangeTickMarkShape: const _NoRangeTickMarks(),
        showValueIndicator: showValueIndicator,
        valueIndicatorColor: theme.indicatorColor,
        valueIndicatorTextStyle: TextStyle(
          color: theme.indicatorTextColor,
        ).merge(theme.indicatorTextStyle),
      ),
      child: RangeSlider(
        values: RangeValues(lo.toDouble(), hi.toDouble()),
        min: min.toDouble(),
        max: max.toDouble(),
        divisions: (max - min) ~/ step,
        labels: RangeLabels(format(lo), format(hi)),
        semanticFormatterCallback: (double v) => format(_snap(v)),
        onChanged: interactive ? changed : null,
        onChangeEnd: onChangeEnd == null
            ? null
            : (RangeValues v) => onChangeEnd!(_snap(v.start), _snap(v.end)),
      ),
    );

    final Widget boxed = RepaintBoundary(child: slider);
    return semanticLabel == null
        ? boxed
        : Semantics(label: semanticLabel, child: boxed);
  }
}

class _DiamondRangeTrackShape extends RangeSliderTrackShape
    with BaseRangeSliderTrackShape {
  const _DiamondRangeTrackShape({
    required this.nodes,
    required this.activeColor,
    required this.inactiveColor,
    required this.nodeSize,
    required this.thickness,
  });

  final int nodes;
  final Color activeColor;
  final Color inactiveColor;
  final double nodeSize;
  final double thickness;

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required Offset startThumbCenter,
    required Offset endThumbCenter,
    bool isEnabled = false,
    bool isDiscrete = false,
    required TextDirection textDirection,
  }) {
    final Rect track = getPreferredRect(
      parentBox: parentBox,
      offset: offset,
      sliderTheme: sliderTheme,
      isEnabled: isEnabled,
      isDiscrete: isDiscrete,
    );
    if (track.width <= 0) return;
    // The framework places the thumbs for the text direction; the fill runs
    // between them whichever is on the left.
    final double a = startThumbCenter.dx < endThumbCenter.dx
        ? startThumbCenter.dx
        : endThumbCenter.dx;
    final double b = startThumbCenter.dx < endThumbCenter.dx
        ? endThumbCenter.dx
        : startThumbCenter.dx;
    paintDiamondScale(
      context.canvas,
      track,
      nodes: nodes,
      nodeSize: nodeSize,
      thickness: thickness,
      activeColor: activeColor,
      inactiveColor: inactiveColor,
      activeStart: a,
      activeEnd: b,
    );
  }
}

class _DiamondRangeThumbShape extends RangeSliderThumbShape {
  const _DiamondRangeThumbShape({
    required this.size,
    required this.color,
    required this.borderColor,
    required this.borderWidth,
  });

  final double size;
  final Color color;
  final Color borderColor;
  final double borderWidth;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => Size.square(size);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    bool isDiscrete = false,
    bool isEnabled = false,
    bool? isOnTop,
    TextDirection? textDirection,
    required SliderThemeData sliderTheme,
    Thumb? thumb,
    bool? isPressed,
  }) {
    final double drawn = size - borderWidth;
    final path = diamondPathOfSize(drawn <= 0 ? size : drawn);
    final canvas = context.canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..drawPath(path, Paint()..color = color);
    if (borderWidth > 0) {
      canvas.drawPath(
        path,
        Paint()
          ..color = borderColor
          ..strokeWidth = borderWidth
          ..style = PaintingStyle.stroke,
      );
    }
    canvas.restore();
  }
}

/// The scale already draws its nodes; a mark per division would be noise.
class _NoRangeTickMarks extends RangeSliderTickMarkShape {
  const _NoRangeTickMarks();

  @override
  Size getPreferredSize({
    required SliderThemeData sliderTheme,
    bool isEnabled = false,
  }) => Size.zero;

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required Offset startThumbCenter,
    required Offset endThumbCenter,
    bool isEnabled = false,
    required TextDirection textDirection,
  }) {}
}
