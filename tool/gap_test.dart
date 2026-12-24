import 'dart:math';

import 'package:college_bus_tracker/services/position_filter.dart';
import 'package:college_bus_tracker/services/route_line.dart';
import 'package:college_bus_tracker/services/still_detector.dart';
import 'package:latlong2/latlong.dart';

import 'ride.dart';

const List<int> gapSeconds = [15, 30, 60, 120, 180, 300];
const List<String> methods = [
  'last GPS point',
  'straight line',
  'route, last speed',
  'filter, no motion',
  'filter',
];
const Distance _distance = Distance();

/// Errors in metres for every hidden GPS point, by gap length and method.
class GapErrors {
  final Map<int, Map<String, List<double>>> metres = {
    for (final g in gapSeconds) g: {for (final m in methods) m: []},
  };

  /// How often the real position was within two standard deviations.
  int inside = 0, total = 0;

  void addAll(GapErrors other) {
    for (final g in gapSeconds) {
      for (final m in methods) {
        metres[g]![m]!.addAll(other.metres[g]![m]!);
      }
    }
    inside += other.inside;
    total += other.total;
  }
}

/// Pretends GPS dropped out every 45 seconds, and checks each method against
/// the GPS points that were hidden. Before the gap, all methods see the same data.
GapErrors testRide(Ride ride, RouteLine route) {
  final errors = GapErrors();
  final withMotion = PositionFilter(route), without = PositionFilter(route);
  final detector = StillDetector();
  final start = ride.fixes.first.t;
  var nextGap = start + 120, shake = 0;

  for (var i = 1; i < ride.fixes.length; i++) {
    final fix = ride.fixes[i];
    shake = _feedMotion(ride, shake, fix.t, withMotion, detector);
    withMotion.addGps(fix.position, fix.t, speedKmh: fix.speedKmh, accuracy: fix.accuracy);
    without.addGps(fix.position, fix.t, speedKmh: fix.speedKmh, accuracy: fix.accuracy);
    if (fix.speedKmh != null) detector.learn(fix.speedKmh!);
    if (fix.t < nextGap || fix.accuracy > 20 || without.at(fix.t) == null) continue;
    nextGap = fix.t + 45;
    _oneGap(ride, route, i, shake, withMotion.copy(), without.copy(), detector.copy(), errors);
  }
  return errors;
}

int _feedMotion(Ride ride, int from, double until, PositionFilter filter, StillDetector detector) {
  var i = from;
  for (; i < ride.shakes.length && ride.shakes[i].t < until; i++) {
    final s = ride.shakes[i];
    if (detector.add(s.size, s.t)) filter.addMotion(detector.still, s.t);
  }
  return i;
}

void _oneGap(Ride ride, RouteLine route, int last, int shake, PositionFilter withMotion,
    PositionFilter without, StillDetector detector, GapErrors errors) {
  final known = ride.fixes[last], before = ride.fixes[last - 1];
  final speed = (known.speedKmh ?? 0) / 3.6;
  final bearing = _distance.bearing(before.position, known.position);
  final along = without.at(known.t)!.along;
  var i = last + 1, s = shake;
  for (final gap in gapSeconds) {
    final end = known.t + gap;
    while (i < ride.fixes.length && ride.fixes[i].t < end - 0.5) {
      i++;
    }
    if (i >= ride.fixes.length) return;
    final hidden = ride.fixes[i];
    if (hidden.t > end + 3 || hidden.accuracy > 20) continue;
    s = _feedMotion(ride, s, hidden.t, withMotion, detector);
    final passed = hidden.t - known.t;
    final full = withMotion.at(hidden.t)!;
    final guesses = <String, LatLng>{
      'last GPS point': known.position,
      'straight line': _distance.offset(known.position, speed * passed, bearing),
      'route, last speed': route.at(along + speed * passed),
      'filter, no motion': without.at(hidden.t)!.position,
      'filter': full.position,
    };
    guesses.forEach((m, p) => errors.metres[gap]![m]!.add(_distance.distance(p, hidden.position)));
    errors.total++;
    if (errors.metres[gap]!['filter']!.last <= 2 * sqrt(pow(full.errorMetres, 2) + pow(hidden.accuracy, 2))) {
      errors.inside++;
    }
  }
}

/// The value that a share [q] of the list is below.
double quantile(List<double> values, double q) {
  final sorted = [...values]..sort();
  final at = q * (sorted.length - 1), low = at.floor();
  return sorted[low] + (sorted[at.ceil()] - sorted[low]) * (at - low);
}
