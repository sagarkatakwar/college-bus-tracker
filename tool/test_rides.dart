import 'dart:io';

import 'package:college_bus_tracker/services/route_line.dart';

import 'gap_test.dart';
import 'ride.dart';
import 'simulated_ride.dart';

/// Measures how well the filter follows the bus when GPS is hidden.
///
///   dart run tool/test_rides.dart rides/first rides/second rides/third
///
/// The first ride only draws the route. The others are the test.
void main(List<String> args) {
  final simulated = args.length == 1 && args.first == '--simulated';
  final List<Ride> rides;
  final RouteLine route;
  if (simulated) {
    route = simulatedRide(100).toRoute();
    rides = [for (var seed = 1; seed <= 5; seed++) simulatedRide(seed)];
  } else {
    if (args.length < 2 || args.toSet().length != args.length) {
      stderr.writeln('Give at least two different ride folders. The first one draws the route.');
      exit(64);
    }
    route = Ride.read(args.first).toRoute();
    rides = args.skip(1).map(Ride.read).toList();
  }

  final all = GapErrors();
  for (final ride in rides) {
    final errors = testRide(ride, route);
    if (errors.total == 0) stderr.writeln('${ride.name}: no test points. Is it the same route and direction?');
    if (ride.shakes.isEmpty) stderr.writeln('${ride.name}: no Accelerometer.csv, so motion was not used.');
    all.addAll(errors);
  }
  if (all.total == 0) exit(1);

  if (simulated) stdout.writeln('SIMULATED RIDES. These numbers only check the code.\n');
  stdout.writeln('Median error in metres (90% of errors are below the number in brackets)\n');
  stdout.writeln('Gap      ${methods.map((m) => m.padLeft(20)).join()}   tests');
  final csv = StringBuffer('gap_seconds,method,tests,median_m,p90_m\n');
  for (final gap in gapSeconds) {
    final row = StringBuffer('${gap}s'.padRight(9));
    for (final m in methods) {
      final e = all.metres[gap]![m]!;
      if (e.isEmpty) continue;
      final middle = quantile(e, 0.5).round(), high = quantile(e, 0.9).round();
      row.write('$middle ($high)'.padLeft(20));
      csv.writeln('$gap,"$m",${e.length},$middle,$high');
    }
    stdout.writeln('$row   ${all.metres[gap]!['filter']!.length}');
  }
  stdout.writeln('\nReal position inside the 95% range: ${(100 * all.inside / all.total).round()}% of ${all.total} checks');
  if (!simulated) {
    Directory('results').createSync();
    File('results/gps-gaps.csv').writeAsStringSync(csv.toString());
    stdout.writeln('Saved results/gps-gaps.csv');
  }
}
