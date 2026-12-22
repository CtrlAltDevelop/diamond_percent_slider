import 'package:flutter/animation.dart';

/// Drives a [DiamondPercentSlider] from code.
///
/// Pass one as `controller:`, then call [animateTo] to glide the value to a
/// target. The slider stays controlled by its host: every step along the way
/// arrives through `onChanged`, exactly as a drag's would.
class DiamondSliderController {
  Future<void> Function(int value, Duration duration, Curve curve)? _animate;

  /// Whether a slider is currently using this controller.
  bool get isAttached => _animate != null;

  /// Animates the slider to [value] (clamped and snapped to its step).
  ///
  /// Completes when the animation ends or is interrupted — by another call,
  /// or by the user touching the slider. Does nothing on a disabled slider.
  /// Throws a [StateError] if no slider is attached.
  Future<void> animateTo(
    int value, {
    Duration duration = const Duration(milliseconds: 300),
    Curve curve = Curves.easeOut,
  }) {
    final animate = _animate;
    if (animate == null) {
      throw StateError('DiamondSliderController is not attached to a slider.');
    }
    return animate(value, duration, curve);
  }

  /// Called by the slider's state; not part of the public contract.
  void attach(Future<void> Function(int, Duration, Curve) animate) =>
      _animate = animate;

  /// Called by the slider's state; not part of the public contract.
  ///
  /// Given [animate], detaches only if it is still the attached one, so a
  /// slider leaving late does not cut off the slider that replaced it.
  void detach([Future<void> Function(int, Duration, Curve)? animate]) {
    if (animate == null || _animate == animate) _animate = null;
  }
}
