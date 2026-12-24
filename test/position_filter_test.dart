import 'dart:math';

import 'package:college_bus_tracker/data/bus_route.dart';
import 'package:college_bus_tracker/models/bus_reading.dart';
import 'package:college_bus_tracker/services/position_filter.dart';
import 'package:college_bus_tracker/services/route_line.dart';
import 'package:college_bus_tracker/services/still_detector.dart';
import 'package:college_bus_tracker/services/trip_progress.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import '../tool/gap_test.dart';
import '../tool/simulated_ride.dart';

void main() {
  // A 2 km road going east, then the same road back.
  const lng = 1 / 103700;
  final thereAndBack = RouteLine(const [LatLng(21, 79), LatLng(21, 79 + 2000 * lng), LatLng(21, 79)]);

  test('a place on the route converts both ways', () {
    for (final along in [0.0, 500.0, 5000.0, demoRoute.length]) {
      final match = demoRoute.nearest(demoRoute.at(along), from: max(0, along - 50), to: along + 50)!;
      expect(match.along, closeTo(along, 1));
      expect(match.off, lessThan(1));
    }
  });

  test('direction decides which side of a there-and-back road is meant', () {
    const p = LatLng(21, 79 + 500 * lng);
    expect(thereAndBack.nearest(p, cameFrom: const LatLng(21, 79 + 400 * lng))!.along, closeTo(500, 10));
    expect(thereAndBack.nearest(p, cameFrom: const LatLng(21, 79 + 600 * lng))!.along, closeTo(3500, 20));
  });

  test('without GPS it keeps moving and gets less sure', () {
    final filter = PositionFilter(demoRoute);
    for (var t = 0; t <= 60; t++) {
      filter.addGps(demoRoute.at(1000 + 8.0 * t), t.toDouble(), speedKmh: 28.8);
    }
    final now = filter.at(60)!, later = filter.at(90)!, muchLater = filter.at(180)!;
    expect(now.along, closeTo(1480, 5));
    expect(later.along, closeTo(1720, 60));
    expect(later.errorMetres, greaterThan(now.errorMetres));
    expect(muchLater.errorMetres, greaterThan(later.errorMetres));
    expect(later.secondsWithoutGps, 30);
  });

  test('a standing bus stays put when the motion sensor says so', () {
    final filter = PositionFilter(demoRoute);
    for (var t = 0; t <= 60; t++) {
      filter.addGps(demoRoute.at(1000), t.toDouble(), speedKmh: 0);
    }
    for (var t = 62; t <= 180; t += 2) {
      filter.addMotion(true, t.toDouble());
    }
    expect(filter.at(180)!.along, closeTo(1000, 15));
  });

  test('one wild GPS point is ignored, and a bus off the route has no estimate', () {
    final filter = PositionFilter(demoRoute);
    for (var t = 0; t < 30; t++) {
      filter.addGps(demoRoute.at(1000 + 8.0 * t), t.toDouble(), speedKmh: 28.8);
    }
    const farAway = LatLng(21.3, 79.3);
    filter.addGps(farAway, 30, speedKmh: 28.8);
    expect(filter.at(30)!.along, closeTo(1240, 10));
    filter.addGps(farAway, 31);
    filter.addGps(farAway, 32);
    expect(filter.at(33), isNull);
  });

  test('stillness is unknown until both levels are learned', () {
    final detector = StillDetector();
    final random = Random(1);
    void shake(double size, double speed, int from, int to) {
      for (var i = from * 10; i < to * 10; i++) {
        if (detector.add(size * random.nextDouble(), i / 10)) detector.learn(speed);
      }
    }

    shake(1, 40, 0, 30);
    expect(detector.still, isNull);
    shake(0.1, 0, 30, 60);
    shake(1, 40, 60, 80);
    expect(detector.still, isFalse);
    shake(0.1, 0, 80, 90);
    expect(detector.still, isTrue);
  });

  test('the filter beats the last GPS point on simulated rides', () {
    final errors = testRide(simulatedRide(1), simulatedRide(100).toRoute());
    for (final gap in [30, 60, 120]) {
      final e = errors.metres[gap]!;
      expect(e['filter']!.length, greaterThan(20));
      expect(quantile(e['filter']!, 0.5), lessThan(0.5 * quantile(e['last GPS point']!, 0.5)));
    }
  });

  test('after a gap, the next stop is right even if several were missed', () {
    final trip = TripProgress(morningStops)
      ..update(BusReading(position: morningStops[1].position, speedKmh: 30))
      ..update(BusReading(position: morningStops[9].position, speedKmh: 30), catchUp: true);
    expect(trip.currentStop, morningStops[9]);
    expect(trip.nextStop, morningStops[10]);
  });
}
