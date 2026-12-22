import 'package:flutter/foundation.dart' show mapEquals;
import 'package:flutter/services.dart' show HapticFeedback, LogicalKeyboardKey;
import 'package:material_ui/material_ui.dart';

import 'diamond_slider_controller.dart';
import 'diamond_slider_shapes.dart';
import 'diamond_slider_theme.dart';

/// Formats an integer value for display — on the scale under the track, or in
/// the bubble above the thumb.
typedef DiamondSliderLabelFormatter = String Function(int value);

/// Builds the widget shown under scale node [index], whose value is [value].
typedef DiamondNodeLabelBuilder =
    Widget Function(BuildContext context, int index, int value);

/// An integer slider on a scale of diamonds, with a diamond thumb that leans
/// the way it is dragged and a bubble showing the value while it moves.
///
/// ```dart
/// DiamondPercentSlider(
///   value: percent,
///   onChanged: (value) => setState(() => percent = value),
/// )
/// ```
///
/// The scale is decoration and the range is not: [nodes] diamonds are drawn
/// however wide [min] to [max] is, and each node's label is the value at that
/// point. Five nodes over 0–100 label 0, 25, 50, 75 and 100; five over 1–20
/// label 1, 6, 11, 15 and 20.
///
/// Values are integers, stepped by [step]. Everything else — keyboard support,
/// the drag gesture, semantics, [mouseCursor], [allowedInteraction],
/// [padding] — is the framework's [Slider] underneath, so it behaves like one.
///
/// Each step change plays a haptic tick, which [enableFeedback] turns off.
///
/// ```dart
/// // Leverage, labelled, in steps of five.
/// DiamondPercentSlider(
///   value: leverage,
///   min: 5,
///   max: 100,
///   step: 5,
///   nodes: 5,
///   showLabels: true,
///   labelFormatter: (value) => '${value}x',
///   onChanged: (value) => setState(() => leverage = value),
/// )
/// ```
class DiamondPercentSlider extends StatefulWidget {
  /// Creates a diamond slider.
  ///
  /// [value] is clamped into [min]–[max] for display, so a host that has not
  /// caught up with a changed range still renders something sensible.
  ///
  /// A null [onChanged] disables the slider, as it does on [Slider]; [enabled]
  /// is the other way to say so, for a host whose callback is constant.
  const DiamondPercentSlider({
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 100,
    this.step = 1,
    this.nodes = 5,
    this.enabled = true,
    this.enableFeedback = true,
    this.nodeFeedback = false,
    this.snapToNodes = false,
    this.pageStep,
    this.semanticLabel,
    this.showLabels = false,
    this.showEndLabelsOnly = false,
    this.showValueIndicator,
    this.labelFormatter,
    this.nodeLabelBuilder,
    this.cacheNodeLabels = false,
    this.indicatorFormatter,
    this.semanticFormatter,
    this.onChangeStart,
    this.onChangeEnd,
    this.controller,
    this.focusNode,
    this.autofocus = false,
    this.mouseCursor,
    this.allowedInteraction,
    this.padding,
    this.activeColor,
    this.activeGradient,
    this.inactiveColor,
    this.thumbColor,
    this.thumbBorderColor,
    this.indicatorColor,
    this.labelStyle,
    super.key,
  }) : assert(max > min, 'max has to be above min'),
       assert(step > 0, 'step has to be positive'),
       assert(nodes >= 2, 'a scale needs at least its two ends'),
       assert(pageStep == null || pageStep > 0, 'pageStep has to be positive'),
       assert(
         (max - min) % step == 0,
         'step has to divide the range, or max is not reachable',
       );

  /// The current value. Clamped into [min]–[max] for display.
  final int value;

  /// Called with each new value as the thumb moves. Null disables the slider.
  final ValueChanged<int>? onChanged;

  /// The lowest value, at the first node.
  final int min;

  /// The highest value, at the last node.
  final int max;

  /// The gap between selectable values. Must divide `max - min`.
  final int step;

  /// How many diamonds the scale is drawn with, ends included.
  ///
  /// Independent of [step]: a 0–100 slider in steps of 1 still reads clearly
  /// with five nodes.
  final int nodes;

