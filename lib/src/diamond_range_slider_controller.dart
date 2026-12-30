import 'package:flutter/animation.dart';

import 'diamond_range_slider.dart';

/// Drives a [DiamondRangeSlider] from code.
///
/// Pass one as `controller:`, then call [animateTo] to glide both thumbs to a
/// target. The slider stays controlled by its host: every step along the way
/// arrives through `onChanged`.
class DiamondRangeSliderController {
  Future<void> Function(int start, int end, Duration duration, Curve curve)?
  _animate;

  /// Whether a slider is currently using this controller.
  bool get isAttached => _animate != null;

  /// Animates the range to [start]–[end], snapped to the step and held within
  /// the slider's range and gap limits.
  ///
  /// Completes when the animation ends or is interrupted — by another call,
  /// or by the user touching the slider. Does nothing on a disabled slider.
  /// Throws a [StateError] if no slider is attached.
  Future<void> animateTo(
    int start,
    int end, {
    Duration duration = const Duration(milliseconds: 300),
    Curve curve = Curves.easeOut,
  }) {
    assert(start <= end, 'start cannot be above end');
    final animate = _animate;
    if (animate == null) {
      throw StateError(
        'DiamondRangeSliderController is not attached to a slider.',
      );
    }
    return animate(start, end, duration, curve);
  }

  /// Called by the slider's state; not part of the public contract.
  void attach(Future<void> Function(int, int, Duration, Curve) animate) =>
      _animate = animate;

  /// Called by the slider's state; not part of the public contract.
  ///
  /// Given [animate], detaches only if it is still the attached one.
  void detach([Future<void> Function(int, int, Duration, Curve)? animate]) {
    if (animate == null || _animate == animate) _animate = null;
  }
}
