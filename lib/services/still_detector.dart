import 'dart:math';

/// Decides if the bus is standing from how much the phone shakes.
///
/// Every phone and bus shakes differently, so there is no fixed limit. It learns
/// the two levels while GPS works, and says null until it knows both.
class StillDetector {
  static const double _window = 2; // seconds
  static const int _needed = 5;

  double? _start;
  int _n = 0;
  double _sum = 0, _squares = 0;
  double? _level;
  double _standing = 0, _moving = 0;
  int _standingSeen = 0, _movingSeen = 0;
  bool? _last, _still;

  StillDetector copy() => StillDetector()
    .._start = _start
    .._n = _n
    .._sum = _sum
    .._squares = _squares
    .._level = _level
    .._standing = _standing
    .._moving = _moving
    .._standingSeen = _standingSeen
    .._movingSeen = _movingSeen
    .._last = _last
    .._still = _still;

  bool? get still => _still;

  /// One accelerometer reading. [size] is its length in m/s². Returns true when
  /// a two second window has just ended.
  bool add(double size, double t) {
    _start ??= t;
    final ended = t - _start! >= _window && _n > 4;
    if (ended) {
      final mean = _sum / _n;
      _level = log(sqrt(max(0, _squares / _n - mean * mean)) + 1e-3);
      _decide();
      _start = t;
      _n = 0;
      _sum = _squares = 0;
    }
    _n++;
    _sum += size;
    _squares += size * size;
    return ended;
  }

  /// Compares the last window with the speed from GPS.
  void learn(double speedKmh) {
    final level = _level;
    if (level == null) return;
    if (speedKmh < 2) {
      _standing += (level - _standing) / min(++_standingSeen, 30);
    } else if (speedKmh > 15) {
      _moving += (level - _moving) / min(++_movingSeen, 30);
    }
    _level = null;
  }

  void _decide() {
    if (_standingSeen < _needed || _movingSeen < _needed || _moving - _standing < 0.3) {
      _still = null;
      return;
    }
    final now = _level! < (_standing + _moving) / 2;
    // Two windows must agree, so one smooth patch of road is not a stop.
    if (now == _last) _still = now;
    _last = now;
  }
}
