import 'dart:math';

import 'package:latlong2/latlong.dart';

import '../data/road_path.dart';
import '../models/bus_reading.dart';

/// A pretend bus that drives the morning route along real roads, on a loop.
///
/// It slows down near stops, waits at each one, and varies its speed a little.
class DemoBus {
  DemoBus() {
    for (final leg in roadPath) {
      final points = [for (final p in leg) LatLng(p[0], p[1])];
      final lengths = [0.0];
      for (var i = 1; i < points.length; i++) {
        lengths.add(lengths.last + _distance.distance(points[i - 1], points[i]));
      }
      _points.add(points);
      _lengths.add(lengths);
    }
    _simulate();
  }

  /// Demo time runs this much faster than real time.
  static const int speedUp = 20;
  static const Duration _tick = Duration(milliseconds: 500);
  static const int _waitSeconds = 40;
  static const Distance _distance = Distance();

  final List<List<LatLng>> _points = [];
  final List<List<double>> _lengths = [];

  /// The whole trip, one reading per simulated second.
  final List<BusReading> trip = [];

  Stream<BusReading> readings() {
    // Start a few minutes in, so the bus is already moving when the map opens.
    const start = 5 * 60;
    final step = speedUp * _tick.inMilliseconds ~/ 1000;
    return Stream.periodic(_tick, (i) {
      final r = trip[(start + i * step) % trip.length];
      return BusReading(position: r.position, speedKmh: r.speedKmh, time: DateTime.now());
    });
  }

  void _simulate() {
    var second = 0;
    _wait(_points.first.first);
    for (var leg = 0; leg < _points.length; leg++) {
      final length = _lengths[leg].last;
      final cruise = length > 5000 ? 48.0 : 30.0;
      var done = 0.0;
      while (done < length) {
        // Speed up over the first 120 m and brake over the last 120 m.
        final edge = min(done, length - done) / 120;
        final wobble = 1 + 0.12 * sin(second / 17) + 0.06 * sin(second / 5);
        final speed = max(8.0, cruise * min(1.0, edge) * wobble);
        trip.add(BusReading(position: _at(leg, done), speedKmh: speed));
        done += speed / 3.6;
        second++;
      }
      _wait(_points[leg].last);
    }
  }

  void _wait(LatLng where) {
    for (var i = 0; i < _waitSeconds; i++) {
      trip.add(BusReading(position: where, speedKmh: 0));
    }
  }

  LatLng _at(int leg, double metres) {
    final lengths = _lengths[leg], points = _points[leg];
    var i = 1;
    while (i < lengths.length - 1 && lengths[i] < metres) {
      i++;
    }
    final t = (metres - lengths[i - 1]) / max(0.001, lengths[i] - lengths[i - 1]);
    final a = points[i - 1], b = points[i];
    return LatLng(
      a.latitude + (b.latitude - a.latitude) * t,
      a.longitude + (b.longitude - a.longitude) * t,
    );
  }
}
