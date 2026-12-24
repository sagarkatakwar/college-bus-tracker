import 'package:flutter/material.dart';

import '../data/bus_route.dart';
import '../services/bus_tracker.dart';
import '../widgets/info_card.dart';

class RouteTab extends StatelessWidget {
  const RouteTab({super.key, required this.tracker});

  final BusTracker tracker;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: tracker,
      builder: (context, _) {
        final trip = tracker.trip;
        // Scheduled times are only known for the morning trip.
        final morning = trip.stops.first == morningStops.first;
        return CardPage(
          children: [
            InfoCard(
              title: routeName,
              note: morning ? 'Scheduled times for the morning trip' : 'Return trip',
              children: [
                for (final stop in trip.stops)
                  _StopRow(
                    stop,
                    time: morning ? stop.time : '',
                    passed: trip.hasPassed(stop),
                    here: trip.currentStop == stop,
                    next: trip.nextStop == stop,
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _StopRow extends StatelessWidget {
  const _StopRow(this.stop, {required this.time, required this.passed, required this.here, required this.next});

  final BusStop stop;
  final String time;
  final bool passed;
  final bool here;
  final bool next;

  @override
  Widget build(BuildContext context) {
    final icon = here
        ? Icons.directions_bus
        : passed
            ? Icons.check_circle
            : Icons.circle_outlined;
    final color = here
        ? const Color(0xFFE65100)
        : passed
            ? const Color(0xFF2E7D32)
            : const Color(0xFF1E3C72);
    final state = here ? 'Bus is here' : next ? 'Next stop' : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Icon(icon, size: 22, color: color),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(stop.name, style: TextStyle(fontWeight: here || next ? FontWeight.w600 : FontWeight.w400)),
                if (state != null) Text(state, style: const TextStyle(color: Color(0xFF54627A), fontSize: 13)),
              ],
            ),
          ),
          Text(time, style: const TextStyle(color: Color(0xFF54627A))),
        ],
      ),
    );
  }
}
