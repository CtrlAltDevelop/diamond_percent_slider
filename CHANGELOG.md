## 1.7.0 - 2026-12-30

**Added**

* `DiamondPercentSlider`: `softMin`, `secondaryValue`, `secondaryColor`,
  `activeColorBuilder`, `homeEndKeys` and `enableScrollWheel`.
* `DiamondRangeSlider`: `axis` (vertical), `snapToNodes`, `nodeFeedback`,
  `nodeValues`, `nodeLabelBuilder`, `onChangeStart` and `controller`.
* `DiamondRangeSliderController` and `DiamondRangeSliderFormField`.
* `DiamondSliderTrackShape.secondaryColor`, and `paintDiamondScale` takes a
  secondary span.

**Performance**

* The tilt disposes each animation it replaces, instead of leaving one more
  listener on the controller every time the drag changes direction.
* `DiamondSliderTheme` has value equality, so an equal theme built inline no
  longer counts as a theme change.

**Fixed**

* Arrow keys and screen-reader steps are no longer snapped straight back by
  `snapToNodes`.
* PageUp and PageDown no longer leave the thumb tilted. They now report
  `onChangeStart` and `onChangeEnd`, as the arrow keys do.
* PageUp no longer lowers a value that is already above `softMax`.
* `onChangeStart` reports the real value when it is above `softMax`.
* The value bubble stays on screen at the ends of a horizontal slider near a
  screen edge.
* `DiamondSliderFormField` clamps `initialValue`, so it never saves a value off
  the scale.
* A double tap to `resetValue` reports `onChangeStart`, ticks like any other
  change, stops a running `animateTo`, and does nothing when already there.

## 1.6.1

No change to the package's API or behaviour.

- Search engines: canonical URL, clearer title, description and introduction on the published web page.
- CI: updated the GitHub Actions versions used by the workflows.

## 1.6.0

**Added**

* `DiamondRangeSlider`: `showLabels`, `showEndLabelsOnly`, per-instance
  colours, `labelStyle`, `activeGradient`, `minGap` and `maxGap`.
* `DiamondPercentSlider`: `axis` (vertical), `tapLabelsToJump`, `resetValue`,
  `fillOrigin`, `softMax`, `nodeValues` and `cacheNodeLabels`.
* `DiamondSliderFormField`.
* `DiamondSliderTrackShape.positions` and `.origin`, and
  `DiamondSliderValueIndicatorShape.vertical`.

**Performance**

* Labels are not re-measured when an inline formatter returns the same text.
* The thumb tilt repaints the slider instead of rebuilding it each frame.
* A fully shown value bubble is painted without a layer.

**Fixed**

* `animateTo` completes when interrupted or when the slider is removed.
* Disabling the slider stops a running `animateTo`.
* A controller moved to another slider is no longer detached by the old one.
  `DiamondSliderController.detach` takes an optional callback.
* The range slider honours `indicatorTextStyle`.
* A node that falls between two steps plays the node haptic on the step it
  settles on.

## 1.5.0

**Added**

* `DiamondRangeSlider`: two thumbs selecting an integer range, on the same
  diamond scale, with step snapping, haptics, bubbles and semantics.
* `snapToNodes`: releasing the thumb settles it on the nearest scale node.
* `nodeFeedback`: a stronger haptic when the value lands on a node.
* `pageStep`: PageUp and PageDown move the value by that much while focused.
* `activeGradient`: paints the filled part of the track with a gradient.
* `nodeLabelBuilder`: builds the label shown under each scale node.
* `semanticLabel`: a label for screen readers.
* `DiamondSliderController`: `animateTo` glides the value to a target, each
  step arriving through `onChanged`.

**Changed**

* The diamond `Path` is cached per size and reused, instead of rebuilt for
  every node on every paint. The public API is unchanged.

## 1.4.2

- Licensed under BSD-3-Clause. Requires a newer Dart SDK and Flutter; dependencies upgraded. No change to the public API.

## 1.4.1

**Changed**

* The README links the live demo near the top, not only from a badge.

