import 'package:latlong2/latlong.dart';

import '../services/route_line.dart';
import 'road_path.dart';

class BusStop {
  const BusStop(this.name, this.shortName, this.time, this.position);

  final String name;
  final String shortName;

  /// Scheduled time on the morning trip.
  final String time;
  final LatLng position;
}

const String busNumber = '3291';
const String routeName = 'Lokmanya Nagar to SVPCET College';

const List<BusStop> morningStops = [
  BusStop('Lokmanya Metro Station', 'Lokmanya', '8:00 AM', LatLng(21.11068, 79.00161)),
  BusStop('Bansi Nagar Metro Station', 'Bansi Nagar', '8:02 AM', LatLng(21.11604, 79.01251)),
  BusStop('Vasudev Metro Station', 'Vasudev', '8:05 AM', LatLng(21.11876, 79.01950)),
  BusStop('Rachna Ringroad Metro Station', 'Rachna', '8:07 AM', LatLng(21.12143, 79.02922)),
  BusStop('Subhas Nagar Metro Station', 'Subhas Nagar', '8:10 AM', LatLng(21.12330, 79.04194)),
  BusStop('Mangalmurti Chowk', 'Mangalmurti', '8:13 AM', LatLng(21.117692, 79.034455)),
  BusStop('Shree Dharampeth Mahila Bank', 'Dharampeth Bank', '8:15 AM', LatLng(21.116380, 79.037316)),
  BusStop('Trimurti Chowk', 'Trimurti', '8:17 AM', LatLng(21.11493, 79.04084)),
  BusStop('Sambhaji Chowk', 'Sambhaji', '8:20 AM', LatLng(21.113208, 79.045978)),
  BusStop('Padole Hospital', 'Padole', '8:25 AM', LatLng(21.11299, 79.04859)),
  BusStop('Chatrapti Metro Station', 'Chatrapti', '8:27 AM', LatLng(21.10915, 79.06965)),
  BusStop('SVPCET College', 'College', '8:55 AM', LatLng(21.006317, 79.047138)),
];

/// The road for the trip that [stopsFor] describes. The way back uses the same road.
RouteLine roadFor({required bool returnTrip}) {
  final points = [
    for (final leg in roadPath)
      for (final p in leg) LatLng(p[0], p[1]),
  ];
  return RouteLine(returnTrip ? points.reversed.toList() : points);
}

/// The bus goes to the college in the morning and back from 3 PM.
bool isReturnTrip(DateTime now) => now.hour >= 15;

List<BusStop> stopsFor(DateTime now) =>
    isReturnTrip(now) ? morningStops.reversed.toList() : morningStops;
