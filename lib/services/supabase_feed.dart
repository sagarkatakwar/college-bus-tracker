import 'package:supabase_flutter/supabase_flutter.dart';

import '../config.dart';
import '../models/bus_reading.dart';

Future<void> connectToSupabase() async {
  if (supabaseUrl.isEmpty || supabaseAnonKey.isEmpty) {
    throw StateError('Add SUPABASE_URL and SUPABASE_ANON_KEY to configs/config.json, or use demo mode.');
  }
  await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
}

/// Newest row of the gps_data table, sent again each time it changes.
Stream<BusReading> supabaseReadings() => Supabase.instance.client
    .from('gps_data')
    .stream(primaryKey: ['id'])
    .order('timestamp', ascending: false)
    .limit(1)
    .map((rows) => rows.isEmpty ? null : BusReading.fromRow(rows.first))
    .where((reading) => reading != null)
    .cast<BusReading>();
