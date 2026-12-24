import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';
import '../data/bus_route.dart';
import '../models/bus_reading.dart';
import 'bus_feed.dart';
import 'trip_progress.dart';

enum GpsStatus { waiting, live, old }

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
    // Without new readings, the status still has to change from live to old.
    _clock = Timer.periodic(const Duration(seconds: 15), (_) => notifyListeners());
    if (!demoMode) _loadLastPosition();
  }

  static const Duration freshFor = Duration(minutes: 2);

  late final StreamSubscription<BusReading> _subscription;
  late final Timer _clock;
  bool _returnTrip = !demoMode && isReturnTrip(DateTime.now());
  late TripProgress trip = TripProgress(_stopsNow());
  BusReading? reading;
  LatLng? _lastPosition;
  bool _error = false;

  LatLng? get position => reading?.position ?? _lastPosition;
  bool get hasError => _error;

  GpsStatus get status {
    final time = reading?.time;
    if (reading == null) return GpsStatus.waiting;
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

  void _onReading(BusReading r) {
    final returning = !demoMode && isReturnTrip(DateTime.now());
    if (returning != _returnTrip) {
      _returnTrip = returning;
      trip = TripProgress(_stopsNow());
    }
    _error = false;
    reading = r;
    trip.update(r);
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
