import 'package:college_bus_tracker/data/bus_route.dart';
import 'package:college_bus_tracker/models/bus_reading.dart';
import 'package:college_bus_tracker/services/demo_bus.dart';
import 'package:college_bus_tracker/services/trip_progress.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

BusReading at(LatLng p, {double speed = 30}) => BusReading(position: p, speedKmh: speed);

void main() {
  test('demo bus reaches every stop once, in order', () {
    final trip = TripProgress(morningStops);
    final seen = <String>[];
    // Same step the app uses: one reading per 10 simulated seconds.
    final readings = DemoBus().trip;
    for (var i = 0; i < readings.length; i += 10) {
      trip.update(readings[i]);
      final name = trip.currentStop?.name;
      if (name != null && (seen.isEmpty || seen.last != name)) seen.add(name);
    }
    expect(seen, morningStops.map((s) => s.name).toList());
    expect(trip.nextStop, isNull);
  });

  test('demo speeds stay believable', () {
    for (final r in DemoBus().trip) {
      expect(r.speedKmh, inInclusiveRange(0, 60));
    }
  });

  test('a new trip starts when the bus is back at the first stop', () {
    final trip = TripProgress(morningStops)..update(at(morningStops.last.position));
    expect(trip.nextStop, isNull);
    trip.update(at(morningStops.first.position));
    expect(trip.nextStop, morningStops[1]);
    expect(trip.hasPassed(morningStops[5]), isFalse);
  });

  test('missing the reading at one stop does not get the app stuck', () {
    final trip = TripProgress(morningStops)..update(at(morningStops[2].position));
    trip.update(at(morningStops[4].position));
    expect(trip.currentStop, morningStops[4]);
    expect(trip.nextStop, morningStops[5]);
  });

  test('opening the app mid-trip finds the right next stop', () {
    final a = morningStops[10].position, b = morningStops[11].position;
    final middle = LatLng((a.latitude + b.latitude) / 2, (a.longitude + b.longitude) / 2);
    final trip = TripProgress(morningStops)..update(at(middle));
    expect(trip.nextStop, morningStops[11]);
  });

  test('arrival time uses the speed, or 30 km/h when slow', () {
    final trip = TripProgress(morningStops)..update(at(morningStops[10].position, speed: 0));
    final km = trip.metresTo(morningStops[11])! / 1000;
    expect(km, closeTo(11.7, 0.3));
    expect(trip.minutesTo(morningStops[11]), (km / 30 * 60).ceil());
    trip.update(at(morningStops[10].position, speed: 8));
    expect(trip.minutesTo(morningStops[11]), (km / 30 * 60).ceil());
    trip.update(at(morningStops[10].position, speed: 45));
    expect(trip.minutesTo(morningStops[11]), (km / 45 * 60).ceil());
    expect(trip.minutesTo(morningStops[3]), isNull);
  });
}
