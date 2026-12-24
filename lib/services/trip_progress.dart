import 'package:latlong2/latlong.dart';

import '../data/bus_route.dart';
import '../models/bus_reading.dart';

/// Works out which stop the bus is at, which is next, and how far away it is.
class TripProgress {
  TripProgress(this.stops);

  static const double stopRadiusMetres = 100;
  static const double usualKmh = 30;
  static const Distance _distance = Distance();

  final List<BusStop> stops;

  BusReading? _reading;
  int _reached = -1;
  bool _atStop = false;

  TripProgress copy() => TripProgress(stops)
    .._reading = _reading
    .._reached = _reached
    .._atStop = _atStop;

  /// Set [catchUp] after a gap in GPS, when the bus may have passed several stops.
  void update(BusReading reading, {bool catchUp = false}) {
    final first = _reading == null;
    _reading = reading;

    // Back at the first stop after finishing means a new trip.
    if (_reached == stops.length - 1 && _isAt(reading, stops.first)) {
      _reached = 0;
      _atStop = true;
      return;
    }

    // Look at the current stop and the next two, so one missed reading at a
    // stop doesn't leave the app stuck behind the bus.
    final from = first ? 0 : (_reached < 0 ? 0 : _reached);
    final to = first || catchUp ? stops.length - 1 : (_reached + 2).clamp(0, stops.length - 1);
    for (var i = from; i <= to; i++) {
      if (_isAt(reading, stops[i])) {
        _reached = i;
        _atStop = true;
        return;
      }
    }
    _atStop = false;
    if (first || catchUp) _reached = _guessLastStop(reading.position, from);
  }

  /// The stop the bus is standing at, or null if it is between stops.
  BusStop? get currentStop => _atStop ? stops[_reached] : null;

  BusStop? get nextStop =>
      _reading == null || _reached >= stops.length - 1 ? null : stops[_reached + 1];

  bool hasPassed(BusStop stop) => stops.indexOf(stop) <= _reached;

  /// Straight-line distance along the remaining stops, up to [stop].
  double? metresTo(BusStop stop) {
    final target = stops.indexOf(stop);
    if (_reading == null || target <= _reached) return null;
    var from = _reading!.position;
    var total = 0.0;
    for (var i = _reached + 1; i <= target; i++) {
      total += _distance.as(LengthUnit.Meter, from, stops[i].position);
      from = stops[i].position;
    }
    return total;
  }

  /// Rough minutes to [stop]. Below 20 km/h the bus is usually braking for a
  /// stop, so a normal city speed gives a steadier answer than the live one.
  int? minutesTo(BusStop stop) {
    final metres = metresTo(stop);
    if (metres == null) return null;
    final speed = _reading!.speedKmh < 20 ? usualKmh : _reading!.speedKmh;
    return (metres / 1000 / speed * 60).ceil();
  }

  bool _isAt(BusReading r, BusStop s) =>
      _distance.as(LengthUnit.Meter, r.position, s.position) <= stopRadiusMetres;

  /// When the app opens mid-trip or GPS comes back, pick the pair of stops the bus is between.
  int _guessLastStop(LatLng p, int from) {
    var best = from;
    var bestDetour = double.infinity;
    for (var i = from; i < stops.length - 1; i++) {
      final a = stops[i].position, b = stops[i + 1].position;
      final detour = _distance.distance(a, p) + _distance.distance(p, b) - _distance.distance(a, b);
      if (detour < bestDetour) {
        bestDetour = detour;
        best = i;
      }
    }
    return best;
  }
}
