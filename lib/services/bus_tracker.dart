import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';
import '../data/bus_route.dart';
import '../models/bus_reading.dart';
import 'bus_feed.dart';
import 'demo_bus.dart';
import 'position_filter.dart';
import 'trip_progress.dart';

enum GpsStatus { waiting, live, estimated, old }

/// Keeps the latest reading and trip progress for every screen.
class BusTracker extends ChangeNotifier {
  BusTracker({Stream<BusReading>? feed}) {
    _subscription = (feed ?? busReadings()).listen(
      _onReading,
      onError: (Object e) {
        debugPrint('Bus feed error: $e');
        _error = true;
        notifyListeners();
      },
    );
    _clock = Timer.periodic(Duration(milliseconds: demoMode ? 250 : 1000), (_) => _onTick());
    if (!demoMode) _loadLastPosition();
  }

  static const Duration freshFor = Duration(minutes: 2);

  // In bus time, which runs faster than real time in the demo.
  static const double _quietSeconds = 30;
  static const double _longestGuessSeconds = 300;
  static const int _clockSpeed = demoMode ? DemoBus.speedUp : 1;

  late final StreamSubscription<BusReading> _subscription;
  late final Timer _clock;
  bool _returnTrip = !demoMode && isReturnTrip(DateTime.now());
  late TripProgress trip = TripProgress(_stopsNow());
  late PositionFilter _filter = PositionFilter(roadFor(returnTrip: _returnTrip));
  TripProgress? _tripBeforeGap;
  PositionEstimate? _estimate;
  bool _gpsCut = false;
  LatLng? _hiddenPosition;
  BusReading? reading;
  LatLng? _lastPosition;
  bool _error = false;

  LatLng? get position => _estimate?.position ?? reading?.position ?? _lastPosition;

  /// Where the bus probably is while GPS is missing. Null when GPS works.
  PositionEstimate? get estimate => _estimate;
  bool get hasRecentPosition => status == GpsStatus.live || status == GpsStatus.estimated;
  double? get speedKmh => _estimate?.speedKmh ?? reading?.speedKmh;

  /// Demo only: hides GPS from the app, but remembers the real position to compare.
  bool get gpsCut => _gpsCut;
  LatLng? get hiddenPosition => _hiddenPosition;
  void cutGps(bool cut) {
    _gpsCut = cut;
    if (!cut) _hiddenPosition = null;
    notifyListeners();
  }

  bool get hasError => _error;

  GpsStatus get status {
    final time = reading?.time;
    if (reading == null) return GpsStatus.waiting;
    if (_estimate != null) return GpsStatus.estimated;
    if (_gpsCut && _busSeconds(DateTime.now()) - _busSeconds(time!) > _quietSeconds) return GpsStatus.old;
    if (time == null || DateTime.now().difference(time) > freshFor) return GpsStatus.old;
    return GpsStatus.live;
  }

  String get lastSeen {
    final time = reading?.time;
    if (time == null) return 'time unknown';
    final ago = DateTime.now().difference(time);
    if (ago.inMinutes < 1) return 'just now';
    if (ago.inHours < 1) return '${ago.inMinutes} min ago';
    if (ago.inDays < 1) return '${ago.inHours} h ago';
    return '${ago.inDays} days ago';
  }

  // The demo bus always drives the morning route.
  List<BusStop> _stopsNow() => demoMode ? morningStops : stopsFor(DateTime.now());

  static double _busSeconds(DateTime t) => t.millisecondsSinceEpoch / 1000 * _clockSpeed;

  void _onTick() {
    final time = reading?.time;
    if (time != null) {
      final now = _busSeconds(DateTime.now()), quiet = now - _busSeconds(time);
      final guess = quiet > _quietSeconds && quiet <= _longestGuessSeconds ? _filter.at(now) : null;
      if (guess != null) {
        _tripBeforeGap ??= trip.copy();
        trip.update(BusReading(position: guess.position, speedKmh: guess.speedKmh));
      }
      if (guess == null && _tripBeforeGap != null) {
        trip = _tripBeforeGap!;
        _tripBeforeGap = null;
      }
      _estimate = guess;
    }
    notifyListeners();
  }

  void _onReading(BusReading r) {
    if (_gpsCut) {
      _hiddenPosition = r.position;
      return;
    }
    final returning = !demoMode && isReturnTrip(DateTime.now());
    if (returning != _returnTrip) {
      _returnTrip = returning;
      trip = TripProgress(_stopsNow());
      _filter = PositionFilter(roadFor(returnTrip: returning));
      _tripBeforeGap = null;
    }
    _error = false;
    final last = reading?.time, time = r.time;
    final afterGap = last != null && time != null && _busSeconds(time) - _busSeconds(last) > _quietSeconds;
    // The estimate may have run ahead of the bus, so go back to the last real progress.
    trip = _tripBeforeGap ?? trip;
    _tripBeforeGap = null;
    _estimate = null;
    reading = r;
    trip.update(r, catchUp: afterGap);
    if (time != null) _filter.addGps(r.position, _busSeconds(time), speedKmh: r.speedKmh);
    if (!demoMode) _saveLastPosition(r.position);
    notifyListeners();
  }

  Future<void> _loadLastPosition() async {
    final prefs = await SharedPreferences.getInstance();
    final lat = prefs.getDouble('last_lat'), lng = prefs.getDouble('last_lng');
    if (lat == null || lng == null) return;
    _lastPosition = LatLng(lat, lng);
    notifyListeners();
  }

  Future<void> _saveLastPosition(LatLng p) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('last_lat', p.latitude);
    await prefs.setDouble('last_lng', p.longitude);
  }

  @override
  void dispose() {
    _subscription.cancel();
    _clock.cancel();
    super.dispose();
  }
}
