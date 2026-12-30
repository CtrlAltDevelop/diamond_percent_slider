import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'diamond_path.dart';

/// Draws the cached diamond of [size] centred on ([cx], [cy]).
void _drawDiamond(
  Canvas canvas,
  double cx,
  double cy,
  double size,
  Paint paint,
) {
  canvas
    ..save()
    ..translate(cx, cy)
    ..drawPath(diamondPathOfSize(size), paint)
    ..restore();
}

/// A slider track drawn as a row of diamonds joined by a line, filled up to
/// the thumb.
///
/// The nodes are placed against the track's real geometry rather than guessed
/// at, so they line up with the thumb exactly: node *i* of *n* sits where the
/// thumb sits at that fraction of the range. That holds under any thumb size,
/// overlay radius or text direction.
///
/// Usable on a plain [Slider] through [SliderTheme] — nothing here depends on
/// `DiamondPercentSlider`:
///
/// ```dart
/// SliderTheme(
///   data: SliderTheme.of(context).copyWith(
///     trackShape: const DiamondSliderTrackShape(
///       nodes: 5,
///       activeColor: Color(0xFF1F2937),
///       inactiveColor: Color(0xFFD1D5DB),
///     ),
///   ),
///   child: Slider(value: v, onChanged: onChanged),
/// )
/// ```
class DiamondSliderTrackShape extends SliderTrackShape
    with BaseSliderTrackShape {
  /// Creates a diamond scale of [nodes] nodes.
  ///
  /// [nodes] must be at least 2 — the two ends. Fewer would leave nothing to
  /// join.
  const DiamondSliderTrackShape({
    required this.nodes,
    required this.activeColor,
    required this.inactiveColor,
    this.nodeSize = 8,
    this.thickness = 2,
    this.activeGradient,
    this.positions,
    this.origin,
    this.secondaryColor,
  }) : assert(nodes >= 2, 'a scale needs at least its two ends'),
       assert(nodeSize > 0),
       assert(thickness > 0);

  /// How many diamonds sit on the track, ends included.
  final int nodes;

  /// The colour of the line and nodes up to the thumb.
  final Color activeColor;

  /// The colour of the line and nodes past the thumb.
  final Color inactiveColor;

  /// Each diamond's width and height.
  final double nodeSize;

  /// The thickness of the line joining the diamonds.
  final double thickness;

  /// Paints the filled part of the line and its reached nodes with this
  /// gradient, laid across the whole track, instead of [activeColor]. The
  /// gradient is mirrored under right-to-left text.
  final Gradient? activeGradient;

  /// Where each node sits, from 0 at the minimum to 1 at the maximum, in
  /// ascending order; [nodes] long. Null spaces them evenly.
  final List<double>? positions;

  /// Fill from this point, from 0 to 1, to the thumb instead of from the
  /// minimum end.
  final double? origin;

  /// Fills the span between the thumb and the slider's `secondaryTrackValue`
  /// with this colour. Null leaves that value unpainted.
  final Color? secondaryColor;

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required TextDirection textDirection,
    required Offset thumbCenter,
    Offset? secondaryOffset,
    bool isDiscrete = false,
    bool isEnabled = false,
    double additionalActiveTrackHeight = 2,
  }) {
    final Rect track = getPreferredRect(
      parentBox: parentBox,
      offset: offset,
      sliderTheme: sliderTheme,
      isEnabled: isEnabled,
      isDiscrete: isDiscrete,
    );
    if (track.width <= 0) return;

    // Everything between the near edge and the thumb is filled. Which edge is
    // near depends on the text direction, and the framework has already put
    // the thumb on the correct side for it.
    final bool ltr = textDirection == TextDirection.ltr;
    final double anchor = origin == null
        ? (ltr ? track.left : track.right)
        : (ltr
              ? track.left + origin! * track.width
              : track.right - origin! * track.width);
    paintDiamondScale(
      context.canvas,
      track,
      positions: positions,
      nodes: nodes,
      nodeSize: nodeSize,
      thickness: thickness,
      activeColor: activeColor,
      inactiveColor: inactiveColor,
      activeGradient: activeGradient,
      textDirection: textDirection,
      activeStart: math.min(anchor, thumbCenter.dx),
      activeEnd: math.max(anchor, thumbCenter.dx),
      secondaryColor: secondaryOffset == null ? null : secondaryColor,
      secondaryStart: secondaryOffset == null
          ? null
          : math.min(thumbCenter.dx, secondaryOffset.dx),
      secondaryEnd: secondaryOffset == null
          ? null
          : math.max(thumbCenter.dx, secondaryOffset.dx),
    );
  }
}

