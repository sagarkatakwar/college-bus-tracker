import 'dart:math';

import 'package:latlong2/latlong.dart';

import 'route_line.dart';

class PositionEstimate {
  const PositionEstimate({
    required this.position,
    required this.along,
    required this.speedKmh,
    required this.errorMetres,
    required this.secondsWithoutGps,
  });

  final LatLng position;

  /// Metres from the start of the route.
  final double along;
  final double speedKmh;

  /// One standard deviation. About two thirds of errors should be smaller.
  final double errorMetres;
  final double secondsWithoutGps;
}

/// A Kalman filter that follows the bus along its route, with or without GPS.
///
/// It tracks two numbers: metres along the route and speed. Without GPS the
/// speed drifts back to the usual speed on this trip, and the uncertainty grows.
/// Times are in seconds on any clock that only moves forward.
class PositionFilter {
  PositionFilter(this.route);

  final RouteLine route;

  static const double _settle = 20; // seconds for speed to return to usual
  static const double _maxOffRoute = 50;
  static const int _rejectsBeforeReset = 3;

  double? _s;
  double _v = 0, _t = 0, _lastGps = 0;
  double _pss = 0, _psv = 0, _pvv = 0;
  bool? _still;
  int _rejects = 0;
  LatLng? _lastRejected;

  // Usual speeds in m/s, starting from a guess and learned during the trip.
  double _usual = 6, _usualMoving = 8;

  PositionFilter copy() => PositionFilter(route)
    .._s = _s
    .._v = _v
    .._t = _t
    .._lastGps = _lastGps
    .._pss = _pss
    .._psv = _psv
    .._pvv = _pvv
    .._still = _still
    .._rejects = _rejects
    .._lastRejected = _lastRejected
    .._usual = _usual
    .._usualMoving = _usualMoving;

  /// A GPS fix. [accuracy] is in metres and [speedKmh] can be missing.
  void addGps(LatLng p, double t, {double? speedKmh, double accuracy = 8}) {
    if (_s == null) return _restart(p, t, speedKmh, accuracy);
    if (t <= _t) return;
    _advance(t);
    final reach = 100 + 4 * sqrt(_pss);
    final match = route.nearest(p, from: max(0, _s! - reach), to: min(route.length, _s! + reach));
    if (match == null || match.off > max(_maxOffRoute, 3 * accuracy)) {
      _rejects++;
      if (_rejects >= _rejectsBeforeReset) _restart(p, t, speedKmh, accuracy);
      _lastRejected = p;
      return;
    }
    _rejects = 0;
    _lastRejected = null;
    _lastGps = t;
    _correct(match.along - _s!, pow(max(3, accuracy), 2).toDouble(), position: true);
    if (speedKmh != null) {
      final v = speedKmh / 3.6;
      _correct(v - _v, 1.5 * 1.5, position: false);
      _usual += (v - _usual) * 0.003;
      if (v > 2) _usualMoving += (v - _usualMoving) * 0.003;
    }
  }

  /// Whether the motion sensor says the bus is standing. Null means unknown.
  void addMotion(bool? still, double t) {
    if (_s == null || t <= _t) return;
    _advance(t);
    _still = still;
    if (still == true) _correct(-_v, 0.2 * 0.2, position: false);
  }

  /// Best guess for time [t]. Null when the bus is not on the route.
  PositionEstimate? at(double t) {
    if (_s == null) return null;
    final f = copy();
    if (t > f._t) f._advance(t);
    return PositionEstimate(
      position: route.at(f._s!),
      along: f._s!,
      speedKmh: f._v * 3.6,
      errorMetres: sqrt(f._pss),
      secondsWithoutGps: max(0, t - _lastGps),
    );
  }

  void _restart(LatLng p, double t, double? speedKmh, double accuracy) {
    final match = route.nearest(p, cameFrom: _lastRejected);
    _rejects = 0;
    if (match == null || match.off > max(_maxOffRoute, 3 * accuracy)) {
      _s = null;
      return;
    }
    _lastRejected = null;
    _s = match.along;
    _v = speedKmh == null ? _usual : speedKmh / 3.6;
    _t = _lastGps = t;
    _pss = accuracy * accuracy;
    _psv = 0;
    _pvv = speedKmh == null ? 16 : 2.25;
  }

  void _advance(double t) {
    final dt = t - _t;
    _t = t;
    final (usual, spread) = switch (_still) {
      true => (0.0, 0.3),
      false => (_usualMoving, 5.0),
      null => (_usual, 6.0),
    };
    final a = exp(-dt / _settle), reach = _settle * (1 - a);
    _s = _s! + usual * dt + (_v - usual) * reach;
    _v = usual + (_v - usual) * a;

    final q = spread * spread;
    final pss = _pss + 2 * reach * _psv + reach * reach * _pvv;
    final psv = a * (_psv + reach * _pvv);
    _pss = pss + q * _settle * (2 * dt - _settle * (3 - 4 * a + a * a));
    _psv = psv + q * _settle * (1 - a) * (1 - a);
    _pvv = a * a * _pvv + q * (1 - a * a);
    _keepOnRoute();
  }

  void _correct(double difference, double noise, {required bool position}) {
    final total = (position ? _pss : _pvv) + noise;
    final ks = (position ? _pss : _psv) / total, kv = (position ? _psv : _pvv) / total;
    _s = _s! + ks * difference;
    _v += kv * difference;
    final pss = _pss, psv = _psv, pvv = _pvv;
    if (position) {
      _pss = pss - ks * pss;
      _psv = psv - ks * psv;
      _pvv = pvv - kv * psv;
    } else {
      _pss = pss - ks * psv;
      _psv = psv - ks * pvv;
      _pvv = pvv - kv * pvv;
    }
    _keepOnRoute();
  }

  // Buses don't reverse along the route or drive past its end.
  void _keepOnRoute() {
    _s = _s!.clamp(0.0, route.length);
    if (_v < 0) _v = 0;
  }
}
