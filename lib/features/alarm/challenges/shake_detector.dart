import 'dart:math' as math;

/// Pure accelerometer shake detector with threshold & debounce cooldown.
class ShakeDetector {
  final int requiredShakes;
  final double netAccelerationThreshold;
  final int cooldownMs;

  int _count = 0;
  int _lastShakeMs = 0;

  ShakeDetector({
    required this.requiredShakes,
    this.netAccelerationThreshold = 6.5, // m/s^2 above gravity (~9.81)
    this.cooldownMs = 450,
  });

  int get count => _count;
  bool get isCompleted => _count >= requiredShakes;

  /// Feeds raw accelerometer (x, y, z) in m/s^2. Returns true if a new valid shake was counted.
  bool addSample(double x, double y, double z, {int? timestampMs}) {
    if (isCompleted) return false;
    final mag = math.sqrt(x * x + y * y + z * z);
    final net = (mag - 9.81).abs();
    if (net < netAccelerationThreshold) return false;

    final nowMs = timestampMs ?? DateTime.now().millisecondsSinceEpoch;
    if (nowMs - _lastShakeMs < cooldownMs) return false;

    _lastShakeMs = nowMs;
    _count++;
    return true;
  }

  void reset() {
    _count = 0;
    _lastShakeMs = 0;
  }
}
