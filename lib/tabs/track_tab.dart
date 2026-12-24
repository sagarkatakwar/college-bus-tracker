import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../config.dart';
import '../data/bus_route.dart';
import '../data/road_path.dart';
import '../services/bus_tracker.dart';
import '../services/demo_bus.dart';

const _blue = Color(0xFF1E3C72);
const _green = Color(0xFF2E7D32);
const _amber = Color(0xFF9A6700);

class TrackTab extends StatefulWidget {
  const TrackTab({super.key, required this.tracker});

  final BusTracker tracker;

  @override
  State<TrackTab> createState() => _TrackTabState();
}

class _TrackTabState extends State<TrackTab> {
  final MapController _map = MapController();
  bool _mapReady = false;
  bool _follow = true;

  static final List<LatLng> _road = [
    for (final leg in roadPath)
      for (final p in leg) LatLng(p[0], p[1]),
  ];

  @override
  void initState() {
    super.initState();
    widget.tracker.addListener(_followBus);
  }

  @override
  void dispose() {
    widget.tracker.removeListener(_followBus);
    _map.dispose();
    super.dispose();
  }

  void _followBus() {
    final position = widget.tracker.position;
    if (_mapReady && _follow && position != null) _map.move(position, _map.zoom);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.tracker,
      builder: (context, _) {
        final tracker = widget.tracker;
        return Stack(
          children: [
            _buildMap(tracker),
            Positioned(
              top: 12,
              right: 12,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [_StatusChip(tracker), if (demoMode) _CutGpsButton(tracker)],
              ),
            ),
            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (!_follow)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: FloatingActionButton.small(
                            tooltip: 'Follow the bus',
                            onPressed: () {
                              setState(() => _follow = true);
                              _followBus();
                            },
                            child: const Icon(Icons.my_location),
                          ),
                        ),
                      _TripCard(tracker),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildMap(BusTracker tracker) {
    final position = tracker.position;
    return FlutterMap(
      mapController: _map,
      options: MapOptions(
        center: position ?? morningStops[5].position,
        zoom: 14,
        minZoom: 10,
        maxZoom: 18,
        onMapReady: () => _mapReady = true,
        onPositionChanged: (_, byHand) {
          if (byHand && _follow) setState(() => _follow = false);
        },
      ),
      nonRotatedChildren: const [
        Align(
          alignment: Alignment.topLeft,
          child: ColoredBox(
            color: Color(0xCCFFFFFF),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Text('© OpenStreetMap contributors', style: TextStyle(fontSize: 11)),
            ),
          ),
        ),
      ],
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.collegeapp.bustracker',
        ),
        PolylineLayer(
          polylines: [
            Polyline(points: _road, strokeWidth: 5, color: _blue.withValues(alpha: 0.55)),
          ],
        ),
        if (tracker.estimate case final guess?)
          CircleLayer(
            circles: [
              CircleMarker(
                point: guess.position,
                radius: 2 * guess.errorMetres,
                useRadiusInMeter: true,
                color: _amber.withValues(alpha: 0.18),
                borderColor: _amber,
                borderStrokeWidth: 2,
              ),
            ],
          ),
        MarkerLayer(
          markers: [
            for (final stop in tracker.trip.stops)
              Marker(
                width: 22,
                height: 22,
                point: stop.position,
                builder: (_) => _StopDot(stop, passed: tracker.trip.hasPassed(stop)),
              ),
            if (tracker.hiddenPosition case final hidden?)
              Marker(width: 34, height: 34, point: hidden, builder: (_) => const _HiddenBus()),
            if (position != null)
              Marker(
                width: 48,
                height: 48,
                point: position,
                builder: (_) => _BusMarker(tracker.status),
              ),
          ],
        ),
      ],
    );
  }
}

class _StopDot extends StatelessWidget {
  const _StopDot(this.stop, {required this.passed});

  final BusStop stop;
  final bool passed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: stop.name,
      triggerMode: TooltipTriggerMode.tap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: passed ? _green : Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: passed ? Colors.white : _blue, width: 3),
        ),
        child: passed ? const Icon(Icons.check, size: 12, color: Colors.white) : null,
      ),
    );
  }
}

class _BusMarker extends StatelessWidget {
  const _BusMarker(this.status);

