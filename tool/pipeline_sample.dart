import 'dart:convert';
import 'dart:io';

import 'package:college_bus_tracker/services/position_filter.dart';
import 'package:college_bus_tracker/services/still_detector.dart';
import 'package:latlong2/latlong.dart';

import 'ride.dart';
import 'simulated_ride.dart';

const double gap = 60;
const Distance distance = Distance();

typedef Gap = ({double cut, PositionEstimate guess, LatLng hidden, double offBy});

/// Saves one simulated GPS gap for the pictures in docs/pipeline.svg.
///
///   dart run tool/pipeline_sample.dart
///
/// It tries many gaps and keeps the one with the middle error, not the best one.
void main() {
  final ride = simulatedRide(4);
  final gaps = [
    for (var cut = 300.0; cut < ride.fixes.last.t - gap; cut += 45) _run(ride, cut),
  ]..sort((a, b) => a.offBy.compareTo(b.offBy));
  final (:cut, :guess, :hidden, :offBy) = gaps[gaps.length ~/ 2];

  // Metres east and north of the estimate, so the drawing needs no map.
  List<int> local(LatLng p) {
    final o = guess.position;
    final east = distance.distance(o, LatLng(o.latitude, p.longitude)) * (p.longitude < o.longitude ? -1 : 1);
    final north = distance.distance(o, LatLng(p.latitude, o.longitude)) * (p.latitude < o.latitude ? -1 : 1);
    return [east.round(), north.round()];
  }

  // A stretch where the bus pulls away, to show both levels of shaking.
  final start = ride.fixes.firstWhere((f) => f.t > 300 && f.speedKmh! > 15 && ride.fixes[f.t.toInt() - 20].speedKmh! < 2);
  final shakesFrom = start.t - 45;

  final sample = {
    'road': [for (var d = guess.along - 900; d <= guess.along + 500; d += 25) local(demoRoute.at(d))],
    'route': [for (var d = 0.0; d <= demoRoute.length; d += 150) local(demoRoute.at(d))],
    'gps': [for (final f in ride.fixes.where((f) => f.t > cut - 60 && f.t <= cut && f.t % 4 == 0)) local(f.position)],
    'hidden': local(hidden),
    'errorMetres': guess.errorMetres.round(),
    'offBy': offBy.round(),
    'shaking': [
      for (final s in ride.shakes.where((s) => s.t > shakesFrom && s.t <= shakesFrom + 80)) double.parse(s.size.toStringAsFixed(2)),
    ],
  };
  File('docs/pipeline-sample.json').writeAsStringSync('${jsonEncode(sample)}\n');
  stdout.writeln('off by ${sample['offBy']} m, one standard deviation ${sample['errorMetres']} m');
}

Gap _run(Ride ride, double cut) {
  final filter = PositionFilter(demoRoute);
  final detector = StillDetector();
  var shake = 0;
  for (final fix in ride.fixes.where((f) => f.t <= cut + gap)) {
    for (; ride.shakes[shake].t < fix.t; shake++) {
      final s = ride.shakes[shake];
      if (detector.add(s.size, s.t)) filter.addMotion(detector.still, s.t);
    }
    if (fix.t > cut) continue;
    filter.addGps(fix.position, fix.t, speedKmh: fix.speedKmh, accuracy: fix.accuracy);
    detector.learn(fix.speedKmh!);
  }
  final guess = filter.at(cut + gap)!;
  final hidden = ride.fixes.firstWhere((f) => f.t == cut + gap).position;
  return (cut: cut, guess: guess, hidden: hidden, offBy: distance.distance(guess.position, hidden));
}
