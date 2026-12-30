import 'package:flutter/foundation.dart' show listEquals, mapEquals;
import 'package:material_ui/material_ui.dart';

import 'diamond_percent_slider.dart'
    show DiamondNodeLabelBuilder, DiamondSliderLabelFormatter;

/// Whether [values] ascend strictly from [min] to [max]; null is fine.
bool diamondNodeValuesAreValid(List<int>? values, int min, int max) {
  if (values == null) return true;
  if (values.length < 2 || values.first != min || values.last != max) {
    return false;
  }
  for (int i = 1; i < values.length; i++) {
    if (values[i] <= values[i - 1]) return false;
  }
  return true;
}

/// The values of a scale's nodes, laid out beside their diamonds. Internal to
/// the package.
class DiamondScaleLabels extends StatefulWidget {
  /// Creates the labels for [values], each at its share of the track in
  /// [positions].
  const DiamondScaleLabels({
    required this.values,
    required this.positions,
    required this.formatter,
    required this.endsOnly,
    required this.style,
    required this.startInset,
    required this.endInset,
    this.axis = Axis.horizontal,
    this.builder,
    this.cache = false,
    this.onTapValue,
    super.key,
  });

  /// The value at each node.
  final List<int> values;

  /// How far along the track each node sits, from 0 to 1.
  final List<double> positions;

  /// Formats a label when there is no [builder].
  final DiamondSliderLabelFormatter formatter;

  /// Whether only the two end labels are shown.
  final bool endsOnly;

  /// Builds a label widget instead of text.
  final DiamondNodeLabelBuilder? builder;

  /// Whether what [builder] returns is kept between builds.
  final bool cache;

  /// The text style of the labels.
  final TextStyle style;

  /// The track's inset at the minimum end.
  final double startInset;

  /// The track's inset at the maximum end.
  final double endInset;

  /// Which way the scale runs. Vertical runs from the bottom up.
  final Axis axis;

  /// Called with the value of the label nearest a tap on the labels.
  final ValueChanged<int>? onTapValue;

  @override
  State<DiamondScaleLabels> createState() => _DiamondScaleLabelsState();
}

class _DiamondScaleLabelsState extends State<DiamondScaleLabels> {
  // The slider rebuilds on every step of a drag, but the labels depend on none
  // of that — so they and their measured height are kept until an input that
  // matters changes, rather than re-laid-out each frame.
  Map<int, String> _labels = const <int, String>{};
  double _height = 0;
  Object? _key;
  List<int> _values = const <int>[];
  DiamondSliderLabelFormatter? _formatter;

  Widget? _cached;
  Object? _cachedKey;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _cached = null;
  }

  bool get _vertical => widget.axis == Axis.vertical;

  Iterable<int> get _shown => widget.endsOnly
      ? <int>[0, widget.values.length - 1]
      : Iterable<int>.generate(widget.values.length);

  Widget _cachedBuild(BuildContext context) {
    final Object key = (
      widget.builder,
      widget.values.join(','),
      widget.positions.join(','),
      widget.endsOnly,
      widget.startInset,
      widget.endInset,
      widget.axis,
      Directionality.of(context),
    );
    if (_cached == null || key != _cachedKey) {
      _cachedKey = key;
      _cached = _aligned(context);
    }
    return _cached!;
  }

  void _refresh(BuildContext context) {
    final TextDirection direction = Directionality.of(context);
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final Object key = (widget.endsOnly, widget.style, direction, scaler);
    final bool sameLayout = key == _key && listEquals(widget.values, _values);
    if (sameLayout && widget.formatter == _formatter) return;
    _key = key;
    _values = widget.values;
    _formatter = widget.formatter;
    final Map<int, String> labels = <int, String>{
      for (final int i in _shown) i: widget.formatter(widget.values[i]),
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

  Widget _text(String label) =>
      Text(label, style: widget.style, maxLines: 1, softWrap: false);

  /// Labels placed by alignment, so the stack sizes itself to them. Used for
  /// widgets, and for either kind on a vertical scale.
  Widget _aligned(BuildContext context) {
    final bool rtl = Directionality.of(context) == TextDirection.rtl;
    return Stack(
      // Each Align puts its child's start at the node's share of the free
      // room, and the translation moves it back by the rest of the way to
      // being centred on the node.
      clipBehavior: Clip.none,
      children: <Widget>[
        for (final int i in _shown)
          Align(
            alignment: _vertical
                ? AlignmentDirectional(-1, 1 - 2 * widget.positions[i])
                : AlignmentDirectional(2 * widget.positions[i] - 1, -1),
            widthFactor: _vertical ? 1 : null,
            heightFactor: _vertical ? null : 1,
            child: FractionalTranslation(
              translation: _vertical
                  ? Offset(0, 0.5 - widget.positions[i])
                  : Offset((rtl ? -1 : 1) * (widget.positions[i] - 0.5), 0),
              child:
                  widget.builder?.call(context, i, widget.values[i]) ??
                  _text(widget.formatter(widget.values[i])),
            ),
          ),
      ],
    );
  }

  Widget _positioned(BuildContext context) {
    _refresh(context);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth;
        return SizedBox(
          width: width,
          height: _height,
          child: Stack(
            // The end labels are centred on the track's ends, so half of each
            // hangs over the padding this widget sits inside.
            clipBehavior: Clip.none,
            children: <Widget>[
              for (final MapEntry<int, String> label in _labels.entries)
                // Directional, not `left`: under RTL the slider puts min on
                // the right, and the labels have to follow the values rather
                // than the pixels.
                PositionedDirectional(
                  start: width * widget.positions[label.key],
                  top: 0,
                  child: FractionalTranslation(
                    translation: const Offset(-0.5, 0),
                    child: _text(label.value),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  void _handleTap(BuildContext context, Offset at) {
    final Size size = (context.findRenderObject()! as RenderBox).size;
    final double length = _vertical ? size.height : size.width;
    final double track = length - widget.startInset - widget.endInset;
    if (track <= 0) return;
    final bool rtl = Directionality.of(context) == TextDirection.rtl;
    final double fromStart = _vertical
        ? length - at.dy
        : (rtl ? length - at.dx : at.dx);
    final double share = (fromStart - widget.startInset) / track;
    double distance(int i) => (widget.positions[i] - share).abs();
    final int nearest = _shown.reduce(
      (int a, int b) => distance(a) <= distance(b) ? a : b,
    );
    widget.onTapValue?.call(widget.values[nearest]);
  }

  @override
  Widget build(BuildContext context) {
    final Widget labels = widget.builder != null && widget.cache
        ? _cachedBuild(context)
        : widget.builder != null || _vertical
        ? _aligned(context)
        : _positioned(context);
    final Widget inset = Padding(
      padding: _vertical
          ? EdgeInsets.only(top: widget.endInset, bottom: widget.startInset)
          : EdgeInsetsDirectional.only(
              start: widget.startInset,
              end: widget.endInset,
            ),
      child: labels,
    );
    // Decoration: the slider itself announces its value, and a screen reader
    // reading the scale out as well would only be in the way.
    return ExcludeSemantics(
      child: widget.onTapValue == null
          ? inset
          : Builder(
              builder: (BuildContext context) => GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (TapUpDetails details) =>
                    _handleTap(context, details.localPosition),
                child: inset,
              ),
            ),
    );
  }
}
