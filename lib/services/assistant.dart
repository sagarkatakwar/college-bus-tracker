import '../data/bus_route.dart';
import 'bus_tracker.dart';

/// Answers simple questions by looking for keywords. It is not an AI model.
String answer(String question, BusTracker tracker) {
  final q = question.toLowerCase();
  bool has(List<String> words) => words.any(q.contains);

  for (final stop in tracker.trip.stops) {
    if (q.contains(stop.name.toLowerCase()) || q.contains(stop.shortName.toLowerCase())) {
      return _aboutStop(stop, tracker);
    }
  }
  if (has(['next', 'upcoming'])) return _nextStop(tracker);
  if (has(['all stops', 'stops', 'route', 'schedule', 'timetable'])) {
    return tracker.trip.stops.map((s) => s.name).join('\n');
  }
  if (has(['where', 'location', 'current'])) return _whereIsBus(tracker);
  if (has(['speed', 'moving', 'fast'])) {
    final speed = tracker.speedKmh;
    if (speed == null) return 'There is no reading from the bus yet.';
    if (tracker.status != GpsStatus.live) return 'There is no fresh GPS reading, so I don\'t know the speed.';
    return speed < 1
        ? 'The bus is standing still.'
        : 'The bus is moving at about ${speed.round()} km/h.';
  }
  if (has(['emergency', 'contact', 'phone', 'help number'])) {
    return 'Open the Contacts tab for emergency numbers.';
  }
  return 'I can answer questions like:\n'
      '• Where is the bus?\n'
      '• What is the next stop?\n'
      '• When does it reach Trimurti?\n'
      '• Show all stops';
}

String _whereIsBus(BusTracker t) {
  if (t.reading == null) return 'There is no reading from the bus yet.';
  final at = t.trip.currentStop, next = t.trip.nextStop;
  final old = _note(t);
  if (at != null) return 'The bus is at ${at.name}.$old';
  return 'The bus is on the way to ${next?.name ?? 'the last stop'}.$old';
}

String _nextStop(BusTracker t) {
  final next = t.trip.nextStop;
  if (t.reading == null) return 'There is no reading from the bus yet.';
  if (next == null) return 'The bus has reached the last stop.';
  return 'Next stop: ${next.name}, in about ${_minutes(t.trip.minutesTo(next)!)}.${_note(t)}';
}

String _aboutStop(BusStop stop, BusTracker t) {
  if (t.reading == null) return 'There is no reading from the bus yet.';
  if (t.trip.currentStop == stop) return 'The bus is at ${stop.name} now.';
  final minutes = t.trip.minutesTo(stop);
  if (minutes == null) return 'The bus has already passed ${stop.name} on this trip.';
  final km = (t.trip.metresTo(stop)! / 1000).toStringAsFixed(1);
  return 'About ${_minutes(minutes)} to ${stop.name} ($km km in a straight line between stops).${_note(t)}';
}

String _minutes(int m) => m <= 1 ? '1 minute' : '$m minutes';

/// Says so when an answer is not based on a fresh reading.
String _note(BusTracker t) => switch (t.status) {
      GpsStatus.old => '\nThis is based on an old reading (${t.lastSeen}).',
      GpsStatus.estimated => '\nGPS is missing, so this is an estimate.',
      _ => '',
    };