  /// Whether the slider responds to input. A null [onChanged] also disables it.
  final bool enabled;

  /// Whether a haptic tick is played each time the value changes.
  ///
  /// One tick per [step], so a 0–100 slider stepped by 1 ticks a hundred times
  /// across a full drag. Raise [step] or turn this off for a range that fine.
  /// Silent on platforms without a haptics engine.
  final bool enableFeedback;

  /// Whether landing on a scale node plays a stronger haptic than the plain
  /// tick, so the diamonds can be felt as well as seen. Needs [enableFeedback].
  final bool nodeFeedback;

  /// Whether releasing the thumb settles it on the nearest scale node, rather
  /// than wherever it was let go. [onChanged] is called once more with the
  /// node's value if that differs.
  final bool snapToNodes;

  /// How far PageUp and PageDown move the value while the slider has focus.
  /// Null leaves those keys alone; arrow keys always work, via [Slider].
  final int? pageStep;

  /// A label for screen readers, read before the value.
  final String? semanticLabel;

  /// Whether each node is labelled with the value at that point.
  ///
  /// Each label is centred on its node and none of them elide, so at a large
  /// text scale, on a narrow slider, or with a long [labelFormatter], adjacent
  /// labels can meet. [nodes] is the dial for that: only the host knows how
  /// much room the slider has.
  final bool showLabels;

  /// Whether only the first and last node are labelled, with [min] and [max].
  ///
  /// For a slider too narrow for every label, or a scale whose middle needs no
  /// naming. Has no effect unless [showLabels] is set.
  final bool showEndLabelsOnly;

  /// When the bubble above the thumb is shown, as on [Slider]. Defaults to
  /// while the thumb is being dragged; [ShowValueIndicator.alwaysVisible] keeps
  /// it up, and [ShowValueIndicator.never] drops it.
  final ShowValueIndicator? showValueIndicator;

  /// Formats the node labels and, unless [indicatorFormatter] says otherwise,
  /// the bubble. Defaults to `'42%'`.
  ///
  /// The default is deliberately not locale-aware — ASCII digits and a trailing
  /// sign. Pass a formatter for localised digits or separators, e.g. one built
  /// on `intl`'s `NumberFormat` in the host app.
  final DiamondSliderLabelFormatter? labelFormatter;

  /// Builds each node's label as a widget — an icon, a two-line label, a
  /// coloured chip — instead of the formatted text. Replaces [labelFormatter]
  /// for the scale; the bubble still uses it. Needs [showLabels], and honours
  /// [showEndLabelsOnly]. The row is as tall as its tallest widget.
  final DiamondNodeLabelBuilder? nodeLabelBuilder;

  /// Whether the widgets from [nodeLabelBuilder] are kept between steps of a
  /// drag instead of rebuilt on each.
  ///
  /// They are built again when the builder, the scale or anything the builder
  /// read from its context changes. Turn it on only for a builder that does not
  /// depend on the host's own state, such as the current value, and give it a
  /// stable function: an inline closure is new every build and caches nothing.
  final bool cacheNodeLabels;

  /// Formats the bubble above the thumb, when it should read differently from
  /// the scale labels.
  final DiamondSliderLabelFormatter? indicatorFormatter;

  /// What a screen reader announces for a value. Defaults to
  /// [indicatorFormatter], then [labelFormatter].
  final DiamondSliderLabelFormatter? semanticFormatter;

  /// Called with the value the drag started from.
  final ValueChanged<int>? onChangeStart;

  /// Called with the value the drag ended on.
  final ValueChanged<int>? onChangeEnd;

  /// Lets the host animate the value from code with
  /// [DiamondSliderController.animateTo].
  final DiamondSliderController? controller;

  /// The focus node for keyboard control.
  final FocusNode? focusNode;

  /// Whether to take focus on first build.
  final bool autofocus;

  /// The cursor shown over the slider, as on [Slider].
  final MouseCursor? mouseCursor;

  /// Which gestures move the thumb, as on [Slider]. Defaults to
  /// [SliderInteraction.tapAndSlide].
  final SliderInteraction? allowedInteraction;

