import 'dart:math';

import 'package:latlong2/latlong.dart';

/// A place on the route: how far along it, and how far the original point was from it.
typedef RoutePoint = ({double along, double off});

/// The road the bus follows, measured in metres from its start.
class RouteLine {
  RouteLine(List<LatLng> points) {
    _metresPerLng = _metresPerLat * cos(points.first.latitude * pi / 180);
    for (final p in points) {
      final x = p.longitude * _metresPerLng, y = p.latitude * _metresPerLat;
      if (_x.isNotEmpty) {
        final step = _length(x - _x.last, y - _y.last);
        if (step < 0.5) continue;
        _along.add(_along.last + step);
      } else {
        _along.add(0);
      }
      _x.add(x);
      _y.add(y);
    }
    if (_x.length < 2) throw ArgumentError('A route needs at least two different points');
  }

  static const double _metresPerLat = 111195;
  late final double _metresPerLng;
  final List<double> _x = [], _y = [], _along = [];

  double get length => _along.last;

  LatLng at(double along) {
    final d = along.clamp(0.0, length);
    var lo = 1, hi = _along.length - 1;
    while (lo < hi) {
      final mid = (lo + hi) ~/ 2;
      _along[mid] < d ? lo = mid + 1 : hi = mid;
    }
    final t = (d - _along[lo - 1]) / (_along[lo] - _along[lo - 1]);
    return LatLng(
      (_y[lo - 1] + (_y[lo] - _y[lo - 1]) * t) / _metresPerLat,
      (_x[lo - 1] + (_x[lo] - _x[lo - 1]) * t) / _metresPerLng,
    );
  }

  /// Closest place on the route between [from] and [to].
  ///
  /// The bus uses some roads twice, in opposite directions. If [cameFrom] is
  /// given, parts of the road that run against that movement are skipped.
  RoutePoint? nearest(LatLng p, {double from = 0, double? to, LatLng? cameFrom}) {
    final px = p.longitude * _metresPerLng, py = p.latitude * _metresPerLat;
    final mx = cameFrom == null ? 0.0 : px - cameFrom.longitude * _metresPerLng;
    final my = cameFrom == null ? 0.0 : py - cameFrom.latitude * _metresPerLat;
    final end = to ?? length;
    RoutePoint? best;
    for (var i = 1; i < _x.length; i++) {
      if (_along[i] < from || _along[i - 1] > end) continue;
      final dx = _x[i] - _x[i - 1], dy = _y[i] - _y[i - 1];
      if (dx * mx + dy * my < 0) continue;
      final size = _along[i] - _along[i - 1];
      final t = (((px - _x[i - 1]) * dx + (py - _y[i - 1]) * dy) / (size * size)).clamp(0.0, 1.0);
      final along = (_along[i - 1] + t * size).clamp(from, max(from, end)).toDouble();
      final off = _length(px - _x[i - 1] - t * dx, py - _y[i - 1] - t * dy);
      if (best == null || off < best.off) best = (along: along, off: off);
    }
    return best;
  }

  static double _length(double x, double y) => sqrt(x * x + y * y);
}
