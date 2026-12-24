import 'dart:math';

import 'package:college_bus_tracker/data/road_path.dart';
import 'package:college_bus_tracker/services/route_line.dart';
import 'package:latlong2/latlong.dart';

import 'ride.dart';

final RouteLine demoRoute = RouteLine([
  for (final leg in roadPath)
    for (final p in leg) LatLng(p[0], p[1]),
]);

/// A made-up ride, for checking the code only. Its errors say nothing about a real bus.
Ride simulatedRide(int seed, {double gpsNoise = 5}) {
  final random = Random(seed);
  double normal() => sqrt(-2 * log(1 - random.nextDouble())) * cos(2 * pi * random.nextDouble());
  final fixes = <Fix>[], shakes = <Shake>[];
  var along = 0.0, speed = 0.0, target = 0.0, change = 0.0, east = 0.0, north = 0.0;
  for (var t = 0; along < demoRoute.length - 5; t++) {
    if (t >= change) {
      // Stop about one time in four, otherwise pick a new cruising speed.
      final stop = t < 20 || random.nextDouble() < 0.25;
      target = stop ? 0 : 5 + random.nextDouble() * 9;
      change = t + (stop ? 15 + random.nextInt(45) : 30 + random.nextInt(70)).toDouble();
    }
    speed += (target - speed).clamp(-1.5, 1.0);
    along += speed;
    // GPS errors wander slowly, they are not fresh noise every second.
    east = 0.95 * east + 0.31 * gpsNoise * normal();
    north = 0.95 * north + 0.31 * gpsNoise * normal();
    final p = demoRoute.at(along);
    fixes.add((
      t: t.toDouble(),
      position: LatLng(p.latitude + north / 111195, p.longitude + east / 103700),
      speedKmh: max(0, speed + 0.3 * normal()) * 3.6,
      accuracy: gpsNoise,
    ));
    for (var k = 0; k < 10; k++) {
      shakes.add((t: t + k / 10, size: ((speed < 0.3 ? 0.08 : 0.5) * normal()).abs()));
    }
  }
  return Ride('simulated $seed', fixes, shakes);
}