  /// The padding around the slider, as on [Slider].
  ///
  /// The scale labels are inset to match, so they keep lining up with their
  /// nodes. Vertical padding applies to the track alone.
  final EdgeInsetsGeometry? padding;

  /// Overrides the theme's active colour for this slider alone.
  final Color? activeColor;

  /// Paints the filled part of the track, and the nodes it has reached, with
  /// this gradient laid across the whole track, in place of [activeColor].
  /// Ignored while the slider is disabled.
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

  /// The value at node [index] of [nodes], on a [min]–[max] scale.
  ///
  /// The same arithmetic the labels use, exposed so a host can put its own
  /// marks under a slider and have them line up.
  static int valueAtNode({
    required int index,
    required int nodes,
    required int min,
    required int max,
  }) {
    assert(nodes >= 2);
    assert(index >= 0 && index < nodes);
    if (index == 0) return min;
    if (index == nodes - 1) return max;
    return (min + (max - min) * index / (nodes - 1)).round();
  }

  @override
  State<DiamondPercentSlider> createState() => _DiamondPercentSliderState();
}

class _DiamondPercentSliderState extends State<DiamondPercentSlider>
    with TickerProviderStateMixin {
  late final AnimationController _glide = AnimationController(vsync: this);

  late final AnimationController _leanController = AnimationController(
    vsync: this,
  )..addListener(_repaintThumb);
  final Tween<double> _angles = Tween<double>();
  Animation<double> _angle = kAlwaysDismissedAnimation;
  final GlobalKey _sliderKey = GlobalKey();
  int _glideFrom = 0;
  int _glideTo = 0;
  Curve _glideCurve = Curves.linear;

  /// -1, 0 or 1: which way the *value* is moving, before the angle and the
  /// text direction are applied. Held as a value direction rather than a
  /// screen direction so it survives a `Directionality` change mid-drag.
  double _tilt = 0;

  bool get _interactive => widget.enabled && widget.onChanged != null;

  int get _clampedValue => widget.value.clamp(widget.min, widget.max);

  int get _divisions => (widget.max - widget.min) ~/ widget.step;

  DiamondSliderLabelFormatter get _label => widget.labelFormatter ?? _percent;

  DiamondSliderLabelFormatter get _indicator =>
      widget.indicatorFormatter ?? _label;

  static String _percent(int value) => '$value%';

  /// Snaps [raw] to the nearest step, which the divisions have already all but
  /// done — this only turns the double back into the stepped integer.
  int _snap(double raw) {
    final int steps = ((raw - widget.min) / widget.step).round();
    return (widget.min + steps * widget.step).clamp(widget.min, widget.max);
  }

  /// The index of the scale node nearest [value].
  int _nearestNode(int value) =>
      ((value - widget.min) * (widget.nodes - 1) / (widget.max - widget.min))
          .round();

  int _nodeValue(int index) => DiamondPercentSlider.valueAtNode(
    index: index,
    nodes: widget.nodes,
    min: widget.min,
    max: widget.max,
  );

  /// Whether [value] is where a node settles: the node itself, or the nearest
  /// step to it when the node falls between two steps.
  bool _onNode(int value) => Iterable<int>.generate(
    widget.nodes,
    _nodeValue,
  ).any((int node) => _snap(node.toDouble()) == value);

  void _handleChanged(double raw) => _moveTo(_snap(raw));

  void _moveTo(int next) {
    final int current = _clampedValue;
    if (next == current) return;
    _lean(next > current ? 1 : -1);
    if (widget.enableFeedback) {
      if (widget.nodeFeedback && _onNode(next)) {
        HapticFeedback.mediumImpact();
      } else {
        HapticFeedback.selectionClick();
      }
    }
    widget.onChanged?.call(next);
  }

  void _page(int direction) {
    if (!_interactive) return;
    final int target = (_clampedValue + direction * widget.pageStep!).clamp(
      widget.min,
      widget.max,
    );
    _moveTo(_snap(target.toDouble()));
  }

  Future<void> _animateTo(int target, Duration duration, Curve curve) {
    _glide.stop();
    if (!_interactive) return Future<void>.value();
    _glideFrom = _clampedValue;
    _glideTo = _snap(target.toDouble());
    _glideCurve = curve;
    _glide.duration = duration;
    // A stopped TickerFuture never completes; `orCancel` turns that into an
    // error, which here only means "interrupted".
    return _glide
        .forward(from: 0)
        .orCancel
        .onError<TickerCanceled>((_, _) {})
        .whenComplete(() => _lean(0));
  }

  void _glideTick() {
    final double t = _glideCurve.transform(_glide.value);
    final int next = _snap(_glideFrom + (_glideTo - _glideFrom) * t);
    if (next == _clampedValue) return;
    _lean(next > _clampedValue ? 1 : -1);
    widget.onChanged?.call(next);
  }

  @override
  void initState() {
    super.initState();
    _glide.addListener(_glideTick);
    widget.controller?.attach(_animateTo);
  }

  @override
  void dispose() {
    widget.controller?.detach(_animateTo);
    _glide.dispose();
    _leanController.dispose();
    super.dispose();
  }

  /// Points the thumb at [target], animating from wherever it is now.
  void _aim(double target, Duration duration, Curve curve) {
    final bool first = _angles.end == null;
    if (!first && _angles.end == target) return;
    _angles
      ..begin = first ? target : _angle.value
      ..end = target;
    _angle = _angles.animate(
      CurvedAnimation(parent: _leanController, curve: curve),
    );
    _leanController.duration = duration;
    if (!first) _leanController.forward(from: 0);
  }

  /// Repaints the slider without rebuilding it. Its render object is a leaf,
  /// so marking the leaves is enough.
  void _repaintThumb() {
    void visit(RenderObject object) {
      var leaf = true;
      object.visitChildren((RenderObject child) {
        leaf = false;
        visit(child);
      });
      if (leaf) object.markNeedsPaint();
    }

    final RenderObject? root = _sliderKey.currentContext?.findRenderObject();
    if (root != null) visit(root);
  }

  void _lean(double direction) {
    if (!mounted || _tilt == direction) return;
    setState(() => _tilt = direction);
  }

  @override
  void didUpdateWidget(DiamondPercentSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.detach(_animateTo);
      widget.controller?.attach(_animateTo);
    }
    // Disabled mid-drag, the Slider never reports the end of it, so the thumb
    // would stay leaning on a greyed-out slider.
    if (!_interactive) {
      _glide.stop();
      _tilt = 0;
    }
  }

  void _handleChangeStart(double raw) {
    _glide.stop();
    widget.onChangeStart?.call(_snap(raw));
  }

  void _handleChangeEnd(double raw) {
    _lean(0);
    int settled = _snap(raw);
    if (widget.snapToNodes) {
      final int node = _snap(_nodeValue(_nearestNode(settled)).toDouble());
      if (node != settled) {
        settled = node;
        widget.onChanged?.call(node);
      }
    }
    widget.onChangeEnd?.call(settled);
  }

  @override
  Widget build(BuildContext context) {
    // The extension as the host wrote it, nulls and all. `of` resolves those
    // nulls, which loses the one distinction the thumb outline needs: whether
    // the host asked for an outline colour or left it to follow the active one.
    final DiamondSliderTheme configured =
        Theme.of(context).extension<DiamondSliderTheme>() ??
        const DiamondSliderTheme();
    final DiamondSliderTheme theme = DiamondSliderTheme.of(context).copyWith(
      activeColor: widget.activeColor,
      inactiveColor: widget.inactiveColor,
      thumbColor: widget.thumbColor,
      thumbBorderColor: widget.thumbBorderColor,
      indicatorColor: widget.indicatorColor,
      labelStyle: widget.labelStyle,
    );
    final TextTheme text = Theme.of(context).textTheme;

    // Disabled colours are resolved here rather than through the shapes'
    // enableAnimation, so the scale labels fade with the track instead of
    // staying bright over a greyed-out slider.
    final Color active = _interactive
        ? theme.activeColor!
        : theme.disabledColor!;
    final Color inactive = _interactive
        ? theme.inactiveColor!
        : theme.disabledColor!.withValues(alpha: theme.disabledOpacity / 2);

    final TextStyle labelStyle = (text.bodySmall ?? const TextStyle())
        .copyWith(
          color: _interactive ? theme.labelColor : theme.disabledColor,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        )
        .merge(theme.labelStyle);

    // The thumb leans the way the finger goes, and under RTL the finger goes
    // the opposite way from the value: dragging right lowers it.
    final double leanSign = Directionality.of(context) == TextDirection.rtl
        ? -1
        : 1;

    final SliderThemeData sliderTheme = SliderThemeData(
      // Non-transparent on purpose: BaseSliderTrackShape collapses the track
      // rect to zero height when both are transparent, and the nodes are
      // measured against that rect.
      activeTrackColor: active,
      inactiveTrackColor: inactive,
      trackHeight: theme.nodeSize > theme.trackThickness
          ? theme.nodeSize
          : theme.trackThickness,
      overlayColor: theme.overlayColor,
      trackShape: DiamondSliderTrackShape(
        nodes: widget.nodes,
        activeColor: active,
        inactiveColor: inactive,
        nodeSize: theme.nodeSize,
        thickness: theme.trackThickness,
        activeGradient: _interactive ? widget.activeGradient : null,
      ),
      overlayShape: RoundSliderOverlayShape(overlayRadius: theme.overlayRadius),
      // The scale already shows every node it means to; a mark per division on
      // top would be noise, and at 100 divisions a smear.
      tickMarkShape: SliderTickMarkShape.noTickMark,
      valueIndicatorShape: DiamondSliderValueIndicatorShape(
        color: theme.indicatorColor!,
        radius: theme.indicatorRadius,
        gap: theme.indicatorGap,
        padding: theme.indicatorPadding,
        minWidth: theme.indicatorMinWidth,
      ),
      valueIndicatorTextStyle: (text.labelSmall ?? const TextStyle())
          .copyWith(
            color: theme.indicatorTextColor,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          )
          .merge(theme.indicatorTextStyle),
    );

    final Color thumbColor = _interactive
        ? theme.thumbColor!
        : Color.alphaBlend(
            theme.disabledColor!.withValues(alpha: 0.12),
            theme.thumbColor!,
          );
    // Set explicitly if either the slider or the extension says so, and
    // otherwise the active colour — including a per-instance activeColor, so
    // tinting one slider tints its outline too. Dimmed with everything else
    // when disabled, so a host that set an outline colour does not keep a
    // bright edge on a greyed-out thumb.
    final Color thumbBorderColor = _interactive
        ? widget.thumbBorderColor ??
              configured.thumbBorderColor ??
              theme.activeColor!
        : theme.disabledColor!;

    _aim(
      _tilt * leanSign * theme.tiltAngle,
      theme.tiltDuration,
      theme.tiltCurve,
    );
    final Widget slider = SliderTheme(
      data: sliderTheme.copyWith(
        thumbShape: _LeaningThumbShape(
          lean: _angle,
          size: theme.thumbSize,
          color: thumbColor,
          borderColor: thumbBorderColor,
          borderWidth: theme.thumbBorderWidth,
        ),
      ),
      child: Slider(
        key: _sliderKey,
        value: _clampedValue.toDouble(),
        min: widget.min.toDouble(),
        max: widget.max.toDouble(),
        divisions: _divisions,
        label: _indicator(_clampedValue),
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        mouseCursor: widget.mouseCursor,
        allowedInteraction: widget.allowedInteraction,
        padding: widget.padding,
        showValueIndicator: widget.showValueIndicator,
        semanticFormatterCallback: (double raw) =>
            (widget.semanticFormatter ?? _indicator)(_snap(raw)),
        onChanged: _interactive ? _handleChanged : null,
        onChangeStart: _interactive ? _handleChangeStart : null,
        onChangeEnd: _interactive ? _handleChangeEnd : null,
      ),
    );

    if (!widget.showLabels) return _wrap(RepaintBoundary(child: slider));

    // BaseSliderTrackShape insets the track by half the wider of the thumb
    // and the overlay only when the Slider has no padding of its own; once a
    // padding is given, that padding replaces the auto-inset rather than
    // adding to it. Matching that is what lines a label up with its node.
    final double trackInset = widget.padding != null
        ? 0
        : (theme.thumbSize > theme.overlayRadius * 2
                  ? theme.thumbSize
                  : theme.overlayRadius * 2) /
              2;
    // Resolved to start/end rather than left/right: under RTL the slider's
    // left padding is at the end of the scale, and the labels are positioned
    // directionally.
    final EdgeInsetsDirectional? padding = widget.padding == null
        ? null
        : _asDirectional(
            widget.padding!.resolve(Directionality.of(context)),
            Directionality.of(context),
          );

    return _wrap(
      RepaintBoundary(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            slider,
            SizedBox(height: theme.labelSpacing),
            _ScaleLabels(
              nodes: widget.nodes,
              min: widget.min,
              max: widget.max,
              formatter: _label,
              endsOnly: widget.showEndLabelsOnly,
              builder: widget.nodeLabelBuilder,
              cache: widget.cacheNodeLabels,
              style: labelStyle,
              startInset: trackInset + (padding?.start ?? 0),
              endInset: trackInset + (padding?.end ?? 0),
            ),
          ],
        ),
      ),
    );
  }

  /// Adds the page keys and the screen-reader label around [child].
  Widget _wrap(Widget child) {
    Widget wrapped = child;
    if (widget.pageStep != null) {
      wrapped = CallbackShortcuts(
        bindings: <ShortcutActivator, VoidCallback>{
          const SingleActivator(LogicalKeyboardKey.pageUp): () => _page(1),
          const SingleActivator(LogicalKeyboardKey.pageDown): () => _page(-1),
        },
        child: wrapped,
      );
    }
    final String? label = widget.semanticLabel;
    return label == null ? wrapped : Semantics(label: label, child: wrapped);
  }
}

