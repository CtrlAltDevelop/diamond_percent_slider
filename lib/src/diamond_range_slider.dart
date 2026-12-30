import 'dart:async' show scheduleMicrotask;
import 'dart:math' as math;

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

import 'diamond_path.dart';
import 'diamond_percent_slider.dart'
    show
        DiamondNodeLabelBuilder,
        DiamondPercentSlider,
        DiamondSliderLabelFormatter;
import 'diamond_range_slider_controller.dart';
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
    this.axis = Axis.horizontal,
    this.snapToNodes = false,
    this.nodeFeedback = false,
    this.nodeValues,
    this.nodeLabelBuilder,
    this.onChangeStart,
    this.controller,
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

  /// Called with the range a drag started from.
  final DiamondRangeChanged? onChangeStart;

  /// Which way the scale runs. A vertical slider has [min] at the bottom,
  /// labels beside the track, and needs a bounded height.
  final Axis axis;

  /// Whether releasing a thumb settles the range on the nearest scale nodes,
  /// unless that would break [minGap] or [maxGap].
  final bool snapToNodes;

  /// Whether a thumb landing on a scale node plays a stronger haptic. Needs
  /// [enableFeedback].
  final bool nodeFeedback;

  /// The values that get a diamond, in place of [nodes] evenly spaced ones.
  /// Strictly ascending, starting at [min] and ending at [max].
  final List<int>? nodeValues;

  /// Builds each node's label as a widget instead of text. Needs [showLabels].
  final DiamondNodeLabelBuilder? nodeLabelBuilder;

  /// Lets the host animate the range from code.
  final DiamondRangeSliderController? controller;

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

  List<int> get _nodes =>
      nodeValues ??
      List<int>.generate(
        nodes,
        (int i) => DiamondPercentSlider.valueAtNode(
          index: i,
          nodes: nodes,
          min: min,
          max: max,
        ),
      );

  List<double> get _positions => nodeValues == null
      ? List<double>.generate(nodes, (int i) => i / (nodes - 1))
      : <double>[for (final int v in nodeValues!) (v - min) / (max - min)];

  bool _onNode(int value) =>
      _nodes.any((int n) => _snap(n.toDouble()) == value);

  int _nearestNode(int value) => _snap(
    _nodes
        .reduce((int a, int b) => (a - value).abs() < (b - value).abs() ? a : b)
        .toDouble(),
  );

  @override
  Widget build(BuildContext context) => _RangeHost(slider: this);

  Widget _build(
    BuildContext context, {
    required bool Function() fromPointer,
    required VoidCallback onUser,
  }) {
    assert(
      diamondNodeValuesAreValid(nodeValues, min, max),
      'nodeValues has to ascend from min to max',
    );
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
      onUser();
      if (enableFeedback) {
        if (nodeFeedback &&
            ((s != lo && _onNode(s)) || (e != hi && _onNode(e)))) {
          HapticFeedback.mediumImpact();
        } else {
          HapticFeedback.selectionClick();
        }
      }
      onChanged?.call(s, e);
    }

    void ended(RangeValues raw) {
      var (int s, int e) = _within(raw, lo, hi);
      // Only a release settles. RangeSlider does not end a change on a key
      // press today, but Slider does.
      if (snapToNodes && fromPointer()) {
        final int a = _nearestNode(s);
        final int b = _nearestNode(e);
        if ((a != s || b != e) &&
            b - a >= minGap &&
            b - a <= (maxGap ?? max - min)) {
          (s, e) = (a, b);
          onChanged?.call(s, e);
        }
      }
      onChangeEnd?.call(s, e);
    }

    final bool vertical = axis == Axis.vertical;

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
          nodes: nodeValues?.length ?? nodes,
          positions: nodeValues == null ? null : _positions,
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
        rangeValueIndicatorShape: vertical
            ? _VerticalRangeBubble(
                DiamondSliderValueIndicatorShape(
                  color: theme.indicatorColor!,
                  radius: theme.indicatorRadius,
                  gap: theme.indicatorGap,
                  padding: theme.indicatorPadding,
                  minWidth: theme.indicatorMinWidth,
                  vertical: true,
                ),
              )
            : null,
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
        onChangeStart: onChangeStart == null
            ? null
            : (RangeValues v) => onChangeStart!(_snap(v.start), _snap(v.end)),
        onChangeEnd: interactive ? ended : null,
      ),
    );
    final Widget track = vertical
        ? SizedBox(
            width: kMinInteractiveDimension,
            child: RotatedBox(
              quarterTurns: 3,
              // Left to right inside, so that min ends up at the bottom.
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: slider,
              ),
            ),
          )
        : slider;
    final Widget boxed = RepaintBoundary(
      child: showLabels ? _labelled(context, theme, format, track) : track,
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
    final bool vertical = axis == Axis.vertical;
    final Widget labels = DiamondScaleLabels(
      values: _nodes,
      positions: _positions,
      formatter: format,
      builder: nodeLabelBuilder,
      endsOnly: showEndLabelsOnly,
      axis: axis,
      style: (Theme.of(context).textTheme.bodySmall ?? const TextStyle())
          .copyWith(
            color: onChanged != null ? theme.labelColor : theme.disabledColor,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          )
          .merge(theme.labelStyle),
      startInset: inset,
      endInset: inset,
    );
    final List<Widget> children = <Widget>[
      slider,
      SizedBox.square(dimension: theme.labelSpacing),
      labels,
    ];
    return vertical
        ? Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          )
        : Column(mainAxisSize: MainAxisSize.min, children: children);
  }
}

