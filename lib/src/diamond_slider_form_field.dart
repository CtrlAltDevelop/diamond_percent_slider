import 'package:material_ui/material_ui.dart';

import 'diamond_percent_slider.dart';

/// A [DiamondPercentSlider] that takes part in a [Form]: it validates, saves
/// and resets with the other fields.
///
/// ```dart
/// DiamondSliderFormField(
///   initialValue: 10,
///   validator: (value) => value! > 50 ? 'Too much leverage' : null,
///   onSaved: (value) => leverage = value!,
/// )
/// ```
class DiamondSliderFormField extends FormField<int> {
  /// Creates a slider form field. [initialValue] defaults to [min] and is
  /// clamped into [min]–[max], and
  /// [onChanged] is optional: the field holds the value itself.
  DiamondSliderFormField({
    int? initialValue,
    this.min = 0,
    this.max = 100,
    this.step = 1,
    this.nodes = 5,
    this.showLabels = false,
    this.labelFormatter,
    this.semanticLabel,
    this.decoration = const InputDecoration(border: InputBorder.none),
    this.onChanged,
    super.validator,
    super.onSaved,
    super.autovalidateMode,
    super.enabled,
    super.restorationId,
    super.key,
  }) : super(
         initialValue: (initialValue ?? min).clamp(min, max),
         builder: (FormFieldState<int> field) {
           final DiamondSliderFormField widget =
               field.widget as DiamondSliderFormField;
           return InputDecorator(
             decoration: widget.decoration.copyWith(
               errorText: field.errorText,
               enabled: widget.enabled,
             ),
             child: DiamondPercentSlider(
               value: field.value!,
               min: widget.min,
               max: widget.max,
               step: widget.step,
               nodes: widget.nodes,
               showLabels: widget.showLabels,
               labelFormatter: widget.labelFormatter,
               semanticLabel: widget.semanticLabel,
               enabled: widget.enabled,
               onChanged: (int value) {
                 field.didChange(value);
                 widget.onChanged?.call(value);
               },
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

  /// Whether the nodes are labelled.
  final bool showLabels;

  /// Formats the labels and the bubble.
  final DiamondSliderLabelFormatter? labelFormatter;

  /// A label for screen readers.
  final String? semanticLabel;

  /// Decoration around the slider; the validation error is added to it.
  final InputDecoration decoration;

  /// Called with each new value.
  final ValueChanged<int>? onChanged;
}