  final GpsStatus status;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: switch (status) {
          GpsStatus.live => const Color(0xFFE65100),
          GpsStatus.estimated => _amber,
          _ => Colors.grey.shade700,
        },
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 8, offset: Offset(0, 3))],
      ),
      child: const Icon(Icons.directions_bus, color: Colors.white, semanticLabel: 'Bus'),
    );
  }
}

/// The simulated bus, shown only while the demo hides GPS from the app.
class _HiddenBus extends StatelessWidget {
  const _HiddenBus();

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Real position, hidden from the app',
      triggerMode: TooltipTriggerMode.tap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFFE65100), width: 3),
        ),
        child: const Icon(Icons.directions_bus, size: 18, color: Color(0xFFE65100), semanticLabel: 'Real position'),
      ),
    );
  }
}

class _CutGpsButton extends StatelessWidget {
  const _CutGpsButton(this.tracker);

  final BusTracker tracker;

  @override
  Widget build(BuildContext context) {
    final hidden = tracker.hiddenPosition, shown = tracker.position;
    final String? note;
    if (!tracker.gpsCut || hidden == null || shown == null) {
      note = null;
    } else {
      final metres = const Distance().distance(hidden, shown).round();
      note = tracker.estimate != null ? 'Off by $metres m' : 'Too long without GPS';
    }
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          FilledButton.tonalIcon(
            onPressed: () => tracker.cutGps(!tracker.gpsCut),
            icon: Icon(tracker.gpsCut ? Icons.gps_fixed : Icons.gps_off, size: 18),
            label: Text(tracker.gpsCut ? 'Bring GPS back' : 'Cut GPS'),
          ),
          if (note != null)
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
              child: Text(note, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip(this.tracker);

  final BusTracker tracker;

  @override
  Widget build(BuildContext context) {
    final (text, icon, color) = switch (tracker.status) {
      _ when tracker.hasError => ('Connection problem', Icons.wifi_off, const Color(0xFFB3261E)),
      GpsStatus.live when demoMode => ('Simulated, ${DemoBus.speedUp}x speed', Icons.play_circle_outline, const Color(0xFF54627A)),
      GpsStatus.live => ('GPS live', Icons.gps_fixed, _green),
      GpsStatus.estimated => ('No GPS, estimating', Icons.gps_not_fixed, _amber),
      GpsStatus.old when tracker.gpsCut => ('GPS lost', Icons.gps_off, const Color(0xFFB3261E)),
      GpsStatus.old => ('Last seen ${tracker.lastSeen}', Icons.gps_off, const Color(0xFFB3261E)),
      GpsStatus.waiting => ('Waiting for GPS', Icons.gps_not_fixed, const Color(0xFF54627A)),
    };
    return DecoratedBox(
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: Colors.white),
            const SizedBox(width: 6),
            Text(text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}

class _TripCard extends StatelessWidget {
  const _TripCard(this.tracker);

  final BusTracker tracker;

  @override
  Widget build(BuildContext context) {
    final trip = tracker.trip, reading = tracker.reading;
    final next = trip.nextStop;
    final minutes = next == null || !tracker.hasRecentPosition ? null : trip.minutesTo(next);

    final String now;
    if (reading == null) {
      now = 'No live data yet';
    } else if (!tracker.hasRecentPosition) {
      now = 'Not known. Showing the last position';
    } else if (trip.currentStop != null) {
      now = trip.currentStop!.name;
    } else {
      now = tracker.estimate == null ? 'On the way' : 'On the way (estimate)';
    }

    return Card(
      margin: EdgeInsets.zero,
      color: Colors.white,
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: _Label('Now', now)),
                const SizedBox(width: 12),
                _Label('Speed', reading == null || tracker.status != GpsStatus.live ? '–' : '${reading.speedKmh.round()} km/h', end: true),
              ],
            ),
            const Divider(height: 24),
            Row(
              children: [
                Expanded(
                  child: _Label('Next stop', reading != null && next == null ? 'End of route' : next?.name ?? '–'),
                ),
                const SizedBox(width: 12),
                _Label('Arrives in', minutes == null ? '–' : 'about $minutes min', end: true),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.label, this.value, {this.end = false});

  final String label;
  final String value;
  final bool end;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: end ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Color(0xFF54627A), fontSize: 13)),
        Text(
          value,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