/// Holds what a range slider needs between builds: the glide of its
/// controller, and whether a change came from a pointer.
class _RangeHost extends StatefulWidget {
  const _RangeHost({required this.slider});

  final DiamondRangeSlider slider;

  @override
  State<_RangeHost> createState() => _RangeHostState();
}

class _RangeHostState extends State<_RangeHost>
    with SingleTickerProviderStateMixin {
  late final AnimationController _glide = AnimationController(vsync: this)
    ..addListener(_tick);
  int _pointers = 0;
  (int, int) _from = (0, 0);
  (int, int) _to = (0, 0);
  Curve _curve = Curves.linear;

  DiamondRangeSlider get _slider => widget.slider;

  (int, int) get _current => (
    _slider.start.clamp(_slider.min, _slider.max),
    _slider.end.clamp(_slider.min, _slider.max),
  );

  /// [start] and the gap to [end], each on a step and within the gap limits.
  (int, int) _fit(double start, double end) {
    final int step = _slider.step;
    final int range = _slider.max - _slider.min;
    // A maxGap wider than the scale would otherwise push a thumb off it.
    final int gap = (((end - start) / step).round() * step).clamp(
      _slider.minGap,
      math.min(_slider.maxGap ?? range, range),
    );
    final int low = math.min(_slider._snap(start), _slider.max - gap);
    return (low, low + gap);
  }

  Future<void> _animateTo(int start, int end, Duration duration, Curve curve) {
    _glide.stop();
    if (_slider.onChanged == null) return Future<void>.value();
    _from = _current;
    _to = _fit(start.toDouble(), end.toDouble());
    _curve = curve;
    _glide.duration = duration;
    // A stopped TickerFuture never completes; `orCancel` turns that into an
    // error, which here only means "interrupted".
    return _glide.forward(from: 0).orCancel.onError<TickerCanceled>((_, _) {});
  }

  void _tick() {
    final double t = _curve.transform(_glide.value);
    double mix(int a, int b) => a + (b - a) * t;
    // Fitted on the last tick too: the limits may have changed mid-glide.
    final (int s, int e) = _fit(mix(_from.$1, _to.$1), mix(_from.$2, _to.$2));
    if ((s, e) != _current) _slider.onChanged?.call(s, e);
  }

  @override
  void initState() {
    super.initState();
    _slider.controller?.attach(_animateTo);
  }

  @override
  void didUpdateWidget(_RangeHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.slider.controller != _slider.controller) {
      oldWidget.slider.controller?.detach(_animateTo);
      _slider.controller?.attach(_animateTo);
    }
    if (_slider.onChanged == null) _glide.stop();
  }

  @override
  void dispose() {
    _slider.controller?.detach(_animateTo);
    _glide.dispose();
    super.dispose();
  }

  void _release() => scheduleMicrotask(() => _pointers--);

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) {
      _pointers++;
      _glide.stop();
    },
    onPointerUp: (_) => _release(),
    onPointerCancel: (_) => _release(),
    // A trackpad drag is a pan-zoom, with no pointer down.
    onPointerPanZoomStart: (_) {
      _pointers++;
      _glide.stop();
    },
    onPointerPanZoomEnd: (_) => _release(),
    child: _slider._build(
      context,
      fromPointer: () => _pointers > 0,
      // Keys and screen readers interrupt a glide too, with no pointer down.
      onUser: _glide.stop,
    ),
  );
}

/// The single slider's vertical bubble, for a range slider turned on its end.
class _VerticalRangeBubble extends RangeSliderValueIndicatorShape {
  const _VerticalRangeBubble(this.bubble);

  final DiamondSliderValueIndicatorShape bubble;

  @override
  Size getPreferredSize(
    bool isEnabled,
    bool isDiscrete, {
    required TextPainter labelPainter,
    required double textScaleFactor,
  }) => bubble.getPreferredSize(isEnabled, isDiscrete);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    bool? isDiscrete,
    bool? isOnTop,
    required TextPainter labelPainter,
    double? textScaleFactor,
    Size? sizeWithOverflow,
    RenderBox? parentBox,
    required SliderThemeData sliderTheme,
    TextDirection? textDirection,
    double? value,
    Thumb? thumb,
  }) => bubble.paint(
    context,
    center,
    activationAnimation: activationAnimation,
    enableAnimation: enableAnimation,
    isDiscrete: isDiscrete ?? true,
    labelPainter: labelPainter,
    parentBox: parentBox!,
    sliderTheme: sliderTheme,
    textDirection: textDirection ?? TextDirection.ltr,
    value: value ?? 0,
    textScaleFactor: textScaleFactor ?? 1,
    sizeWithOverflow: sizeWithOverflow ?? Size.zero,
  );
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
    this.positions,
  });

  final List<double>? positions;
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
      positions: positions,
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
