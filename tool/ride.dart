import 'dart:io';
import 'dart:math';

import 'package:college_bus_tracker/services/route_line.dart';
import 'package:latlong2/latlong.dart';

typedef Fix = ({double t, LatLng position, double? speedKmh, double accuracy});
typedef Shake = ({double t, double size});

/// One recorded bus ride: GPS fixes and accelerometer readings, in seconds.
class Ride {
  Ride(this.name, this.fixes, this.shakes);

  final String name;
  final List<Fix> fixes;
  final List<Shake> shakes;

  /// Reads a folder unzipped from the Sensor Logger app.
  static Ride read(String folder) {
    final fixes = <Fix>[];
    for (final row in _table('$folder/Location.csv', required: true)) {
      final t = row['seconds_elapsed'], lat = row['latitude'], lng = row['longitude'];
      if (t == null || lat == null || lng == null) continue;
      final speed = row['speed'];
      final accuracy = row['horizontalAccuracy'];
      fixes.add((
        t: t,
        position: LatLng(lat, lng),
        // Phones report a negative speed when they don't know it.
        speedKmh: speed == null || speed < 0 ? null : speed * 3.6,
        accuracy: accuracy == null || accuracy <= 0 ? 15 : accuracy,
      ));
    }
    final shakes = <Shake>[];
    for (final row in _table('$folder/Accelerometer.csv', required: false)) {
      final t = row['seconds_elapsed'], x = row['x'], y = row['y'], z = row['z'];
      if (t == null || x == null || y == null || z == null) continue;
      shakes.add((t: t, size: sqrt(x * x + y * y + z * z)));
    }
    if (fixes.length < 60) throw FormatException('$folder has only ${fixes.length} GPS fixes');
    fixes.sort((a, b) => a.t.compareTo(b.t));
    shakes.sort((a, b) => a.t.compareTo(b.t));
    final name = folder.replaceAll(r'\', '/').split('/').lastWhere((part) => part.isNotEmpty);
    return Ride(name, fixes, shakes);
  }

  /// The road, drawn from this ride's accurate fixes.
  RouteLine toRoute() {
    const distance = Distance();
    final points = <LatLng>[];
    for (final f in fixes) {
      if (f.accuracy > 20) continue;
      if (points.isEmpty || distance.distance(points.last, f.position) >= 15) points.add(f.position);
    }
    return RouteLine(points);
  }

  static Iterable<Map<String, double?>> _table(String path, {required bool required}) sync* {
    final file = File(path);
    if (!file.existsSync()) {
      if (required) throw FileSystemException('Missing file', path);
      return;
    }
    final lines = file.readAsLinesSync();
    final names = lines.first.split(',').map((n) => n.trim().replaceAll('"', '')).toList();
    for (final line in lines.skip(1)) {
      final cells = line.split(',');
      if (cells.length < names.length) continue;
      yield {for (var i = 0; i < names.length; i++) names[i]: double.tryParse(cells[i].replaceAll('"', ''))};
    }
  }
}