/// The thumb, at whatever angle [lean] is on when it paints.
class _LeaningThumbShape extends DiamondSliderThumbShape {
  const _LeaningThumbShape({
    required this.lean,
    required super.color,
    required super.borderColor,
    required super.size,
    required super.borderWidth,
  });

  final Animation<double> lean;

  @override
  double get angle => lean.value;
}

/// [insets] as start/end, for the given text direction.
EdgeInsetsDirectional _asDirectional(
  EdgeInsets insets,
  TextDirection direction,
) => direction == TextDirection.ltr
    ? EdgeInsetsDirectional.fromSTEB(
        insets.left,
        insets.top,
        insets.right,
        insets.bottom,
      )
    : EdgeInsetsDirectional.fromSTEB(
        insets.right,
        insets.top,
        insets.left,
        insets.bottom,
      );

/// The values of the scale's nodes, laid out under their diamonds.
class _ScaleLabels extends StatefulWidget {
  const _ScaleLabels({
    required this.nodes,
    required this.min,
    required this.max,
    required this.formatter,
    required this.endsOnly,
    required this.builder,
    required this.cache,
    required this.style,
    required this.startInset,
    required this.endInset,
  });

  final int nodes;
  final int min;
  final int max;
  final DiamondSliderLabelFormatter formatter;
  final bool endsOnly;
  final DiamondNodeLabelBuilder? builder;
  final bool cache;
  final TextStyle style;
  final double startInset;
  final double endInset;

