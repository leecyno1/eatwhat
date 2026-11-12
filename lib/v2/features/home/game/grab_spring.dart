import 'dart:math' as math;

/// A critically-damped spring that smooths a scalar toward a target, used by
/// the grab gesture so a picked-up entity trails the finger with a weighty,
/// fluid lag instead of snapping to it.
///
/// The integration is the *closed-form* solution of the critically-damped
/// oscillator `y'' + 2ω y' + ω² y = 0` (with `y = current - target`), so
/// composing two steps equals one step of the combined duration. That makes
/// the motion exactly frame-rate independent: the drag feels identical at
/// 30, 60, or 120 fps. The previous per-frame `* 0.35` lerp was neither — it
/// snapped too fast and drifted with the device's frame rate.
class GrabSpring {
  GrabSpring({this.smoothTime = 0.16});

  /// Approximate settle time in seconds. Smaller follows tighter; larger
  /// feels heavier. ω = 2 / smoothTime.
  final double smoothTime;

  double _velocity = 0;

  /// Current spring velocity (units/second), exposed for motion lean.
  double get velocity => _velocity;

  /// Advances from [current] toward [target] over [dt] seconds and returns
  /// the new position. A non-positive [dt] leaves the state untouched.
  double update(double current, double target, double dt) {
    if (dt <= 0) return current;
    final omega = 2 / math.max(0.0001, smoothTime);
    final decay = math.exp(-omega * dt);
    final a = current - target;
    final b = _velocity + omega * a;
    final ad = a + b * dt;
    _velocity = (b - omega * ad) * decay;
    return target + ad * decay;
  }

  /// Clears the stored velocity (optionally seeding a new one). Called when
  /// a grab begins or ends so each gesture starts from a clean state.
  void reset([double velocity = 0]) => _velocity = velocity;
}
