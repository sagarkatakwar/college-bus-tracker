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

  testWidgets('cutting GPS shows an estimate, then gives up', (tester) async {
    final start = DateTime.now();
    BusReading at(Duration ago) => BusReading(position: morningStops[2].position, speedKmh: 30, time: start.subtract(ago));
    // The demo clock runs 20 times faster, so 3 seconds here is one minute on the bus.
    final feed = StreamController<BusReading>();
    final tracker = BusTracker(feed: feed.stream);
    feed.add(at(const Duration(seconds: 3)));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tracker.status, GpsStatus.estimated);
    expect(answer('Where is the bus?', tracker), contains('estimate'));
    tracker.cutGps(true);
    feed.add(at(Duration.zero));
    await tester.pump();
    expect(tracker.hiddenPosition, isNotNull);
    expect(tracker.status, GpsStatus.estimated);
    expect(answer('Next stop?', tracker), contains('estimate'));
    tracker.dispose();

    final late = BusTracker(feed: Stream.value(at(const Duration(seconds: 20))))..cutGps(false);
    await tester.pump(const Duration(milliseconds: 300));
    expect(late.estimate, isNull);
    expect(late.trip.currentStop, morningStops[2]);
    late.dispose();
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