  @override
  State<_ScaleLabels> createState() => _ScaleLabelsState();
}

class _ScaleLabelsState extends State<_ScaleLabels> {
  // The slider rebuilds on every step of a drag, but the labels depend on none
  // of that — so they and their measured height are kept until an input that
  // matters changes, rather than re-laid-out each frame.
  Map<int, String> _labels = const <int, String>{};
  double _height = 0;
  Object? _key;
  DiamondSliderLabelFormatter? _formatter;

  Widget? _cached;
  Object? _cachedKey;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _cached = null;
  }

  Widget _cachedBuild(BuildContext context) {
    final Object key = (
      widget.builder,
      widget.nodes,
      widget.min,
      widget.max,
      widget.endsOnly,
      widget.startInset,
      widget.endInset,
      Directionality.of(context),
    );
    if (_cached == null || key != _cachedKey) {
      _cachedKey = key;
      _cached = _built(context);
    }
    return _cached!;
  }

  bool _shown(int i) => !widget.endsOnly || i == 0 || i == widget.nodes - 1;

  void _refresh(BuildContext context) {
    final TextDirection direction = Directionality.of(context);
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final Object key = (
      widget.nodes,
      widget.min,
      widget.max,
      widget.endsOnly,
      widget.style,
      direction,
      scaler,
    );
    final bool sameLayout = key == _key;
    if (sameLayout && widget.formatter == _formatter) return;
    _key = key;
    _formatter = widget.formatter;
    final Map<int, String> labels = <int, String>{
      for (int i = 0; i < widget.nodes; i++)
        if (_shown(i))
          i: widget.formatter(
            DiamondPercentSlider.valueAtNode(
              index: i,
              nodes: widget.nodes,
              min: widget.min,
              max: widget.max,
            ),
          ),
    };
    // An inline formatter is a new function every build but says the same
    // thing, so what it returns decides whether to measure again.
    if (sameLayout && mapEquals(labels, _labels)) return;
    _labels = labels;
    // Every label is positioned, so the row needs a height of its own.
    // Measured across all of them, since a formatter is free to return labels
    // of differing heights (mixed scripts, a superscript, an emoji).
    double height = 0;
    for (final String label in _labels.values) {
      final TextPainter probe = TextPainter(
        text: TextSpan(text: label, style: widget.style),
        textDirection: direction,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      if (probe.height > height) height = probe.height;
      probe.dispose();
    }
    _height = height;
  }

  Widget _built(BuildContext context) {
    final bool rtl = Directionality.of(context) == TextDirection.rtl;
    return ExcludeSemantics(
      child: Padding(
        padding: EdgeInsetsDirectional.only(
          start: widget.startInset,
          end: widget.endInset,
        ),
        // The Stack is as tall as its tallest child, so the row needs no
        // measuring; each Align puts its child's start at the node's share of
        // the free width, and the translation moves it back by the rest of the
        // way to being centred on the node.
        child: Stack(
          clipBehavior: Clip.none,
          children: <Widget>[
            for (int i = 0; i < widget.nodes; i++)
              if (_shown(i))
                Align(
                  alignment: AlignmentDirectional(
                    2 * i / (widget.nodes - 1) - 1,
                    -1,
                  ),
                  heightFactor: 1,
                  child: FractionalTranslation(
                    translation: Offset(
                      (rtl ? -1 : 1) * (i / (widget.nodes - 1) - 0.5),
                      0,
                    ),
                    child: widget.builder!(
                      context,
                      i,
                      DiamondPercentSlider.valueAtNode(
                        index: i,
                        nodes: widget.nodes,
                        min: widget.min,
                        max: widget.max,
                      ),
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.builder != null) {
      return widget.cache ? _cachedBuild(context) : _built(context);
    }
    _refresh(context);
    final double height = _height;

    // Decoration: the slider itself announces its value, and a screen reader
    // reading the scale out as well would only be in the way.
    return ExcludeSemantics(
      child: Padding(
        padding: EdgeInsetsDirectional.only(
          start: widget.startInset,
          end: widget.endInset,
        ),
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double width = constraints.maxWidth;
            return SizedBox(
              width: width,
              height: height,
              child: Stack(
                // The end labels are centred on the track's ends, so half of
                // each hangs over the padding this widget sits inside.
                clipBehavior: Clip.none,
                children: <Widget>[
                  for (final MapEntry<int, String> label in _labels.entries)
                    // Directional, not `left`: under RTL the slider puts min
                    // on the right, and the labels have to follow the values
                    // rather than the pixels.
                    PositionedDirectional(
                      start: width * label.key / (widget.nodes - 1),
                      top: 0,
                      child: FractionalTranslation(
                        translation: const Offset(-0.5, 0),
                        child: Text(
                          label.value,
                          style: widget.style,
                          maxLines: 1,
                          softWrap: false,
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
