import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/ride.dart';
import '../tool/simulated_ride.dart';

void main() {
  late Directory folder;
  setUp(() => folder = Directory.systemTemp.createTempSync('ride'));
  tearDown(() => folder.deleteSync(recursive: true));

  void write(String name, List<String> lines) => File('${folder.path}/$name').writeAsStringSync(lines.join('\n'));

  test('reads a Sensor Logger folder, whatever the column order', () {
    final ride = simulatedRide(3);
    write('Location.csv', [
      'time,seconds_elapsed,bearingAccuracy,speedAccuracy,horizontalAccuracy,speed,bearing,longitude,latitude',
      for (final f in ride.fixes)
        '17350000000000,${f.t},0,0,${f.accuracy},${f.speedKmh! / 3.6},0,${f.position.longitude},${f.position.latitude}',
    ]);
    write('Accelerometer.csv', ['time,seconds_elapsed,z,y,x', '1,0.5,0,3,4']);
    final read = Ride.read(folder.path);
    expect(read.fixes.length, ride.fixes.length);
    expect(read.fixes[50].speedKmh, closeTo(ride.fixes[50].speedKmh!, 1e-6));
    expect(read.shakes.single.size, 5);
    expect(read.toRoute().length, closeTo(demoRoute.length, demoRoute.length * 0.03));
  });

  test('an unknown speed is null, not negative', () {
    write('Location.csv', [
      'seconds_elapsed,latitude,longitude,speed,horizontalAccuracy',
      for (var t = 0; t < 70; t++) '$t,17.445,${78.35 + t / 10000},-1,10',
    ]);
    final ride = Ride.read(folder.path);
    expect(ride.fixes.first.speedKmh, isNull);
    expect(ride.shakes, isEmpty);
  });

  test('a missing file or a very short ride gives a clear error', () {
    expect(() => Ride.read(folder.path), throwsA(isA<FileSystemException>()));
    write('Location.csv', ['seconds_elapsed,latitude,longitude', '0,17.4,78.3']);
    expect(() => Ride.read(folder.path), throwsFormatException);
  });
}
