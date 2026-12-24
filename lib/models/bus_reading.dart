import 'package:latlong2/latlong.dart';

/// One GPS reading from the bus.
class BusReading {
  const BusReading({required this.position, required this.speedKmh, this.time});

  final LatLng position;
  final double speedKmh;

  /// When the reading was taken. Null if the row had no usable time.
  final DateTime? time;

  /// Reads a row from the gps_data table. Returns null if the position is
  /// missing or nowhere near Nagpur, so bad data never moves the marker.
  static BusReading? fromRow(Map<String, dynamic> row) {
    final lat = _number(row['latitude']);
    final lng = _number(row['longitude']);
    if (lat == null || lng == null) return null;
    if (lat < 20 || lat > 22 || lng < 78 || lng > 80) return null;

    final speed = _number(row['speed']) ?? 0;
    return BusReading(
      position: LatLng(lat, lng),
      speedKmh: speed >= 0 && speed <= 120 ? speed : 0,
      time: _time(row['timestamp']) ?? _time(row['lastUpdated']),
    );
  }

  static double? _number(Object? value) =>
      value is num ? value.toDouble() : double.tryParse('${value ?? ''}');

  static DateTime? _time(Object? value) {
    if (value is int && value > 0) {
      return DateTime.fromMillisecondsSinceEpoch(value);
    }
    return value is String ? DateTime.tryParse(value) : null;
  }
}
