import 'package:diamond_percent_slider/diamond_percent_slider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

export 'new_features_test.dart' show Held, drag, onTrack, themeOf, trackOf;

Widget host(Widget child, {TextDirection direction = TextDirection.ltr}) =>
    MaterialApp(
      home: Directionality(
        textDirection: direction,
        child: Scaffold(
          body: Center(child: SizedBox(width: 400, child: child)),
        ),
      ),
    );

/// The range currently on the range slider, after [tester] has pumped.
RangeValues rangeOf(WidgetTester tester) =>
    tester.widget<RangeSlider>(find.byType(RangeSlider)).values;

/// The single slider's thumb.
DiamondSliderThumbShape thumbOf(WidgetTester tester) =>
    tester.widget<SliderTheme>(find.byType(SliderTheme)).data.thumbShape!
        as DiamondSliderThumbShape;
