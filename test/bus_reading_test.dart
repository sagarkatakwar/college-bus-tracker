import 'package:college_bus_tracker/models/bus_reading.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads a normal row', () {
    final r = BusReading.fromRow({
      'latitude': 21.11,
      'longitude': 79.04,
      'speed': 32,
      'timestamp': '2025-10-01T08:10:00+05:30',
    })!;
    expect(r.position.latitude, 21.11);
    expect(r.speedKmh, 32);
    expect(r.time!.toUtc(), DateTime.utc(2025, 10, 1, 2, 40));
  });

  test('uses lastUpdated when there is no timestamp', () {
    final r = BusReading.fromRow({'latitude': 21.11, 'longitude': 79.04, 'lastUpdated': 1759286400000})!;
    expect(r.time, isNotNull);
    expect(r.speedKmh, 0);
  });

  test('rejects missing and far-away positions', () {
    expect(BusReading.fromRow({'longitude': 79.04}), isNull);
    expect(BusReading.fromRow({'latitude': 0.0, 'longitude': 0.0}), isNull);
  });

  test('ignores an impossible speed', () {
    expect(BusReading.fromRow({'latitude': 21.11, 'longitude': 79.04, 'speed': 900})!.speedKmh, 0);
  });
}
