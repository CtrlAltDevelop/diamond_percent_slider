import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

import 'diamond_path.dart';
import 'diamond_percent_slider.dart'
    show DiamondPercentSlider, DiamondSliderLabelFormatter;
import 'diamond_scale_labels.dart';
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
    this.minGap = 0,
    this.maxGap,
    this.showLabels = false,
    this.showEndLabelsOnly = false,
    this.activeColor,
    this.activeGradient,
    this.inactiveColor,
    this.thumbColor,
    this.thumbBorderColor,
    this.indicatorColor,
    this.labelStyle,
    super.key,
  }) : assert(max > min, 'max has to be above min'),
       assert(start <= end, 'start cannot be above end'),
       assert(step > 0, 'step has to be positive'),
       assert(nodes >= 2, 'a scale needs at least its two ends'),
       assert(
         minGap >= 0 && minGap <= max - min && minGap % step == 0,
         'minGap has to be a multiple of step that fits the range',
       ),
       assert(
         maxGap == null || (maxGap >= minGap && maxGap % step == 0),
         'maxGap has to be a multiple of step, no smaller than minGap',
       ),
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

  /// The smallest distance a drag or key can leave between the thumbs. A
  /// multiple of [step].
  final int minGap;

  /// The largest distance a drag or key can leave between the thumbs. A
  /// multiple of [step]; null is no limit.
  final int? maxGap;

  /// Whether each node is labelled with the value at that point.
  final bool showLabels;

  /// Whether only the two end nodes are labelled. Needs [showLabels].
  final bool showEndLabelsOnly;

  /// Overrides the theme's active colour for this slider alone.
  final Color? activeColor;

  /// Paints the selected part of the track, and the nodes in it, with this
  /// gradient laid across the whole track. Ignored while disabled.
  final Gradient? activeGradient;

  /// Overrides the theme's inactive colour for this slider alone.
  final Color? inactiveColor;

  /// Overrides the theme's thumb colour for this slider alone.
  final Color? thumbColor;

  /// Overrides the theme's thumb outline colour for this slider alone.
  final Color? thumbBorderColor;

  /// Overrides the theme's bubble colour for this slider alone.
  final Color? indicatorColor;

  /// Overrides the theme's label style for this slider alone.
  final TextStyle? labelStyle;

  int _snap(double raw) =>
      (min + ((raw - min) / step).round() * step).clamp(min, max);

  /// The snapped range for [raw], stopping whichever thumb left [lo]–[hi] at
  /// the gap limits.
  (int, int) _within(RangeValues raw, int lo, int hi) {
    int s = _snap(raw.start);
    int e = _snap(raw.end);
    final int gap = (e - s).clamp(minGap, maxGap ?? max - min);
    if (gap == e - s || (s == lo && e == hi)) return (s, e);
    if (s != lo) {
      s = (e - gap).clamp(min, max - gap);
      e = s + gap;
    } else {
      e = (s + gap).clamp(min + gap, max);
      s = e - gap;
    }
    return (s, e);
  }

  @override
  Widget build(BuildContext context) {
    final DiamondSliderTheme configured =
        Theme.of(context).extension<DiamondSliderTheme>() ??
        const DiamondSliderTheme();
    final DiamondSliderTheme theme = DiamondSliderTheme.of(context).copyWith(
      activeColor: activeColor,
      inactiveColor: inactiveColor,
      thumbColor: thumbColor,
      thumbBorderColor: thumbBorderColor,
      indicatorColor: indicatorColor,
      labelStyle: labelStyle,
    );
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
      final (int s, int e) = _within(raw, lo, hi);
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
          activeGradient: interactive ? activeGradient : null,
        ),
        rangeThumbShape: _DiamondRangeThumbShape(
          size: theme.thumbSize,
          color: interactive ? theme.thumbColor! : theme.disabledColor!,
          borderColor: interactive
              ? thumbBorderColor ??
                    configured.thumbBorderColor ??
                    theme.activeColor!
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
            : (RangeValues v) {
                final (int s, int e) = _within(v, lo, hi);
                onChangeEnd!(s, e);
              },
      ),
    );

    final Widget boxed = RepaintBoundary(
      child: showLabels ? _labelled(context, theme, format, slider) : slider,
    );
    return semanticLabel == null
        ? boxed
        : Semantics(label: semanticLabel, child: boxed);
  }

  Widget _labelled(
    BuildContext context,
    DiamondSliderTheme theme,
    DiamondSliderLabelFormatter format,
    Widget slider,
  ) {
    final double inset =
        (theme.thumbSize > theme.overlayRadius * 2
            ? theme.thumbSize
            : theme.overlayRadius * 2) /
        2;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        slider,
        SizedBox(height: theme.labelSpacing),
        DiamondScaleLabels(
          values: <int>[
            for (int i = 0; i < nodes; i++)
              DiamondPercentSlider.valueAtNode(
                index: i,
                nodes: nodes,
                min: min,
                max: max,
              ),
          ],
          positions: <double>[for (int i = 0; i < nodes; i++) i / (nodes - 1)],
          formatter: format,
          endsOnly: showEndLabelsOnly,
          style: (Theme.of(context).textTheme.bodySmall ?? const TextStyle())
              .copyWith(
                color: onChanged != null
                    ? theme.labelColor
                    : theme.disabledColor,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              )
              .merge(theme.labelStyle),
          startInset: inset,
          endInset: inset,
        ),
      ],
    );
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
    this.activeGradient,
  });

  final Gradient? activeGradient;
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
      activeGradient: activeGradient,
      textDirection: textDirection,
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
