import 'dart:async';

import 'package:college_bus_tracker/data/bus_route.dart';
import 'package:college_bus_tracker/models/bus_reading.dart';
import 'package:college_bus_tracker/screens/main_screen.dart';
import 'package:college_bus_tracker/services/assistant.dart';
import 'package:college_bus_tracker/services/bus_tracker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  BusReading reading(int stop, {DateTime? time}) => BusReading(
        position: morningStops[stop].position,
        speedKmh: 0,
        time: time ?? DateTime.now(),
      );

  testWidgets('answers use the live position and never invent a delay', (tester) async {
    final feed = StreamController<BusReading>();
    final tracker = BusTracker(feed: feed.stream);
    expect(answer('Where is the bus?', tracker), contains('no reading'));

    feed.add(reading(6));
    await tester.pump();
    expect(answer('Where is the bus?', tracker), contains('Shree Dharampeth'));
    expect(answer('Next stop?', tracker), contains('Trimurti'));
    expect(answer('when does it reach padole', tracker), contains('Padole Hospital'));
    expect(answer('Rachna', tracker), contains('already passed'));
    expect(answer('is there a delay?', tracker), startsWith('I can answer'));
    tracker.dispose();
    unawaited(feed.close());
  });

  testWidgets('an old reading is shown as old, not live', (tester) async {
    final feed = StreamController<BusReading>();
    final tracker = BusTracker(feed: feed.stream);
    feed.add(reading(2, time: DateTime.now().subtract(const Duration(hours: 3))));
    await tester.pump();
    expect(tracker.status, GpsStatus.old);
    expect(tracker.lastSeen, '3 h ago');
    tracker.dispose();
    unawaited(feed.close());
  });

  testWidgets('every tab opens and demo mode is labelled', (tester) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final feed = StreamController<BusReading>();
    await tester.pumpWidget(MaterialApp(home: MainScreen(tracker: BusTracker(feed: feed.stream))));
    feed.add(reading(4));
    await tester.pump();
    expect(find.textContaining('simulated data'), findsWidgets);
    expect(find.text('Subhas Nagar Metro Station'), findsWidgets);
    expect(find.text('Mangalmurti Chowk'), findsWidgets);

    for (final tab in ['Route', 'Ask', 'Bus', 'Contacts', 'About', 'Track']) {
      await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(tab)));
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull, reason: tab);
    }
    await tester.pumpWidget(const SizedBox());
    unawaited(feed.close());
  });
}