/// Paints the joined diamonds of a scale across [track], filled between
/// [activeStart] and [activeEnd]. Shared by the single and range tracks.
///
/// With a [secondaryColor], the part of [secondaryStart]–[secondaryEnd] outside
/// the filled part is drawn in it.
void paintDiamondScale(
  Canvas canvas,
  Rect track, {
  required int nodes,
  required double nodeSize,
  required double thickness,
  required Color activeColor,
  required Color inactiveColor,
  required double activeStart,
  required double activeEnd,
  Gradient? activeGradient,
  TextDirection textDirection = TextDirection.ltr,
  List<double>? positions,
  Color? secondaryColor,
  double? secondaryStart,
  double? secondaryEnd,
}) {
  // Rounding slack, so a node sitting exactly under the thumb counts as
  // reached rather than falling on the wrong side of a float comparison.
  const double epsilon = 0.5;
  final double cy = track.center.dy;
  final Paint activeLine = Paint()
    ..color = activeColor
    ..strokeWidth = thickness
    ..strokeCap = StrokeCap.butt
    ..style = PaintingStyle.stroke;
  final Paint inactiveLine = Paint()
    ..color = inactiveColor
    ..strokeWidth = thickness
    ..strokeCap = StrokeCap.butt
    ..style = PaintingStyle.stroke;
  final Paint activeFill = Paint()..color = activeColor;
  if (activeGradient != null) {
    final Shader shader = activeGradient.createShader(
      track,
      textDirection: textDirection,
    );
    activeLine.shader = shader;
    activeFill.shader = shader;
  }
  final Paint inactiveFill = Paint()..color = inactiveColor;

  void line(double from, double to, Paint paint) {
    if (to - from <= 0) return;
    canvas.drawLine(Offset(from, cy), Offset(to, cy), paint);
  }

  final bool hasSecondary =
      secondaryColor != null && secondaryStart != null && secondaryEnd != null;
  final Paint? secondaryLine = hasSecondary
      ? (Paint()
          ..color = secondaryColor
          ..strokeWidth = thickness
          ..style = PaintingStyle.stroke)
      : null;
  final Paint? secondaryFill = hasSecondary
      ? (Paint()..color = secondaryColor)
      : null;

  final double spacing = track.width / (nodes - 1);
  final bool rtl = textDirection == TextDirection.rtl;
  // Left to right on screen, whichever way the values run.
  final List<double> centres = positions == null
      ? List<double>.generate(nodes, (int i) => track.left + i * spacing)
      : <double>[
          for (final double share in rtl ? positions.reversed : positions)
            track.left + (rtl ? 1 - share : share) * track.width,
        ];

  for (int i = 0; i < nodes - 1; i++) {
    final double start = centres[i];
    final double end = centres[i + 1];
    // Split into at most three runs, so a segment straddling the thumb is
    // part filled and part not.
    line(start, math.min(end, activeStart), inactiveLine);
    line(math.max(start, activeStart), math.min(end, activeEnd), activeLine);
    line(math.max(start, activeEnd), end, inactiveLine);
    if (secondaryLine != null) {
      final double from = math.max(start, secondaryStart!);
      final double to = math.min(end, secondaryEnd!);
      line(from, math.min(to, activeStart), secondaryLine);
      line(math.max(from, activeEnd), to, secondaryLine);
    }
  }

  for (int i = 0; i < nodes; i++) {
    final double cx = centres[i];
    final bool reached =
        cx >= activeStart - epsilon && cx <= activeEnd + epsilon;
    final bool buffered =
        secondaryFill != null &&
        cx >= secondaryStart! - epsilon &&
        cx <= secondaryEnd! + epsilon;
    final Paint fill = reached
        ? activeFill
        : (buffered ? secondaryFill : inactiveFill);
    _drawDiamond(canvas, cx, cy, nodeSize, fill);
  }
}

/// A slider thumb drawn as a diamond that leans the way it is being dragged.
///
/// [angle] is set by the widget from the drag direction and animated, so the
/// thumb tips into the movement and returns to level when released. Hold it at
/// `0` for a thumb that never tilts.
class DiamondSliderThumbShape extends SliderComponentShape {
  /// Creates a diamond thumb.
  const DiamondSliderThumbShape({
    required this.color,
    required this.borderColor,
    this.size = 14,
    this.borderWidth = 1.5,
    this.angle = 0,
  }) : assert(size > 0),
       assert(borderWidth >= 0);

  /// The diamond's width and height, and the size the track is inset by.
  final double size;

  /// The diamond's fill.
  final Color color;

  /// The diamond's outline, drawn only when [borderWidth] is above zero.
  final Color borderColor;

  /// The outline's width. `0` drops it.
  final double borderWidth;

