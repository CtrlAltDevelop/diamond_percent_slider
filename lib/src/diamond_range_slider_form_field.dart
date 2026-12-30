import 'package:material_ui/material_ui.dart';

import 'diamond_percent_slider.dart' show DiamondSliderLabelFormatter;
import 'diamond_range_slider.dart';

/// A [DiamondRangeSlider] that takes part in a [Form]: it validates, saves and
/// resets with the other fields. Its value is a `(start, end)` record.
///
/// ```dart
/// DiamondRangeSliderFormField(
///   initialStart: 20,
///   initialEnd: 60,
///   validator: (range) => range!.$2 - range.$1 < 10 ? 'Too narrow' : null,
///   onSaved: (range) => limits = range!,
/// )
/// ```
class DiamondRangeSliderFormField extends FormField<(int, int)> {
  /// Creates a range form field. The initial range defaults to [min]–[max] and
  /// is clamped into it.
  DiamondRangeSliderFormField({
    int? initialStart,
    int? initialEnd,
    this.min = 0,
    this.max = 100,
    this.step = 1,
    this.nodes = 5,
    this.minGap = 0,
    this.maxGap,
    this.showLabels = false,
    this.labelFormatter,
    this.semanticLabel,
    this.decoration = const InputDecoration(border: InputBorder.none),
    this.onChanged,
    super.validator,
    super.onSaved,
    super.autovalidateMode,
    super.enabled,
    super.key,
  }) : assert(
         (initialStart ?? min) <= (initialEnd ?? max),
         'initialStart cannot be above initialEnd',
       ),
       super(
         initialValue: (
           (initialStart ?? min).clamp(min, max),
           (initialEnd ?? max).clamp(min, max),
         ),
         builder: (FormFieldState<(int, int)> field) {
           final DiamondRangeSliderFormField widget =
               field.widget as DiamondRangeSliderFormField;
           final (int start, int end) = field.value!;
           return InputDecorator(
             decoration: widget.decoration.copyWith(
               errorText: field.errorText,
               enabled: widget.enabled,
             ),
             child: DiamondRangeSlider(
               start: start,
               end: end,
               min: widget.min,
               max: widget.max,
               step: widget.step,
               nodes: widget.nodes,
               minGap: widget.minGap,
               maxGap: widget.maxGap,
               showLabels: widget.showLabels,
               labelFormatter: widget.labelFormatter,
               semanticLabel: widget.semanticLabel,
               onChanged: widget.enabled
                   ? (int s, int e) {
                       field.didChange((s, e));
                       widget.onChanged?.call(s, e);
                     }
                   : null,
             ),
           );
         },
       );

  /// The lowest value.
  final int min;

  /// The highest value.
  final int max;

  /// The gap between selectable values.
  final int step;

  /// How many diamonds the scale is drawn with.
  final int nodes;

  /// The smallest distance between the thumbs.
  final int minGap;

  /// The largest distance between the thumbs; null is no limit.
  final int? maxGap;

  /// Whether the nodes are labelled.
  final bool showLabels;

  /// Formats the labels and the bubbles.
  final DiamondSliderLabelFormatter? labelFormatter;

  /// A label for screen readers.
  final String? semanticLabel;

  /// Decoration around the slider; the validation error is added to it.
  final InputDecoration decoration;

  /// Called with each new range.
  final DiamondRangeChanged? onChanged;
}
