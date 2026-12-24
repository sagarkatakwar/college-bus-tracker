import '../config.dart';
import '../models/bus_reading.dart';
import 'demo_bus.dart';
import 'supabase_feed.dart';

/// The only place the app gets bus readings from, in demo mode and for real.
Stream<BusReading> busReadings() =>
    demoMode ? DemoBus().readings() : supabaseReadings();
