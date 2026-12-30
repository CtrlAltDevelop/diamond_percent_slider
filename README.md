# diamond_percent_slider

<p align="center">
  <a href="https://ctrlaltdev.me/diamond_percent_slider/">
    <img src="https://img.shields.io/badge/%E2%96%B6_LIVE_DEMO-Try_it_in_your_browser-0175C2?style=for-the-badge&logo=flutter&logoColor=white&labelColor=0F172A" alt="Live demo: try it in your browser" height="44">
  </a>
</p>

[![pub package](https://img.shields.io/pub/v/diamond_percent_slider.svg)](https://pub.dev/packages/diamond_percent_slider)
[![pub points](https://img.shields.io/pub/points/diamond_percent_slider)](https://pub.dev/packages/diamond_percent_slider/score)
[![pub likes](https://img.shields.io/pub/likes/diamond_percent_slider)](https://pub.dev/packages/diamond_percent_slider/score)
[![CI](https://github.com/CtrlAltDevelop/diamond_percent_slider/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/CtrlAltDevelop/diamond_percent_slider/actions/workflows/ci.yml?query=branch%3Amain)
[![license: BSD-3-Clause](https://img.shields.io/badge/license-BSD--3--Clause-blue.svg)](https://github.com/CtrlAltDevelop/diamond_percent_slider/blob/main/LICENSE)
[![live demo](https://img.shields.io/badge/demo-live-brightgreen)](https://ctrlaltdev.me/diamond_percent_slider/)
[![Dart](https://img.shields.io/badge/Dart-%5E3.12-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Flutter](https://img.shields.io/badge/Flutter-%E2%89%A53.44-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![last commit](https://img.shields.io/github/last-commit/CtrlAltDevelop/diamond_percent_slider/main)](https://github.com/CtrlAltDevelop/diamond_percent_slider/commits/main)

A Material-style integer slider with a diamond track, diamond ticks and a
thumb that gently tilts in the direction of travel. It is designed for
percentage, leverage and other compact numeric choices, while retaining the
keyboard interaction and accessibility behaviour of Flutter's `Slider`.

![Diamond sliders at three settings](screenshots/slider.png)

![The thumb tilts with left and right swipes](screenshots/tilt-on-swipe.gif)

## Features

* Integer ranges with guaranteed step snapping.
* A configurable number of scale nodes, independent of the selectable step.
* Optional labels and independent value-indicator formatting.
* Light/dark colour defaults plus `DiamondSliderTheme` for app-wide styling.
* A disabled state, keyboard controls and screen-reader value semantics.
* Right-to-left layouts, where the scale and its labels mirror, and the thumb
  still leans the way the finger moves.
* A haptic tick on each step change, off with `enableFeedback: false`.
* A value bubble shown while dragging, or always, or never, with
  `showValueIndicator`.
* `snapToNodes` settles the thumb on the nearest scale node on release, and
  `nodeFeedback` plays a stronger haptic when the value lands on one.
* `DiamondSliderController` animates the value from code with `animateTo`.
* `pageStep` adds PageUp/PageDown keys; `semanticLabel` names the slider for
  screen readers.
* `DiamondRangeSlider`, a two-thumb range version of the same scale, with
  scale labels (`showLabels`), its own colours and `activeGradient`, and a
  `minGap` / `maxGap` between the thumbs.
* `axis: Axis.vertical`, rising from the bottom.
* `tapLabelsToJump` moves the value to a tapped scale label.
* `resetValue` returns to a default on a double tap of the thumb.
* `fillOrigin` fills from a point such as zero on a negative-to-positive scale.
* `softMax` caps what the user can reach below the end of the scale.
* `nodeValues` puts the diamonds at your own, unevenly spaced values.
* `DiamondSliderFormField` validates, saves and resets with a `Form`.
* `cacheNodeLabels` keeps `nodeLabelBuilder` widgets between drag steps.
* `softMin`, the lower counterpart of `softMax`.
* `secondaryValue` shows a second value on the track, in `secondaryColor`.
* `activeColorBuilder` colours the slider by its value.
* `homeEndKeys` and `enableScrollWheel` for keyboard and mouse users.
* The range slider also runs vertically and takes `snapToNodes`,
  `nodeFeedback`, `nodeValues`, `nodeLabelBuilder` and `onChangeStart`.
* `DiamondRangeSliderController` animates a range from code.
* `DiamondRangeSliderFormField` for a range inside a `Form`.
* Public track, thumb, tick-mark and value-indicator shapes for use with a
  plain `Slider`.

## Install

```yaml
dependencies:
  diamond_percent_slider: ">=1.7.0 <2.0.0"
  material_ui: ">=1.0.0 <2.0.0"
```

The package requires Dart 3.12.0 / Flutter 3.44.0 or newer and uses `material_ui`
for its Material primitives. That covers Android, iOS, macOS, Windows and
Linux; web is not among them, because `material_ui` reaches for `dart:io`.

## Usage

```dart
int leverage = 25;

DiamondPercentSlider(
  value: leverage,
  min: 5,
  max: 100,
  step: 5,
  nodes: 5,
  showLabels: true,
  labelFormatter: (value) => '${value}x',
  onChanged: (value) => setState(() => leverage = value),
)
```

On a narrow slider, `showEndLabelsOnly: true` labels just the two ends.

`step`, `nodes` and the per-instance colours cover the rest of the shape of the
control, including a disabled slider, which dims its labels along with it:

![Coarse steps, a custom tint, and the disabled state](screenshots/variants.png)

No setup is required: colours derive from the ambient `ColorScheme`. To style
every slider, register a `DiamondSliderTheme` in `ThemeData.extensions`:

```dart
ThemeData(
  extensions: const [
    DiamondSliderTheme(
      activeColor: Color(0xFF16A34A),
      inactiveColor: Color(0xFFE5E7EB),
      indicatorColor: Color(0xFF166534),
    ),
  ],
)
```

The defaults follow the theme's brightness, so a dark app needs no extra
configuration:

![The default colours in a dark theme](screenshots/dark.png)

`labelFormatter`, `indicatorFormatter` and `semanticFormatter` let the scale,
value bubble and screen-reader announcement use the wording appropriate to
your domain. See the runnable [example](example) for light, dark, disabled and
custom-colour variants.

### Range, snapping and keys

```dart
DiamondRangeSlider(
  start: low,
  end: high,
  step: 5,
  onChanged: (s, e) => setState(() {
    low = s;
    high = e;
  }),
)

DiamondPercentSlider(
  value: percent,
  snapToNodes: true,
  nodeFeedback: true,
  pageStep: 10,
  semanticLabel: 'Leverage',
  onChanged: (v) => setState(() => percent = v),
)
```

### Vertical, limits and forms

```dart
// A vertical slider needs a bounded height.
SizedBox(
  height: 240,
  child: DiamondPercentSlider(
    value: offset,
    min: -50,
    max: 50,
    axis: Axis.vertical,
    fillOrigin: 0,
    softMax: 40,
    resetValue: 0,
    showLabels: true,
    tapLabelsToJump: true,
    onChanged: (v) => setState(() => offset = v),
  ),
)

DiamondPercentSlider(
  value: leverage,
  min: 1,
  max: 100,
  nodeValues: const [1, 5, 10, 25, 100],
  onChanged: (v) => setState(() => leverage = v),
)

DiamondSliderFormField(
  initialValue: 10,
  validator: (v) => v! > 50 ? 'Too much leverage' : null,
  onSaved: (v) => leverage = v!,
)
```

`cacheNodeLabels: true` is for a `nodeLabelBuilder` that is a stable function
and does not read the host's own state.

### Risk colours, a second value, desktop input

```dart
DiamondPercentSlider(
  value: leverage,
  softMin: 5,
  secondaryValue: suggested,
  activeColorBuilder: (v) => v > 50 ? Colors.red : Colors.green,
  homeEndKeys: true,
  enableScrollWheel: true,
  onChanged: (v) => setState(() => leverage = v),
)
```

A wheel over the slider moves it one `step` a notch; at a limit the scroll is
left to whatever is behind.

### More on ranges

```dart
final controller = DiamondRangeSliderController();

DiamondRangeSlider(
  start: low,
  end: high,
  controller: controller,
  snapToNodes: true,
  nodeFeedback: true,
  nodeValues: const [0, 10, 25, 50, 100],
  showLabels: true,
  onChangeStart: (s, e) {},
  onChanged: (s, e) => setState(() {
    low = s;
    high = e;
  }),
)

controller.animateTo(10, 50);

DiamondRangeSliderFormField(
  initialStart: 20,
  initialEnd: 60,
  validator: (range) => range!.$2 - range.$1 < 10 ? 'Too narrow' : null,
  onSaved: (range) => limits = range!,
)
```

Give it `axis: Axis.vertical` and a bounded height for an upright range.

### Formatting and localisation

The default formatter is `'$value%'` — ASCII digits and a trailing sign, in
that order. It is deliberately not locale-aware: a package that guessed at
number formatting would be wrong in more places than it was right. Pass a
formatter for anything else, including localised digits and separators — with
`intl` in your own app, for instance:

```dart
final locale = Localizations.localeOf(context).toString();
final format = NumberFormat.percentPattern(locale);

DiamondPercentSlider(
  value: percent,
  labelFormatter: (value) => format.format(value / 100),
  onChanged: (value) => setState(() => percent = value),
)
```

### Scale labels and width

Each label is centred on its node, and nothing elides or drops them: at a large
text scale, a narrow slider or a long formatter, adjacent labels can meet. The
node count is the dial for that — `nodes: 3` on a narrow slider reads better
than five crowded labels — and it is the host's call, because only the host
knows how much room the slider has. `MediaQuery.textScalerOf(context)` is
already honoured in the labels' height, so a layout that reacts to text scale
can lower `nodes` alongside it.

## Development

Run `flutter analyze` and `flutter test` from the package root. CI runs both
on every pull request into `main`, plus `dart format`, the example, a CHANGELOG
entry for the version in `pubspec.yaml` and `pana` with no points lost — the
shared gate in
[CtrlAltDevelop/ci-workflows](https://github.com/CtrlAltDevelop/ci-workflows).

Golden tests under `test/goldens` cover what the slider paints. Their baselines
are macOS-rendered, so CI skips them with `--exclude-tags golden` and they stay
a local pre-release check. Regenerate after an intended visual change:

```sh
flutter test --update-goldens
```

The example's golden tests regenerate the README screenshots — every image
here except the hand-recorded tilt animation — with:

```sh
cd example
flutter test --update-goldens test/screenshots_test.dart
```

Issues and contributions are welcome in the package repository.

## License

BSD-3-Clause — see [LICENSE](LICENSE).