  /// How far the diamond is rotated, in radians.
  final double angle;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => Size.square(size);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final Canvas canvas = context.canvas;
    // The outline straddles the path, so the diamond is inset by half its
    // width — otherwise a thick border grows the thumb past its stated size.
    final double drawn = size - borderWidth;
    final Path path = diamondPathOfSize(drawn <= 0 ? size : drawn);

    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(angle)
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

/// A slider tick mark drawn as a small diamond.
///
/// `DiamondPercentSlider` does not use this — its diamonds come from
/// [DiamondSliderTrackShape], which draws a fixed number of them however many
/// divisions the slider has. It is here for a plain [Slider] with few enough
/// divisions to want one mark each.
class DiamondSliderTickMarkShape extends SliderTickMarkShape {
  /// Creates a diamond tick mark.
  const DiamondSliderTickMarkShape({required this.color, this.size = 8})
    : assert(size > 0);

  /// The diamond's width and height.
  final double size;

  /// The diamond's fill.
  final Color color;

  @override
  Size getPreferredSize({
    required SliderThemeData sliderTheme,
    required bool isEnabled,
  }) => Size.square(size);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required Offset thumbCenter,
    required bool isEnabled,
    required TextDirection textDirection,
  }) => _drawDiamond(
    context.canvas,
    center.dx,
    center.dy,
    size,
    Paint()..color = color,
  );
}

/// A slider value indicator drawn as a rounded bubble above the thumb, which
/// scales and fades in as the thumb is pressed.
///
/// Unlike the framework's, it is a plain rectangle rather than a teardrop, it
/// sits a fixed gap above the thumb, and the whole bubble — text included —
/// fades together.
class DiamondSliderValueIndicatorShape extends SliderComponentShape {
  /// Creates a bubble indicator.
  const DiamondSliderValueIndicatorShape({
    required this.color,
    this.radius = 6,
    this.gap = 8,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    this.minWidth = 30,
    this.vertical = false,
  }) : assert(radius >= 0),
       assert(minWidth >= 0);

  /// The bubble's fill.
  final Color color;

  /// The bubble's corner radius.
  final double radius;

  /// The gap between the thumb and the bubble's bottom edge.
  final double gap;

  /// The inset between the text and the bubble's edges.
  final EdgeInsets padding;

  /// The narrowest the bubble may be, however short its text.
  final double minWidth;

  /// Whether the slider is turned a quarter anticlockwise, in which case the
  /// bubble is turned back and sits to the left of the thumb.
  final bool vertical;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      Size(minWidth, padding.vertical + gap);

  Size _sizeFor(TextPainter labelPainter) {
    labelPainter.layout();
    final Size text = labelPainter.size;
    return Size(
      math.max(text.width + padding.horizontal, minWidth),
      text.height + padding.vertical,
    );
  }

  @override
  void paint(
    PaintingContext context,
    Offset thumbCenter, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final double t = activationAnimation.value;
    if (t == 0) return;

    final Canvas canvas = context.canvas;
    final Size bubble = _sizeFor(labelPainter);
    // Kept on screen at the ends of a slider that sits near an edge.
    double shift = 0;
    if (!vertical &&
        parentBox.attached &&
        parentBox.hasSize &&
        bubble.width < sizeWithOverflow.width) {
      final double x = parentBox.localToGlobal(thumbCenter).dx;
      final double half = bubble.width / 2;
      shift = x.clamp(half, sizeWithOverflow.width - half) - x;
    }
    final Offset origin = vertical
        ? thumbCenter + Offset(-bubble.width - gap, -bubble.height / 2)
        : thumbCenter + Offset(shift - bubble.width / 2, -bubble.height - gap);
    final Rect rect = origin & bubble;
    if (vertical) {
      canvas
        ..save()
        ..translate(thumbCenter.dx, thumbCenter.dy)
        ..rotate(math.pi / 2)
        ..translate(-thumbCenter.dx, -thumbCenter.dy);
    }

    // One layer for the whole bubble, so the text fades with the background
    // rather than appearing at full strength over a translucent box.
    // Only a partly faded bubble needs the layer; an opaque one looks the same
    // without it.
    if (t < 1) {
      canvas.saveLayer(
        rect.inflate(radius),
        Paint()..color = const Color(0xFF000000).withValues(alpha: t),
      );
    }
    canvas
      ..save()
      ..translate(thumbCenter.dx, thumbCenter.dy)
      ..scale(0.8 + 0.2 * t)
      ..translate(-thumbCenter.dx, -thumbCenter.dy)
      ..drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(radius)),
        Paint()..color = color,
      );
    labelPainter.paint(
      canvas,
      origin +
          Offset(
            (bubble.width - labelPainter.width) / 2,
            (bubble.height - labelPainter.height) / 2,
          ),
    );
    canvas.restore();
    if (t < 1) canvas.restore();
    if (vertical) canvas.restore();
  }
}