## 1.4.0

**Added**

* `showEndLabelsOnly`: label just the first and last node (`min` and `max`),
  for a slider too narrow for every label. Needs `showLabels`.
* The package is now licensed AGPL-3.0-only.

**Changed**

* Scale labels, and the height measured for them, are cached and no longer
  re-formatted and re-laid-out on every step of a drag. They are recomputed
  only when the range, node count, formatter, label style, text scale or text
  direction changes.

## 1.3.0

**Fixed**

* A slider disabled in the middle of a drag no longer stays tilted. The
  `Slider` underneath never reports the end of a drag it can no longer
  receive, so the thumb kept leaning on a greyed-out slider until it was
  enabled and dragged again.

**Added**

* `showValueIndicator`, passed through to the `Slider`: keep the value bubble
  up with `ShowValueIndicator.alwaysVisible`, or drop it with
  `ShowValueIndicator.never`. Left null it is shown while dragging, as before.
* A `publish.yml` workflow: pushing a `vX.Y.Z` tag on main publishes that
  version to pub.dev from GitHub Actions, once the tag matches the pubspec
  version and has its changelog entry.

## 1.2.0

**Fixed**

* Scale labels no longer drift out of alignment with their diamonds when
  `padding` is set. The framework's `BaseSliderTrackShape` drops its own
  thumb/overlay auto-inset once a `Slider` is given padding — the padding
  replaces it rather than adding to it — but the label layout kept adding
  both, so a padded, labelled slider showed labels up to
  `max(thumbSize, overlayRadius * 2) / 2` (14px with the default theme)
  further in than the nodes they were meant to sit under.

**Changed**

* CI moved to the shared reusable workflow in CtrlAltDevelop/ci-workflows:
  formatting, `analyze --fatal-infos`, the tests, the example, a changelog
  entry per version, and a pana score with no points lost — the same gate
  across every package here.
* Dependency bounds are explicit ranges rather than carets — a floor that
  resolves on the supported SDK, the next major as the ceiling — so a consumer
  already on an older version in the same major is not forced to move.
* The README carries the pub, pub points, CI and licence badges the other
  packages here carry.

## 1.1.0

Two fixes and a handful of additions. Nothing in 1.0.x behaves differently
unless it was relying on one of the bugs.

**Fixed**

* `DiamondSliderTheme.thumbBorderColor` now reaches the thumb. It was declared,
  resolved and lerped, but the widget drew the outline in the active colour, so
  setting it in a registered extension did nothing. Left unset, the outline
  still follows the active colour — including a per-instance `activeColor`.
* The thumb leans the way the finger moves under RTL. It was picking its lean
  from the direction of the *value*, so in an RTL locale it tipped away from the
  drag.

**Added**

* `enableFeedback` (default `true`): a haptic tick on each step change.
* `thumbBorderColor` on the widget, to override the theme for one slider — the
  other colours already had a per-instance form.
* `mouseCursor`, `allowedInteraction` and `padding` pass through to the
  underlying `Slider`. The scale labels are inset to match `padding`, so they
  keep lining up with their nodes.

**Changed**

* The scale labels' row is measured against the tallest label rather than the
  first, so a formatter returning labels of differing heights is not clipped.
* The thumb's tilt no longer rebuilds the whole slider each frame: the theme and
  the `Slider` are hoisted out of the animation, leaving one shape allocation
  per frame.
* Documented the label-crowding and localisation stances, and added golden tests
  and a CI workflow (`dart format`, `flutter analyze`, `flutter test`,
  `dart pub publish --dry-run`, `pana`).

## 1.0.1

* No API or behaviour changes.
* Formatted the source with `dart format`, so the package scores full marks on
  `pana`.
* Documented the supported platforms: `material_ui` reaches for `dart:io`, so
  the slider runs on Android, iOS, macOS, Windows and Linux, but not web.

## 1.0.0

* First stable release of the diamond percent slider.
* Adds a theme extension, custom track, thumb, tick-mark and value-indicator
  shapes, keyboard and semantic support, and a runnable example.
